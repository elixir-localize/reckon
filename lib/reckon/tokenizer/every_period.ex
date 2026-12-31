defmodule Reckon.Tokenizer.EveryPeriod do
  @moduledoc false

  # An amount for each of a length of time, said with the word for `every`:
  # `haircut €30 every month`, `5 km every day`, `jeden Monat 30 €`, `毎月30ユーロ`.
  # It is the amount a month, as `€30 a month` is, and no list of days.

  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.{Lasting, WeekdayList}

  @lengths ~w(minute hour day week month quarter year)

  # The words that Japanese has the length in.
  @joined Language.entries(:every_period_in_one_word)

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    if Enum.any?(tokens, &(&1.kind in [:temporal, :operator])) do
      tokens
    else
      joined(tokens, locale)
    end
  end

  defp joined([], _locale) do
    []
  end

  defp joined([token | rest] = tokens, locale) do
    case {after_amount(tokens, locale), before_amount(tokens, locale)} do
      {{:ok, joined}, _before} -> joined
      {:error, {:ok, joined}} -> joined
      {:error, :error} -> [token | joined(rest, locale)]
    end
  end

  # `€30 every month`. `50ユーロ毎週月曜日` is on a day of its week.
  defp after_amount(tokens, locale) do
    with {:ok, amount, rest} <- counted(tokens),
         {:ok, per, unit, rest} <- every(rest, locale),
         :ok <- undated(rest, locale),
         :ok <- no_occurrences(amount, rest, locale) do
      {:ok, amount ++ [per, unit | rest]}
    end
  end

  # `every month €30`
  defp before_amount(tokens, locale) do
    with {:ok, per, unit, rest} <- every(tokens, locale),
         {:ok, amount, rest} <- amount(rest) do
      {:ok, amount ++ [per, unit | rest]}
    end
  end

  defp undated([%Token{source: day} | _rest], locale) do
    if WeekdayList.weekday?(day, locale) do
      :error
    else
      :ok
    end
  end

  defp undated([], _locale) do
    :ok
  end

  # `3 times every month from the 5th to the 10th` is how often there is one.
  defp no_occurrences([_number, %Token{source: times}], rest, locale) do
    if Lasting.counting?(times, locale) and Enum.any?(rest, &of_days?(&1, locale)) do
      :error
    else
      :ok
    end
  end

  defp no_occurrences(_money, _rest, _locale) do
    :ok
  end

  # The hour of `3 times every day at nine thirty` is in words.
  defp of_days?(%Token{kind: kind, source: source}, locale) do
    kind in [:number, :ordinal] or
      Language.word?(:times_of_day_at, String.downcase(source), locale)
  end

  # `2 pills every day`
  defp counted([%Token{kind: :number} = number, %Token{kind: :word} = thing | rest]) do
    {:ok, [number, thing], rest}
  end

  defp counted(tokens) do
    amount(tokens)
  end

  defp amount([%Token{kind: :money} = money | rest]) do
    {:ok, [money], rest}
  end

  defp amount([%Token{kind: :number} = number, %Token{kind: :unit, value: unit} = of | rest])
       when unit not in ~w(day week month quarter year) do
    {:ok, [number, of], rest}
  end

  defp amount(_tokens) do
    :error
  end

  defp every([%Token{source: source} = each | rest], _locale) when is_map_key(@joined, source) do
    {unit, name} = Map.fetch!(@joined, source)
    unit = %{each | kind: :unit, value: unit, source: name}

    {:ok, Token.new(:keyword, :per, ""), unit, rest}
  end

  # `every month`, and `tous les mois`.
  defp every(tokens, locale) do
    Enum.find_value(1..2, :error, &every_words(tokens, &1, locale))
  end

  defp every_words(tokens, count, locale) do
    {words, rest} = Enum.split(tokens, count)
    phrase = Enum.map_join(words, " ", &String.downcase(&1.source))

    if length?(rest) and Lexicon.every?(phrase, locale) do
      # Without its word, which is read as a repeat wherever it is.
      {:ok, Token.covering(Token.new(:keyword, :per, ""), words), hd(rest), tl(rest)}
    end
  end

  defp length?([%Token{kind: :unit, value: value} | _rest]) do
    value in @lengths
  end

  defp length?(_tokens) do
    false
  end
end
