defmodule Reckon.Tokenizer.DatedRates do
  @moduledoc false

  # `€20 per day until Friday` is the rate for as many days as `days until Friday`
  # answers, and `€20/hour from 9am to 5pm` for the hours from one to the other.
  #
  # The end of such a line is never left out. A rate from one day to another is
  # refused, as `June 1 to June 5` is four nights and five days of work. A line that
  # says more than the rate and its ends is refused, and so is one whose weeks,
  # months or years do not come out whole, since nothing says what a part of one is
  # paid. `rent €900 per month from June` has no end and is a rate with a note.

  alias Reckon.{Lexicon, Locales, Parser, Token}

  @per [:per, :divide]
  @lengths_of_time ~w(year quarter month week day night hour minute second)
  @ends [:until, :through, :to]

  @doc false
  @spec match([Token.t()], Locales.tag()) :: {:ok, Parser.ast()} | {:error, :dated_rate} | :none
  def match(tokens, locale) do
    %{side: side} = bounds = Lexicon.bounds(locale)

    cond do
      not rate?(tokens) or not ended?(side, tokens, bounds) -> :none
      side == :before and bound_by?(tokens, bounds, [:through]) -> {:error, :dated_rate}
      true -> added_up(tokens, bounds)
    end
  end

  # `through June 5` has the day in it, which `days until June 5` has not.
  defp bound_by?([_first | rest] = tokens, bounds, kinds) do
    after_bound(tokens, bounds, kinds) != :error or bound_by?(rest, bounds, kinds)
  end

  defp bound_by?([], _bounds, _kinds) do
    false
  end

  # The rate and the one or two moments beside it, with words for bounds and
  # nothing else around them.
  defp added_up(tokens, bounds) do
    {before, rest} =
      Enum.split_while(tokens, &(after_rate([&1 | following(tokens, &1)]) == :error))

    with {:ok, rate, unit, after_rate} <- rate(rest),
         {:ok, ends} <- ends(before ++ after_rate, bounds) do
      if match?([_to], ends) and not until?(tokens, bounds) do
        {:error, :dated_rate}
      else
        for_ends(ends, rate, unit)
      end
    end
  end

  # `20 €/heure à 19:00` is the rate at seven as much as the rate until then.
  defp until?(tokens, %{side: side} = bounds) do
    side == :after or bound_by?(tokens, bounds, [:until])
  end

  defp following(tokens, token) do
    tokens
    |> Enum.drop_while(&(&1 != token))
    |> Enum.drop(1)
  end

  defp rate([%Token{kind: :money, value: money}, _per, %Token{value: unit} | rest]) do
    {:ok, {:binary, :div, {:money, money}, {:unit, unit}}, unit, rest}
  end

  defp rate([
         %Token{kind: :number, value: number},
         %Token{kind: :unit, value: of},
         _per,
         %Token{value: unit} | rest
       ]) do
    amount = {:binary, :mul, {:number, number}, {:unit, of}}

    {:ok, {:binary, :div, amount, {:unit, unit}}, unit, rest}
  end

  defp rate(_tokens) do
    {:error, :dated_rate}
  end

  defp ends(tokens, bounds) do
    {moments, words} = Enum.split_with(tokens, &(&1.kind == :temporal))
    spoken = Enum.map(moments, & &1.value)

    if Enum.all?(words, &said?(&1, bounds)) and Enum.count(moments) in 1..2 do
      {:ok, spoken}
    else
      {:error, :dated_rate}
    end
  end

  # A word for a bound may be read as an operator, as a dash is. `17時までの時給` is
  # the wage until then, and no sum.
  defp said?(%Token{kind: :word}, _bounds) do
    true
  end

  defp said?(%Token{kind: kind, source: source}, bounds) do
    word = String.downcase(source)

    kind in [:keyword, :operator] and word != "の" and
      (word in bounds.skip or Enum.any?(bounds.words, fn {words, _kind} -> word in words end))
  end

  defp for_ends([to], rate, unit) do
    slots = %{unit: unit, from: nil, to: to, either?: false}

    {:ok, {:binary, :mul, rate, {:countdown, :between, slots}}}
  end

  # From one time of a day to another.
  defp for_ends([%{hour: _from} = from, %{hour: _to} = to], rate, _unit)
       when not is_map_key(from, :day) and not is_map_key(to, :day) and
              not is_map_key(from, :day_of_week) and not is_map_key(to, :day_of_week) do
    {:ok, {:binary, :at, {:binary, :sub, {:temporal, from}, {:temporal, to}}, rate}}
  end

  # `Monday 9am to 5pm`, from a time of one day to another of it or of a later one.
  defp for_ends([from, to], rate, _unit) do
    if timed?(from) and timed?(to) do
      {:ok, {:binary, :at, {:convert, {:temporal, from}, {:temporal, to}}, rate}}
    else
      {:error, :dated_rate}
    end
  end

  # `from June 1 to June 5` is five days of work and four nights.
  defp for_ends(_days, _rate, _unit) do
    {:error, :dated_rate}
  end

  defp timed?({:at, _day, _time}) do
    true
  end

  defp timed?(moment) do
    is_map(moment) and is_map_key(moment, :hour)
  end

  defp ended?(_side, [], _bounds) do
    false
  end

  defp ended?(side, [_first | rest] = tokens, bounds) do
    ends?(side, tokens, bounds) or ended?(side, rest, bounds)
  end

  # `€20 per day from Monday to Friday` has a beginning as well, and `$20/hour the 13th 9am
  # to 5pm` has it with no word.
  defp ends?(:before, tokens, bounds) do
    case after_rate(tokens) do
      {:ok, rest} ->
        bound?(rest, bounds) or bound?(after_a_beginning(rest, bounds), bounds) or
          bound?(after_a_moment(rest), bounds)

      :error ->
        false
    end
  end

  # `1日20ユーロ 6月5日まで`, `1日20ユーロ 月末まで` and `6月5日まで1日20ユーロ`.
  defp ends?(:after, [%Token{kind: kind} | rest], bounds) when kind in [:temporal, :word] do
    after_bound(rest, bounds, @ends) != :error
  end

  defp ends?(:after, _tokens, _bounds) do
    false
  end

  defp rate?([_first | rest] = tokens) do
    after_rate(tokens) != :error or rate?(rest)
  end

  defp rate?([]) do
    false
  end

  defp after_rate([
         %Token{kind: :money},
         %Token{value: per},
         %Token{kind: :unit, value: unit} | rest
       ])
       when per in @per and unit in @lengths_of_time do
    {:ok, rest}
  end

  defp after_rate([%Token{kind: :number}, %Token{kind: :unit} = unit | rest]) do
    after_rate([%{unit | kind: :money} | rest])
  end

  defp after_rate(_tokens) do
    :error
  end

  defp bound?(tokens, bounds) do
    case after_bound(tokens, bounds, @ends) do
      {:ok, rest} -> day_next?(rest, bounds)
      :error -> false
    end
  end

  defp after_a_beginning(tokens, bounds) do
    case after_bound(tokens, bounds, [:from, :pair]) do
      {:ok, rest} ->
        rest
        |> Enum.drop_while(&skipped?(&1, bounds))
        |> Enum.drop_while(&(&1.kind == :temporal))

      :error ->
        []
    end
  end

  defp after_a_moment([%Token{kind: :temporal} | rest]) do
    rest
  end

  defp after_a_moment([%Token{kind: :word}, %Token{kind: :temporal} | rest]) do
    rest
  end

  defp after_a_moment(_no_moment) do
    []
  end

  defp day_next?(tokens, bounds) do
    tokens
    |> Enum.drop_while(&skipped?(&1, bounds))
    |> Enum.take(1)
    |> Enum.any?(&(&1.kind == :temporal))
  end

  # The `día` of `hasta el día 15`.
  defp skipped?(%Token{kind: :word, value: "day"}, _bounds) do
    true
  end

  defp skipped?(%Token{source: source}, %{skip: skip}) do
    String.downcase(source) in skip
  end

  # The longest phrase that begins the tokens, which may be one token or several.
  defp after_bound(tokens, %{words: phrases}, kinds) do
    Enum.find_value(phrases, :error, fn {words, kind} ->
      {taken, rest} = Enum.split(tokens, length(words))

      if kind in kinds and Enum.map(taken, &String.downcase(&1.source)) == words do
        {:ok, rest}
      end
    end)
  end
end
