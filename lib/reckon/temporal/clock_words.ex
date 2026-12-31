defmodule Reckon.Temporal.ClockWords do
  @moduledoc false

  # Times of day that are said and not written with a colon, put into the form
  # that the date and time parser reads: `noon`, `half past two`, `9 in the
  # evening`, `halb drei`, `à 9 heures`, `las tres menos cuarto` and `夜8時`.
  #
  # What each was and how long it is now go with the text, as
  # `Reckon.Plain.replaced/1` has it, so that places in the line can be found
  # again.
  #
  # `9 heures` is as often a length of time as a time. It is a time only where
  # something says so: `à` before it, a day beside it, or a range that it is one
  # end of. `2h30` and `2 heures 30` are lengths too, but for an hour of the
  # afternoon, a nought before the hour or for the minutes, or a meeting beside
  # it.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.{Name, Weekdays}
  alias Reckon.{Language, Lexicon, Locales, Plain}
  alias Reckon.Sky.Place
  alias Reckon.Temporal.Zones
  alias Reckon.Tokenizer.Spelled

  # A word for the middle of the day in a line with a price is a remark: `Lunch
  # at noon $20`.
  @priced ~r/\p{Sc}|\d\s*[A-Z]{3}(?!\p{L})/u
  @amount_next ~r/^\s*\d(?!\d*\s*(?:#{Language.pattern(:clock_words_times)})(?!\p{L}))/iu

  # But one that a time runs from or to is none, `noon to midnight at $20/hour`.
  @runs_on ~r/^\s*(?:#{Language.pattern(:clock_words_runs_on)}|[-–—])(?!\p{L}| *\p{Sc}| *\d+(?:[.,]\d+)? *(?:\p{Sc}|[A-Z]{3}))/iu
  @runs_to ~r/(?:(?:\d|\p{L}) (?:#{Language.pattern(:clock_words_runs_to)})|(?:\d ?h?|#{Language.pattern(:clock_words_runs_to_after_time)}) (?:#{Language.pattern(:clock_words_runs_to_short)})|#{Language.pattern(:clock_words_runs_to_joined)}|\d ?[-–—])\s*$/iu

  @past_midnight Language.words(:clock_words_past_midnight)
  @part_of Language.words(:clock_words_part_of)
  @ends_in_a_word Language.words(:clock_words_ends_in_a_word)
  @begins_a_word Language.words(:clock_words_begins_a_word)

  @mornings Language.words(:clock_words_mornings)

  # The parts whose hours are after noon.
  @afternoons Language.words(:clock_words_afternoons)
  @late Language.words(:clock_words_late)
  @midday Language.words(:clock_words_midday)
  @at_night Language.words(:clock_words_at_night)
  @night 6
  @near_hour ~r/(?<![\p{L}\p{N}\p{Sc}.,:\/-])#{Enum.map_join(Language.words(:clock_words_no_hour_after), &"(?<!#{&1} )")}((\d{1,2})(?:[:.h]([0-5]\d))?(?:#{Language.pattern(:clock_words_hour_written)})?)(?: ?[-–—] ?| (?:#{Language.pattern(:clock_words_joining_hours)}) (?:#{Language.pattern(:clock_words_hour_articles)})?)$/iu
  @nights @at_night ++ @midday

  # The words for an hour that is still to come.
  @before_hour Language.words(:clock_words_before_hour)

  @hour "([01]?\\d|2[0-4])"
  @today_after ~r/^ (?:#{Language.pattern(:clock_words_today_after)})(?!\p{L})/iu
  @unit "(?:#{Language.pattern(:clock_words_hours_after)})"

  # An amount of minutes after an hour is part of a length: `2 heures 30
  # minutes`.
  @minutes "(?:\\s*([0-5]\\d)(?!\\d|[.,:]\\d|\\s*(?:m|min|#{Language.pattern(:clock_words_minutes_after)}|h|s|%|\\p{Sc})(?!\\p{L})))?"

  @clock Regex.compile!("(?<![\\p{L}\\p{N}.,:])#{@hour}(#{@unit})#{@minutes}(?!\\d)", "iu")

  # An end of a range, written in any of the ways a time is.
  @end_after Regex.compile!(
               "^(\\s*[-–—−]\\s*|\\s+(?:#{Language.pattern(:clock_words_range_joining)})\\s+(?:#{Language.pattern(:clock_words_range_articles)})?)#{@hour}(?::([0-5]\\d)|#{@unit}#{@minutes})(?!\\d)",
               "iu"
             )
  @end_before Regex.compile!(
                "(?<![\\p{N}.,:])#{@hour}(?::([0-5]\\d)(?:\\s*h)?|#{@unit}#{@minutes})(\\s*[-–—−]\\s*|\\s+(?:#{Language.pattern(:clock_words_range_joining)})\\s+(?:#{Language.pattern(:clock_words_range_articles)})?)$",
                "iu"
              )
  @opening ~r/(?<!\p{L})(?:#{Language.pattern(:clock_words_range_opening)})\s+(?:#{Language.pattern(:clock_words_range_articles)})?$/iu

  # `14:45 et 9h`, and `midi et 9h`, which `in_place/2` has made `12h  et 9h`.
  @clear_time ~r/(?::[0-5]\d|h\d*\s)\s+(?:#{Language.pattern(:clock_words_and_hour)})\s+(?:#{Language.pattern(:clock_words_range_articles)})?$/iu

  @this_day ["" | Language.words(:clock_words_this_day)]
  @noon 12
  @afternoon 13

  @last_words ~r/((?:\p{L}+\s+)?\p{L}+)\s+$/u
  @word_before ~r/([\p{L}'’-]+)\s+$/u
  @word_after ~r/^\s+(?:(?:#{Language.pattern(:clock_words_day_articles)})\s+)?([\p{L}'’-]+)/u
  @distance ~r/^\s+(?:#{Language.pattern(:clock_words_distance_from)})(?!\p{L})/u
  @nothing_more ~r/^\s*(?:$|[,;.!?)]|\/\/|[-+]\s*\d)|^\s+(?!(?:#{Language.pattern(:clock_words_not_alone)})\s)\p{L}/u
  @is_time ~r/(?<!\p{L})(?:#{Language.pattern(:clock_words_is_time)})\s+$/iu
  @counted_from ~r/(?<!\p{L})(?:#{Language.pattern(:clock_words_counted_from)})\s+$/iu
  @early 7
  @at_place ~r/^\s+(?:#{Language.pattern(:clock_words_at_place)})\s+(\p{Lu}[\p{L}-]*(?:\s\p{Lu}[\p{L}-]*){0,2})\s*(?:$|[,?+−-]|(?:#{Language.pattern(:clock_words_after_place)})\s)/u
  @place_on_day ~r/^\s+(?:#{Language.pattern(:clock_words_at_place)})\s+(\p{Lu}[\p{L}-]*(?:\s\p{Lu}[\p{L}-]*){0,2})\s+(?:(?:#{Language.pattern(:clock_words_day_articles)})\s+)?([\p{L}'’-]+|\d)/u
  @place_alone ~r/^\s+(\p{Lu}[\p{L}-]*(?:\s\p{Lu}[\p{L}-]*){0,2})\s*(?:$|[,?+−-])/u
  # `9h - maintenant` and `9h à maintenant`
  @before_now ~r/^\s*(?:[-−–]|#{Language.pattern(:clock_words_to_now)})\s*(?:#{Language.pattern(:clock_words_now)})(?!\p{L})/iu
  # `+ 1 heure à Tokyo`, `dans 2 heures à Tokyo` and `hace 2 horas en Tokio` have a length.
  @a_length ~r/(?:[-+−]|(?<!\p{L})(?:#{Language.pattern(:clock_words_before_a_length)}))\s*$/iu
  @of_place ~r/^,?\s+(?:#{Language.pattern(:clock_words_hour_of_place)}) (\p{Lu}[\p{L}-]*(?:\s\p{Lu}[\p{L}-]*){0,2})/u
  @place_after ~r/^\s+(\p{Lu}[\p{L}-]*(?:\s\p{Lu}[\p{L}-]*){0,2})\s+(?:#{Language.pattern(:clock_words_to_place)})\s+\p{Lu}/u

  @doc false
  @spec digits(String.t(), Locales.tag()) :: {String.t(), [Plain.replacement()]}
  def digits(text, locale) do
    language = Locales.language(locale)

    said = [
      middles(text, language),
      beside_middles(text, language, locale),
      near_parts(text, language),
      parts_of_day(text, language),
      far_hours(text, language),
      near_hours(text, language),
      spoken(text, language, locale),
      minutes_past(text, language, locale),
      before_dash(text, language),
      before_count(text, language),
      bare_hours(text, language)
    ]

    said = Enum.concat(said)

    said
    |> Enum.concat(worded(in_place(text, said), language, locale))
    |> Enum.sort_by(fn {start, length, _digits} -> {start, -length} end)
    |> apart(0)
    |> Spelled.written(text)
  end

  # The line with each time in figures that take no more room than its words did, so that
  # the `9h` of `entre midi et 9h` is beside a time.
  defp in_place(text, said) do
    Enum.reduce(said, text, fn {start, length, digits}, text ->
      digits = String.replace_suffix(digits, ":00", "h")

      if byte_size(digits) <= length and digits =~ ~r/^\d/ do
        binary_part(text, 0, start) <>
          String.pad_trailing(digits, length) <> rest_after(text, start + length)
      else
        text
      end
    end)
  end

  # What was read first by one of the patterns is not read again by another.
  defp apart([{start, _length, _digits} | rest], position) when start < position do
    apart(rest, position)
  end

  defp apart([{start, length, _digits} = replacement | rest], _position) do
    [replacement | apart(rest, start + length)]
  end

  defp apart([], _position) do
    []
  end

  defp middles(text, language) do
    for {pattern, time} <- Language.get(:clock_words_middles, language, []),
        [{start, length}] <- Regex.scan(pattern, text, return: :index),
        not priced?(text, start, length),
        not Regex.match?(@amount_next, rest_after(text, start + length)) do
      {start, length, time}
    end
  end

  # The `al` of `de las 9 al mediodía` is taken with what comes after it.
  defp priced?(text, start, length) do
    said = binary_part(text, start, length)
    word = List.last(String.split(said, " "))
    before = binary_part(text, 0, start) <> String.replace_suffix(said, word, "")

    Regex.match?(@priced, text) and
      not Regex.match?(@runs_on, rest_after(text, start + length)) and
      not Regex.match?(@runs_to, before)
  end

  defp beside_middles(text, language, locale) do
    for {pattern, minutes} <- Language.get(:clock_words_beside_middles, language, []),
        match <- matches(pattern, text),
        not priced?(text, match.start, match.length),
        {:ok, count} <- [minutes_beside(match["count"], minutes, locale)] do
      {match.start, match.length,
       beside_middle(match["noon"], signed(match["way"], count), language)}
    end
  end

  defp minutes_beside(nil, minutes, _locale) do
    {:ok, minutes}
  end

  defp minutes_beside(count, _minutes, locale) do
    count_named(count, locale)
  end

  # Midnight has no group of its own.
  defp beside_middle(noon, minutes, language) do
    middle =
      if noon in [nil, ""] do
        0
      else
        @noon * 60
      end

    time = Integer.mod(middle + minutes, 1440)

    on_the_clock(div(time, 60), rem(time, 60), language)
  end

  defp on_the_clock(hour, minute, language) when trait?(language, :am_and_pm) do
    half =
      if hour < @noon do
        "am"
      else
        "pm"
      end

    "#{in_figures(Integer.mod(hour - 1, 12) + 1, minute)} #{half}"
  end

  defp on_the_clock(hour, minute, _language) do
    in_figures(hour, minute)
  end

  defp parts_of_day(text, language) do
    pattern = Language.get(:clock_words_parts_of_day, language)

    for match <- matches(pattern, text),
        hour = String.to_integer(match["hour"]),
        hour in 1..12,
        not date_before?(text, match.start, language),
        not runs_on?(text, match, hour) do
      part = String.downcase(match["part"] <> (match["night"] || ""))
      hour = hour_in(part, hour)

      {match.start, match.length, in_figures(hour, minutes(match))}
    end
  end

  # The 7 of `7 to 9 in the evening` is in the evening too, as are that of `7:30 to 9 in the
  # evening` and the 11 of `11 to 1 at night`.
  defp near_hours(text, language) do
    for match <- matches(Language.fetch!(:clock_words_parts_of_day, language), text),
        far = String.to_integer(match["hour"]),
        far in 1..12,
        [_whole, {start, length}, {from, size} | minute] <- [near_hour_before(text, match.start)],
        hour = text |> binary_part(from, size) |> String.to_integer(),
        hour in 1..11,
        not date_before?(text, from, language),
        part = String.downcase(match["part"] <> (match["night"] || "")),
        minute = near_minute(minute, text),
        same_part?(part, {hour, minute}, {far, minutes(match)}) do
      {start, length, in_figures(hour_in(part, hour), minute)}
    end
  end

  defp same_part?(part, {hour, _minute} = near, {last, _last_minute} = far) do
    {first, last_in_part} = {hour_in(part, hour), hour_in(part, last)}

    (near < far and first <= last_in_part and last < @noon) or
      (part in @at_night and first >= @noon and last_in_part < @night)
  end

  defp near_minute([{start, size}], text) when size > 0 do
    text
    |> binary_part(start, size)
    |> String.to_integer()
  end

  defp near_minute(_no_minutes, _text) do
    0
  end

  defp near_hour_before(text, start) do
    Regex.run(@near_hour, binary_part(text, 0, start), return: :index) || []
  end

  # The 9 of `夜7時から9時` is in the evening too.
  defp far_hours(text, language) when trait?(language, :particles) do
    for [_whole, {from, near}, {start, _length} = far, whole] <-
          Regex.scan(Language.fetch!(:clock_words_far_hour, language), text, return: :index),
        first = text |> binary_part(from, near) |> String.to_integer(),
        hour = text |> binary_part(start, elem(far, 1)) |> String.to_integer(),
        first < hour and hour < @noon do
      {start, elem(whole, 1),
       "#{hour + @noon}#{elem(Language.fetch!(:clock_marks, language), 0)}"}
    end
  end

  defp far_hours(_text, _language) do
    []
  end

  # The 7 of `June 7 in the morning` is the day.
  defp date_before?(text, start, language) when trait?(language, :month_before_day) do
    text
    |> binary_part(0, start)
    |> String.match?(Language.fetch!(:clock_words_month_before, language))
  end

  defp date_before?(_text, _start, _language) do
    false
  end

  # `金曜日の夜1時` is after the midnight that ends the Friday, which its day has to say.
  # The `夜` of `昨夜7時` is not a word of its own.
  defp runs_on?(text, %{"part" => part, start: start}, hour) do
    before = binary_part(text, 0, start)

    (part in @past_midnight and (hour < @night or hour == @noon) and
       String.ends_with?(before, @part_of)) or
      (part in @ends_in_a_word and String.ends_with?(before, @begins_a_word))
  end

  defp near_parts(text, language) do
    for match <- matches(Language.get(:clock_words_near_parts, language), text),
        hour = near_hour(match, String.to_integer(match["hour"])),
        not is_nil(hour),
        said_half?(match["said"], hour) do
      {today, at} = Language.fetch!(:clock_words_near_days, language)

      {match.start, match.length,
       "#{near_day(match, today)}#{at}#{in_figures(hour, minutes(match))}"}
    end
  end

  # `tomorrow morning at 9pm` is at no time.
  defp said_half?(half, hour) do
    case String.downcase(half || "") do
      "a" -> hour < @noon
      "p" -> hour >= @noon
      "" -> true
    end
  end

  # `this morning`, `ce matin`
  defp near_day(%{"day" => day}, today) do
    if String.downcase(day) in @this_day do
      today
    else
      day
    end
  end

  defp near_day(_match, today) do
    today
  end

  # `tonight at 1` is after midnight, and is left for `Reckon.Tokenizer.PartsOfDay`,
  # as are `tomorrow evening at 12` and a time that is not in the part.
  defp near_hour(%{"part" => part}, hour) when part != "" do
    part = String.downcase(part)

    cond do
      part in @mornings and hour in 1..12 -> hour
      part in @mornings -> nil
      part in @late and hour in [12 | Enum.to_list(1..4)] -> nil
      hour in 1..12 -> rem(hour, 12) + 12
      hour in 13..23 -> hour
      true -> nil
    end
  end

  defp near_hour(_tonight, hour) when hour in 5..11 do
    hour + 12
  end

  defp near_hour(_tonight, hour) when hour in 17..23 do
    hour
  end

  defp near_hour(_tonight, _hour) do
    nil
  end

  defp minutes(%{"half" => half}) when half != "" do
    30
  end

  defp minutes(%{"minute" => ""}) do
    0
  end

  defp minutes(%{"minute" => minute}) do
    String.to_integer(minute)
  end

  # `12 at night` is midnight, and `1 at night` is after it.
  defp hour_in(part, hour) when part in @afternoons and hour < 12 do
    hour + 12
  end

  defp hour_in(part, 12) when part in @at_night do
    0
  end

  defp hour_in(part, hour) when part in @midday and hour < 5 do
    hour + 12
  end

  defp hour_in(part, hour) when part in @nights and hour in 6..11 do
    hour + 12
  end

  defp hour_in(part, 12) when part in @afternoons or part in @midday do
    12
  end

  defp hour_in(_part, hour) do
    rem(hour, 12)
  end

  defp spoken(text, language, locale) do
    for {pattern, minutes} <- Language.get(:clock_words_spoken, language, []),
        match <- matches(pattern, text),
        {:ok, hour} <- [hour_named(match["hour"], locale)] do
      rest = rest_after(text, match.start + match.length)

      {match.start, match.length, from_hour(hour, minutes) <> hour_word(rest, language)}
    end
  end

  # The `morgen` of `um halb 10 morgen` is tomorrow, and that of `9:30 morgen` would be
  # taken for the morning.
  defp hour_word(rest, language) do
    case Language.fetch(:clock_words_before_tomorrow, language) do
      {:ok, {tomorrow, hour}} -> apart_from(rest =~ tomorrow, hour)
      :error -> ""
    end
  end

  defp apart_from(true, hour) do
    hour
  end

  defp apart_from(false, _hour) do
    ""
  end

  defp minutes_past(text, language, locale) do
    for pattern <- Language.get(:clock_words_minutes_past, language, []),
        match <- matches(pattern, text),
        {:ok, hour} <- [hour_named(match["hour"], locale)],
        {:ok, count} <- [count_named(counted(match), locale)] do
      {match.start, match.length, from_hour(hour, half(match) + signed(match["way"], count))}
    end
  end

  @doc false
  # `at twenty one thirty`, whose hour is as it is said. It is looked for in the line as it
  # is written, since `alle 14 e 20` is two times and `alle quattordici e venti` is one.
  @spec late_minutes(String.t(), Locales.tag()) :: [Plain.replacement()]
  def late_minutes(text, locale) do
    for pattern <- Language.get(:clock_words_late_minutes, Locales.language(locale), []),
        match <- matches(pattern, text),
        {:ok, hour} <- [late_hour(match["hour"], locale)],
        {:ok, count} <- [late_count(match, locale)] do
      time = hour * 60 + signed(match["way"], count)

      {match.start, match.length, in_figures(div(time, 60), rem(time, 60))}
    end
  end

  # The `et` of `vingt et une` is no number.
  defp late_hour(words, locale) do
    hour =
      words
      |> Name.fold()
      |> String.split([" ", "-"])
      |> Enum.sum_by(&part_of_hour(&1, locale))

    if hour in 13..23 do
      {:ok, hour}
    else
      :error
    end
  end

  defp part_of_hour(word, locale) do
    case Integer.parse(word) do
      {hour, ""} -> hour
      _in_words -> named_part(Lexicon.number(word, locale), word, locale)
    end
  end

  defp named_part({:ok, number}, _word, _locale) do
    number
  end

  defp named_part(:error, word, locale) do
    if Lexicon.article?(word, locale) do
      1
    else
      0
    end
  end

  defp late_count(%{"half" => half}, _locale) when half != "" do
    {:ok, 30}
  end

  defp late_count(%{"quarter" => quarter}, _locale) when quarter != "" do
    {:ok, 15}
  end

  defp late_count(match, locale) do
    count_named(counted(match), locale)
  end

  # The five of `nine oh five`.
  defp counted(%{"count" => "", "few" => few}) do
    few
  end

  defp counted(%{"count" => count}) do
    count
  end

  # `fünf vor halb drei` is 2:25.
  defp half(%{"half" => half}) when half != "" do
    -30
  end

  defp half(_match) do
    0
  end

  defp signed(way, count) do
    if String.downcase(way || "") in @before_hour do
      -count
    else
      count
    end
  end

  defp count_named(word, locale) do
    case Integer.parse(word) do
      {count, ""} when count in 1..59 -> {:ok, count}
      :error -> spelled_count(Name.fold(word), locale)
      _no_count -> :error
    end
  end

  # `twenty-five` is two of the words that a locale has for numbers.
  defp spelled_count(name, locale) do
    counts =
      name
      |> String.split([" ", "-"])
      |> Enum.map(&Lexicon.number(&1, locale))

    if Enum.all?(counts, &match?({:ok, _count}, &1)) do
      {:ok, Enum.sum_by(counts, &elem(&1, 1))}
    else
      :error
    end
  end

  # Twelve is as it is said, and not nought.
  defp from_hour(hour, minutes) do
    time = Integer.mod(hour * 60 + minutes, 720)

    if time < 60 do
      in_figures(12, time)
    else
      in_figures(div(time, 60), rem(time, 60))
    end
  end

  defp hour_named(word, locale) do
    case Integer.parse(word) do
      {hour, ""} when hour in 1..12 -> {:ok, hour}
      :error -> spelled_hour(Name.fold(word), locale)
      _no_hour -> :error
    end
  end

  # `une heure et quart`.
  defp spelled_hour(name, locale) do
    if Lexicon.article?(name, locale) do
      {:ok, 1}
    else
      case Lexicon.number(name, locale) do
        {:ok, hour} when hour in 1..12 -> {:ok, hour}
        _no_hour -> :error
      end
    end
  end

  defp before_dash(text, language) do
    pattern = Language.get(:clock_words_before_dash, language)

    for [{start, length}, hour | minute] <- scan(pattern, text) do
      minute =
        case minute do
          [minute] -> String.to_integer(slice(text, minute))
          [] -> 30
        end

      {start, length, in_figures(String.to_integer(slice(text, hour)), minute)}
    end
  end

  # `um 9 Uhr 3 Mal`, whose 3 is no minutes.
  defp before_count(text, language) do
    for {:ok, pattern} <- [Language.fetch(:clock_words_before_count, language)],
        [{start, length}, hour] <- scan(pattern, text) do
      {start, length, in_figures(String.to_integer(slice(text, hour)), 0)}
    end
  end

  # `alle 9` and `dalle 9.30`, whose article is said of an hour and of little else.
  defp bare_hours(text, language) do
    :clock_words_bare_hours
    |> Language.get(language)
    |> matches(text)
    |> Enum.map(&{&1.start, &1.length, String.to_integer(&1["hour"]), minutes(&1)})
    |> to_afternoon(text, language)
    |> Enum.map(fn {start, length, hour, minute} -> {start, length, in_figures(hour, minute)} end)
  end

  # `dalle 9 alle 5` and `de las 9 a las 5`, as `9 to 5` is: whoever says it of a day means
  # five in the afternoon.
  defp to_afternoon(
         [{start, length, from, _} = one, {next, _, to, _} = another | rest],
         text,
         language
       ) do
    between = binary_part(text, start + length, next - start - length)

    # `dalle 9:00 alle 5:00` is on a clock of 24 hours.
    clock? = String.contains?(binary_part(text, next, elem(another, 1)), ":")

    if to < from and from < 12 and not clock? and until?(between, language) do
      [one, put_elem(another, 2, to + 12) | to_afternoon(rest, text, language)]
    else
      [one | to_afternoon([another | rest], text, language)]
    end
  end

  defp to_afternoon(hours, _text, _language) do
    hours
  end

  defp until?(between, language) do
    case String.split(String.downcase(between)) do
      [to | others] -> to in Language.get(:times_of_day_to, language, []) and length(others) < 2
      [] -> false
    end
  end

  # ── French and Spanish hours ──

  defp worded(text, language, locale) when trait?(language, :hours_in_words) do
    for [whole, hour, unit | minute] <- scan(@clock, text),
        time = time(text, {whole, hour, unit}, minute, locale),
        clock?(time) do
      {start, length} = whole

      {start, length, in_figures(div(time.time, 60), rem(time.time, 60))}
    end
  end

  defp worded(_text, _language, _locale) do
    []
  end

  defp time(text, {{start, length}, hour, unit}, minute, locale) do
    minute = minute_of(text, minute)

    %{
      hour: slice(text, hour),
      letter?: String.downcase(String.trim(slice(text, unit))) == "h",
      before: binary_part(text, 0, start),
      rest: rest_after(text, start + length),
      time: String.to_integer(slice(text, hour)) * 60 + (minute || 0),
      minute: minute,
      locale: locale
    }
  end

  defp minute_of(text, [minute]) do
    String.to_integer(slice(text, minute))
  end

  defp minute_of(_text, []) do
    nil
  end

  defp clock?(hour) do
    minutes_of_a_time?(hour) or said_when?(hour) or beside_time?(hour) or in_place?(hour) or
      beside_day?(hour) or Regex.match?(@before_now, hour.rest) or
      in_a_range?(hour) or
      place?(Regex.run(@place_after, hour.rest), hour.locale)
  end

  # `14h30`, `9h00` and `09h30`, where `2h30` alone is a length.
  defp minutes_of_a_time?(%{minute: nil}) do
    false
  end

  defp minutes_of_a_time?(%{time: time, minute: minute} = hour) do
    minute == 0 or time >= @afternoon * 60 or match?("0" <> <<_digit>>, hour.hour) or
      meeting?(hour)
  end

  # `à 2 h de Paris` is how far it is.
  defp said_when?(%{before: before, rest: rest, locale: locale}) do
    case Regex.run(@last_words, before) do
      [_whole, words] ->
        words = String.split(String.downcase(words))

        not Regex.match?(@distance, rest) and
          Enum.any?(Lexicon.at(locale), &(Enum.take(words, -length(&1)) == &1))

      nil ->
        false
    end
  end

  # `90 minutes avant 18h` and `il est 15h`. `après 2 heures` is a length.
  defp beside_time?(%{before: before, letter?: letter?, time: time}) do
    Regex.match?(@is_time, before) or
      (letter? and time >= @early * 60 and Regex.match?(@counted_from, before))
  end

  # `15h à Londres`, `15h heure de Londres`, `15h à Londres demain` and `15h Londres`.
  # `3h Londres` may be how long it takes to be there.
  defp in_place?(%{before: before} = hour) do
    not Regex.match?(@a_length, before) and there?(hour)
  end

  defp there?(%{rest: rest, time: time, locale: locale}) do
    place?(Regex.run(@at_place, rest), locale) or place?(Regex.run(@of_place, rest), locale) or
      on_day?(Regex.run(@place_on_day, rest), locale) or
      (time >= @early * 60 and place?(Regex.run(@place_alone, rest), locale))
  end

  defp on_day?([whole, name, day], locale) do
    place?([whole, name], locale) and (day =~ ~r/\d/ or day?([whole, day], locale))
  end

  defp on_day?(nil, _locale) do
    false
  end

  # `rendez-vous 9h30`
  defp meeting?(%{before: before, locale: locale}) do
    case Regex.run(@word_before, before) do
      [_whole, word] -> Lexicon.appointment?(word, locale)
      nil -> false
    end
  end

  # `lundi 9h`, `9 heures demain` and `19h ce soir`. `lundi 3 heures` and `2h ce matin` are
  # how long something took.
  defp beside_day?(%{before: before, rest: rest, locale: locale} = hour) do
    (day?(Regex.run(@word_before, before), locale) and Regex.match?(@nothing_more, rest) and
       (hour.letter? or not is_nil(hour.minute))) or
      day?(Regex.run(@word_after, rest), locale) or
      (hour.time >= @afternoon * 60 and Regex.match?(@today_after, rest))
  end

  defp day?([_whole, word], locale) do
    match?({:ok, moment} when is_atom(moment) and moment != :now, Lexicon.deictic(word, locale)) or
      match?({:ok, _weekday}, Weekdays.resolve(word, locale))
  end

  defp day?(nil, _locale) do
    false
  end

  # A range opened by a word runs into the next day where it has to. One with a
  # dash between is the difference of two lengths unless it ends later than it
  # begins, and in the afternoon or with minutes.
  defp in_a_range?(%{before: before, rest: rest, time: time, minute: minute}) do
    ends?(Regex.run(@end_after, rest), time, minute, before) or
      begins?(Regex.run(@end_before, before), time, minute, before)
  end

  defp ends?([_whole, joiner | far], time, minute, before) do
    {far, far_minute} = time_of(far)

    dashed?(joiner, {time, far}, [minute, far_minute]) or
      (worded_joiner?(joiner) and
         (time < far or Regex.match?(@opening, before)))
  end

  defp ends?(nil, _time, _minute, _before) do
    false
  end

  defp begins?([whole | parts], time, minute, before) do
    {far, [joiner]} = Enum.split(parts, -1)
    {far, far_minute} = time_of(far)
    opening = binary_part(before, 0, byte_size(before) - byte_size(whole))

    dashed?(joiner, {far, time}, [minute, far_minute]) or subtracted?(joiner, far, time) or
      Regex.match?(@clear_time, whole) or
      (worded_joiner?(joiner) and (far < time or Regex.match?(@opening, opening)))
  end

  defp begins?(nil, _time, _minute, _before) do
    false
  end

  defp dashed?(joiner, {from, to}, minutes) do
    not worded_joiner?(joiner) and from < to and
      (to >= @afternoon * 60 or Enum.any?(minutes, &(not is_nil(&1))))
  end

  # `17:30 - 12h15` is from one time to another, and `17:30 - 2h15` a length off
  # the first.
  defp subtracted?(joiner, from, to) do
    not worded_joiner?(joiner) and from > to and to >= @noon * 60
  end

  defp worded_joiner?(joiner) do
    joiner =~ ~r/\p{L}/u
  end

  defp time_of([hour | minutes]) do
    minute =
      minutes
      |> Enum.reject(&(&1 == ""))
      |> List.first()

    minute = minute && String.to_integer(minute)

    {String.to_integer(hour) * 60 + (minute || 0), minute}
  end

  # `9 heures New York à Tokyo`.
  defp place?([_whole, name], locale) do
    match?({:ok, _zone}, Zones.resolve(name, locale)) or
      not match?({:unknown, _name}, Place.city(name, locale, nil))
  end

  defp place?(nil, _locale) do
    false
  end

  # ── Text ──

  defp in_figures(hour, minute) do
    minute =
      minute
      |> Integer.to_string()
      |> String.pad_leading(2, "0")

    "#{hour}:#{minute}"
  end

  # What a pattern with named groups finds, with where each match is.
  defp matches(nil, _text) do
    []
  end

  defp matches(pattern, text) do
    names = Regex.names(pattern)

    pattern
    |> Regex.scan(text, capture: :first, return: :index)
    |> Enum.zip(Regex.scan(pattern, text, capture: names, return: :index))
    |> Enum.map(fn {[{start, length}], groups} ->
      names
      |> Enum.zip(groups)
      |> Map.new(fn {name, group} -> {name, slice(text, group)} end)
      |> Map.merge(%{start: start, length: length})
    end)
  end

  defp scan(nil, _text) do
    []
  end

  defp scan(pattern, text) do
    Regex.scan(pattern, text, return: :index)
  end

  defp slice(_text, {-1, 0}) do
    ""
  end

  defp slice(text, {start, length}) do
    binary_part(text, start, length)
  end

  defp rest_after(text, position) do
    binary_part(text, position, byte_size(text) - position)
  end
end
