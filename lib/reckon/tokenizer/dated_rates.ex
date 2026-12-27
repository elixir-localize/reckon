defmodule Reckon.Tokenizer.DatedRates do
  @moduledoc false

  # `€20 per day until Friday` is a sum of money, which nothing here adds up, and
  # answering it with the rate would leave out its end. `rent €900 per month from
  # June` has no end and is a rate with a note.

  alias Reckon.{Lexicon, Locales, Token}

  @per [:per, :divide]
  @lengths_of_time ~w(year quarter month week day hour minute second)
  @ends [:until, :through, :to]

  @doc false
  @spec check([Token.t()], Locales.tag()) :: :ok | {:error, :dated_rate}
  def check(tokens, locale) do
    %{side: side} = bounds = Lexicon.bounds(locale)

    if ended?(side, tokens, bounds) do
      {:error, :dated_rate}
    else
      :ok
    end
  end

  defp ended?(_side, [], _bounds) do
    false
  end

  defp ended?(side, [_first | rest] = tokens, bounds) do
    ends?(side, tokens, bounds) or ended?(side, rest, bounds)
  end

  # `€20 per day from Monday to Friday` has a beginning as well.
  defp ends?(:before, tokens, bounds) do
    case after_rate(tokens) do
      {:ok, rest} -> bound?(rest, bounds) or bound?(after_a_beginning(rest, bounds), bounds)
      :error -> false
    end
  end

  # `1日20ユーロ 6月5日まで`, `1日20ユーロ 月末まで` and `6月5日まで1日20ユーロ`.
  defp ends?(:after, [%Token{kind: :temporal} | rest], bounds) do
    case after_bound(rest, bounds, @ends) do
      {:ok, rest} -> rate_next?(rest)
      :error -> false
    end
  end

  defp ends?(:after, tokens, bounds) do
    case after_rate(tokens) do
      {:ok, [%Token{kind: kind} | rest]} when kind in [:temporal, :word] ->
        after_bound(rest, bounds, @ends) != :error

      _no_day ->
        false
    end
  end

  defp rate_next?(tokens) do
    Enum.any?([tokens, Enum.drop(tokens, 1)], &(after_rate(&1) != :error))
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
