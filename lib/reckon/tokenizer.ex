defmodule Reckon.Tokenizer do
  @moduledoc """
  Turns a line of text into a list of `Reckon.Token`.

  ## The forgiving part

  The defining property of a notepad calculator is that prose and calculation
  mix freely, and words the engine does not recognise are *discarded rather
  than fatal*. `$19 for breakfast + $22 for the uber` is a working line whose
  answer is 41; `for breakfast` and `for the uber` simply carry no arithmetic
  meaning. This module therefore never fails on unrecognised input — words it
  cannot classify become `:word` tokens and the parser decides whether they are
  variable references or noise.

  ## Numbers come first, and they come from CLDR

  Number extraction is delegated to `Localize.Number.Parser.scan/2`, which
  splits a string into numbers and text runs using the locale's own decimal and
  grouping separators and transliterating non-Latin digits. This is what makes
  `1.234,5 Meter` read as 1234.5 under `:de` and as something quite different
  under `:en` — and it is why the locale must be threaded through every call
  rather than assumed.

  ## Ambiguity is preserved, not resolved

  Where a word has more than one reading — `in` as the conversion keyword and
  as `inch` — both are recorded on the token. See `Reckon.Token`.

  ## Source offsets

  Every token records where in the line it was read from, which is what editor
  decoration needs — highlighting, hover-to-peek, click-an-answer-to-reference
  all start from mapping a character position back to the token covering it.

  A number's source *text* is genuinely unrecoverable from `scan/2`, because
  `"02"` and `"2"` both arrive as `2`. Its *span* is not: the text runs come
  back verbatim, so locating the next one leaves a gap, and the gap is exactly
  the number that was consumed there. `"02"` therefore ends up with a token
  whose value is `2` and whose span is two bytes wide — which is what an editor
  wants, and what reconstructing the text from the value would have got wrong.

  A token built from several — `@` and `3` into a line reference — covers what
  all of them covered. A token whose source was rewritten rather than sliced is
  left unplaced rather than guessed at; an editor can skip what it cannot
  locate, but it cannot un-highlight a wrong guess.

  """

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.Text

  alias Reckon.{
    Currency,
    Language,
    Lexicon,
    Locales,
    NamedValues,
    Parser,
    Plain,
    Said,
    SalesTax,
    Token,
    Units
  }

  alias Reckon.Sky.{Phases, Place}
  alias Reckon.Temporal.{ClockWords, Scanner, TimeRange, Week, Zones}

  alias Reckon.Tokenizer.{
    AfternoonHours,
    AroundAmounts,
    AskedUnits,
    BareDays,
    BareHours,
    BesideDays,
    Bookings,
    BracketedMoney,
    Brackets,
    CalendarTarget,
    CityCapitals,
    CityNames,
    CurrencyNames,
    DayRanges,
    Decades,
    DeclaredNames,
    Everyday,
    EverydayUnits,
    EveryOther,
    EveryPeriod,
    FromDay,
    HalvedMonths,
    HolidayNames,
    HourOrNow,
    ImpossibleDates,
    Kilos,
    LeadingWords,
    LengthMarks,
    Moments,
    MoneyPeriods,
    MonthDaySpans,
    NamedDays,
    OperatorWords,
    PartsOfDay,
    PeriodDays,
    PeriodEdges,
    PeriodParts,
    PerThing,
    PlacedWeekdays,
    Points,
    Punctuation,
    RelativeMonths,
    Rephrased,
    SaidLengths,
    SaidWith,
    Scales,
    Sentence,
    Shares,
    ShortDates,
    ShortNames,
    SmallChange,
    Spelled,
    SpokenSums,
    StatedTax,
    TakenNumbers,
    TimeOfDay,
    TrailingWords,
    Wages,
    WeekdayOnDay,
    WrittenFractions,
    WrittenOrdinals,
    WrittenYears
  }

  # Multi-character operators must be tried before their single-character
  # prefixes, hence "->" and "**" first. The `u` modifier is required: without
  # it the character class matches bytes, and `×` (two UTF-8 bytes) is torn in
  # half rather than recognised.
  # `-` is the one operator that is also a word-forming character. `well-being`
  # is not a subtraction, and splitting it produced arithmetic from the wreckage
  # — `well-being + 5` answered `-5`. So a hyphen is an operator unless it has
  # a letter on both sides, which is the shape of a compound word rather than a
  # calculation.
  #
  # The `x` of `2x$4` stands on its own, for `Reckon.Tokenizer.LetterTimes`.
  #
  # Numbers never reach this test: `Localize.Number.Parser.scan/2` has already
  # read `19-22` as two numbers and `après-demain` as one string, so the only
  # hyphens left to judge are the ones inside text.
  # What follows an `in` that is a word, on any sheet.
  # `$`, and not `USD`.
  @symbol_alone ~r/^\p{Sc}$/u

  @not_inches Language.words(:tokenizer_not_inches)

  @operator_pattern ~r/(->|\*\*|[+*\/^()=,;×÷%]|[¼-¾⅐-⅞↉]|(?<!\p{L})[xX](?=\p{Sc})|(?<!\p{L})-|-(?!\p{L}))/u

  # `GMT+2`, `UTC -4`, `UTC+5:30`, and `+02:00` on its own. A space may stand
  # before the sign and not after it: `6pm UTC + 2 hours` is a sum.
  @offset_zone ~r/(?<![\p{L}\p{N}])(?:(?:GMT|UTC)\s?[-+]\d{1,2}(?::?\d\d)?|(?<=\s)[-+]\d\d:\d\d)(?![\p{L}\p{N}:]|[.,]\d)/iu

  # A sign written against the digits after it. The one in `1e-3` is no sign of
  # a sum, and belongs to the number. An en dash is one between digits alone.
  @sign ~r/(?<!\d[eE])[-+](?=[.,]?\d)|(?<=\d)–(?=\d)/u

  # The point of `.5`, which is one on a German sheet too, and of a German `,5`. One after a letter or a digit ends
  # a sentence or belongs to a number already.
  @bare_point ~r/(?<![\p{L}\p{N}.,])[.,](?=\d)/u

  # `½` and its like, with what each is worth.
  @fractions Map.new(
               Enum.concat([0xBC..0xBE, 0x2150..0x215E, [0x2189]]),
               fn codepoint ->
                 fraction = <<codepoint::utf8>>

                 [numerator, denominator] =
                   fraction
                   |> String.normalize(:nfkc)
                   |> String.split("⁄")
                   |> Enum.map(&String.to_integer/1)

                 {fraction, numerator / denominator}
               end
             )

  # A fraction is a float, which is exact beside a whole number no larger.
  @largest_before_fraction 1_000_000_000_000

  # The scale of a temperature, `°C`, which a word breaker takes apart.
  @degrees ~r/°\p{Latin}+/u

  # The days that some language names in words that each mean another: `pasado
  # mañana`, `the day before yesterday`.
  # The day before yesterday where it is said as the side of a day and that day.
  @days_before_yesterday Enum.map(Language.table(:day_before_yesterday), &elem(&1, 1))
  @spans_until Language.words(:spans_until)
  @days_in_words [:day_before_yesterday, :day_after_tomorrow]

  # The bracket of `[€2 + €3]` and of `3 km]`, and the root of `√€16`.
  @before_symbol ~r/^[\[{√]+(?=[\p{Sc}\p{L}])|(?<=[\p{L}\p{Sc}])[\]}]+$/u

  # `Tokyo?` is the place, and a question about it.
  @question_mark ~r/(?<=[\p{L}\p{M}])\?+$/u

  @operators %{
    "+" => :plus,
    "-" => :minus,
    "*" => :times,
    "×" => :times,
    "**" => :power,
    "/" => :divide,
    "÷" => :divide,
    "^" => :power,
    "(" => :lparen,
    ")" => :rparen,
    "=" => :assign,
    "," => :comma,
    ";" => :semicolon,
    "%" => :percent
  }

  # A tax may be more than one token, and for two different reasons. `sales
  # tax` is two words in English, and `消費税` is one word that the segmenter's
  # dictionary hands back as `消費` and `税` — so both are matched over runs of
  # word tokens rather than one at a time, exactly as zone names are. Until
  # this existed, `sales tax` was in the vocabulary and could never match.
  #
  # Longest run first, so a two-word name is not lost to a one-word one.
  @maximum_tax_words 2

  # `New York` and `Hong Kong` are two words each, so zone names are matched
  # over runs of word tokens rather than one at a time. Longest run first, so
  # `New York` wins over a hypothetical `York`.
  @maximum_zone_words 3

  # What is between the two names of a country.
  @joiners Language.words(:link_and) ++ ~w(&)

  # `this month`, `le trimestre prochain`, 今四半期 — a locale names a period
  # relative to today in two or three words where it names a day in one, so
  # the words are rejoined into a phrase before anything is classified. Three
  # is the longest CLDR writes for any language of the lexicon, which a test
  # holds to.
  #
  # Only runs of two and longer are tried: a one-word deictic needs no
  # rejoining, and joining a run of one would let `to day` become `today`.
  @maximum_deictic_words 5

  # The articles and prepositions a locale puts between a position and the
  # period it sits inside: `of the` in English, and one word in every other
  # locale we ship — `des`, `du`, `del`, `im`. Two is the longest of them, and
  # anything longer is a sentence rather than a phrase, so claiming it would
  # join words that were never a date.
  #
  # None of these words is authored, and none has to be understood. It is
  # enough that a position stands on one side of the run and a period on the
  # other, which is why `letzter Tag des Monats` needs no German vocabulary.
  @maximum_bridge_words 2

  # The periods a day can be counted inside, by CLDR's unit identifier rather
  # than by a word, so `month`, `Monat`, `mois` and `mes` all arrive here as
  # the same key.
  #
  # A week is absent for the reason `Reckon.Temporal` gives: the week a
  # reader means begins on the day their own locale begins it, which is not
  # the week a `Tempo` holds.
  @periods %{"month" => :month, "year" => :year, "quarter" => :quarter}

  @doc """
  Tokenizes a line of text.

  ### Arguments

  * `input` is the line to tokenize.

  * `options` is a keyword list of options.

  ### Options

  * `:locale` is the locale whose number format and operator lexicon apply.
    It is a `t:Localize.LanguageTag.t/0`.

  * `:variables` is a list of the names the sheet has declared. A word in one
    of them is never read as a number. The default is `[]`.

  * `:values` maps a declared name to the kind and the value of the token it is
    read as, `%{"rent" => {:money, money}}`. A name that is not in it stays a
    word. The default is `%{}`.

  * `:reference_date` is the reader's day, which the century of `6/5/27` is
    counted from. The default is today.

  * `:spelled` is which numbers written in words are read as numbers, `:in_place`
    for those that are plainly one, as in `two hours`, or `:everywhere` for the
    `two` of `split €90 between two people` as well. The default is `:in_place`.

  ### Returns

  * `{:ok, tokens}`. Tokenizing never fails: input that cannot be interpreted
    yields `:word` tokens rather than an error, because a notepad line is
    prose until proven otherwise.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("3 meters", locale: english)
      iex> Enum.map(tokens, &{&1.kind, &1.value})
      [{:number, 3}, {:unit, "meter"}]

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("2 + 2", locale: english)
      iex> Enum.map(tokens, &{&1.kind, &1.value})
      [{:number, 2}, {:operator, :plus}, {:number, 2}]

  """
  @spec tokenize(String.t(), keyword()) :: {:ok, [Token.t()]}
  def tokenize(input, options) when is_binary(input) do
    written = Text.scrub(input)

    tokens =
      written
      |> read(options)
      |> without_words(written, options)

    {:ok, tokens}
  end

  # `Zumba next 3 Mondays with Tom` is read as `next 3 Mondays`.
  defp without_words(tokens, written, options) do
    locale = Keyword.fetch!(options, :locale)
    names = Enum.to_list(Keyword.get(options, :variables, []))

    {start, tokens} =
      case LeadingWords.rest(tokens, written, locale, names) do
        {:ok, start} -> {start, part(written, start, byte_size(written), options)}
        :error -> {0, tokens}
      end

    without_end(tokens, {written, start}, {locale, names}, options)
  end

  # `sunset in Berlin in UTC, Zumba with Tom` has two remarks after it.
  defp without_end(tokens, {written, start}, {locale, names} = reader, options) do
    case TrailingWords.from(tokens, written, locale, names) do
      {:ok, ending} when ending > start ->
        case in_a_region(tokens, {written, start, ending}, options) do
          ^tokens -> tokens
          rest -> without_end(rest, {binary_part(written, 0, ending), start}, reader, options)
        end

      {:placed, ending} when ending > start ->
        known_place(tokens, {written, start, ending}, options)

      {:unclear, ending} when ending > start ->
        written
        |> part(start, ending, options)
        |> same_or_refused(tokens, ending, options)

      _whole ->
        tokens
    end
  end

  # The `georgia` of `sunset in athens, georgia` says which Athens it is.
  defp in_a_region(tokens, {written, start, ending}, options) do
    rest = binary_part(written, ending, byte_size(written) - ending)

    if rest =~ ~r/^\s*,/ and Place.region?(rest, Keyword.fetch!(options, :locale)) do
      tokens
    else
      part(written, start, ending, options)
    end
  end

  # `sunset in Berlin and Atlantis` is refused for its second place, and `Zumba` is no place of
  # `sunset in Berlin in UTC, Zumba`.
  # `Athens, Georgia` is one city and `Athens` several, and `Birmingham, United States` is
  # another than `Birmingham`.
  defp known_place(tokens, {written, start, ending}, options) do
    said = part(written, start, ending, options)

    case {Parser.parse(tokens, options), Parser.parse(said, options)} do
      {{:error, {:unknown_place, _name}}, _said} ->
        tokens

      {{:error, {:several_places, _name, _example}}, _said} ->
        tokens

      {{:ok, _tree}, {:error, _reason}} ->
        tokens

      {{:ok, _tree}, {:ok, _another}} ->
        rest = binary_part(written, ending, byte_size(written) - ending)

        if Place.region?(rest, Keyword.fetch!(options, :locale)) do
          tokens
        else
          said
        end

      _refused ->
        said
    end
  end

  # `party on the 5th Zumba`, whose 5 is a number with the word and a day without it.
  defp same_or_refused(said, tokens, ending, options) do
    case {Parser.parse(said, options), Parser.parse(tokens, options)} do
      {{:ok, tree}, {:ok, other}} when tree != other ->
        Enum.map(tokens, &malformed_after(&1, ending))

      _same ->
        tokens
    end
  end

  defp malformed_after(%Token{start: start} = token, ending)
       when is_integer(start) and start >= ending do
    %{token | kind: :malformed}
  end

  defp malformed_after(token, _ending) do
    token
  end

  defp part(written, start, ending, options) do
    written
    |> binary_part(start, ending - start)
    |> read(options)
    |> Enum.map(&further(&1, start))
  end

  defp further(%Token{start: start, length: length} = token, by)
       when is_integer(start) and is_integer(length) do
    Token.at(token, start + by, length)
  end

  defp further(token, _by) do
    token
  end

  defp read(written, options) do
    locale = Keyword.fetch!(options, :locale)

    {counted, replaced} = before_words(written, locale, options)

    {worded, spelled} =
      spelled(counted, locale, options, Keyword.get(options, :spelled, :in_place))

    {input, clocks} = ClockWords.digits(worded, locale)

    # Dates and times are claimed from the raw text before the number scanner
    # runs, because a date's digits must not be broken up into arithmetic. See
    # `Reckon.Temporal.Scanner` for why the shape filter there is what
    # keeps `2026 + 1` a sum rather than a date.
    input
    |> Scanner.scan([{:locale, locale} | Keyword.take(options, [:reference_date])])
    |> place_chunks(locale)
    |> Said.mark(locale)
    |> DeclaredNames.join(Keyword.get(options, :variables, []), input)
    |> NamedValues.put(Keyword.get(options, :values, %{}))
    |> HourOrNow.join(locale)
    |> HolidayNames.join(locale, options)
    |> EveryOther.mark(locale)
    |> ImpossibleDates.join()
    |> Decades.join(locale)
    |> WrittenYears.join(locale)
    |> mark_weeks(locale)
    |> join_fractions()
    |> join_signs()
    |> WrittenFractions.join(locale)
    |> Scales.join(locale, &classify(&1, locale))
    |> mark_ranges()
    |> join_line_references(locale)
    |> join_working_days(locale)
    |> join_minutes(locale)
    |> Said.mark(locale)
    |> join_units(locale)
    |> AskedUnits.split(locale)
    |> mark_unit_words(locale)
    |> Kilos.mark(locale)
    |> EverydayUnits.join(locale)
    |> before_yesterday()
    |> mark_prepositions(locale)
    |> mark_inches()
    |> WrittenOrdinals.join(locale)
    |> Said.mark(locale)
    |> HalvedMonths.mark(locale)
    |> PeriodParts.join(locale)
    |> PeriodEdges.join(locale)
    |> join_day_of_month(locale)
    |> RelativeMonths.join(locale)
    # Again, for the `next January` of `last day of next January`.
    |> join_day_of_month(locale)
    |> PlacedWeekdays.join(locale)
    |> NamedDays.join(locale)
    |> BareHours.join(locale)
    |> mark_spans(locale)
    |> PeriodDays.join(locale)
    |> Said.mark(locale)
    # After days, since `a third of the month` is the 3rd.
    |> Shares.join(locale)
    |> WeekdayOnDay.join(locale)
    |> BareDays.join(locale)
    |> PeriodParts.weeks(locale)
    |> Bookings.join(locale)
    |> BesideDays.join(locale)
    |> TimeOfDay.midnights(locale)
    |> PartsOfDay.join(locale, Keyword.get(options, :variables, []))
    |> TimeOfDay.join(input, locale)
    |> FromDay.join(locale)
    |> Phases.as_words(locale)
    |> Said.mark(locale)
    |> join_percentages(locale)
    |> join_money(locale)
    |> CurrencyNames.join(locale)
    |> TakenNumbers.refuse(locale)
    |> Bookings.beside_prices(locale)
    |> SmallChange.join(locale)
    |> EveryPeriod.join(locale)
    |> MoneyPeriods.join(locale)
    |> Wages.join(locale)
    |> MoneyPeriods.asked(locale)
    |> mark_currencies(locale)
    |> BracketedMoney.join(locale)
    # Taxes first: British English also reads `GST` as Gulf Standard Time.
    |> join_taxes(locale)
    |> join_zones(locale)
    |> CityNames.join(options)
    |> Moments.hours_apart()
    |> SaidWith.join(locale)
    |> Said.mark(locale)
    |> SpokenSums.join(locale)
    |> Said.mark(locale)
    |> AroundAmounts.join(locale)
    |> PerThing.join(locale, Keyword.get(options, :variables, []))
    |> Brackets.join(Keyword.get(options, :variables, []))
    |> OperatorWords.join(locale, MapSet.new(Keyword.get(options, :variables, [])))
    |> AroundAmounts.portions(locale)
    |> StatedTax.join()
    |> SpokenSums.bind()
    |> Punctuation.join()
    |> CalendarTarget.mark(locale)
    |> mark_currency_names(locale)
    |> mark_preferences(locale)
    |> Everyday.mark()
    |> Said.mark(locale)
    |> place_in_original(clocks)
    |> place_in_original(spelled)
    |> place_in_originals(replaced)
    |> BareHours.after_noon(written, locale)
    |> AfternoonHours.mark(written, locale)
  end

  @doc false
  # Whether the line has a number in words that only `spelled: :everywhere` reads.
  @spec counts_in_words?(String.t(), keyword()) :: boolean()
  def counts_in_words?(written, options) when is_binary(written) do
    locale = Keyword.fetch!(options, :locale)
    {counted, _replaced} = before_words(Text.scrub(written), locale, options)

    spelled(counted, locale, options, :in_place) !=
      spelled(counted, locale, options, :everywhere)
  end

  # The line was read from a copy whose every space is one byte long. What has
  # been replaced in it is held last first.
  defp before_words(written, locale, options) do
    {marked, marks} =
      written
      |> Plain.plain()
      |> LengthMarks.words()

    named = CityCapitals.put(marked, locale, Keyword.get(options, :variables, []))
    {full, names} = ShortNames.digits(named, locale)
    {said, sentence} = Sentence.digits(full, locale, Keyword.get(options, :variables, []))
    {spelt, early, clocks, rephrased_first} = spelled_first(said, locale, options)
    {plainer, rephrased} = Rephrased.replaced(spelt, locale)
    {monthly, days} = MonthDaySpans.digits(plainer, locale)
    {told, lengths} = SaidLengths.digits(monthly, locale)
    {dated, months} = ShortDates.digits(told, locale)
    {counted, ordinals} = WrittenOrdinals.digits(dated, locale)
    {ranged, ranges} = DayRanges.digits(counted, locale)

    {parted, parts} = PartsOfDay.apart(ranged, locale, Keyword.get(options, :variables, []))

    {PeriodParts.middle_apart(parted, locale),
     [
       parts,
       ranges,
       ordinals,
       months,
       lengths,
       days,
       rephrased,
       early,
       clocks,
       rephrased_first,
       sentence,
       names,
       marks,
       Plain.replaced(written)
     ]}
  end

  # The hours of `neun bis elf morgen Abend` and `il cinque di sera` are read from digits,
  # as are those of `土日 九時`. In a language that writes its numbers as words that are
  # prose as well, only the second reading of a line has them first.
  defp spelled_first(said, locale, options) do
    where = Keyword.get(options, :spelled, :in_place)

    if where == :everywhere or trait?(Locales.language(locale), :kanji) do
      {rephrased, replaced} = Rephrased.replaced(said, locale)
      {timed, clocks} = ClockWords.digits(rephrased, locale)
      {spelt, early} = spelled(timed, locale, options, where)

      {spelt, early, clocks, replaced}
    else
      {said, [], [], []}
    end
  end

  # `two hours` as `2 hours`, with where each number was written.
  defp spelled(plain, locale, options, where) do
    names = MapSet.new(Keyword.get(options, :variables, []))

    Spelled.digits(plain, locale, names, where)
  end

  defp place_in_originals(tokens, replacements) do
    Enum.reduce(replacements, tokens, &place_in_original(&2, &1))
  end

  defp place_in_original(tokens, []) do
    tokens
  end

  defp place_in_original(tokens, replaced) do
    Enum.map(tokens, &original_place(&1, replaced))
  end

  defp original_place(%Token{start: start, length: length} = token, replaced)
       when is_integer(start) and is_integer(length) do
    from = Plain.original_position(start, replaced)

    Token.at(token, from, Plain.original_position(start + length, replaced) - from)
  end

  defp original_place(token, _replaced) do
    token
  end

  # `2h30` is two hours and thirty minutes, whose unit was never written and so
  # has no place in the text.
  defp join_minutes(
         [
           %Token{kind: :number, value: hours} = number,
           %Token{kind: :unit, source: "h"} = hour,
           %Token{kind: :number, value: minutes, length: 2} = more | rest
         ],
         locale
       )
       when is_integer(hours) and minutes in 0..59 do
    if together?(number, hour, more, locale) and not unit_next?(more, rest) do
      [number, hour, more, Token.new(:unit, "minute", "") | join_minutes(rest, locale)]
    else
      [number, hour | join_minutes([more | rest], locale)]
    end
  end

  defp join_minutes([token | rest], locale) do
    [token | join_minutes(rest, locale)]
  end

  defp join_minutes([], _locale) do
    []
  end

  # French sets the letter apart as well: `1 h 30`.
  defp together?(number, hour, minutes, locale) do
    flush = {Token.flush?(number, hour), Token.flush?(hour, minutes)}

    flush == {true, true} or
      (flush == {false, false} and trait?(Locales.language(locale), :hours_set_apart))
  end

  # `2h30m`
  defp unit_next?(minutes, [%Token{} = next | _rest]) do
    next.kind in [:unit, :currency] or (Token.flush?(minutes, next) and next.kind == :word)
  end

  defp unit_next?(_minutes, []) do
    false
  end

  # `du 5 juin au 10 juin` and `del viernes al lunes`, whose word is a span's only
  # between two dates.
  defp mark_spans(
         [
           %Token{kind: :temporal} = from,
           %Token{kind: :word} = word,
           %Token{kind: :temporal} = to | rest
         ],
         locale
       ) do
    if String.downcase(word.source) in Lexicon.counting(:joining, locale) do
      [from, %{word | kind: :keyword, value: :to} | mark_spans([to | rest], locale)]
    else
      [from, word | mark_spans([to | rest], locale)]
    end
  end

  # `9am until 5pm`, where `until` counts from nothing else.
  defp mark_spans(
         [
           %Token{kind: :temporal} = from,
           %Token{value: :before, source: source} = word,
           %Token{kind: :temporal} = to | rest
         ],
         locale
       )
       when source in @spans_until do
    [from, %{word | kind: :keyword, value: :to} | mark_spans([to | rest], locale)]
  end

  # `9時から17時の間` and `6月1日と6月5日の間`
  defp mark_spans(
         [
           %Token{kind: :temporal} = from,
           %Token{value: joiner} = word,
           %Token{kind: :temporal} = to,
           %Token{said: :of} = particle,
           %Token{said: :between} = between | rest
         ],
         locale
       )
       when joiner in [:to, :intersect] do
    [
      from,
      %{word | kind: :keyword, value: :to},
      to,
      %{particle | kind: :word, value: particle.source},
      %{between | kind: :word, value: between.source, alternatives: []} | mark_spans(rest, locale)
    ]
  end

  # `entre las 9:00 y las 17:00`
  defp mark_spans(
         [
           %Token{} = opening,
           %Token{kind: :word} = article,
           %Token{kind: :temporal} = from,
           %Token{value: :intersect} = word | rest
         ],
         locale
       ) do
    if String.downcase(opening.source) in Lexicon.counting(:between, locale) and
         String.downcase(article.source) in Lexicon.counting(:article, locale) do
      [%{opening | kind: :word}, article, from | far_end(word, rest, locale)]
    else
      [opening | mark_spans([article, from, word | rest], locale)]
    end
  end

  # `between 9 am and 5 pm`
  defp mark_spans(
         [
           %Token{} = opening,
           %Token{kind: :temporal} = from,
           %Token{value: :intersect} = word | rest
         ],
         locale
       ) do
    if String.downcase(opening.source) in Lexicon.counting(:between, locale) do
      [%{opening | kind: :word}, from | far_end(word, rest, locale)]
    else
      [opening | mark_spans([from, word | rest], locale)]
    end
  end

  defp mark_spans([token | rest], locale) do
    [token | mark_spans(rest, locale)]
  end

  defp mark_spans([], _locale) do
    []
  end

  # The article of `entre las 9:00 y las 17:00` and `entre le 1er juin et le 5`.
  defp far_end(word, [%Token{kind: :temporal} = to | rest], locale) do
    [%{word | kind: :keyword, value: :to}, to | mark_spans(rest, locale)]
  end

  defp far_end(word, [article, %Token{kind: :temporal} = to | rest], locale) do
    if String.downcase(article.source) in Lexicon.counting(:article, locale) do
      [%{word | kind: :keyword, value: :to}, article, to | mark_spans(rest, locale)]
    else
      [word | mark_spans([article, to | rest], locale)]
    end
  end

  defp far_end(word, rest, locale) do
    [word | mark_spans(rest, locale)]
  end

  # A week begins on the day the reader's locale begins it, so that day goes
  # with the word.
  defp mark_weeks(tokens, locale) do
    Enum.map(tokens, fn
      %Token{kind: :temporal, value: {:deictic, {:week, offset}}} = token ->
        %{token | value: {:week, offset, first_day(locale)}}

      %Token{kind: :temporal, value: {:deictic, {:weekend, offset}}} = token ->
        %{token | value: {:weekend, offset, Week.weekend(locale)}}

      token ->
        token
    end)
  end

  defp first_day(locale) do
    case Localize.Calendar.first_day_for_locale(locale) do
      {:ok, day} -> day
      {:error, _reason} -> 1
    end
  end

  # `2½` is one number. A space may be between the two, as in `2 ½ cups`.
  defp join_fractions([
         %Token{kind: :number, value: whole} = number,
         %Token{kind: :number, source: fraction, value: part} = token | rest
       ])
       when whole in 0..@largest_before_fraction and is_map_key(@fractions, fraction) do
    joined = Token.new(:number, whole + part, number.source <> fraction)

    [Token.covering(joined, [number, token]) | join_fractions(rest)]
  end

  defp join_fractions([token | rest]) do
    [token | join_fractions(rest)]
  end

  defp join_fractions([]) do
    []
  end

  # `2+3` is a sum and `2*-3` has a negative number in it. A sign written against
  # its number is the number's own when there is nothing before it to add to or
  # take from.
  defp join_signs(tokens) do
    join_signs(tokens, false)
  end

  defp join_signs(
         [
           %Token{kind: :operator, value: sign} = operator,
           %Token{kind: :number} = number | rest
         ],
         after_operand?
       )
       when sign in [:plus, :minus] do
    if Token.flush?(operator, number) and not after_operand? do
      signed = signed(number, sign)

      [Token.covering(signed, [operator, number]) | join_signs(rest, true)]
    else
      [operator, number | join_signs(rest, true)]
    end
  end

  defp join_signs([token | rest], after_operand?) do
    [token | join_signs(rest, operand?(token, after_operand?))]
  end

  defp join_signs([], _after_operand?) do
    []
  end

  defp signed(number, :plus) do
    number
  end

  defp signed(%Token{value: value} = number, :minus) do
    %{number | value: negative(value), source: "-" <> number.source}
  end

  defp negative(%Decimal{} = value) do
    Decimal.negate(value)
  end

  defp negative(value) do
    -value
  end

  # Whether a token can end what comes before a plus or a minus. A word can,
  # since it may be the name of a variable. `in` can when it is inches, as in
  # `5 in+3 in`, and that takes a number before it.
  defp operand?(%Token{kind: :operator, value: value}, _after_operand?) do
    value in [:rparen, :percent]
  end

  defp operand?(%Token{kind: :keyword} = token, after_operand?) do
    after_operand? and Token.is?(token, :unit)
  end

  defp operand?(_token, _after_operand?) do
    true
  end

  # `9:00-17:00` and `June 15 – June 17` are what `to` says between them. A
  # hyphen with a space on both sides is left as the minus sign it may be.
  defp mark_ranges([%Token{kind: :temporal} = from, dash, %Token{kind: :temporal} = to | rest]) do
    if range_dash?(from, dash, to) do
      [from, %{dash | kind: :keyword, value: :to} | mark_ranges([to | rest])]
    else
      [from, dash | mark_ranges([to | rest])]
    end
  end

  defp mark_ranges([token | rest]) do
    [token | mark_ranges(rest)]
  end

  defp mark_ranges([]) do
    []
  end

  # `9時から17時` and `6月1日から6月15日`.
  defp range_dash?(from, %Token{said: :from}, to) do
    same_kind?(from.value, to.value, :hour) or same_kind?(from.value, to.value, :day) or
      (match?(%{day: _day}, from.value) and match?({:deictic, _day}, to.value))
  end

  defp range_dash?(from, %Token{source: "-"} = dash, to) do
    from.start + from.length == dash.start or dash.start + dash.length == to.start
  end

  defp range_dash?(_from, %Token{source: source}, _to) do
    TimeRange.typographic?(source)
  end

  defp same_kind?(from, to, field) do
    is_map(from) and is_map(to) and is_map_key(from, field) and is_map_key(to, field)
  end

  # The chunks concatenate to the input, so a running cursor is enough to know
  # where each one starts.
  defp place_chunks(chunks, locale) do
    {tokens, _cursor} =
      Enum.flat_map_reduce(chunks, 0, fn
        {:temporal, fields, source}, cursor ->
          token =
            :temporal
            |> Token.new(fields, source)
            |> Token.at(cursor, byte_size(source))

          {[token], cursor + byte_size(source)}

        {:text, text}, cursor ->
          {tokenize_offsets(text, locale, cursor), cursor + byte_size(text)}
      end)

    tokens
  end

  # `GMT+2` is one zone, where the number scanner would make a zone, a sign and
  # a number of it. What is around it is read as it would be without it.
  defp tokenize_offsets(text, locale, cursor) do
    {tokens, _cursor} =
      @offset_zone
      |> Regex.split(text, include_captures: true)
      |> Enum.chunk_every(2)
      |> Enum.flat_map_reduce(cursor, fn [text | offset], cursor ->
        next = cursor + byte_size(text)
        tokens = tokenize_text(text, locale, cursor)

        {tokens ++ tokenize_offset(offset, locale, next), next + length_of(offset)}
      end)

    tokens
  end

  # What the split puts after each run of text, and nothing after the last.
  defp tokenize_offset([], _locale, _cursor) do
    []
  end

  defp tokenize_offset([source], locale, cursor) do
    source
    |> Zones.resolve(locale)
    |> offset_zone(source, locale, cursor)
  end

  defp length_of([]) do
    0
  end

  defp length_of([source]) do
    byte_size(source)
  end

  defp offset_zone({:ok, zone}, source, _locale, cursor) do
    [
      :zone
      |> Token.new(zone, source)
      |> Token.at(cursor, byte_size(source))
    ]
  end

  defp offset_zone(:error, source, locale, cursor) do
    tokenize_text(source, locale, cursor)
  end

  # The number scanner takes a sign for part of the number after it, and the plus
  # of `2+3` is then nowhere in what it returns. So it is given what is around
  # each sign, and the sign is an operator until `join_signs/1` says otherwise.
  defp tokenize_text(text, locale, offset) do
    {tokens, _cursor} =
      @sign
      |> Regex.split(text, include_captures: true)
      |> Enum.chunk_every(2)
      |> Enum.flat_map_reduce(offset, fn [run | sign], cursor ->
        next = cursor + byte_size(run)
        tokens = tokenize_run(run, locale, cursor)

        {tokens ++ tokenize_sign(sign, next), next + length_of(sign)}
      end)

    tokens
  end

  defp tokenize_sign([], _cursor) do
    []
  end

  defp tokenize_sign([sign], cursor) do
    [
      :operator
      |> Token.new(Map.get(@operators, sign, :minus), sign)
      |> Token.at(cursor, byte_size(sign))
    ]
  end

  # The number scanner starts a number at a digit, since a point before one ends
  # a sentence more often than not. Where nothing is before the point either, it
  # opens a number, and the scanner is given the zero that was left out.
  defp tokenize_run(text, locale, offset) do
    case Regex.run(@bare_point, text, return: :index) do
      [{start, length}] ->
        point = binary_part(text, start, length)
        before = binary_part(text, 0, start)
        rest = binary_part(text, start + length, byte_size(text) - start - length)

        tokenize_scanned(before, locale, offset) ++
          tokenize_fraction(point, rest, locale, offset + start)

      nil ->
        tokenize_scanned(text, locale, offset)
    end
  end

  defp tokenize_fraction(point, rest, locale, offset) do
    {digits, after_digits} = split_digits(rest)

    if point == "." or decimal_point?(point, locale) do
      [number | tokens] = tokenize_run("0" <> point <> digits, locale, offset - 1)
      written = Token.at(number, offset, byte_size(point <> digits))

      [written | tokens] ++
        tokenize_run(after_digits, locale, offset + byte_size(point <> digits))
    else
      tokenize_scanned(point <> digits, locale, offset) ++
        tokenize_run(after_digits, locale, offset + byte_size(point <> digits))
    end
  end

  # The digits after the point, with any exponent they have.
  defp split_digits(text) do
    [digits] = Regex.run(~r/^\d+(?:[eE]\d+)?/u, text)

    {digits, binary_part(text, byte_size(digits), byte_size(text) - byte_size(digits))}
  end

  defp decimal_point?(point, locale) do
    match?(
      [_half],
      Localize.Number.Parser.scan("0" <> point <> "5", locale: locale, lenient: false)
    )
  end

  defp tokenize_scanned("", _locale, _offset) do
    []
  end

  defp tokenize_scanned(text, locale, offset) do
    # `lenient: false`, and the default is `true`. Lenient follows TR35, which
    # says to ignore every [:Zs:] character — correct when the caller has
    # asserted the whole string is a number, and wrong here, where a line is
    # prose until proven otherwise. `articles 19 22 et 23` reads as `1922`
    # under lenient and as two article numbers under this.
    #
    # Strict is not less capable: it accepts a space as a group separator
    # wherever the digits form a legal group for the locale, so `1 234,5`,
    # `12 345` and `1 234 567` all read as one number in French. It declines
    # only the shapes that were never a grouping.
    case Localize.Number.Parser.scan(text, locale: locale, lenient: false) do
      elements when is_list(elements) ->
        elements
        |> element_spans(text)
        |> Points.join(text)
        |> Enum.flat_map(&tokenize_span(&1, text, locale, offset))

      # `scan/2` returns an error tuple for an unknown locale or oversized
      # input. Neither should take a sheet down, so the line simply produces
      # no tokens and evaluates to no answer.
      {:error, _exception} ->
        []
    end
  end

  # `scan/2` hands back numbers already parsed, which loses their text — `"02"`
  # and `"2"` both arrive as `2`. The *spans* survive, though: the text runs
  # come back verbatim, so each one can be located exactly, and a number is
  # whatever sits in the gap before the next of them.
  #
  # Two numbers sharing one gap cannot be told apart, so they are left unplaced
  # rather than guessed at, on the same principle as everything else here: an
  # editor can skip what it cannot locate, but it cannot un-highlight a wrong
  # guess. The signs that put two together are cut out before the scan.
  defp element_spans(elements, text, cursor \\ 0)

  defp element_spans([], _text, _cursor) do
    []
  end

  defp element_spans([element | rest], text, cursor) when is_binary(element) do
    case locate(text, element, cursor) do
      {:ok, start, length} ->
        [{element, start, length} | element_spans(rest, text, start + length)]

      :error ->
        [{element, nil, nil} | element_spans(rest, text, cursor)]
    end
  end

  defp element_spans(elements, text, cursor) do
    {numbers, rest} = Enum.split_while(elements, &(not is_binary(&1)))
    finish = next_text_start(rest, text, cursor)

    case numbers do
      [only] -> [{only, cursor, finish - cursor} | element_spans(rest, text, finish)]
      several -> Enum.map(several, &{&1, nil, nil}) ++ element_spans(rest, text, finish)
    end
  end

  defp next_text_start([following | _rest], text, cursor) when is_binary(following) do
    case locate(text, following, cursor) do
      {:ok, start, _length} -> start
      :error -> byte_size(text)
    end
  end

  defp next_text_start(_none, text, _cursor) do
    byte_size(text)
  end

  defp locate(text, fragment, cursor) when cursor <= byte_size(text) do
    case :binary.match(text, fragment, scope: {cursor, byte_size(text) - cursor}) do
      {start, length} -> {:ok, start, length}
      :nomatch -> :error
    end
  end

  defp locate(_text, _fragment, _cursor) do
    :error
  end

  defp tokenize_span({element, nil, _length}, _text, locale, _offset) do
    tokenize_element(element, locale)
  end

  defp tokenize_span({element, start, length}, text, locale, offset) do
    element
    |> tokenize_element(locale)
    |> place_in(slice(text, start, length), offset + start, not is_binary(element))
  end

  # Belt and braces. Every span above is computed from `text` itself, but this
  # sits on the render path and a slice that ran off the end would raise rather
  # than lose a colour.
  defp slice(text, start, length) do
    available = max(byte_size(text) - start, 0)

    binary_part(text, min(start, byte_size(text)), min(max(length, 0), available))
  end

  # Every token a text run produces carries a verbatim slice of it, and they
  # come out in order, so locating each in turn from a running cursor places
  # them all. A number produces one token, which covers the whole span
  # including any leading zero its value no longer records.
  defp place_in(tokens, source, offset, number?)

  defp place_in([token], source, offset, true) do
    [Token.at(token, offset, byte_size(source))]
  end

  defp place_in(tokens, source, offset, _number?) do
    {placed, _cursor} =
      Enum.map_reduce(tokens, 0, fn token, cursor ->
        remaining = byte_size(source) - cursor

        case :binary.match(source, token.source, scope: {cursor, remaining}) do
          {start, length} ->
            {Token.at(token, offset + start, length), start + length}

          # A token whose source was rewritten rather than sliced — the `->`
          # spelling of `to`, say. Leaving it unplaced is right: an editor can
          # skip what it cannot locate, but it cannot un-highlight a guess.
          :nomatch ->
            {token, cursor}
        end
      end)

    placed
  end

  # A line reference is written `@3` — "the answer on line 3". The number
  # scanner splits it into a stray `@` and the number, so put it back together
  # here rather than teaching the scanner about it.
  defp join_line_references(tokens, locale) do
    join_line_references(tokens, false, locale)
  end

  # The second argument is whether a number has come before.
  defp join_line_references(
         [
           %Token{kind: :word, source: "@"} = at,
           %Token{kind: :number, value: line} = number | rest
         ],
         after_number?,
         locale
       )
       when is_integer(line) do
    if at_amount?(rest, after_number?, locale) do
      [at, number | join_line_references(rest, true, locale)]
    else
      reference = Token.covering(Token.new(:line_ref, line, "@#{line}"), [at, number])

      [reference | join_line_references(rest, true, locale)]
    end
  end

  defp join_line_references([token | rest], after_number?, locale) do
    [token | join_line_references(rest, after_number? or token.kind == :number, locale)]
  end

  defp join_line_references([], _after_number?, _locale) do
    []
  end

  # `@ 7%` is "at seven percent", not a reference to line 7. A percent sign
  # immediately after the number settles it, and so does a currency where there
  # is something to have a price: `3個 @200円`.
  defp at_amount?([%Token{kind: :operator, value: :percent} | _rest], _after_number?, _locale) do
    true
  end

  defp at_amount?([%Token{source: source} | _rest], true, locale) do
    Currency.currency?(source, locale) or
      match?({:ok, _code}, Currency.resolve_amount_name(source, locale))
  end

  defp at_amount?(_rest, _after_number?, _locale) do
    false
  end

  # `3 mètres carrés` is square metres, and `mètres` alone is a unit too, so a
  # name read one word at a time converted an area as though it were a length.
  # The whole name outranks its parts, so the longest run of the line's own
  # text that is a unit is one token. Matching text also finds the names that
  # Japanese writes without spaces and its dictionary splits, `平方フィート`
  # among them.
  #
  # It runs before anything can claim a part: `100` in `litres aux 100 km` is
  # a number, and `par` in `mètres par seconde` an operator.
  # The segmenter splits `営業日`, a working day, and its `日` would be a day.
  # `営業日数` is how many of them.
  defp join_working_days(
         [%Token{kind: :word, said: :working} = working, %Token{said: said} = day | rest],
         locale
       )
       when said in [:day, :number_of_days] do
    whole = Said.token(:business_day, Locales.language(locale))

    [Token.covering(whole, [working, day]) | join_working_days(rest, locale)]
  end

  defp join_working_days([token | rest], locale) do
    [token | join_working_days(rest, locale)]
  end

  defp join_working_days([], _locale) do
    []
  end

  defp join_units([], _locale) do
    []
  end

  defp join_units([token | rest] = tokens, locale) do
    case longest_unit(tokens, locale) do
      {:ok, unit, source, consumed} ->
        joined = Token.covering(Token.new(:unit, unit, source), Enum.take(tokens, consumed))

        [joined | join_units(Enum.drop(tokens, consumed), locale)]

      :error ->
        [token | join_units(rest, locale)]
    end
  end

  # A name begins with a word. CLDR's list has parts of names in it, such as
  # `of glucose`, and one of those would take the `of` out of `10% of glucose`.
  #
  # The reader's own language is asked first, and then English, which reads on
  # every sheet as its abbreviations do.
  defp longest_unit([%Token{kind: kind, source: source} | _rest] = tokens, locale)
       when kind in [:word, :unit] do
    Enum.find_value([locale, Locales.english()], :error, fn language ->
      if Almanac.Units.opens?(source, language) do
        longest_unit_in(tokens, language)
      end
    end)
  end

  defp longest_unit(_tokens, _locale) do
    :error
  end

  defp longest_unit_in(tokens, language) do
    tokens
    |> Token.runs(Almanac.Units.maximum_length(language))
    |> Enum.find_value(&unit_named(&1, language))
  end

  # One token has been classified already, by rules a whole name does not need:
  # `nights` is prose until its line converts something.
  defp unit_named({_source, 1}, _language) do
    nil
  end

  defp unit_named({source, count}, language) do
    case Almanac.Units.resolve(source, language) do
      {:ok, unit} -> {:ok, unit, source, count}
      :error -> nil
    end
  end

  # `kilo` and `min.` are units after an amount or in a rate, and words anywhere
  # else: `Min. order $20`, `Kilo Mehl 3 €`. `5 kilo meters` is no kilograms.
  defp mark_unit_words(tokens, locale) do
    [nil | tokens]
    |> Enum.zip(tokens)
    |> Enum.zip(Enum.drop(tokens, 1) ++ [nil])
    |> Enum.map(fn {{previous, token}, next} -> unit_word(token, previous, next, locale) end)
  end

  defp unit_word(%Token{kind: :unit, source: source} = token, previous, next, locale) do
    named? = match?({:ok, _unit}, Lexicon.unit_word(source, locale))

    if named? and (not counts?(previous, locale) or match?(%Token{kind: :unit}, next)) do
      %{token | kind: :word, value: source, alternatives: []}
    else
      token
    end
  end

  defp unit_word(token, _previous, _next, _locale) do
    token
  end

  defp counts?(nil, _locale) do
    false
  end

  defp counts?(%Token{kind: :operator, value: operator}, _locale) do
    operator != :comma
  end

  # `une année`, `chaque année`
  defp counts?(%Token{kind: :word, source: source}, locale) do
    word = String.downcase(source)

    Lexicon.article?(word, locale) or Lexicon.every?(word, locale)
  end

  defp counts?(%Token{kind: kind}, _locale) do
    kind in [:number, :keyword]
  end

  # `3 um den Tisch` and `12 € au total`: a preposition has a word after it, and
  # the unit it could be is followed by an operator, a conversion or nothing.
  # Before a number it stays a unit, so that `du 3 au 5` is refused and not 3.
  defp mark_prepositions([], _locale) do
    []
  end

  defp mark_prepositions(
         [%Token{kind: :unit, source: source} = token, %Token{} = next | rest],
         locale
       ) do
    if Lexicon.unit_preposition?(source, locale) and governed?(next) do
      [
        %{token | kind: :word, value: source, alternatives: []}
        | mark_prepositions([next | rest], locale)
      ]
    else
      [token | mark_prepositions([next | rest], locale)]
    end
  end

  defp mark_prepositions([token | rest], locale) do
    [token | mark_prepositions(rest, locale)]
  end

  # `31 in total` and `5 in the box` are no inches, where `6 in pipe` may be.
  # `12 ft + 3 in total` are, since they follow a length.
  defp mark_inches([%Token{kind: :unit} | _rest] = tokens) do
    tokens
  end

  defp mark_inches([%Token{kind: :number} = number, %Token{} = word, %Token{} = next | rest]) do
    if Token.is?(word, :unit) and String.downcase(word.source) == "in" and
         String.downcase(next.source) in @not_inches do
      [number, %{word | kind: :word, value: "in", alternatives: []} | mark_inches([next | rest])]
    else
      [number | mark_inches([word, next | rest])]
    end
  end

  defp mark_inches([token | rest]) do
    [token | mark_inches(rest)]
  end

  defp mark_inches([]) do
    []
  end

  # The `x` of `5 um x 3` multiplies.
  defp governed?(%Token{kind: kind, source: source}) do
    kind in [:word, :unit, :temporal] and source not in ["x", "X"]
  end

  # `1st of June` is the first day of June, and `last day of the month` is the
  # last day of this one. The date scanner can claim neither: `1st June` is one
  # run of text it reads whole, and every word a reader puts between the
  # position and the period breaks that run. The pieces then arrive apart, the
  # parser no longer knows the `1st` was an ordinal — it reaches there as the
  # plain number 1 — and the phrase it builds has nothing to evaluate it. The
  # spelled forms were worse: `first` was dropped on the floor and `first of
  # June` answered with the bare month, while `last day of June` refused
  # outright because the `day` between the position and the `of` was read as a
  # quantity rather than as the noun the position counts.
  #
  # Putting the pieces back together here rather than teaching the parser a
  # new node means a day written against a month the reader named is the token
  # `1st June` already produces, so the year, the formatting and the
  # arithmetic come with it unchanged.
  #
  # A line that says `every` is asking for a series, so none of it is claimed
  # here: `every last day of the month` is a rule rather than the 31st of
  # December, and one date in place of it answers a question nobody asked.
  # `Reckon.Temporal.Recurrence` compiles the forms it can and the rest
  # are refused, which is the answer they had before this pass could read
  # them — and which `every 1st of June` did not have, the join reaching it
  # and the `every` falling on the floor.
  defp join_day_of_month(tokens, locale) do
    if PeriodDays.recurring?(tokens, locale) do
      tokens
    else
      join_positions(tokens, locale)
    end
  end

  # `2 semanas antes de ayer` is two weeks before yesterday, where `antes de ayer`
  # is a day by itself.
  defp before_yesterday([
         %Token{kind: :unit} = unit,
         %Token{value: {:deictic, :day_before_yesterday}, start: start} = day
         | rest
       ]) do
    case Enum.find(
           @days_before_yesterday,
           &(Enum.join(Tuple.to_list(&1), " ") == String.downcase(day.source))
         ) do
      {before, yesterday} ->
        side = %{
          Token.new(:keyword, :before, before)
          | start: start,
            length: String.length(before)
        }

        day = %{
          day
          | value: {:deictic, :yesterday},
            source: yesterday,
            start: start && start + String.length(before) + 1,
            length: String.length(yesterday)
        }

        [unit, side, day | before_yesterday(rest)]

      nil ->
        [unit, day | before_yesterday(rest)]
    end
  end

  defp before_yesterday([token | rest]) do
    [token | before_yesterday(rest)]
  end

  defp before_yesterday([]) do
    []
  end

  @doc false
  # The day or the period that the tokens name together, or `nil`. A repeat asks
  # it of what comes after `until` or `from`, which is one day there too.
  @spec one_day([Token.t()], Locales.tag()) :: Token.t() | nil
  def one_day(tokens, locale) do
    joined =
      tokens
      |> PeriodParts.join(locale)
      |> PeriodEdges.join(locale)
      |> join_day_of_month(locale)
      |> RelativeMonths.join(locale)
      # Again, for the `next January` of `last day of next January`.
      |> join_day_of_month(locale)
      |> PlacedWeekdays.join(locale)
      |> NamedDays.join(locale)
      |> WeekdayOnDay.join(locale)
      |> BareDays.on_a_side(locale)
      |> PeriodDays.join(locale)

    case joined do
      [%Token{kind: :temporal} = day] -> day
      _several -> nil
    end
  end

  defp join_positions([], _locale) do
    []
  end

  defp join_positions([%Token{} = position | rest], locale) do
    case day_in_period(position, rest, locale) do
      {:ok, dated, remaining} ->
        [dated | join_positions(remaining, locale)]

      :error ->
        [position | join_positions(rest, locale)]
    end
  end

  # `<position> [day] [of the] <period>`, in that order and with every middle
  # piece optional.
  defp day_in_period(%Token{} = position, tokens, locale) do
    with {:ok, day} <- day_of_month(position, locale),
         {:ok, bridge, period, rest} <- split_bridge(tokens, locale),
         {:ok, value} <- period_day(period, day, bridge, locale) do
      {value, year, rest} = of_its_year(value, rest)
      covered = [position | bridge] ++ [period | year]
      dated = Token.new(:temporal, value, Enum.map_join(covered, " ", & &1.source))

      {:ok, Token.covering(dated, covered), rest}
    end
  end

  # `dernier jour de l'année 2027`
  defp of_its_year(
         {:period_day, {:year, 0}, day},
         [%Token{kind: :number, value: year} = number | rest]
       )
       when year in 1000..2999 do
    {{:period_day, %{calendar: Calendar.ISO, year: year}, day}, [number], rest}
  end

  defp of_its_year(value, rest) do
    {value, [], rest}
  end

  # The run between the position and the period. The word `day` is CLDR's unit
  # identifier by the time it reaches here, so `Tag`, `jour` and `día` are one
  # token to this and no locale needs a word of its own.
  defp split_bridge(tokens, locale) do
    {day, after_day} = take_day(tokens)
    {noise, rest} = take_noise(after_day, @maximum_bridge_words, locale)

    case rest do
      [%Token{} = period | remaining] -> {:ok, day ++ noise, period, remaining}
      [] -> last_word(day, noise)
    end
  end

  # `l'année` is one word, and so is taken for one that says nothing.
  defp last_word(day, [_ | _] = noise) do
    {noise, [period]} = Enum.split(noise, -1)

    {:ok, day ++ noise, period, []}
  end

  defp last_word(_day, []) do
    :error
  end

  defp take_day([%Token{kind: :unit, value: "day"} = day | rest]) do
    {[day], rest}
  end

  defp take_day(tokens) do
    {[], tokens}
  end

  # The articles and prepositions between the two, `of the`. Any other word has a
  # meaning of its own: `1st to June` is a span, and the first weekend of March
  # and the first meeting of it are not March 1.
  defp take_noise(tokens, allowed, locale) do
    noise =
      tokens
      |> Enum.take(allowed)
      |> Enum.take_while(
        &(&1.kind in [:word, :keyword] and PeriodParts.bridge?(&1.source, locale))
      )

    {noise, Enum.drop(tokens, length(noise))}
  end

  # A day written against a month the reader named. Only a day of its own when
  # nothing stands between the two, never the last one: `last of June` is the
  # 30th, where `last June` is the June of last year and `letzten Juni` the
  # same — the preposition is the whole difference, so a bare `last` keeps the
  # reading it has rather than becoming a day. The adjacent form is the only
  # one German and French have for a numbered day, neither writing `of`, so
  # `einundzwanzigster Juni` and `vingt-et-unième juin` reach here or nowhere.
  defp period_day(%Token{kind: :temporal, value: %{month: _month} = fields}, day, bridge, _locale)
       when not is_map_key(fields, :day) do
    if day > 0 or match?([_ | _], bridge) do
      {:ok, Map.put(fields, :day, day)}
    else
      :error
    end
  end

  # A period the reader pointed at rather than named — `this month`, `next
  # quarter`, `letztes Jahr` — carries no fields to put a day into, so the
  # period and the day travel together and `Reckon.Temporal.resolve/2`
  # counts the day out once it knows which period is meant.
  defp period_day(
         %Token{kind: :temporal, value: {:deictic, {period, offset}}},
         day,
         [_ | _],
         _locale
       ) do
    {:ok, {:period_day, {period, offset}, day}}
  end

  defp period_day(%Token{kind: :temporal, value: {:week, offset, first}}, day, [_ | _], _locale) do
    {:ok, {:period_day, {{:week, first}, offset}, day}}
  end

  # `last day of Q2 2027`, `last day of the first half of 2027`
  defp period_day(%Token{kind: :temporal, value: %{} = fields}, day, [_ | _], _locale)
       when (is_map_key(fields, :quarter) or is_map_key(fields, :half)) and
              not is_map_key(fields, :day) do
    {:ok, {:period_day, fields, day}}
  end

  # `letzter Tag im Jahr 2027`, whose year the scanner reads with its word.
  defp period_day(
         %Token{kind: :temporal, value: %{year: _year} = fields},
         day,
         [%Token{value: "day"} | _bridge],
         _locale
       )
       when map_size(fields) == 2 and is_map_key(fields, :calendar) do
    {:ok, {:period_day, fields, day}}
  end

  # `letzter Tag der KW 10`
  defp period_day(
         %Token{kind: :temporal, value: {:week_of, _period, _position, _week} = week},
         day,
         [%Token{value: "day"} | _bridge],
         _locale
       ) do
    {:ok, {:period_day, week, day}}
  end

  # `last day of 2027`, where `the last of 2027` is not said to be a day.
  defp period_day(
         %Token{kind: :number, value: year},
         day,
         [%Token{value: "day"} | _bridge],
         _locale
       )
       when year in 1000..2999 do
    {:ok, {:period_day, %{calendar: Calendar.ISO, year: year}, day}}
  end

  # The period named on its own, which is the one the reader is in: the last
  # day of the month is this month's. A position is what tells this apart from
  # a bare noun, which is why `first month` is still prose — nothing stands
  # between the two words there.
  defp period_day(%Token{kind: :unit, value: name}, day, [_ | _], _locale) do
    case Map.fetch(@periods, name) do
      {:ok, period} -> {:ok, {:period_day, {period, 0}, day}}
      :error -> :error
    end
  end

  # `premier jour de l'année`
  defp period_day(
         %Token{kind: :word, source: <<"l", mark::utf8, name::binary>>},
         day,
         [_ | _],
         locale
       )
       when mark in [?', ?’] do
    with {:ok, unit} <- Lexicon.unit_word(name, locale),
         {:ok, period} <- Map.fetch(@periods, unit) do
      {:ok, {:period_day, {period, 0}, day}}
    end
  end

  defp period_day(_token, _day, _bridge, _locale) do
    :error
  end

  # The day, however it is spelled.
  #
  # `1st` is an ordinal token by the time this runs, `first` is a word, and
  # `second` is a unit of time — so the surface form is what is read and the
  # lexicon decides, for the same reason `every second week` reads the source
  # rather than the kind.
  #
  defp day_of_month(%Token{kind: :ordinal, value: value}, _locale) do
    day(value)
  end

  defp day_of_month(%Token{kind: kind} = token, locale) when kind in [:word, :unit] do
    case Lexicon.ordinal(String.downcase(token.source), locale) do
      {:ok, value} -> day(value)
      :error -> :error
    end
  end

  defp day_of_month(_token, _locale) do
    :error
  end

  # One to thirty-one, or the last one.
  #
  # The lexicon gives `last` as -1, which is a position counted from the end
  # of the month rather than a day, and `Reckon.Temporal.resolve/2`
  # turns it into the day it names once the year is known — February's last
  # day is the 28th in 2027 and the 29th in 2028, so it cannot be settled
  # here. Everything else is no day at all: `32nd of June` and `0th of June`
  # leave their pieces apart, and a month too short for the day it is given —
  # `31st of June` — is refused further down, where the date is built, rather
  # than guessed at here.
  defp day(value) when value in 1..31 or value == -1 do
    {:ok, value}
  end

  defp day(_value) do
    :error
  end

  # `20%` and `20 percent` are one value, not a number beside a symbol.
  defp join_percentages([], _locale) do
    []
  end

  defp join_percentages(
         [
           %Token{kind: :number, value: value} = number,
           %Token{kind: :operator, value: :percent} = sign | rest
         ],
         locale
       )
       when is_number(value) do
    percentage = Token.covering(Token.new(:percentage, value, "#{value}%"), [number, sign])

    [percentage | join_percentages(rest, locale)]
  end

  # `percent` is itself a CLDR unit, so `Prozent` and `pour cent` reach here as
  # one, and every spelling means the same thing to a reader.
  defp join_percentages([%Token{kind: :number, value: value} = number | rest], locale)
       when is_number(value) do
    case spelled_percent(rest, locale) do
      0 ->
        [number | join_percentages(rest, locale)]

      count ->
        words = Enum.take(rest, count)
        source = Enum.map_join([number | words], " ", & &1.source)

        percentage =
          :percentage
          |> Token.new(value, source)
          |> Token.covering([number | words])

        [percentage | join_percentages(Enum.drop(rest, count), locale)]
    end
  end

  defp join_percentages([token | rest], locale) do
    [token | join_percentages(rest, locale)]
  end

  # How many tokens say percent.
  defp spelled_percent([%Token{kind: :unit, value: "percent"} | _rest], _locale) do
    1
  end

  defp spelled_percent(tokens, locale) do
    Enum.find(2..1//-1, 0, fn count ->
      words = Enum.take(tokens, count)

      length(words) == count and Enum.all?(words, &(&1.kind in [:word, :keyword, :unit])) and
        words
        |> Enum.map_join(" ", & &1.source)
        |> Lexicon.percent?(locale)
    end)
  end

  # Money is only money when it is written as such — `$19`, `19 USD`,
  # `USD 19`. A bare number stays a number, which is the whole point of
  # `Reckon.Currency`.
  #
  # A symbol may be several tokens. French writes a CFA franc `F CFA`, and in
  # Japanese the segmenter splits `HK$`.
  defp join_money([], _locale) do
    []
  end

  # The sign in `2 €20 tickets` is the second number's.
  defp join_money(
         [%Token{kind: :number} = number, sign, %Token{kind: :number} = next | rest],
         locale
       )
       when sign.kind != :operator do
    if Regex.match?(~r/^\p{Sc}$/u, sign.source) and Token.flush?(sign, next) and
         not Token.flush?(number, sign) do
      [number | join_money([sign, next | rest], locale)]
    else
      join_amount([number, sign, next | rest], locale)
    end
  end

  defp join_money(tokens, locale) do
    join_amount(tokens, locale)
  end

  defp join_amount([token | rest] = tokens, locale) do
    case written_money(tokens, locale) do
      {:ok, money, consumed} ->
        [
          Token.covering(money, Enum.take(tokens, consumed))
          | join_money(Enum.drop(tokens, consumed), locale)
        ]

      :error ->
        {passed, rest} = past_measure(token, rest)

        passed ++ join_money(rest, locale)
    end
  end

  # The unit after a number belongs to it, so `12 KGS 3` is not three soms.
  defp past_measure(%Token{kind: :number} = number, [%Token{kind: :unit} = unit | rest]) do
    {[number, unit], rest}
  end

  defp past_measure(token, rest) do
    {[token], rest}
  end

  defp written_money([%Token{kind: :number, value: amount} | rest], locale)
       when is_number(amount) do
    with {:ok, code, marker, count} <- leading_marker(rest, position_of(rest, locale), locale) do
      {:ok, money_token(code, amount, "#{amount} #{marker}"), count + 1}
    end
  end

  # `$-20`
  defp written_money(
         [
           %Token{source: symbol} = marker,
           %Token{value: :minus, source: "-"} = minus,
           %Token{kind: :number, value: amount} = number | _rest
         ] = tokens,
         locale
       )
       when is_number(amount) do
    if Token.flush?(marker, minus) and Token.flush?(minus, number) and symbol =~ @symbol_alone do
      with {:ok, code, _marker, 1} <- leading_marker(tokens, :before, locale) do
        {:ok, money_token(code, -amount, "#{symbol}-#{amount}"), 3}
      end
    else
      :error
    end
  end

  defp written_money(tokens, locale) do
    with {:ok, code, marker, count} <- leading_marker(tokens, :before, locale),
         {:ok, amount} <- amount_at(tokens, count) do
      {:ok, money_token(code, amount, "#{marker}#{amount}"), count + 1}
    end
  end

  defp amount_at(tokens, position) do
    case Enum.at(tokens, position) do
      %Token{kind: :number, value: amount} when is_number(amount) -> {:ok, amount}
      _no_amount -> :error
    end
  end

  # `12 KGS in EUR` converts money, so its code is read as it is before an
  # amount, where nothing else can be meant.
  defp position_of([%Token{kind: :unit}, %Token{kind: :keyword, value: :to} | target], locale) do
    case CurrencyNames.target(target, locale) do
      {:ok, _code, _source, _count} -> :before
      :error -> :after
    end
  end

  defp position_of(_tokens, _locale) do
    :after
  end

  # The longest run of tokens that writes a currency, from the first of them.
  defp leading_marker([%Token{kind: kind} | _rest] = tokens, position, locale)
       when kind in [:word, :unit] do
    tokens
    |> Enum.take_while(&(&1.kind in [:word, :unit]))
    |> Token.runs(Currency.maximum_marker_length(locale))
    |> Enum.find_value(:error, &marker_named(&1, kind, position, locale))
  end

  defp leading_marker(_tokens, _position, _locale) do
    :error
  end

  defp marker_named({source, count}, kind, position, locale) do
    case marked({source, count}, kind, position, locale) do
      {:ok, code} -> {:ok, code, source, count}
      :error -> nil
    end
  end

  # One token that is a unit already is money only where its code says so.
  defp marked({source, 1}, :unit, position, _locale) do
    Currency.resolve_unit(source, position)
  end

  defp marked({source, _count}, _kind, _position, locale) do
    Currency.resolve(source, locale)
  end

  defp money_token(code, amount, source) do
    Token.new(:money, Money.new(code, Currency.to_decimal(amount)), source)
  end

  # A currency code with no amount beside it is a conversion *target*:
  # the `EUR` in `10 USD in EUR`. Runs after `join_money/2` so a code that
  # belongs to an amount has already been consumed.
  defp mark_currencies(tokens, locale) do
    Enum.map(tokens, fn
      %Token{kind: :word, source: word} = token ->
        case Currency.resolve_alone(word, locale) do
          {:ok, code} -> Token.covering(Token.new(:currency, code, word), [token])
          :error -> token
        end

      token ->
        token
    end)
  end

  # `200 EUR in Australian dollars`. A name after an amount has been read
  # already, and the only other place one is read is after a conversion word.
  # See `Reckon.Tokenizer.CurrencyNames`.
  defp mark_currency_names([], _locale) do
    []
  end

  defp mark_currency_names([%Token{kind: :keyword, value: :to} = keyword | rest], locale) do
    case CurrencyNames.target(rest, locale) do
      {:ok, code, source, consumed} ->
        token = Token.covering(Token.new(:currency, code, source), Enum.take(rest, consumed))

        [keyword, token | mark_currency_names(Enum.drop(rest, consumed), locale)]

      :error ->
        rest = or_currency(rest, locale)

        [keyword | mark_currency_names(rest, locale)]
    end
  end

  defp mark_currency_names([token | rest], locale) do
    [token | mark_currency_names(rest, locale)]
  end

  # `pounds` is a weight and a currency, and nothing here says which is meant,
  # so the unit keeps the currency beside it for the evaluator to choose. It is
  # decided by the word written: `lb` is the same unit and never money. `KGS`
  # and `CUP` are the codes that are units too.
  defp or_currency([%Token{kind: :unit, source: source} = token | rest], locale) do
    case named_or_coded(source, locale) do
      {:ok, code} -> [%{token | alternatives: [currency: code]} | rest]
      :error -> [token | rest]
    end
  end

  defp or_currency(tokens, _locale) do
    tokens
  end

  defp named_or_coded(source, locale) do
    with :error <- Currency.resolve_name(source, locale) do
      Currency.resolve_unit(source, :before)
    end
  end

  # `42 km in local units`. Like a calendar, this only ever names a conversion
  # target, and it carries the locale it was read under: "local" means the
  # locale the sheet is being read in, and the sheet is re-tokenized whenever
  # that changes, so resolving it here rather than at evaluation keeps the
  # answer and the question in step.
  #
  # Runs last, after currencies and calendars, so a word that is genuinely one
  # of those keeps its stronger reading. `local` is not a unit in any locale's
  # vocabulary, but the ordering costs nothing and the alternative is a rule
  # nobody can see.
  defp mark_preferences(tokens, locale, previous \\ nil)

  defp mark_preferences([], _locale, _previous) do
    []
  end

  defp mark_preferences(
         [%Token{kind: :word, source: word} = token | rest],
         locale,
         previous
       ) do
    if Lexicon.preference?(word, locale) and target_position?(previous, rest) do
      {covered, rest} = with_usage(token, rest, locale)
      usage = usage_of(covered, locale)
      source = Enum.map_join(covered, " ", & &1.source)

      [
        Token.covering(Token.new(:preference, {locale, usage}, source), covered)
        | mark_preferences(rest, locale, token)
      ]
    else
      [token | mark_preferences(rest, locale, token)]
    end
  end

  defp mark_preferences([token | rest], locale, _previous) do
    [token | mark_preferences(rest, locale, token)]
  end

  # `local` and `preferred` are ordinary words, and claiming them wherever they
  # appear cost real lines: `19 + 22 for the local shop` was refused, and a
  # variable called `local tax` could not be used.
  #
  # A word is the conversion target only where a target belongs — straight
  # after `in`/`to`, or at the very end of the line with the value before it.
  # `local shop` fails both: something follows it, and no conversion introduced
  # it, so it stays the ordinary word it was.
  defp target_position?(%Token{kind: :keyword, value: :to}, _rest) do
    true
  end

  defp target_position?(_previous, []) do
    true
  end

  defp target_position?(_previous, _rest) do
    false
  end

  # A usage word counts only directly after the preference word, which is what
  # lets `height` and `weight` stay ordinary variable names everywhere else.
  defp with_usage(token, [%Token{kind: :word, source: word} = next | rest], locale) do
    case Lexicon.usage(word, locale) do
      {:ok, _usage} -> {[token, next], rest}
      :error -> {[token], [next | rest]}
    end
  end

  defp with_usage(token, rest, _locale) do
    {[token], rest}
  end

  defp usage_of([_preference, %Token{source: word}], locale) do
    case Lexicon.usage(word, locale) do
      {:ok, usage} -> usage
      :error -> :default
    end
  end

  defp usage_of(_covered, _locale) do
    :default
  end

  defp join_taxes([], _locale) do
    []
  end

  defp join_taxes([%Token{kind: :word} | _rest] = tokens, locale) do
    case longest_tax(tokens, locale) do
      {:ok, tax, source, consumed} ->
        token = Token.covering(Token.new(:tax, tax, source), Enum.take(tokens, consumed))

        [token | join_taxes(Enum.drop(tokens, consumed), locale)]

      :error ->
        [hd(tokens) | join_taxes(tl(tokens), locale)]
    end
  end

  defp join_taxes([token | rest], locale) do
    [token | join_taxes(rest, locale)]
  end

  # Joined without a space as well as with one, because a script written
  # without word spaces is split by the segmenter and must be put back the way
  # it was typed: `消費税`, not `消費 税`.
  defp longest_tax(tokens, locale) do
    words =
      tokens
      |> Enum.take(@maximum_tax_words)
      |> Enum.take_while(&(&1.kind == :word))

    words
    |> Enum.count()
    |> countdown()
    |> Enum.flat_map(&tax_candidates(words, &1))
    |> Enum.find_value(:error, fn {source, length} ->
      if SalesTax.names_tax?(source, locale) do
        {:ok, SalesTax.named(source), source, length}
      end
    end)
  end

  # Each run of words joined both with a space and without one, longest run
  # first: `sales tax` needs the space and `消費税` must not have it.
  defp tax_candidates(words, length) do
    taken = Enum.take(words, length)

    for joiner <- [" ", ""] do
      {Enum.map_join(taken, joiner, & &1.source), length}
    end
  end

  defp join_zones([], _locale) do
    []
  end

  defp join_zones([%Token{kind: :word} | _rest] = tokens, locale) do
    case joined_country(tokens, locale) || longest_zone(tokens, locale) do
      {:ok, zone, source, consumed} ->
        token = Token.covering(Token.new(:zone, zone, source), Enum.take(tokens, consumed))

        [token | join_zones(Enum.drop(tokens, consumed), locale)]

      :error ->
        [hd(tokens) | join_zones(tl(tokens), locale)]
    end
  end

  defp join_zones([token | rest], locale) do
    [token | join_zones(rest, locale)]
  end

  # `Trinidad and Tobago` is one country, which CLDR writes with `&` in English. Without
  # this its `Trinidad` is a city in Bolivia.
  defp joined_country(tokens, locale) do
    {before, rest} =
      tokens
      |> Enum.take(2 * @maximum_zone_words)
      |> Enum.split_while(&(&1.kind == :word))

    case rest do
      [%Token{source: joiner} | rest] when joiner in @joiners ->
        following = Enum.take_while(rest, &(&1.kind == :word))

        following
        |> length()
        |> countdown()
        |> Enum.find_value(&country(before, joiner, Enum.take(following, &1), locale))

      _no_joiner ->
        nil
    end
  end

  defp country(before, joiner, following, locale) do
    count = length(before) + 1 + length(following)

    [before, following] =
      Enum.map([before, following], fn words -> Enum.map_join(words, " ", & &1.source) end)

    Enum.find_value([joiner, "&"], fn joined ->
      case Place.country("#{before} #{joined} #{following}", locale) do
        {:ok, zone} -> {:ok, %Zones{name: zone}, "#{before} #{joiner} #{following}", count}
        :error -> nil
      end
    end)
  end

  defp longest_zone(tokens, locale) do
    words =
      tokens
      |> Enum.take(@maximum_zone_words)
      |> Enum.take_while(&(&1.kind == :word))

    words
    |> Enum.count()
    |> countdown()
    |> Enum.find_value(:error, fn length ->
      words
      |> Enum.take(length)
      |> Enum.map(& &1.source)
      |> named_zone(length, locale)
    end)
  end

  # Japanese is written with no spaces, and `ニューヨーク` arrives in two pieces.
  defp named_zone(words, length, locale) do
    if not Lexicon.never_zone?(words, locale) do
      Enum.find_value([" ", ""], &joined_zone(words, &1, length, locale))
    end
  end

  defp joined_zone(words, joiner, length, locale) do
    source = Enum.join(words, joiner)

    resolved =
      with :error <- Zones.resolve(source, locale) do
        of_city(words, Locales.language(locale), locale)
      end

    case resolved do
      {:ok, zone} -> {:ok, zone, source, length}
      :error -> nil
    end
  end

  # `Londoner Zeit` and `New Yorker Zeit`, which German makes of the city.
  defp of_city([_first, _second | _more] = words, language, locale) do
    {city, [last]} = Enum.split(words, -1)
    city = Enum.join(city, " ")

    case Language.fetch(:tokenizer_time_of_city, language) do
      {:ok, {word, ending}} -> of_city_time(city, {last, word}, ending, locale)
      :error -> :error
    end
  end

  defp of_city(_words, _language, _locale) do
    :error
  end

  defp of_city_time(city, {last, word}, ending, locale) do
    if String.downcase(last) == String.downcase(word) do
      without_ending(city, ending, locale)
    else
      :error
    end
  end

  defp without_ending(city, ending, locale) do
    if String.ends_with?(city, ending) do
      city
      |> String.slice(0, String.length(city) - String.length(ending))
      |> Zones.resolve(locale)
    else
      :error
    end
  end

  defp countdown(0) do
    []
  end

  defp countdown(count) do
    Enum.to_list(count..1//-1)
  end

  # A locale names a period relative to today in words that are each ordinary
  # on their own — `this` and `month`, `le` and `mois` and `dernier` — so the
  # phrase is rejoined before classification rather than after it. After it,
  # the pieces have already become a word, a unit, a keyword or even a
  # deictic of their own: 今四半期 arrives as 今, which is `now`, beside the
  # unit 四半期, and a pass over tokens would have to take those apart again.
  #
  # Rejoined, the phrase reaches `classify_word/2` as one string and matches
  # the lexicon entry CLDR wrote, with nothing further to do.
  defp join_deictic_phrases([], _locale) do
    []
  end

  defp join_deictic_phrases(words, locale) do
    case longest_deictic_phrase(words, locale) do
      {:ok, phrase, consumed} ->
        [phrase | join_deictic_phrases(Enum.drop(words, consumed), locale)]

      :error ->
        [hd(words) | join_deictic_phrases(tl(words), locale)]
    end
  end

  # Only a period is rejoined, never a named day. `yesterday` and 今日 are one
  # word already, and matching them over a run would let any two words that
  # spell one when pushed together — `to` and `day` — become a date.
  defp longest_deictic_phrase(words, locale) do
    run = Enum.take(words, @maximum_deictic_words)

    run
    |> Enum.count()
    |> countdown()
    |> Enum.take_while(&(&1 >= 2))
    |> Enum.flat_map(&deictic_candidates(run, &1, Locales.language(locale)))
    |> Enum.find_value(:error, fn {phrase, length} ->
      case Lexicon.deictic(phrase, locale) do
        {:ok, {_period, _offset}} -> {:ok, phrase, length}
        {:ok, day} when day in @days_in_words -> {:ok, phrase, length}
        _not_a_period -> nil
      end
    end)
  end

  # Joined without a space in Japanese as well: 今月 is one word that the
  # segmenter hands back as 今 and 月. The `vor gestern` of `2 Wochen vor gestern`
  # is not `vorgestern`.
  defp deictic_candidates(words, length, language) do
    taken = Enum.take(words, length)

    joiners =
      if trait?(language, :unspaced) do
        [" ", ""]
      else
        [" "]
      end

    for joiner <- joiners do
      {Enum.join(taken, joiner), length}
    end
  end

  # `scan/2` yields numbers already parsed, and everything else as text runs.
  defp tokenize_element(number, _locale) when is_number(number) do
    [Token.new(:number, number, to_string(number))]
  end

  defp tokenize_element(%Decimal{} = number, _locale) do
    [Token.new(:number, number, Decimal.to_string(number))]
  end

  defp tokenize_element({:malformed, source}, _locale) do
    [Token.new(:malformed, source, source)]
  end

  defp tokenize_element(text, locale) when is_binary(text) do
    text
    |> String.split(@operator_pattern, include_captures: true, trim: true)
    |> Enum.flat_map(&split_words(&1, locale))
    |> join_deictic_phrases(locale)
    |> Enum.map(&classify(&1, locale))
  end

  # An operator match is already a single piece; anything else splits on
  # whitespace into candidate words.
  defp split_words(piece, locale) do
    cond do
      Map.has_key?(@operators, piece) or Map.has_key?(@fractions, piece) or piece == "->" ->
        [piece]

      trait?(Locales.language(locale), :unspaced) ->
        piece
        |> String.split(~r/\s+/, trim: true)
        |> Enum.flat_map(&String.split(&1, @degrees, include_captures: true, trim: true))
        |> Enum.flat_map(&segment(&1, locale))

      true ->
        piece
        |> String.split(~r/\s+/, trim: true)
        |> Enum.flat_map(&String.split(&1, @question_mark, include_captures: true, trim: true))
        |> Enum.flat_map(&String.split(&1, @before_symbol, include_captures: true, trim: true))
    end
  end

  # Segmentation for a script written without word spaces.
  #
  # The first attempt here was a greedy longest-match against the vocabulary
  # this program happens to know. It worked for `100キロメートルをマイルで` and
  # was wrong in principle: a word the program had never heard of would be
  # shattered a character at a time, and `Japanese` became eight single letters
  # of which `J` is joule in Unity's abbreviation table.
  #
  # `Unicode.String.split/2` is the real thing — UAX #29 word breaking, with
  # ICU's dictionaries for the scripts that need them. It finds *actual* words
  # rather than familiar ones, so an unrecognised Japanese word becomes one
  # noise token instead of a handful of accidental units, and mixed-script text
  # keeps each run's own boundaries without anything here knowing which script
  # is which.
  defp segment("°" <> _scale = text, _locale) do
    [text]
  end

  defp segment(text, locale) do
    language = to_string(Locales.language(locale))

    case Unicode.String.split(text, break: :word, locale: language, trim: true) do
      pieces when is_list(pieces) ->
        pieces
        |> repaired(locale)
        |> Enum.flat_map(&split_compound(&1, locale))

      # The dictionaries are downloaded rather than vendored, so a checkout
      # that has not run `mix unicode.string.download.dictionaries` gets an
      # error here. Falling back to the whole run keeps the line readable as
      # prose rather than failing it.
      _unavailable ->
        [text]
    end
  end

  # The words that the dictionary cuts in the wrong place, `円か` and `ら` of `5000円から`.
  # They hold no spaces, so they are repaired as one text with a space between them.
  defp repaired(pieces, locale) do
    repairs = Language.get(:segments_repaired, Locales.language(locale), [])

    repairs
    |> Enum.reduce(Enum.join(pieces, " "), fn {pattern, repair}, text ->
      String.replace(text, pattern, repair)
    end)
    |> String.split()
  end

  # Repairs a compound the dictionary keeps whole.
  #
  # `日前` ("days before") is a Japanese word in its own right, and so are
  # `年前`, `日後` and `年後`, so UAX #29 with ICU's Japanese dictionary returns
  # each of them as one piece. That is correct segmentation and the wrong
  # tokens: a notepad reads `3日前` as a quantity and a direction, and one token
  # carrying both is neither, so the line answered `3` — the duration intact
  # and the word that made it a date lost inside a noise token. The other
  # spellings of the same phrase were never glued, since `ヶ月前` and `時間前`
  # are not dictionary words, which is what made the gap look arbitrary.
  #
  # So a piece that is exactly a unit name followed by a direction is split
  # back into the two. Both halves are read from tables already built — CLDR's
  # unit names for this locale, and the lexicon's own roles — so nothing here
  # knows a word of Japanese, and a compound neither table recognises is left
  # as the dictionary returned it.
  #
  # Only reached for a language written without word spaces, because only
  # those are segmented by dictionary at all.
  defp split_compound(piece, locale) do
    if unit?(piece, locale) do
      [piece]
    else
      halves(piece, locale)
    end
  end

  # A piece that already names a unit is never taken apart, however it
  # decomposes. `光年` is a light-year and also `光` and `年`, two units; the whole
  # is what the reader wrote.
  defp halves(piece, locale) do
    graphemes = String.graphemes(piece)

    Enum.find_value(1..(length(graphemes) - 1)//1, [piece], &compound(graphemes, locale, &1))
  end

  defp compound(graphemes, locale, at) do
    {left, right} = Enum.split(graphemes, at)
    name = Enum.join(left)
    direction = Enum.join(right)

    if unit?(name, locale) and direction?(direction, locale) do
      [name, direction]
    end
  end

  defp unit?(word, locale) do
    match?({:ok, _identifier}, resolve_unit(word, locale))
  end

  # The roles that can be glued to the end of a unit name, because they follow
  # their operand rather than introduce one. A particle such as `の` or `は`
  # opens the phrase after the unit and is no part of the word before it, so
  # splitting on one would invent a boundary rather than restore it.
  defp direction?(word, locale) do
    case Lexicon.role(word, locale) do
      {:ok, role} -> role in [:before, :after]
      :error -> false
    end
  end

  # "->" is spelled as an operator but means conversion, so it is classified
  # straight to the `:to` role rather than round-tripping through the lexicon.
  defp classify("->", _locale) do
    Token.new(:keyword, :to, "->")
  end

  defp classify(fraction, _locale) when is_map_key(@fractions, fraction) do
    Token.new(:number, Map.fetch!(@fractions, fraction), fraction)
  end

  defp classify(word, locale) do
    case Map.fetch(@operators, word) do
      {:ok, operator} -> Token.new(:operator, operator, word)
      :error -> classify_word(word, locale)
    end
  end

  # A word may be a keyword, a unit, both, or neither. Both readings are kept
  # when they exist — `in` is the conversion keyword and also `inch`.
  defp classify_word(word, locale) do
    case Lexicon.deictic(word, locale) do
      {:ok, moment} -> Token.new(:temporal, {:deictic, moment}, word)
      :error -> classify_ordinary_word(word, locale)
    end
  end

  defp classify_ordinary_word(word, locale) do
    keyword = role(word, locale)
    unit = resolve_unit(word, locale)

    case {keyword, unit} do
      {{:ok, role}, {:ok, unit_name}} ->
        Token.new(:keyword, role, word, unit: unit_name)

      {{:ok, role}, _} ->
        Token.new(:keyword, role, word)

      # An everyday word keeps both readings and starts as prose. The line
      # decides which one wins — see `Reckon.Tokenizer.Everyday`.
      {:error, {:ok, unit_name}} ->
        if Units.everyday?(word) and trait?(Locales.language(locale), :english_units) do
          Token.new(:word, word, word, unit: unit_name)
        else
          Token.new(:unit, unit_name, word)
        end

      {:error, _} ->
        Token.new(:word, word, word)
    end
  end

  # Unity's English names are units on every sheet, `5 km in miles` on a French
  # one among them, so the English word between two of them has to be read there
  # too. It would be an inch and nothing else.
  defp role("in", locale) do
    with :error <- Lexicon.role("in", locale) do
      {:ok, :to}
    end
  end

  defp role(word, locale) do
    Lexicon.role(word, locale)
  end

  # Unity 1.1 derives plurals from the CLDR unit list, so `months`, `weeks` and
  # the rest resolve on their own. The table of hand-listed calendar plurals
  # that used to sit here is gone with them.
  defp resolve_unit(word, locale) do
    if Lexicon.never_unit?(word, locale) do
      :error
    else
      named_unit(word, locale)
    end
  end

  defp named_unit(word, locale) do
    with :error <- Lexicon.unit_word(word, locale) do
      known_unit(word, locale)
    end
  end

  defp known_unit(word, locale) do
    case aliased_unit(word) do
      {:ok, unit} -> {:ok, local_unit(unit, locale)}
      {:error, _reason} -> localized_unit(word, locale)
    end
  end

  defp aliased_unit(word) do
    # Unity's table is case-sensitive, and German capitalises its nouns —
    # "Kilometer" is the identifier `kilometer` but for one letter.
    with {:error, _reason} <- Unity.Aliases.resolve(word) do
      Unity.Aliases.resolve(String.downcase(word))
    end
  end

  # Unity's gallon is American, whoever is writing, and so are its `gal`, `pt`
  # and `qt`. English is where the word alone does not say which is meant.
  defp local_unit(unit, locale) do
    if trait?(Locales.language(locale), :english_units) do
      Almanac.Units.local(unit, locale)
    else
      unit
    end
  end

  # The CLDR display-name index is what gives a German sheet `Wochen`. It is
  # *not* consulted for English, because Unity's alias table already is the
  # English vocabulary and is deliberately narrower than CLDR: it omits
  # `nights` so that `3 nights` stays prose, and re-adding it here would undo
  # that on every English sheet.
  defp localized_unit(word, locale) do
    if trait?(Locales.language(locale), :english_units) do
      :error
    else
      Almanac.Units.resolve(word, locale)
    end
  end
end
