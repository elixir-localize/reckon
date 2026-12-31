defmodule Reckon.Tokenizer.WeekHours do
  @moduledoc false

  # The hours of a week, `Mon-Fri 9-5`, `Montag bis Freitag 9 bis 17 Uhr`, `du lundi au
  # vendredi à 9h`. They come round every week, and `Monday to Friday` with no hour is one
  # span of days. The word for `every` is written before them, with the names of the days in
  # full, since `every Monday to Friday 9 to 5` is read.
  #
  # So do those of a list of days, `Mon, Wed and Fri 9-5`, though not one hour of it.
  #
  # `Monday 9am to Friday 5pm` is one span as well, and has an hour between the two.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.{Months, Units, Weekdays}
  alias Reckon.{Language, Lexicon, Locales, Plain, Said}
  alias Reckon.Temporal.ClockWords
  alias Reckon.Temporal.Recurrence.DayParts
  alias Reckon.Tokenizer
  alias Reckon.Tokenizer.{BareHours, ClockDays, EndsFirst, Spelled}

  # More words than this before the days are a sentence.
  @most_words 4

  # `9-5` and `9-17`, which is five less than nine, and nine o'clock on a clock 17 hours back.
  @dashed ~r/^\D{0,12}\d{1,2}\K ?[-–—〜～~] ?(?=\d{1,2}(?![\d:]))/u

  @any_day [reference_date: ~D[2026-01-01], reference_datetime: ~U[2026-01-01 12:00:00Z]]

  @doc false
  @spec replacements(String.t(), Locales.tag()) :: [Plain.replacement()]
  def replacements(text, locale) do
    week = Language.fetch!(:week_hours, Locales.language(locale))

    case listed(text, week, locale) do
      [] -> spans(text, week, locale)
      [_ | _] = listed -> listed
    end
  end

  # `gym Tuesday and Thursday 6-7pm`, whose hours are those of every week as well.
  defp listed(text, week, locale) do
    case Regex.run(week.list, text, return: :index) do
      [{start, length} = place] ->
        before = binary_part(text, 0, start)
        rest = binary_part(text, start + length, byte_size(text) - start - length)

        if remarks?(before, locale) and not taken?(before, locale) do
          [
            {start, length,
             week.every <>
               Enum.join(names(slice(text, place), week, locale), week.also) <>
               from(rest, Locales.language(locale))}
            | dashed(rest, start + length, week.until)
          ]
        else
          []
        end

      nil ->
        []
    end
  end

  # `lundi et mardi 9 à 17h`, which is no Tuesday the 9th.
  defp from(rest, language) do
    at = Enum.join(Language.get(:weekday_on_day_at, language, []), "|")

    if at != "" and rest =~ ~r/^ \d{1,2} (?:#{at}) /iu do
      " " <> hd(Language.fetch!(:times_of_day_from, language))
    else
      ""
    end
  end

  defp names(list, week, locale) do
    for [name] <- Regex.scan(week.name, list), day <- in_full(name, week, locale) do
      day
    end
  end

  # `Tue` begins the name of its day, and `Mie` is one without its accent.
  defp in_full(name, week, locale) do
    begun =
      Enum.filter(week.names, &String.starts_with?(String.downcase(&1), String.downcase(name)))

    case {begun, weekday(name, locale)} do
      {[day], _resolved} -> [day]
      {_none, {:ok, day}} -> [Enum.at(week.names, day - 1)]
      {_none, :error} -> []
    end
  end

  # `every Tuesday and Thursday 6-7pm` is read as it stands, and `next Monday and Tuesday`
  # are no days of every week.
  defp taken?(before, locale) do
    language = Locales.language(locale)

    words =
      before
      |> String.downcase()
      |> String.split()

    sides =
      List.flatten(Map.values(Language.get(:side_sides, language, %{}))) ++
        Language.get(:habits_coming, language, [])

    Enum.any?(words, &(&1 in sides)) or
      Enum.any?(1..2, &Lexicon.every?(Enum.join(Enum.take(words, -&1), " "), locale))
  end

  defp spans(text, week, locale) do
    case Regex.run(week.days, text, return: :index) do
      [{start, length}, first, last] ->
        rest = binary_part(text, start + length, byte_size(text) - start - length)
        days = Enum.map([first, last], &weekday(slice(text, &1), locale))
        before = binary_part(text, 0, start)

        # What is beside the days is tokenized below, so `to` between any two words, or
        # one week after another, would be read again for each that comes after it.
        if :error in days or Regex.match?(week.days, in_figures(rest, locale)) do
          []
        else
          spans(days, {start, length}, {before, rest}, week, locale)
        end

      nil ->
        []
    end
  end

  defp spans(days, place, {before, rest}, week, locale) do
    cond do
      hours_follow?(rest, week, locale) and
          (remarks?(before, locale) or bound?(before, locale)) ->
        written(days, place, rest, week)

      (String.trim(rest) == "" or tail?(rest, locale)) and
          (hour_first?(before, week, locale) or bound?(before, locale)) ->
        written(days, place, "", week)

      true ->
        []
    end
  end

  defp hours_follow?(rest, week, locale) do
    Regex.match?(week.hours, in_figures(rest, locale)) or ended?(rest, locale) or
      part_follows?(rest, locale)
  end

  # `until December 24, Monday to Friday 9 to 5`
  defp bound?(before, locale) do
    {:ok, tokens} = Tokenizer.tokenize(before, [locale: locale, variables: []] ++ @any_day)

    EndsFirst.bound?(tokens, locale)
  end

  # `9am Monday to Friday`, `yoga at 9am, Monday to Friday`. A bare `9` may be a count.
  defp hour_first?(before, week, locale) do
    case Regex.run(~r/^(\D*)(\d.*)$/us, String.trim(before)) do
      [_all, remarks, hour] ->
        hour = String.trim_trailing(hour, ",")
        alone = without_at(remarks, locale)
        at = String.trim(String.replace_prefix(remarks, alone, ""))

        hour =~ ~r/^\d{1,2}(?:[:.h]\d\d)? ?\D*$/u and length(String.split(hour)) <= 2 and
          (hour =~ ~r/[:\p{L}]/u or at != "") and
          Regex.match?(week.hours, in_figures(" " <> String.trim(at <> " " <> hour), locale)) and
          remarks?(alone, locale)

      nil ->
        false
    end
  end

  # `Monday to Friday until June 5`, `du lundi au vendredi sauf le 5 juin`
  defp ended?(rest, locale) do
    words =
      rest
      |> String.downcase()
      |> String.split()

    ends =
      for(
        {words, kind} when kind in [:from, :until, :through] <- Lexicon.bounds(locale).words,
        do: words
      ) ++ for {words, :before} <- Lexicon.exceptions(locale), do: words

    ends
    |> Enum.filter(&List.starts_with?(words, &1))
    |> Enum.any?(&date?(Enum.drop(words, length(&1)), locale)) or
      (trait?(Locales.language(locale), :particles) and String.trim(rest) != "" and
         bound?(rest, locale))
  end

  @doc false
  # Whether what follows the days of a repeat says more of it: nothing, an hour, a part of
  # the day, a month, or where it ends.
  @spec of_a_repeat?(String.t(), Locales.tag()) :: boolean()
  def of_a_repeat?(rest, locale) do
    week = Language.fetch!(:week_hours, Locales.language(locale))

    rest =~ ~r/^[\s.?!]*$/u or Regex.match?(week.hours, in_figures(rest, locale)) or
      ended?(rest, locale) or in_a_month?(String.split(String.downcase(rest)), locale) or
      tail?(rest, locale) or in_a_part?(rest, locale)
  end

  defp in_a_month?([word, month | _more], locale) do
    Said.role(word, Locales.language(locale)) != :of and
      Lexicon.role(word, locale) != {:ok, :of} and
      match?({:ok, _month}, Months.resolve(month, locale))
  end

  defp in_a_month?(_words, _locale) do
    false
  end

  # `Monday to Friday in the evening`, where `Monday to Friday evening` is until then.
  defp part_follows?(rest, locale) do
    {:ok, tokens} = Tokenizer.tokenize(rest, [locale: locale, variables: []] ++ @any_day)

    case DayParts.beside_day(tokens, locale) do
      {_part, count} -> count > 1 and count == length(tokens)
      nil -> false
    end
  end

  defp in_a_part?(rest, locale) do
    {:ok, tokens} = Tokenizer.tokenize(rest, [locale: locale, variables: []] ++ @any_day)

    tokens
    |> DayParts.mark(locale)
    |> Enum.any?(&(not is_nil(DayParts.part(&1))))
  end

  # `9am Monday to Friday until December 24`, `9am Monday to Friday 3 times`
  defp tail?(rest, locale) do
    {:ok, tokens} =
      Tokenizer.tokenize(rest, [locale: locale, variables: []] ++ @any_day)

    BareHours.after_hours?(tokens, locale)
  end

  defp date?(words, locale) do
    articles =
      Lexicon.date_articles(locale) ++
        Language.get(:beside_articles, Locales.language(locale), [])

    case Enum.drop_while(words, &(&1 in articles)) do
      [word | _more] -> word =~ ~r/^\d/ or match?({:ok, _month}, Months.resolve(word, locale))
      [] -> false
    end
  end

  defp without_at(remarks, locale) do
    Enum.reduce(Lexicon.at(locale), String.trim_trailing(remarks), fn at, said ->
      Regex.replace(~r/(?:^|\s)#{Regex.escape(Enum.join(at, " "))}$/iu, said, "")
    end)
  end

  # `at nine`, `at noon` and `à 9 heures` are hours as well.
  defp in_figures(rest, locale) do
    {said, _replaced} = rest |> ClockDays.replacements(locale) |> Spelled.written(rest)
    {counted, _replaced} = Spelled.digits(said, locale, MapSet.new(), :everywhere)
    {timed, _replaced} = ClockWords.digits(counted, locale)

    timed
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

  # `gym Mon-Fri 9-5`, and not `hours from Monday to Friday 9 to 5`. Those of `office hours
  # Mon-Fri 9-5` are named by a word of their own.
  defp remarks?(before, locale) do
    words = before |> String.downcase() |> String.split(~r/[\s:]+/u, trim: true)
    {remarks, others} = Enum.split_with(words, &remark?(&1, locale))

    length(words) <= @most_words and Enum.all?(others, &unit?(&1, locale)) and
      (Enum.empty?(others) or Enum.any?(remarks, &Language.word?(:week_hours_of, &1, locale)))
  end

  defp remark?(word, locale) do
    word =~ ~r/^[\p{L}'’-]+$/u and Lexicon.role(word, locale) == :error and
      Lexicon.interval(word, locale) == :error and not unit?(word, locale)
  end

  defp unit?(word, locale) do
    word =~ ~r/^\p{L}+$/u and Units.resolve(word, locale) != :error
  end

  defp slice(text, {start, length}) do
    binary_part(text, start, length)
  end
end
