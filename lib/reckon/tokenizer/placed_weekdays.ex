defmodule Reckon.Tokenizer.PlacedWeekdays do
  @moduledoc false

  # A weekday by its place in a year, a half or a quarter, which is one day:
  # `last Friday of the year`, `2nd Tuesday of 2027`, `erster Montag im Q2 2027`,
  # `今年最後の金曜日`.
  #
  # A month has a first Monday every time it comes round, so `first Monday of
  # June` is a repeat and `Reckon.Temporal.Recurrence` reads it.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.Weekdays
  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Tokenizer.PeriodParts

  @the_year Language.words(:placed_weekdays_year)

  @years 1000..2999

  @units %{"year" => :year, "quarter" => :quarter}

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    if Enum.any?(tokens, &Lexicon.every?(String.downcase(&1.source), locale)) do
      tokens
    else
      joined(tokens, Locales.language(locale), locale)
    end
  end

  defp joined([], _language, _locale) do
    []
  end

  defp joined([token | rest] = tokens, language, locale) do
    case placed(tokens, language, locale) do
      {:ok, period, position, weekday, count} ->
        {taken, rest} = Enum.split(tokens, count)
        source = Enum.map_join(taken, " ", & &1.source)
        day = Token.new(:temporal, {:period_day, period, {:weekday, position, weekday}}, source)

        [Token.covering(day, taken) | joined(rest, language, locale)]

      :error ->
        [token | joined(rest, language, locale)]
    end
  end

  # The period is first in Japanese.
  defp placed([%Token{} = period | rest], language, locale) when trait?(language, :particles) do
    {of, rest} = Enum.split_while(rest, &(&1.value == :of_reversed))

    with {:ok, period} <- period(period),
         {:ok, position, weekday, count} <- by_particles(rest, locale) do
      {:ok, period, position, weekday, 1 + length(of) + count}
    end
  end

  defp placed([%Token{} = first | rest], _language, locale) do
    with {:ok, position, weekday, count} <- day([first | rest], locale),
         {:ok, bridge, period} <- after_bridge(Enum.drop([first | rest], count), locale),
         {:ok, period} <- period(period) do
      {:ok, period, position, weekday, count + bridge + 1}
    end
  end

  # `第2金曜日`, and `最後の金曜日`.
  defp by_particles(
         [%Token{said: :ordinal}, %Token{kind: :number, value: position}, %Token{} = day | _rest],
         locale
       ) do
    with {:ok, weekday} <- weekday(day, locale) do
      {:ok, position, weekday, 3}
    end
  end

  defp by_particles(
         [%Token{} = place, %Token{value: :of_reversed}, %Token{} = day | _rest],
         locale
       ) do
    with {:ok, position} <- position(place, locale),
         {:ok, weekday} <- weekday(day, locale) do
      {:ok, position, weekday, 3}
    end
  end

  defp by_particles(_tokens, _locale) do
    :error
  end

  # `2nd Tuesday` is one date to the date parser, and so is `Tuesday 2nd`, which
  # is no place.
  defp day(
         [
           %Token{kind: :temporal, value: %{day_of_week: weekday, day: position} = fields} = day
           | _
         ],
         _
       )
       when not is_map_key(fields, :month) do
    if day.source =~ ~r/^\d/ do
      {:ok, position, weekday, 1}
    else
      :error
    end
  end

  defp day([%Token{} = place, %Token{} = day | _rest], locale) do
    with {:ok, position} <- position(place, locale),
         {:ok, weekday} <- weekday(day, locale) do
      {:ok, position, weekday, 2}
    end
  end

  defp day(_tokens, _locale) do
    :error
  end

  defp position(%Token{kind: :ordinal, value: position}, _locale) do
    {:ok, position}
  end

  defp position(%Token{source: source}, locale) do
    source
    |> String.downcase()
    |> Lexicon.ordinal(locale)
  end

  defp weekday(%Token{kind: :temporal, value: %{day_of_week: weekday} = fields}, _locale) do
    if Enum.empty?(Map.drop(fields, [:calendar, :day_of_week, :relative])) do
      {:ok, weekday}
    else
      :error
    end
  end

  # A Japanese weekday is a word until it is found to be a day.
  defp weekday(%Token{kind: :word, source: source}, locale) do
    if trait?(Locales.language(locale), :unspaced) do
      Weekdays.resolve(source, locale)
    else
      :error
    end
  end

  defp weekday(_token, _locale) do
    :error
  end

  # `im Jahr`, `of the`, and nothing in the genitive of `dieses Jahres`.
  defp after_bridge(tokens, locale) do
    {bridge, rest} = Enum.split_while(tokens, &PeriodParts.bridge?(&1.source, locale))

    case rest do
      [%Token{} = period | _rest] -> {:ok, length(bridge), period}
      [] -> :error
    end
  end

  defp period(%Token{kind: :number, value: year}) when year in @years do
    {:ok, %{calendar: Calendar.ISO, year: year}}
  end

  defp period(%Token{kind: :unit, value: unit}) when is_map_key(@units, unit) do
    {:ok, {Map.fetch!(@units, unit), 0}}
  end

  # `l'année` is one word.
  defp period(%Token{kind: :word, source: source}) do
    if String.downcase(source) in @the_year do
      {:ok, {:year, 0}}
    else
      :error
    end
  end

  defp period(%Token{kind: :temporal, value: {:deictic, {unit, offset}}})
       when unit in [:year, :quarter] do
    {:ok, {unit, offset}}
  end

  defp period(%Token{kind: :temporal, value: %{} = fields}) do
    if Enum.empty?(Map.drop(fields, [:calendar, :year, :quarter, :half, :relative])) do
      {:ok, fields}
    else
      :error
    end
  end

  defp period(_token) do
    :error
  end
end
