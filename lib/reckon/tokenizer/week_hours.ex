defmodule Reckon.Tokenizer.WeekHours do
  @moduledoc false

  # The hours of a week, `Mon-Fri 9-5`, `Montag bis Freitag 9 bis 17 Uhr`, `du lundi au
  # vendredi à 9h`. They come round every week, and `Monday to Friday` with no hour is one
  # span of days. The word for `every` is written before them, with the names of the days in
  # full, since `every Monday to Friday 9 to 5` is read.
  #
  # `Monday 9am to Friday 5pm` is one span as well, and has an hour between the two.

  alias Almanac.{Units, Weekdays}
  alias Reckon.{Language, Lexicon, Locales, Plain}
  alias Reckon.Temporal.ClockWords
  alias Reckon.Tokenizer.Spelled

  # More words than this before the days are a sentence.
  @most_words 4

  # `Mondays 9-5`
  @one_day ~r/(?<![\p{L}\p{N}])(\p{L}+)\.?,? \d{1,2}( ?[-–—〜～~] ?)\d{1,2}(?![\d:.\/-])/u

  # `9-5` and `9-17`, which is five less than nine, and nine o'clock on a clock 17 hours back.
  @dashed ~r/^\D{0,12}\d{1,2}\K ?[-–—〜～~] ?(?=\d{1,2}(?![\d:]))/u

  @doc false
  @spec replacements(String.t(), Locales.tag()) :: [Plain.replacement()]
  def replacements(text, locale) do
    week = Language.fetch!(:week_hours, Locales.language(locale))

    case Regex.run(week.days, text, return: :index) do
      [{start, length}, first, last] ->
        rest = binary_part(text, start + length, byte_size(text) - start - length)
        days = Enum.map([first, last], &weekday(slice(text, &1), locale))

        if Regex.match?(week.hours, in_figures(rest, locale)) and
             remarks?(binary_part(text, 0, start), locale) do
          written(days, {start, length}, rest, week)
        else
          []
        end

      nil ->
        on_one_day(text, locale, week)
    end
  end

  # `at nine`, `at noon` and `à 9 heures` are hours as well.
  defp in_figures(rest, locale) do
    {counted, _replaced} = Spelled.digits(rest, locale, MapSet.new(), :everywhere)
    {timed, _replaced} = ClockWords.digits(counted, locale)

    timed
  end

  defp on_one_day(text, locale, week) do
    for [_all, day, {start, length}] <- Regex.scan(@one_day, text, return: :index),
        match?({:ok, _weekday}, weekday(slice(text, day), locale)) do
      {start, length, week.until}
    end
  end

  defp written([{:ok, first}, {:ok, last}], {start, length}, rest, week) do
    [first, last] = Enum.map([first, last], &Enum.at(week.names, &1 - 1))

    [
      {start, length, week.every <> first <> week.to <> last}
      | dashed(rest, start + length, week.until)
    ]
  end

  defp written(_no_weekdays, _place, _rest, _week) do
    []
  end

  defp dashed(rest, offset, until) do
    for {start, length} <- Regex.run(@dashed, rest, return: :index) || [] do
      {offset + start, length, until}
    end
  end

  # `Mondays` has its `s` in the table of names, and `Mo.` its point.
  defp weekday(name, locale) do
    with :error <- Weekdays.resolve(name, locale) do
      Weekdays.resolve(name <> ".", locale)
    end
  end

  # `gym Mon-Fri 9-5`, and not `hours from Monday to Friday 9 to 5`.
  defp remarks?(before, locale) do
    words = String.split(before, ~r/[\s:]+/u, trim: true)

    length(words) <= @most_words and Enum.all?(words, &remark?(String.downcase(&1), locale))
  end

  defp remark?(word, locale) do
    word =~ ~r/^[\p{L}'’-]+$/u and Lexicon.role(word, locale) == :error and
      Lexicon.interval(word, locale) == :error and Units.resolve(word, locale) == :error
  end

  defp slice(text, {start, length}) do
    binary_part(text, start, length)
  end
end
