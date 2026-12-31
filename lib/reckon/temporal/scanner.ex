defmodule Reckon.Temporal.Scanner do
  @moduledoc """
  Finds date and time spans in a line before the number scanner sees it.

  ## Why this runs first, on raw text

  `Calendrical.parse/2` is whole-string anchored, so it cannot be handed a
  whole notepad line. It has to be offered *candidate windows* — runs of
  consecutive words — and asked whether each one is a date.

  Those windows are cut from the original text rather than reassembled from
  tokens, because a token cannot reproduce the text it came from: the number
  scanner turns `02` into `2`, and `12/02/1988` rebuilt from tokens is
  `12/2/1988`. That happens to still parse, but only by luck, and the luck runs
  out for zero-padded times and two-digit years.

  ## The shape filter is the whole safety mechanism

  `Calendrical.parse("2026", as: :map)` succeeds — it is a year. So does
  `parse("11")`. If every window were offered to the parser, `2026 + 1` would
  become a date plus one and `100/5` would become the first of May.

  So a window is only offered when it *looks* temporal: a clock colon, an
  am/pm marker, a month or weekday name, a digit-separator-digit date shape, or
  a quarter or week designator. A bare run of digits is a number, always. This
  is deliberately conservative — a missed date shows up as arithmetic that
  still works, whereas a false date silently changes an answer.

  ## Longest match wins

  Windows are tried longest-first from each position, so `Saturday, May 16,
  2026` is one date rather than a weekday followed by a different date.

  """

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.{CalendarNames, Cities, Name, Weekdays}
  alias Calendrical.Japanese
  alias Reckon.{Currency, Language, Lexicon, Locales, Units}
  alias Reckon.Temporal.{PointedTime, TimeRange, Zones}

  # `14:30Uhr`, which the parser reads with a space and not without one.
  @day_mark Language.words(:scanner_day_mark)
  @joined_marker ~r/^\d{1,2}:\d{2}(?=(\p{L}+))/u

  # Longest candidate window, in words. The binding case is Spanish:
  # `3 de julio de 2026` is five, where English `Saturday, May 16, 2026` is
  # four. It was six, which cost a wasted failed parse per starting position
  # for no locale's benefit — and a failed parse is the expensive one.
  #
  # Do not raise this without a date phrase that needs it. Every extra word is
  # another parse attempt at every starting position in every line.
  @maximum_window 5

  # `June 500` and `5. Juni 500`
  @month_and_number ~r/\p{L}\.?\s+\d+$/u

  # `6年` is six years and no year of the calendar.
  @year_mark Language.pattern(:scanner_year_mark)
  @month_mark Language.pattern(:scanner_month_mark)
  @a_day Language.pattern(:scanner_day_mark)
  @years_long ~r/^\d{1,3}\s*(?:#{@year_mark})$/u

  # The most words that finish a time: `Uhr abends`.
  @time_words 2

  # Minutes have two digits: `16:9` is a shape and `3:1` the odds.
  @clock_time ~r/\d\s*:\s*\d{2}/u
  @day_period ~r/\d\s*[ap](m|\.\s?m\.)(?!\p{L})/iu
  @half_next ~r/^[ap](?:m|\.\s?m\.)(?!\p{L})/iu
  @quarter ~r/\bq[1-4]\b/iu

  # A time by the clock, and not the offset of one, `18:00+02:00`.
  @one_clock_time ~r/(?<![\d:+\-−.])\d{1,2}:\d{2}/u

  # What one date or time holds no more than one of.
  @once [@day_period, @quarter, @one_clock_time]

  # An hour standing immediately before the locale's word for one, which is
  # what makes `18 Uhr` a time and a bare `Uhr` nothing at all.
  @hour_before ~r/\p{Nd}\s*$/u

  # A separated date needs *two* separators, not one. A single one is
  # indistinguishable from ordinary arithmetic: `9.8` is a decimal in English
  # and `100/5` is a division, yet both would satisfy digit-separator-digit and
  # both parse as dates if offered. Requiring three number groups admits
  # `12/02/1988`, `16.05.2026` and `2026-06-15` while leaving decimals and
  # divisions alone.
  #
  # The cost is that a year-less numeric date — `3/4` — is not recognised.
  # That is the right trade: it is genuinely ambiguous with division, and
  # writing `3 April` costs the user nothing.
  @date_separated ~r/\d+\s*[\/.\-]\s*\d+\s*[\/.\-]\s*\d+/u

  @four_digits ~r/\d{4}/u

  # CJK dates *mark* their fields rather than separating them: 年 is "year",
  # 月 "month", 日 "day". Unlike `.` and `/` those characters are not also
  # arithmetic, so one is already unambiguous and the two-separator rule above
  # would reject good input for a danger that does not exist here. `7月3日` is
  # a date and there is nothing else it could be.
  #
  # Calendrical parses these; this filter is only what decides whether to hand
  # it the string. Leaving them out was why a Japanese sheet could not answer
  # a question about a Japanese date.
  @date_cjk ~r/\d+\s*(?:#{@year_mark}|#{@month_mark}|#{@a_day})/u
  # An era-marked year: Han characters immediately before `年`, as in
  # `令和8年`. CLDR knows all 236 Japanese era names and this deliberately does
  # not enumerate them — the question is only whether to *offer* the string to
  # a calendar that knows eras, and Calendrical refusing it is a cheaper and
  # more accurate answer than a regex of every era since 645 AD.
  @era_year ~r/\p{Han}+\s*\d+\s*(?:#{@year_mark})/u

  # `15th at 3pm` is a day of no month, which `Reckon.Tokenizer.BareDays` reads.
  # The `9-17` of `5 juin 9-17` is no nine o'clock of a clock 17 hours back.
  @two_hours ~r/(?<![\d:.])\d{1,2}[-–]\d{1,2}$/u
  @bare_day ~r/^\d{1,2}(?:#{Language.pattern(:ordinal_suffixes)})(?:(?:,|\s+(?:#{Language.pattern(:scanner_at)})\b).*)?$/iu

  # A digit, a quarter marker, or Han — the last because a CJK date may open
  # with its era name.
  @starts_date ~r/^(\p{Nd}|[qQ][1-4]\b|\p{Han})/u
  # `June 12, 2026 + 3 weeks` is a date and then some arithmetic, never one
  # span, so the windows that reach across the `+` cannot be dates and need not
  # be parsed to find that out. Spaces are required around the operator, which
  # is what keeps `2026-06-15` and `12/02/1988` intact.
  @operator_between ~r/\s[-+*\/×÷]\s/u

  # The characters of a language written without spaces, for a character class.
  # The punctuation is named because the regular expression engine of OTP 28
  # counts it as Han and the one before it does not.
  @cjk "\\p{Han}\\p{Hiragana}\\p{Katakana}ー、。，；「」『』〜～・"

  # A full CJK date, longest form first. Used to carve candidates out of an
  # unspaced run; the shape filter above decides whether one is worth parsing.
  #
  # The candidate begins at a digit, never at the era name before it. A
  # `\p{Han}{1,4}` prefix looks right for `令和8年7月3日` and is wrong in every
  # other line, because nothing in the shape of a kanji distinguishes an era
  # name from the end of the word before: `東京 2026年6月21日` carved
  # `東京 2026年6月21日`, and `日の出2026年6月21日` carved `出2026年6月21日`,
  # both of them spans that begin mid-word and that no calendar can parse.
  #
  # An era date loses nothing by it. The candidate is `8年7月3日`, `令和` is
  # left as the word before it, and `claim/4` widens the window back across
  # the two — which is how the era reaches `parse_era/3` at all.
  #
  # A month or a year is one before a word that says what is asked of it, as in
  # `6月の最終日` and `2026年6月末`. `5年の10%` is five years, so a year by itself
  # has its four digits.
  #
  # A time is carved out as well, since `18時に` is otherwise one word that no
  # parser reads, and the line answered 18. `3時間` is three hours, and `18時半`
  # is half past, so it keeps its half.
  @date_cjk_span ~r/\d+\s*(?:#{@year_mark})\s*\d+\s*(?:#{@month_mark})\s*\d+\s*(?:#{@a_day})|\d+\s*(?:#{@month_mark})\s*\d+\s*(?:#{@a_day})|(?:\d+\s*(?:#{@year_mark})\s*)?\d+\s*(?:#{@month_mark})(?=#{Language.pattern(:scanner_after_month)})|(?<=#{Language.pattern(:scanner_before_month)})\d+\s*(?:#{@month_mark})(?![\p{Han}\d]|\s*\d)|(?<!\d)\d{4}\s*(?:#{@year_mark})(?=#{Language.pattern(:scanner_after_year)})|(?<![\d\/-])\d{4}([\/-])\d{1,2}\1\d{1,2}(?=[#{@cjk}])|(?<=[#{@cjk}])\d{4}([\/-])\d{1,2}\2\d{1,2}(?!\d)|(?:#{Language.pattern(:scanner_time_in_a_run)})|(?<=[#{@cjk}])\d+:\d+|\d+:\d+(?=[#{@cjk}])/u

  # A bracket, or the comma of `9:00,17:00`. One with a space after it may be
  # part of a date, `June 15, 2026`.
  @breaks ~r/[()（）]|(?<=:\d\d),(?=\d{1,2}:\d)/u

  # The count of `every Monday until June 3 times`, which is no day of June.
  @counts ~r/(?<=[\s,])\d{1,3}\s(?:#{Language.pattern(:lasting_times)})(?!\p{L})/iu

  # What joins two dates in full that have no space between them, whose own
  # hyphens are why the words of the line do not part them.
  @joined_dates ~r/(?<=\d{4}|\d{4}\s|#{@a_day}|#{@a_day}\s)[–—〜～](?=\s?(?:\p{L}{3,}\.?\s\d|\d{1,2}(?:\.|#{Language.pattern(:ordinal_suffixes_of_a_day)}|#{Language.pattern(:ordinal_suffixes)})?\s(?:(?:#{Language.pattern(:scanner_of_a_month)})\s)?\p{L}{3}|\d{1,4}\s*(?:#{@year_mark}|#{@month_mark})|\d{4}[\/-]\d|\d{1,2}[.\/]\d{1,2}[.\/]\d))|(?<=\d{4}[\/-]\d\d[\/-]\d\d|\d{4}[\/-]\d\d[\/-]\d\d\s)[–—〜～]|(?<=\d{4}-\d\d-\d\d|T\d\d:\d\d)[-–—−~](?=\d{4}-\d\d-\d\d)|(?<=[.\/]\d{4})[-–—−~](?=\d{1,2}[.\/]\d{1,2}[.\/]\d)/u

  # An operator written against a date or a time: `5pm*2`, `2026-12-26+3 days`,
  # `5pm-1 hour`. The plus of `18:00+02:00` and `GMT+2` is of a time zone, and
  # none is fifteen hours from another or written after a number: `7.5+3:30`.
  @operators ~r/[*×÷]|\+(?=(?:1[5-9]|2\d):\d\d)|(?<=\d)(?<!:\d\d|T\d\d|-\d\d)\+(?=\d{1,2}:\d\d)|(?<!\d:\d\d|\d:\d\d\s|GMT|UTC|GMT\s|UTC\s)\+(?!\d{1,2}:\d\d|0\d|(?:0\d|1[0-4])\d\d\b)|(?<=\d:\d\d)(?<!T\d\d:\d\d|:\d\d:\d\d)[-+−](?=[1-9]\d{0,2}(?:[.,]\d+)?\s*\p{L})|(?<=[ap]m|[ap]\.m\.)[-−](?=\d)|(?<=\d{4}-\d\d-\d\d)[-−](?=\d+(?:[.,]\d+)?\s*\p{L})/iu

  # What a word may open or close with and still begin or end a date: a quote,
  # a square bracket, or the punctuation of the sentence it is in.
  @opening ~r/^["'“”‘’«„「『\[{¿¡]+/u
  @closing ~r/["'“”‘’»」』\]},;:!?…，、。；：！？]+$/u

  @closing_article ~r/^\D+\s(?:\d{1,2}(?:#{Language.pattern(:ordinal_suffixes)})?|\d{4})\s+[ab]$/u

  # The 3 of `June 5 3 tickets`, which is no year. `8年7月3日` has one.
  @one_digit_last ~r/\s\d$/u

  # An era that a language writes after the year in more words than one, and English's that stands before the year.
  @era_next ~r/^(?:#{Language.pattern(:scanner_era_next)})/u
  @month_before_era ~r/^(\p{L}+\.?)\s(\d{1,2})(?:#{Language.pattern(:ordinal_suffixes)})?,?\s(\d{1,4}\s(?:#{Language.pattern(:scanner_eras_last)}))$/u
  @era_first ~r/\b(#{Language.pattern(:scanner_eras)})\s(\d{1,4})$/u

  @decimal_first ~r/^\d+[.,]\d+(?![.\d])/u

  # An hour with no minutes at the end of a date, and what may come after it: the
  # rest of a number, a sign, or a word.
  @ends_in_a_number ~r/(?:\s|,)\d{1,2}$/u
  @next_digits ~r/^(?:[\s.,]\d{3}(?!\d)|\s?[\p{Sc}%°])/u
  @next_word ~r/^\s?(\p{L}+)/u

  # A number of one or two digits, or a decimal, and what a date has before it.
  @amount_after_day ~r/^\d{1,2}(?:[.,]\d{1,2})?$/u
  @day_and_number ~r/(?:^\p{L}+\.?,?|\d(?:\.|#{Language.pattern(:ordinal_suffixes_of_a_day)}|#{Language.pattern(:ordinal_suffixes)})?,?|\d\s+\p{L}+\.?)\s+\S+$/u

  # An abbreviation at the end of a time, `18 Uhr EST`.
  @closing_abbreviation ~r/[A-Z]{2,5}$/

  # The words that a time ends with, and no digits.
  @closing_words ~r/(?<=\s)[^\d\[\]]+$/u

  @type segment :: {:text, String.t()} | {:temporal, map(), String.t()}

  @doc """
  Splits a line into ordinary text and recognised temporal spans.

  ### Arguments

  * `text` is the line to scan.

  * `options` is a keyword list of options.

  ### Options

  * `:locale` is the locale whose date patterns and month names apply. It is a
    `t:Localize.LanguageTag.t/0`.

  * `:reference_date` is the day the century of a year of two digits is counted
    from. Defaults to today.

  ### Returns

  * A list of segments in source order. `{:text, string}` is everything the
    scanner did not claim; `{:temporal, fields, source}` is a recognised span,
    where `fields` is the partial field map from `Calendrical.parse/2` — it may
    carry only a month and day, or only an hour.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Temporal.Scanner.scan("2 + 2", locale: english)
      [{:text, "2 + 2"}]

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> [{:temporal, fields, "10 June"}] =
      ...>   Reckon.Temporal.Scanner.scan("10 June", locale: english)
      iex> {fields[:month], fields[:day]}
      {6, 10}

  """
  @spec scan(String.t(), keyword()) :: [segment()]
  def scan(written, options) when is_binary(written) do
    locale = Keyword.fetch!(options, :locale)

    # As long as what was written, so a place in one is the same in the other.
    text = PointedTime.with_colons(written, locale)

    ranges = TimeRange.find(text, locale)
    context = %{locale: locale, parse: parse_options(locale, options)}

    text
    |> stretches(ranges)
    |> Enum.flat_map(&claim(text, words_in(text, &1, locale), context, []))
    |> Enum.map(&turn(&1, ranges.turned))
    |> Enum.concat(ranges.hours)
    |> Enum.sort_by(fn {:temporal, _fields, _source, start, _finish} -> start end)
    |> Enum.map(&as_written(&1, written))
    |> merge_text(written)
  end

  # The century of `6/5/27` is counted from the reader's day.
  defp parse_options(locale, options) do
    [locale: locale, as: :map] ++ Keyword.take(options, [:reference_date])
  end

  defp as_written({:temporal, fields, _source, start, finish}, written) do
    {:temporal, fields, binary_part(written, start, finish - start), start, finish}
  end

  # No date or time reaches across what joins a range, an hour the range has
  # read already, or a bracket, so the text on either side of each is read on
  # its own.
  defp stretches(text, ranges) do
    hours =
      Enum.map(ranges.hours, fn {:temporal, _fields, _source, start, finish} ->
        {start, finish - start}
      end)

    breaks =
      Enum.flat_map([@breaks, @counts, @joined_dates, @operators], fn pattern ->
        pattern
        |> Regex.scan(text, return: :index)
        |> Enum.map(fn [span] -> span end)
      end)

    [ranges.between, hours, breaks]
    |> Enum.concat()
    |> Enum.sort()
    |> apart(0)
    |> gaps(byte_size(text))
  end

  # The dash of a range may be an operator as well.
  defp apart([{start, _length} | rest], position) when start < position do
    apart(rest, position)
  end

  defp apart([{start, length} = span | rest], _position) do
    [span | apart(rest, start + length)]
  end

  defp apart([], _position) do
    []
  end

  # `2:30` is half past two in the afternoon in `2:30-5pm`.
  defp turn({:temporal, %{hour: _hour} = fields, source, start, finish} = claim, turned) do
    case Enum.find(turned, fn {position, _hour} -> position in start..(finish - 1)//1 end) do
      {_position, hour} -> {:temporal, %{fields | hour: hour}, source, start, finish}
      nil -> claim
    end
  end

  defp turn(claim, _turned) do
    claim
  end

  defp words_in(text, {start, length}, locale) do
    text
    |> binary_part(start, length)
    |> word_spans(locale)
    |> Enum.map(fn {offset, size} -> {start + offset, size} end)
  end

  # Walk the word list, trying the longest temporal window at each position.
  defp claim(_text, [], _context, claimed) do
    Enum.reverse(claimed)
  end

  defp claim(text, [{start, _length} | later_words] = words, context, claimed) do
    case longest_match(text, words, context) do
      {:ok, fields, source, consumed} ->
        finish = start + byte_size(source)

        claim(text, Enum.drop(words, consumed), context, [
          {:temporal, fields, source, start, finish} | claimed
        ])

      :error ->
        claim(text, later_words, context, claimed)
    end
  end

  defp longest_match(text, words, context) do
    available = min(@maximum_window, length(words))

    if starts_temporal?(window_source(text, words, 1), context.locale) do
      text
      |> widest_match(words, context, available)
      |> whole_time(text, words, context)
      |> with_era(text, words, context)
    else
      :error
    end
  end

  # `June 15, 2026 at 6 PM` is six words, and the first five are a date and
  # time too: six in the morning. So a match that fills the window and ends in
  # a time is tried again with the words after it, as few of them as could
  # finish the time. A word taken for a time zone is not the end of a time.
  defp whole_time(
         {:ok, %{hour: _hour} = fields, _source, @maximum_window} = match,
         text,
         words,
         context
       ) do
    available = min(@maximum_window + @time_words, length(words))

    available..(@maximum_window + 1)//-1
    |> Enum.find_value(match, fn window ->
      text
      |> window_match(words, context, window)
      |> same_zone(fields)
    end)
  end

  defp whole_time(match, _text, _words, _context) do
    match
  end

  # `5 de junio de 325 d. C.`, whose era is past the window.
  defp with_era({:ok, %{year: _year}, _source, window} = match, text, words, context) do
    if era_next?(text, Enum.drop(words, window)) do
      Enum.find_value(2..1//-1, match, &longer_match(text, words, context, window + &1))
    else
      match
    end
  end

  defp with_era(match, _text, _words, _context) do
    match
  end

  defp era_next?(_text, []) do
    false
  end

  defp era_next?(text, words) do
    after_it = window_source(text, words, min(2, length(words)))

    Regex.match?(@era_next, after_it)
  end

  defp longer_match(text, words, context, window) do
    if window <= length(words) do
      window_match(text, words, context, window)
    end
  end

  defp same_zone({:ok, %{hour: _hour} = longer, _source, _window} = match, fields) do
    if longer[:time_zone] == fields[:time_zone] do
      match
    end
  end

  defp same_zone(_no_match, _fields) do
    nil
  end

  # A date may *contain* a month name without beginning with one, and the shape
  # filter alone cannot tell the difference: in `what day of the week is
  # January 24, 1984`, the windows starting at `what`, `day`, `of`, `the`, `is`
  # all reach far enough to include `January` and all pass. Each then costs a
  # failed parse, and a failed parse is twenty times more expensive than a
  # successful one — Calendrical tries date, time, datetime and interval before
  # giving up, and builds a report of all four.
  #
  # So a window must *start* with something that can start a date. That is a
  # real rule and not only an optimisation: no date begins with `the`. It turns
  # an O(words²) parse count into one cheap test per starting position, and cut
  # this example sheet from six seconds to well under one.
  defp starts_temporal?(source, locale) do
    first =
      source
      |> String.trim_leading()
      |> String.split(~r/\s/u, parts: 2)
      |> hd()

    Regex.match?(@starts_date, first) or CalendarNames.in?(first, locale)
  end

  defp widest_match(text, words, context, available) do
    available..1//-1
    |> Enum.find_value(:error, &window_match(text, words, context, &1))
  end

  defp window_match(text, words, context, window) do
    text
    |> window_source(words, window)
    |> without_punctuation()
    |> Enum.find_value(&source_match(&1, context, window))
    |> not_years()
    |> not_on_a_day(text, words, context.locale)
    |> not_a_quantity(text, words, context.locale)
    |> not_an_amount(text, context.locale)
    |> whole_half(text, words, Locales.language(context.locale))
  end

  defp not_years({:ok, _fields, source, _window} = match) do
    if not Regex.match?(@years_long, source) do
      match
    end
  end

  defp not_years(no_match) do
    no_match
  end

  # The `5 am` of `Tisch für 5 am Freitag` is five people on a day.
  defp not_on_a_day({:ok, %{hour: _hour}, source, window} = match, text, words, locale) do
    if trait?(Locales.language(locale), :on_is_am) and String.ends_with?(source, " am") and
         match?([_ | _], Enum.drop(words, window)) and String.trim_trailing(text) != source do
      nil
    else
      match
    end
  end

  defp not_on_a_day(match, _text, _words, _locale) do
    match
  end

  # `lunes a las 2:30 p. m.` is longer than a window, and without its last words it
  # is half past two in the morning. What says so is left to the time's own
  # window.
  defp whole_half({:ok, %{hour: _hour}, _source, window} = match, text, words, language)
       when trait?(language, :half_day_clock) do
    next =
      words
      |> Enum.drop(window)
      |> Enum.take(2)
      |> Enum.map_join(" ", fn {start, length} -> binary_part(text, start, length) end)

    if not Regex.match?(@half_next, next) do
      match
    end
  end

  defp whole_half(match, _text, _words, _language) do
    match
  end

  # `Friday 5` is a day, and the 5 of `Friday 5 km` is how far.
  defp not_a_quantity({:ok, %{day: _day} = fields, _source, window} = match, text, words, locale)
       when window > 1 and not is_map_key(fields, :month) and not is_map_key(fields, :hour) do
    if weekday?(window_source(text, words, 1), locale) and
         measured?(Enum.at(words, window), text, locale) do
      nil
    else
      match
    end
  end

  # The 6.5 of `Monday 6.5 hours` is an amount and no day in June, and the 7 of
  # `June 5 7 hours` no year.
  defp not_a_quantity(
         {:ok, %{month: _month, day: _day}, source, window} = match,
         text,
         words,
         locale
       )
       when window > 1 do
    last = List.last(String.split(source))

    if Regex.match?(@amount_after_day, last) and Regex.match?(@day_and_number, source) and
         measured?(Enum.at(words, window), text, locale) and
         not era_next?(text, Enum.drop(words, window)) do
      nil
    else
      not_a_price(match, text, words, locale)
    end
  end

  defp not_a_quantity(match, text, words, locale) do
    not_a_price(match, text, words, locale)
  end

  # `rent June 500 €`, whose number is an amount and no year or day. In `June 5
  # EUR 500` the currency is of the number after it.
  defp not_a_price({:ok, %{month: _month}, source, window} = match, text, words, locale)
       when window > 1 do
    if Regex.match?(@month_and_number, source) and priced?(text, Enum.drop(words, window), locale) do
      nil
    else
      match
    end
  end

  defp not_a_price(match, _text, _words, _locale) do
    match
  end

  # The hour of `June 5, 7 km` and of `le 5 juin, 1 250 €` belongs to what comes
  # after it.
  defp not_an_amount({:ok, %{hour: _hour}, source, _window} = match, text, locale) do
    if Regex.match?(@ends_in_a_number, source) and followed?(text, source, locale) do
      nil
    else
      match
    end
  end

  defp not_an_amount(match, _text, _locale) do
    match
  end

  defp followed?(text, source, locale) do
    [_before, rest] = :binary.split(text, source)

    case Regex.run(@next_word, rest) do
      [_whole, word] -> amount_word?(word, locale)
      nil -> Regex.match?(@next_digits, rest)
    end
  end

  defp amount_word?(word, locale) do
    Units.named?(word, locale) or Currency.currency?(word, locale) or
      Lexicon.currency_noun(word, locale) != :error or CalendarNames.in?(word, locale)
  end

  defp priced?(_text, [], _locale) do
    false
  end

  defp priced?(text, [{start, length} | rest], locale) do
    word = String.trim_trailing(binary_part(text, start, length), ",")

    (Currency.currency?(word, locale) or Lexicon.currency_noun(word, locale) != :error) and
      not number_first?(text, rest)
  end

  defp number_first?(_text, []) do
    false
  end

  defp number_first?(text, [{start, _length} | _rest]) do
    :binary.at(text, start) in ?0..?9
  end

  defp weekday?(word, locale) do
    word = String.trim_trailing(word, ",")

    match?({:ok, _weekday}, Weekdays.resolve(word, locale))
  end

  defp measured?(nil, _text, _locale) do
    false
  end

  defp measured?({start, length}, text, locale) do
    word =
      text
      |> binary_part(start, length)
      |> String.trim_trailing(",")

    Units.named?(word, locale) or Currency.currency?(word, locale)
  end

  # `at 5pm. Call Bob` ends a sentence where `5 p.m.` ends an abbreviation, so
  # a full stop is first read as part of the time and then left off it.
  defp without_punctuation(source) do
    source = close(source)

    if String.ends_with?(source, ".") do
      [
        source,
        source
        |> String.trim_trailing(".")
        |> close()
      ]
    else
      [source]
    end
  end

  # `2026-06-15T18:00[Europe/Paris]` closes a bracket of its own.
  defp close(source) do
    if String.contains?(source, "[") do
      source
    else
      Regex.replace(@closing, source, "")
    end
  end

  defp source_match(source, %{locale: locale} = context, window) do
    if not spans_an_operator?(source) and not Regex.match?(@bare_day, source) and
         temporal_shape?(source, locale) and
         not repeats?(source) and not unfinished?(source, locale) do
      source
      |> parse(context.parse)
      |> abbreviated_zone(source, locale)
      |> without_city(source, locale)
      |> of_a_day(source)
      |> window_fields(source, window)
    end
  end

  # `5pm at` is waiting for what comes next, and is not Atlantic Time, which is
  # written `5pm AT`.
  #
  # `vendredi 13 est férié` says what the day is, and has no Eastern Time in it.
  defp unfinished?(source, locale) do
    last =
      source
      |> String.split()
      |> List.last()

    [last] in Lexicon.at(locale) or last == Language.get(:scanner_is, Locales.language(locale)) or
      Regex.match?(@closing_article, source)
  end

  # `June 15 at` is a day and not three in the afternoon, Atlantic Time, and
  # `9.00, 11:30` is two times and not one of them in September 2000. An hour is
  # of a day, so a month or a year with an hour and no day is neither.
  defp of_a_day({:ok, %{hour: _hour} = fields}, _source)
       when not is_map_key(fields, :day) and
              (is_map_key(fields, :month) or is_map_key(fields, :year)) do
    :error
  end

  # `Samstag 10-14` is from ten to two, and no Saturday in October 2014.
  defp of_a_day({:ok, %{day_of_week: _weekday, month: _month} = fields} = parsed, source)
       when not is_map_key(fields, :day) do
    if Regex.match?(@two_hours, source) do
      :error
    else
      parsed
    end
  end

  # `7.5 at 19:45` has a seven and a half in it. Only German writes a day and a
  # month so, and with a full stop after each.
  defp of_a_day({:ok, %{hour: _hour, month: _month} = fields} = parsed, source)
       when not is_map_key(fields, :year) do
    if Regex.match?(@decimal_first, source) do
      :error
    else
      parsed
    end
  end

  # The 5 of `Tisch für 5 um 18 Uhr` is a table for five, where `15日15時` says
  # that it is a day.
  defp of_a_day({:ok, %{hour: _hour, day: _day} = fields} = parsed, source)
       when not is_map_key(fields, :month) do
    if String.contains?(source, @day_mark) do
      parsed
    else
      :error
    end
  end

  # `10-2-3` is a sum, though it can be read as a day of the year 3. Nobody
  # writes a year with one digit or three, and one with two is in this century
  # or the last by the time it is here. `0800-12-25` has the four of ISO 8601.
  defp of_a_day({:ok, %{year: year}} = parsed, source)
       when is_integer(year) and year in 0..999 do
    if (Regex.match?(@one_digit_last, source) or Regex.match?(@date_separated, source)) and
         not Regex.match?(@four_digits, source) do
      :error
    else
      parsed
    end
  end

  defp of_a_day(parsed, _source) do
    parsed
  end

  defp window_fields({:ok, fields}, source, window) when is_map(fields) do
    {:ok, fields, source, window}
  end

  defp window_fields(_parsed, _source, _window) do
    nil
  end

  # The parser reads `EST` on a German sheet as Panama. An abbreviation is read
  # here as it is everywhere else on the sheet, which `Zones` decides.
  defp abbreviated_zone({:ok, %{time_zone: _zone} = fields} = parsed, source, locale) do
    case Regex.run(@closing_abbreviation, source) do
      [abbreviation] -> named_zone(Zones.resolve(abbreviation, locale), fields)
      nil -> parsed
    end
  end

  defp abbreviated_zone(parsed, _source, _locale) do
    parsed
  end

  defp named_zone({:ok, %Zones{name: zone}}, fields) do
    {:ok, %{fields | time_zone: zone}}
  end

  defp named_zone(:error, fields) do
    {:ok, fields}
  end

  # `18:00 Córdoba` is in Spain to a reader there and in Argentina to another, which the
  # parser of times does not ask. A city that is not the same one in any line is left to
  # `Reckon.Tokenizer.CityNames`, which does.
  defp without_city({:ok, %{time_zone: _zone}} = parsed, source, locale) do
    names = closing_names(source)

    if Regex.match?(@two_hours, source) or
         Enum.any?(names, &(shared_city?(&1, locale) or word?(&1, locale))) or
         Enum.any?(names, &Lexicon.never_zone?([&1], locale)) do
      :error
    else
      parsed
    end
  end

  defp without_city(parsed, _source, _locale) do
    parsed
  end

  # `18:00 La Paz` closes with `La Paz` and with `Paz`.
  defp closing_names(source) do
    case Regex.run(@closing_words, source) do
      [words] -> words |> String.split() |> tails()
      nil -> []
    end
  end

  defp tails([]) do
    []
  end

  defp tails([_first | rest] = words) do
    [Enum.join(words, " ") | tails(rest)]
  end

  defp shared_city?(name, locale) do
    match?({:ok, _zone}, Cities.resolve(name, locale)) and Zones.resolve(name, locale) == :error
  end

  # `18:00 réunion` is a meeting, and `18:00 Réunion` the island.
  defp word?(name, locale) do
    name == String.downcase(name) and Language.word?(:city_words, Name.fold(name), locale)
  end

  defp window_source(text, words, window) do
    [{start, _length} | _rest] = words
    {last_start, last_length} = Enum.at(words, window - 1)

    binary_part(text, start, last_start + last_length - start)
  end

  # `as: :map` is what makes a partial date usable — `May 5` has no year, and
  # deciding which year it means is a policy question for the evaluator, not
  # something to have guessed here.
  defp parse(written, options) do
    source = era_last(written, Locales.language(options[:locale]))

    case Calendrical.parse(source, options) do
      {:ok, fields} -> {:ok, fields}
      {:error, reason} -> parse_era(source, options, reason)
    end
  rescue
    # The parser is not supposed to raise, but this sits on the render path of
    # a live document and a malformed span must never take a sheet down.
    _exception -> :error
  end

  # `June 5, AD 325` as `5 June 325 AD`, which every English sheet reads.
  defp era_last(source, language) do
    english =
      source
      |> String.replace(@era_first, "\\2 AD")
      |> String.replace(@month_before_era, "\\2 \\1 \\3")

    # `44 a.C.` and `44 a. C.`, where CLDR has the other.
    case Language.get(:scanner_era, language) do
      {written, as_in_cldr} -> String.replace(english, written, as_in_cldr)
      nil -> english
    end
  end

  # `令和8年7月3日` is Reiwa 8, and the Gregorian calendar has no idea what that
  # means — so the first attempt fails and this offers it to the calendar that
  # does. Gated on the era shape rather than tried for everything: a second
  # parse of every failed window would widen the net that the shape filter
  # exists to keep narrow.
  #
  # The calendar is the module, not CLDR's `:japanese` calendar type. The type
  # was what this asked for until 2026-12-14, and `Localize` answered every
  # such call with `UnknownCalendarError`, so no era date had ever parsed: the
  # second attempt failed as surely as the first and `令和8年7月3日` reached the
  # reader as the number 8.
  defp parse_era(source, options, reason) do
    if Regex.match?(@era_year, source) do
      case Calendrical.parse(source, [{:calendar, Japanese} | options]) do
        {:ok, fields} -> {:ok, fields}
        _still_not_a_date -> {:error, reason}
      end
    else
      {:error, reason}
    end
  end

  defp spans_an_operator?(source) do
    Regex.match?(@operator_between, source)
  end

  # `6pm 6pm` is two times and never one, and a failed parse is the expensive
  # kind: without this a line that lists its times took seconds.
  defp repeats?(source) do
    Enum.any?(@once, &match?([_, _ | _], Regex.scan(&1, source)))
  end

  # A window is only worth offering to the parser if it looks like a date or a
  # time. See the moduledoc: this filter is what stops `2026 + 1` becoming a
  # date, and it errs towards refusing.
  defp temporal_shape?(source, locale) do
    Regex.match?(@clock_time, source) or
      Regex.match?(@day_period, source) or
      Regex.match?(@date_separated, source) or
      Regex.match?(@date_cjk, source) or
      Regex.match?(@quarter, source) or
      names_an_hour?(source, locale) or
      CalendarNames.in?(source, locale)
  end

  # An hour written the locale's own way: German `18 Uhr`, Japanese `18時`.
  #
  # `18:00` and `6 PM` are shapes the patterns above already know, so this
  # reaches only the forms that spell the hour out, and those were read as the
  # plain number — `18 Uhr` answered 18 and `午後6時` answered 6, which is a
  # wrong answer rather than a refusal.
  #
  # The word comes from CLDR's own hour patterns, per locale, so no locale's
  # vocabulary is written here. `Calendrical.parse/2` reads every form this
  # offers it, including the day period in `午後6時`; the gate was the whole
  # defect.
  defp names_an_hour?(source, locale) do
    locale
    |> Lexicon.hour_words()
    |> Enum.any?(&hour_before?(source, &1))
  end

  defp hour_before?(source, marker) do
    case String.split(String.downcase(source), marker, parts: 2) do
      [preceding, _rest] -> Regex.match?(@hour_before, preceding)
      _absent -> false
    end
  end

  # Rebuild the segment list, filling the gaps between claimed spans with the
  # original text so nothing is lost or reordered.
  defp merge_text(claims, text) do
    {segments, position} =
      Enum.reduce(claims, {[], 0}, fn {:temporal, fields, source, start, finish},
                                      {acc, position} ->
        acc = prepend_text(acc, binary_part(text, position, start - position))
        {[{:temporal, fields, source} | acc], finish}
      end)

    segments
    |> prepend_text(binary_part(text, position, byte_size(text) - position))
    |> Enum.reverse()
  end

  defp prepend_text(segments, "") do
    segments
  end

  defp prepend_text(segments, text) do
    [{:text, text} | segments]
  end

  # Byte offsets and lengths of each candidate window.
  #
  # Whitespace-delimited words, which is the whole story for a language that
  # writes spaces — and none of it for one that does not. `2026年7月3日は平日`
  # arrives as a single "word", and Calendrical cannot parse that because it is
  # a date *and a question*. So CJK dates are carved out as candidates of their
  # own first, and the text around them is split normally.
  #
  # This is the piece that was missing. Calendrical parses `2026年7月3日`
  # perfectly well; it was never being handed it.
  #
  # A word with an elided "of" joined to it, `d'août`, starts after the elision,
  # which is left in the text around the date.
  defp word_spans(text, locale) do
    dates =
      @date_cjk_span
      |> Regex.scan(text, return: :index)
      |> Enum.map(fn [span | _separators] -> span end)

    dates
    |> gaps(byte_size(text))
    |> Enum.flat_map(&whitespace_spans(text, &1))
    |> Enum.flat_map(&before_marker(text, &1, locale))
    |> Enum.map(&after_elision(text, &1, locale))
    |> Enum.concat(dates)
    |> Enum.sort_by(fn {start, _length} -> start end)
  end

  defp before_marker(text, {start, length} = span, locale) do
    case Regex.run(@joined_marker, binary_part(text, start, length)) do
      [time, word] ->
        if Lexicon.hour_word?(word, locale) do
          size = byte_size(time)
          [{start, size}, {start + size, length - size}]
        else
          [span]
        end

      nil ->
        [span]
    end
  end

  defp after_elision(text, {start, length}, locale) do
    {elided, _rest} =
      text
      |> binary_part(start, length)
      |> Lexicon.split_elision(locale)

    {start + byte_size(elided), length - byte_size(elided)}
  end

  # The stretches between the carved-out dates, including before the first and
  # after the last.
  defp gaps(dates, size) do
    {gaps, position} =
      Enum.reduce(dates, {[], 0}, fn {start, length}, {acc, position} ->
        {[{position, start - position} | acc], start + length}
      end)

    Enum.reverse([{position, size - position} | gaps])
  end

  defp whitespace_spans(text, {start, length}) when length > 0 do
    ~r/\S+/u
    |> Regex.scan(binary_part(text, start, length), return: :index)
    |> Enum.map(fn [{offset, size}] -> after_opening(text, {start + offset, size}) end)
  end

  defp whitespace_spans(_text, _empty) do
    []
  end

  defp after_opening(text, {start, length} = span) do
    case Regex.run(@opening, binary_part(text, start, length), return: :index) do
      [{0, opening}] when opening < length -> {start + opening, length - opening}
      _no_opening -> span
    end
  end
end
