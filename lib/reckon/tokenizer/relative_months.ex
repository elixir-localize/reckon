defmodule Reckon.Tokenizer.RelativeMonths do
  @moduledoc false

  # A month or a date named from today: `last June`, `nächsten Juni`, `juin
  # dernier`. The word and the month are one token, and the word is kept in its
  # fields for `Reckon.Temporal` to find the year with.

  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Tokenizer.PeriodDays

  # What follows a month that is the next one.
  @coming for {_language, {that, comes}} <- Language.table(:relative_months_coming),
              word <- comes,
              do: {that, word}

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    if PeriodDays.recurring?(tokens, locale) or Enum.any?(tokens, &weekday?/1) do
      said_months(tokens, locale)
    else
      tokens
      |> in_years(locale)
      |> said_months(locale)
    end
  end

  # `first Monday of June next year` is a repeat's, which ends with the year.
  defp weekday?(%Token{kind: :temporal, value: %{day_of_week: _weekday} = fields}) do
    not is_map_key(fields, :day)
  end

  defp weekday?(_token) do
    false
  end

  # `1 June last year`, `June of next year`, `来年の6月1日`.
  defp in_years([], _locale) do
    []
  end

  defp in_years([token | rest] = tokens, locale) do
    case in_year(tokens, locale) do
      {month, offset, count} ->
        {covered, rest} = Enum.split(tokens, count)

        [in_its_year(month, offset, covered) | in_years(rest, locale)]

      nil ->
        [token | in_years(rest, locale)]
    end
  end

  defp in_year(
         [month, %Token{source: of}, %Token{value: {:deictic, {:year, offset}}} | _rest],
         locale
       ) do
    if Lexicon.genitive?(of, locale) do
      dated(month, offset, 3)
    end
  end

  defp in_year([month, %Token{value: {:deictic, {:year, offset}}} | _rest], _locale) do
    dated(month, offset, 2)
  end

  defp in_year(
         [%Token{value: {:deictic, {:year, offset}}}, %Token{value: :of_reversed} | rest],
         _locale
       ) do
    after_year(rest, offset, 2)
  end

  # `2027年の6月5日`
  defp in_year(
         [
           %Token{kind: :temporal, value: %{year: year} = named},
           %Token{value: :of_reversed} | rest
         ],
         _locale
       )
       when map_size(named) == 2 do
    after_year(rest, {:in, year}, 2)
  end

  defp in_year([%Token{value: {:deictic, {:year, offset}}} | rest], _locale) do
    after_year(rest, offset, 1)
  end

  defp in_year(_tokens, _locale) do
    nil
  end

  # The date scanner leaves a Japanese month in two pieces, `6` and `月`.
  defp after_year([%Token{kind: :number, value: number} = month, unit | _rest], offset, taken)
       when number in 1..12 and unit.said == :month do
    fields = %{calendar: Calendar.ISO, month: number}

    {%{month | kind: :temporal, value: fields}, offset, taken + 2}
  end

  defp after_year([month | _rest], offset, taken) do
    dated(month, offset, taken + 1)
  end

  defp after_year([], _offset, _taken) do
    nil
  end

  defp dated(month, offset, count) do
    if month?(month) do
      {month, offset, count}
    end
  end

  # `次の1月`
  defp said_months([word, %Token{value: :of_reversed} = of, %Token{} = month | rest], locale) do
    case side_before(word, month, locale) do
      {:ok, month, side} -> [named(month, side, [word, of, month]) | said_months(rest, locale)]
      :error -> [word | said_months([of, month | rest], locale)]
    end
  end

  # `el junio que viene`
  defp said_months(
         [month, %Token{source: that_word} = that, %Token{source: comes} = coming | rest],
         locale
       )
       when {that_word, comes} in @coming do
    if month?(month) do
      [named(month, :next, [month, that, coming]) | said_months(rest, locale)]
    else
      [month, that, coming | said_months(rest, locale)]
    end
  end

  defp said_months([%Token{} = first, %Token{} = second | rest], locale) do
    case side(first, second, locale) do
      {:ok, month, side} -> [named(month, side, [first, second]) | said_months(rest, locale)]
      :error -> [first | said_months([second | rest], locale)]
    end
  end

  defp said_months(tokens, _locale) do
    tokens
  end

  defp side_before(word, month, locale) do
    if month?(month) do
      said(word, month, :before, locale)
    else
      :error
    end
  end

  defp side(first, second, locale) do
    cond do
      month?(second) -> said(first, second, :before, locale)
      month?(first) -> said(second, first, :after, locale)
      true -> :error
    end
  end

  defp said(word, month, position, locale) do
    case Lexicon.relative_month(String.downcase(word.source), position, locale) do
      {:ok, side} -> {:ok, month, side}
      :error -> :error
    end
  end

  defp month?(%Token{kind: :temporal, value: %{month: _month} = fields}) do
    not is_map_key(fields, :year) and not is_map_key(fields, :hour)
  end

  # `Q1 of next year`, `last Q1`
  defp month?(%Token{kind: :temporal, value: %{quarter: _quarter} = fields}) do
    Enum.empty?(Map.drop(fields, [:calendar, :quarter]))
  end

  defp month?(_token) do
    false
  end

  # The year's words are left out of the source, where the `last` of `Thursday
  # June 5 last year` would be read as a position.
  defp in_its_year(month, offset, covered) do
    :temporal
    |> Token.new(of_year(month.value, offset), month.source)
    |> Token.covering(covered)
  end

  defp of_year(fields, {:in, year}) do
    Map.put(fields, :year, year)
  end

  defp of_year(fields, offset) do
    Map.put(fields, :relative, {:year, offset})
  end

  defp named(month, side, tokens) do
    source = Enum.map_join(tokens, " ", & &1.source)

    :temporal
    |> Token.new(Map.put(month.value, :relative, side), source)
    |> Token.covering(tokens)
  end
end
