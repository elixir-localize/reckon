defmodule Reckon.Temporal.Recurrence do
  @moduledoc """
  Recurring dates: `every Friday the 13th`, `4th Thursday of November`,
  `last weekday of every month`, `every 2 weeks`.

  ## Why this is worth having

  Soulver has no recurrence at all, and it is the clearest case of a question
  people genuinely ask that a notepad calculator has never answered. "When is
  the next Friday the 13th" is a lookup in a calendar app and a one-liner here.

  ## Phrases in, a rule out

  Every phrase becomes a rule in the vocabulary of RFC 5545, held as data and never
  as text, and is handed to `Tempo.RRule.from_rule/2`. Nothing about recurrence is implemented here — the
  whole job is turning English into a rule the library already understands,
  which is why the module is mostly tables.

  ## A period repeats only when the line says so

  `every month` repeats monthly and `last month` is prose, and the only
  difference between them is the marker: a period is an ordinary noun, so
  naming one is not asking for a series of them. The period itself is CLDR's
  unit identifier rather than a word written here, which is what makes
  `jeden Monat`, `chaque mois` and `cada mes` work without a list of periods
  per locale; see `@frequencies`.

  Between the marker and the period may stand a count, and nothing else:
  `every other week`, `every second week`, `every 2 weeks` and `alle zwei
  Wochen` all space the occurrences two apart. The word saying so is read by
  `Reckon.Lexicon.interval/2`, and all but one of its forms come from
  CLDR too — the locale's spelling of the number and of the position, with
  German's cases and Spanish's genders included. Only an idiom with no
  number in it has to be authored, which in these languages is English's
  `other` alone.

  A word the lexicon cannot read stops the line rather than being stepped
  over, so `every single day` is prose. The marker itself may be two words,
  which is how `tous les mois` and `todos los meses` are read without
  stepping over anything: `tous` and `todos` mean "every" only with the
  definite article behind them, so the pair is one marker and the lexicon
  holds it as one.

  A line naming the weekdays is none of these, whatever period stands in it.
  `chaque jour ouvrable` is every *working* day, so it is prose here rather
  than the five consecutive dates the plain `day` beside the marker would
  otherwise have given.

  ## Weekday and month names come from CLDR

  The names are read from `Localize.Calendar`, so `every Monday`, `jeden
  Montag`, `chaque lundi`, `cada lunes` and `毎週月曜日` all find their day the
  same way, with no list of day names written here.

  Three things CLDR has no table for are authored per locale in
  `Reckon.Lexicon`: the word marking a phrase as recurring, the spelled
  ordinals that position an occurrence, and the word for a working day.

  `Almanac.Weekdays` and `Almanac.Months` hold the
  names, and read each with an `s` as well, since `tous les lundis` is how a
  French speaker says "every Monday" and CLDR holds only `lundi`. That is the
  heuristic that went badly wrong when it was tried on units, and the
  difference is scope: there it retried every unresolved word against thousands
  of aliases, and here only a line already known to be a recurrence asks.

  Several weekdays are read together, as a list or a span: `every Monday and
  Wednesday`, `jeden Montag bis Freitag`, `毎週月水金`.

  A line may say when it begins and ends, `every Monday from March to June`
  and `every day until Friday`; see `Reckon.Lexicon.bounds/1`. One with no end
  answers with the first five.

  Positions and months may be listed as well, `first and third Monday`,
  `every Monday in June and July`, and a position may be a day of the month:
  `the 1st and 15th of every month`, `every December 25`.

  Weekdays may be left out, `every day except Sunday`, and spaced apart, `every
  other Monday` or `every 2 weeks on Monday`, counted from the first one to
  come. `every second Monday` is every other one too, unless the line names a
  month or a longer period for it to be second in. What no one rule can say is refused: `every other working day`.

  ## Within a day

  The times of a day are no part of a rule, and neither are the days it leaves
  out: `every Monday at 9am and 5pm except the first`. Both are given beside
  the rule, and are put on its days when they are counted. What comes round in
  less than a day, `every 2 hours`, has no rule at all. Its moments are counted
  from now or from the time that is stated.

  ## Japanese needs no spaces

  `毎週月曜日` is one run of characters that the tokenizer segments into 毎週
  and 月曜日 using the locale's own vocabulary, at which point the marker and
  the day name are ordinary tokens and everything above applies unchanged.

  ## Answers are sets

  A recurrence has no single answer, so this returns a `Tempo.IntervalSet`.
  The count is bounded because most rules are infinite; see `@default_count`.

  """

  alias Almanac.Weekdays
  alias Reckon.{Language, Lexicon, Token}

  alias Reckon.Sky

  alias Reckon.Temporal.Recurrence.{
    Bounds,
    Counted,
    DayNumbers,
    DayParts,
    DaysAway,
    Excluded,
    Habits,
    HolidayRepeats,
    Hourly,
    Lasting,
    LeftOut,
    MonthDays,
    Occurrences,
    PeriodEnds,
    PlacedInPeriod,
    Positions,
    SkyRepeats,
    SkyTimes,
    TimesOfDay,
    Unread,
    WeekdayList,
    YearDays
  }

  alias Reckon.Tokenizer.{BareDays, Moments, PeriodParts, WeekdayOnDay}

  @last_weeks Language.words(:week_last_in_a_word)
  @day_of_a_month ~r/(\p{L}\.? \d+)(?:#{Language.pattern(:ordinal_suffixes)})\b/iu

  @next_workday Language.words(:recurrence_next_workday)

  # Enough occurrences to answer "when is the next one" and see the pattern,
  # few enough to render in a margin. A stated year bounds it instead.
  @lengths_of_time ~w(second minute hour day night week month quarter year decade)

  @default_count 5

  # The last year that a rule can end in.
  @last_year 9999

  # Monday to Friday. The working week is the reader's territory's business in
  # `Reckon.Temporal.Workdays`, which asks CLDR; a recurrence rule has to
  # name the days in the rule itself, and RFC 5545 has nowhere to say "the
  # working week" instead.
  @working_week [1, 2, 3, 4, 5]

  # How often a period of time comes round, as RFC 5545 counts it.
  #
  # The key is CLDR's unit identifier, so the word a reader types is whatever
  # names that unit in their locale — `every month`, `jeden Monat`, `chaque
  # mois`, `cada mes` — and no period vocabulary is written here. A quarter,
  # a decade and a century have no frequency of their own in RFC 5545 and are
  # a longer interval of one that does. The quarter keeps its name until the
  # rule is written, since its first Monday is not that of any third month.
  #
  # Nothing shorter than a day, which `Hourly` counts without a rule.
  @frequencies %{
    "day" => {:day, 1},
    "week" => {:week, 1},
    "month" => {:month, 1},
    "year" => {:year, 1},
    "quarter" => {:quarter, 1},
    "decade" => {:year, 10},
    "century" => {:year, 100}
  }

  # The periods that hold more than one of each weekday, which are the ones a
  # weekday can be the second of.
  @holding_periods ["month", "quarter", "year", "decade", "century"]

  @typedoc """
  A rule of RFC 5545 with the names of `t:Tempo.RRule.rule/0`, or a day with a name in
  each year or so many years. It has one of `:count` and `:until`.
  """
  @type rule ::
          %{
            required(:freq) => :day | :week | :month | :year,
            optional(:interval) => pos_integer(),
            optional(:bymonth) => [1..12],
            optional(:bymonthday) => [integer()],
            optional(:byday) => [{integer() | nil, 1..7}],
            optional(:bysetpos) => [integer()],
            optional(:count) => pos_integer(),
            optional(:until) => Date.t()
          }
          | {:holiday, {name :: String.t() | atom(), territory :: atom() | {:sky, String.t()}},
             pos_integer(), {:count, pos_integer()} | {:until, Date.t()}}

  @doc """
  Recognises a recurrence phrase.

  ### Arguments

  * `tokens` are the tokens for one line.

  * `options` is a keyword list of options.

  ### Options

  * `:locale` is the locale whose weekday and month names apply. It is a
    `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, {:recurrence, rule, from, stated}}` where `rule` is a `t:rule/0`, or
    a tuple of those as `occurrences/2` takes, `from` is the date to start searching at and `stated` is a keyword
    list of what the line says of its bounds: the days it is `:from` and
    `:until`, the length it goes on `:for`, how many `:times` it comes, the time it
    is `:at` or the two it lasts `:during`, and the days it leaves out, `:except`.

  * `{:ok, {:temporal, fields}}` for one weekday beside a date, `last Friday
    before June 1`.

  * `{:error, reason}` when the line ends before it begins.

  * `:error` when the line is not a recurrence.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} =
      ...>   Reckon.Tokenizer.tokenize("every Friday the 13th", locale: english)
      iex> {:ok, {:recurrence, rule, _from, []}} =
      ...>   Reckon.Temporal.Recurrence.match(tokens, locale: english)
      iex> rule
      %{freq: :month, bymonthday: [13], byday: [{nil, 5}], count: 5}

  """
  @spec match([Token.t()], keyword()) ::
          {:ok, {:recurrence, rule() | tuple(), Date.t(), keyword()} | {:temporal, map()}}
          | {:error, term()}
          | :error
  def match(tokens, options) when is_list(tokens) do
    locale = Keyword.fetch!(options, :locale)

    with :error <- Hourly.match(tokens, options) do
      tokens =
        tokens
        |> LeftOut.with_weekends(locale)
        |> SkyRepeats.mark(options)

      case SkyTimes.split(tokens, options) do
        {:ok, days, time} ->
          days
          |> dates(locale, options)
          |> without_amount(tokens)
          |> at_the_sky(time)

        {:error, _reason} = refused ->
          refused

        :error ->
          tokens
          |> dates(locale, options)
          |> without_amount(tokens)
          |> without_sky(tokens, locale)
      end
    end
  end

  # A repeat has one time in the day, and the sun and the moon have theirs.
  defp at_the_sky({:ok, {:recurrence, rule, from, stated}}, time) do
    hours? = Enum.any?([:at, :during, :part, :zone], &Keyword.has_key?(stated, &1))

    if hours? or match?({:stretch, _rule, _last}, rule) do
      {:error, :not_a_day}
    else
      {:ok, {:recurrence, rule, from, stated ++ time}}
    end
  end

  defp at_the_sky({:error, _reason} = refused, _time) do
    refused
  end

  defp at_the_sky(_no_repeat, _time) do
    {:error, :not_a_day}
  end

  # The dates of `rent €800 on the 1st of every month` and of `5 km every
  # Monday` would leave the amount out.
  defp without_amount({:ok, _repeat} = answer, tokens) do
    if is_nil(amount(tokens)) do
      answer
    else
      {:error, {:unexpected, amount(tokens)}}
    end
  end

  defp without_amount(answer, _tokens) do
    answer
  end

  # The times of `every Monday at sunset` are each another, and the days alone would
  # leave the sunset out. `sunrise yoga every Monday` is about something else.
  defp without_sky({:ok, {:recurrence, _, _, _}} = answer, tokens, locale) do
    if Sky.time_of?(tokens, locale) do
      {:error, :not_a_day}
    else
      answer
    end
  end

  # The `cuarto` of `días hasta el cuarto menguante` and the `dernier` of `dernier quartier`
  # are no days of anything.
  defp without_sky({:error, :not_a_day} = refused, tokens, locale) do
    if Sky.phase?(tokens, locale) and not BareDays.repeats?(tokens, locale) do
      :error
    else
      refused
    end
  end

  defp without_sky(answer, _tokens, _locale) do
    answer
  end

  defp amount([%Token{kind: :money, source: source} | _rest]) do
    source
  end

  defp amount([%Token{kind: :number}, %Token{kind: :unit, value: unit, source: source} | rest]) do
    if unit in @lengths_of_time do
      amount(rest)
    else
      source
    end
  end

  defp amount([_token | rest]) do
    amount(rest)
  end

  defp amount([]) do
    nil
  end

  defp dates(tokens, locale, options) do
    tokens = Lasting.counts_apart(tokens, locale)

    with {:ok, tokens} <- DayNumbers.arrange(tokens, locale),
         {:ok, tokens, away} <- DaysAway.split(tokens, locale) do
      options = Keyword.put(options, :away, away)

      case YearDays.split(tokens, locale) do
        {:one, tokens} -> each_lasts(dated(tokens, locale, options), find_year(tokens))
        {:several, lines} -> several(Enum.map(lines, &dated(&1, locale, options)))
        {:kinds, lines} -> several(Enum.flat_map(lines, &kind(&1, locale, options)))
        {:error, _reason} = error -> error
        {:stretch, _tokens, _last} when not is_nil(away) -> {:error, :not_a_day}
        {:stretch, tokens, last} -> stretch(dated(tokens, locale, options), last)
      end
    end
  end

  # The days of one kind may be several, `every Monday, June 5 and July 10`.
  defp kind(tokens, locale, options) do
    case YearDays.split(tokens, locale) do
      {:one, tokens} -> [dated(tokens, locale, options)]
      {:several, lines} -> Enum.map(lines, &dated(&1, locale, options))
      _another -> [{:error, :not_a_day}]
    end
  end

  # `every June 5 and July 10`, each of which begins and ends as the others do. One that
  # leaves out some of the weeks or years is counted from its own first day.
  defp several(repeats) do
    with {:ok, repeats} <- all_read(repeats) do
      together(all_last(repeats))
    end
  end

  defp together([{_rule, _from, stated} | _more] = repeats) do
    if Enum.all?(repeats, &(elem(&1, 2) == stated)) do
      from =
        repeats
        |> Enum.map(&elem(&1, 1))
        |> Enum.min(Date)

      {:ok, {:recurrence, {:several, Enum.map(repeats, &begun(&1, from))}, from, stated}}
    else
      {:error, :not_a_day}
    end
  end

  defp all_read(repeats) do
    read = for {:ok, {:recurrence, rule, from, stated}} <- repeats, do: {rule, from, stated}

    if length(read) == length(repeats) do
      {:ok, read}
    else
      {:error, :not_a_day}
    end
  end

  defp begun({rule, from, _stated}, from) do
    rule
  end

  defp begun({rule, first, _stated}, _from) do
    {:from, rule, first}
  end

  # A length is how long each of them lasts where it is less than what is between the
  # days of all, `every Monday and the 15th for 3 days`. Else it is that of the repeat.
  defp all_last(repeats) do
    lasts? =
      Enum.all?(repeats, fn {rule, _from, stated} ->
        not is_nil(stated[:for]) and Occurrences.shorter?(stated[:for], rule)
      end)

    if lasts? do
      Enum.map(repeats, fn {rule, from, stated} ->
        {:ok, {:recurrence, rule, from, stated}} =
          each_lasts({:ok, {:recurrence, rule, from, stated}}, nil)

        {rule, from, stated}
      end)
    else
      repeats
    end
  end

  # `every June 5 for 3 days`: a length that is less than what is between one day and
  # the next is how long each lasts.
  defp each_lasts({:ok, {:recurrence, rule, from, stated}} = repeat, year) do
    length = stated[:for]

    if not is_nil(length) and Occurrences.shorter?(length, rule) do
      stated = Keyword.delete(stated, :for)
      last = {:for, length, Keyword.has_key?(stated, :from)}

      stretch({:ok, {:recurrence, unended(rule, stated, year), from, stated}}, last)
    else
      repeat
    end
  end

  defp each_lasts(refused, _year) do
    refused
  end

  # `every full moon in 2027 for 3 days` ends with the year.
  defp unended(rule, stated, year) do
    case Keyword.fetch(stated, :until) do
      {:ok, last} -> Occurrences.with_limit(rule, {:until, last})
      :error -> Occurrences.with_limit(rule, year_or_a_few(year))
    end
  end

  defp year_or_a_few(year) when year in 1901..@last_year do
    {:until, %Date{year: year, month: 12, day: 31}}
  end

  defp year_or_a_few(_no_year) do
    {:count, @default_count}
  end

  # `every June 5 to July 10`, which has no hours and is counted from no other day.
  defp stretch({:ok, {:recurrence, rule, from, stated}}, last) do
    hours = Keyword.take(stated, [:at, :during, :part, :zone])

    if Enum.empty?(hours) and (not match?({:moved, _, _}, rule) or match?({:for, _, _}, last)) do
      {:ok, {:recurrence, {:stretch, rule, last}, from, stated}}
    else
      {:error, :not_a_day}
    end
  end

  defp stretch(_refused, _last) do
    {:error, :not_a_day}
  end

  defp dated(written, locale, options) do
    tokens =
      written
      |> Lasting.counts_apart(locale)
      |> DayParts.mark(locale)
      |> Habits.arrange(locale)
      |> Counted.arrange(locale)
      |> PlacedInPeriod.arrange(locale)
      |> PeriodEnds.arrange(locale)

    # `last weekend` and `the first week of March` are read already, and their
    # `last` and `first` place no day.
    words =
      tokens
      |> Enum.reject(&period_read?/1)
      |> words(locale)

    every? = Enum.any?(words, &Lexicon.every?(&1, locale))

    cond do
      Habits.no_repeat?(tokens, locale) -> {:error, :no_dates}
      how_many_days?(tokens) -> :error
      every? and last_week_of?(written, locale) -> {:error, :not_a_day}
      every? and Unread.beside_a_day?(written, locale) -> {:error, :not_a_day}
      every? -> every(tokens, locale, options)
      true -> unsaid(tokens, words, locale, options)
    end
  end

  # A line that does not say `every`.
  defp unsaid(tokens, words, locale, options) do
    cond do
      weekday_on_date?(tokens) or Moments.span?(tokens) -> :error
      one_named_day?(tokens) -> {:error, :not_a_day}
      beside_date?(tokens, locale) -> beside_date(tokens, locale, options)
      recurring?(words, tokens, locale) -> placed(tokens, locale, options)
      true -> :error
    end
  end

  # `Friday the 13th is off` is about one day, and `Friday the 13th in 2027` is not.
  defp one_named_day?([%Token{value: %{day_of_week: _}} = weekday | rest]) do
    case Enum.drop_while(rest, &(&1.value == :comma or &1.kind == :word)) do
      [%Token{kind: :ordinal}, %Token{value: :of} | _more] -> false
      [%Token{kind: :ordinal} | _more] -> not is_map_key(weekday.value, :day)
      _another -> false
    end
  end

  defp one_named_day?(_tokens) do
    false
  end

  # `first Monday of June`
  defp placed(tokens, locale, options) do
    # `2 weeks before the 15th` is a length from a day.
    counted? =
      match?([%Token{kind: :number} | _], tokens) and
        Enum.any?(tokens, &(&1.value in [:before, :after]))

    if Enum.any?(tokens, &(no_series?(&1) and not (counted? and &1.kind == :unit))) do
      {:error, :not_a_day}
    else
      bounded(tokens, locale, options)
    end
  end

  # `first Monday of last week` is one day, and no first of a month.
  defp no_series?(%Token{value: {:period_day, _week, {:weekday, _day}}}) do
    true
  end

  defp no_series?(%Token{value: {:period_day, _period, {:weekday, _position, _day}}}) do
    true
  end

  defp no_series?(%Token{value: {:period_day, _period, {:workday, _position, _weekend}}}) do
    true
  end

  # `last working days of the year` is nothing that comes round each month.
  defp no_series?(%Token{kind: :unit, value: unit}) when unit in ["week", "quarter", "year"] do
    true
  end

  defp no_series?(token) do
    no_day?(token)
  end

  # The `日` of `何日` is no Sunday.
  defp how_many_days?(tokens) do
    tokens
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.any?(fn [asked, day] -> asked.said == :what and day.said == :day end)
  end

  defp every(tokens, locale, options) do
    if Enum.any?(tokens, &no_day?/1) or week_placed?(tokens, locale) do
      {:error, :not_a_day}
    else
      tokens
      |> bounded(locale, options)
      |> or_no_day(tokens)
    end
  end

  # `every other Friday the 13th` is no one Friday.
  defp or_no_day(:error, tokens) do
    if Enum.any?(tokens, &match?(%Token{value: %{day_of_week: _, day: _}}, &1)) do
      {:error, :not_a_day}
    else
      :error
    end
  end

  defp or_no_day(answer, _tokens) do
    answer
  end

  defp period_read?(%Token{value: {:period_day, _period, {:weekday, _position, _weekday}}}) do
    true
  end

  defp period_read?(%Token{value: {:period_day, _period, {:workday, _position, _weekend}}}) do
    true
  end

  # `erster Freitag 2027 um 9 Uhr` is one moment.
  defp period_read?(%Token{kind: :temporal, value: {:at, _day, _time}}) do
    true
  end

  defp period_read?(%Token{kind: :temporal, value: value}) when is_tuple(value) do
    elem(value, 0) in [:weekend, :weekend_of, :week_of, :week_with, :stretch]
  end

  defp period_read?(_token) do
    false
  end

  # `every Monday until mid-June`
  defp no_day?(%Token{value: {:stretch, _part, _period}}) do
    true
  end

  defp no_day?(%Token{kind: kind}) do
    kind == :malformed
  end

  # `every Monday of the first week of March` is one day, and no first of a
  # month. `every second week` is a spacing.
  defp week_placed?(tokens, locale) do
    tokens
    |> Enum.reject(&(&1.value == :of_reversed))
    |> Enum.chunk_every(3, 1, :discard)
    |> Enum.any?(fn [before, position, week] ->
      word = String.downcase(position.source)

      week?(week) and not Lexicon.every?(String.downcase(before.source), locale) and
        (position.kind == :ordinal or before.said == :ordinal or
           match?({:ok, _position}, Lexicon.ordinal(word, locale)))
    end)
  end

  # `every Monday in the last week of the month`, whose `last week` is not the
  # one that has been.
  defp last_week_of?([%Token{value: {:week, _offset, _first_day}} | rest], locale) do
    rest
    |> Enum.drop_while(&PeriodParts.bridge?(&1.source, locale))
    |> List.first()
    |> longer_than_week?()
  end

  defp last_week_of?([_token | rest], locale) do
    last_week_of?(rest, locale)
  end

  defp last_week_of?([], _locale) do
    false
  end

  defp longer_than_week?(%Token{value: {:deictic, {period, _offset}}}) do
    period in [:month, :quarter, :year]
  end

  defp longer_than_week?(%Token{kind: kind, value: value}) do
    kind == :unit and value in ~w(month quarter year)
  end

  defp longer_than_week?(nil) do
    false
  end

  # `week 2 of the month`, which is one of each month.
  defp numbered?(tokens) do
    tokens
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.any?(fn [week, number] ->
      week.kind == :unit and week.value == "week" and number.kind == :number and
        number.value in 1..53
    end)
  end

  # `Märzwoche` is one word.
  defp week?(%Token{kind: :unit, value: value}) do
    value == "week"
  end

  defp week?(%Token{kind: :word, source: source, said: said}) do
    said == :week or String.ends_with?(source, @last_weeks)
  end

  defp week?(_token) do
    false
  end

  # The words of the line, taken from inside each token rather than one per
  # token. A token may hold several — `4th Thursday` is one temporal token —
  # and the ordinal and the weekday in it are what mark the line as recurring.
  #
  # An elided "of" is dropped from the front of its word: `d'août` is `août`.
  defp words(tokens, locale) do
    Enum.flat_map(tokens, fn token ->
      token.source
      |> String.downcase()
      |> String.split(~r/\s+/u, trim: true)
      |> Enum.map(&unelided(&1, locale))
    end)
  end

  defp unelided(word, locale) do
    {_elided, rest} = Lexicon.split_elision(word, locale)

    rest
  end

  # `Friday 15th January` is one day, and so is `Friday the 13th`, unless a period
  # is named to look for it in: `Friday the 13th in 2027`.
  defp weekday_on_date?(tokens) do
    case Enum.filter(tokens, &weekday_and_day?/1) do
      [] -> false
      days -> Enum.any?(days, &is_map_key(&1.value, :month)) or not Enum.any?(tokens, &period?/1)
    end
  end

  defp weekday_and_day?(%Token{value: %{day_of_week: _, day: _} = fields}) do
    not is_map_key(fields, :repeats)
  end

  defp weekday_and_day?(_token) do
    false
  end

  defp period?(%Token{kind: :temporal, value: %{day: _day}}) do
    false
  end

  defp period?(%Token{kind: :temporal, value: %{hour: _hour}}) do
    false
  end

  defp period?(%Token{kind: kind}) do
    kind == :temporal
  end

  # `every` marks a recurrence outright; an ordinal-plus-weekday phrase is one
  # even without it, as in `4th Thursday of November`. Both words come from the
  # locale's lexicon, so `jeden Montag` is recognised the same way.
  defp recurring?(words, tokens, locale) do
    Enum.any?(words, &Lexicon.every?(&1, locale)) or
      Positions.ordinal?(position_words(tokens, words, locale), locale) or
      Enum.any?(tokens, &(&1.kind == :ordinal or match?(%{day_of_week: _, day: _}, &1.value)))
  end

  # The first word of `primo giugno dalle 9 alle 17` is its day and no position, and that of
  # `first quarter of 2027 + 1 week` its quarter.
  defp position_words(tokens, words, locale) do
    if Enum.any?(tokens, &date?/1) do
      tokens
      |> Enum.reject(&date?/1)
      |> words(locale)
    else
      words
    end
  end

  defp date?(%Token{value: %{day: _, month: _} = fields}) do
    not is_map_key(fields, :repeats)
  end

  defp date?(%Token{value: %{calendar: _} = fields}) do
    is_map_key(fields, :quarter) or is_map_key(fields, :half)
  end

  defp date?(_token) do
    false
  end

  # `last Friday before June 1` and `the Monday after June 15` are one day, and
  # not one in each month.
  defp beside_date?(tokens, locale) do
    # The `日` of `6月1日から5日` is no Sunday.
    words =
      tokens
      |> MonthDays.mark(locale)
      |> words(locale)

    not Enum.any?(tokens, &amount?/1) and
      match?({[_day], _position}, WeekdayList.find(words, locale)) and
      Bounds.beside?(tokens, locale)
  end

  # The `日` of `6月5日後100ユーロ/日` is no Sunday either.
  defp amount?(%Token{kind: kind, value: value}) do
    kind in [:money, :percentage] or (kind == :operator and value != :comma)
  end

  defp beside_date(tokens, locale, options) do
    tokens = Enum.flat_map(tokens, &part_weekday/1)
    reference = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)

    with {:ok, rest, side, date} <- Bounds.beside(tokens, locale, reference),
         rest_words = words(rest, locale),
         {:ok, weekday} <- one_weekday(rest_words, locale),
         :ok <- on_that_side(tokens, side),
         {:ok, ordinals, _index} <- Positions.ordinals(rest_words, rest, locale),
         {:ok, count} <- counted(side, ordinals) do
      {:ok, {:temporal, day_beside(side, date, weekday, count)}}
    end
  end

  # `letzten Freitag ab dem 5. Juni` is no Friday after the fifth.
  defp on_that_side(tokens, side) do
    if Enum.any?(tokens, &match?({%{relative: :last}, :after}, {&1.value, side})) do
      {:error, :not_a_day}
    else
      :ok
    end
  end

  defp one_weekday(words, locale) do
    case WeekdayList.find(words, locale) do
      {[weekday], _position} -> {:ok, weekday}
      _none_or_more -> :error
    end
  end

  # The last Friday before a date is the first one back from it.
  defp counted(_side, []) do
    {:ok, 1}
  end

  defp counted(:before, [-1]) do
    {:ok, 1}
  end

  defp counted(_side, [count]) when count > 0 do
    {:ok, count}
  end

  defp counted(_side, _ordinals) do
    :error
  end

  defp day_beside(side, date, weekday, count) do
    day = Date.day_of_week(date)

    %{year: year, month: month, day: day} =
      if side == :after do
        Date.add(date, Integer.mod(weekday - day, 7) + 7 * (count - 1))
      else
        Date.add(date, -Integer.mod(day - weekday, 7) - 7 * (count - 1))
      end

    %{calendar: Calendar.ISO, year: year, month: month, day: day}
  end

  # A time and the dates that are left out are no part of the rule. Another day that is
  # so far from one is left where nothing could read it.
  defp bounded(tokens, locale, options) do
    {tokens, except} = LeftOut.split(tokens, locale)
    options = Keyword.put(options, :except?, not Enum.empty?(except))

    said = tokens

    with :ok <- none_away(tokens, locale),
         {:ok, tokens, time} <- TimesOfDay.split(tokens, locale),
         {:ok, tokens, time} <- Lasting.hours(tokens, time, locale),
         time = TimesOfDay.until_midnight(time),
         tokens = TimesOfDay.opened(tokens),
         {:ok, away, time} <- DaysAway.clock(options[:away], time),
         options = Keyword.merge(options, away: away, timed?: match?([_ | _], time)),
         ruled = ruled(tokens, locale, options),
         {:ok, {:recurrence, rule, from, stated}} <- all_left_out(ruled, said, locale),
         {:ok, except} <- LeftOut.with_places(except, rule, stated) do
      {:ok, {:recurrence, rule, from, stated ++ time ++ excepted(except)}}
    end
  end

  # `every Monday at 9am except the first two` is no repeat to the rule, and was a time.
  defp all_left_out(:error, said, locale) do
    # `every ticket except mine $20` has no day.
    if Enum.any?(said, &of_days?(&1, locale)) and repeats?(said, locale) and
         LeftOut.unread?(said, locale) do
      {:error, :not_a_day}
    else
      :error
    end
  end

  defp all_left_out(ruled, _said, _locale) do
    ruled
  end

  # A weekday is a word where a line is read again as prose.
  defp of_days?(%Token{kind: :temporal}, _locale) do
    true
  end

  defp of_days?(%Token{source: source}, locale) do
    match?({:ok, _weekday}, Weekdays.resolve(source, locale))
  end

  defp none_away(tokens, locale) do
    case DaysAway.split(tokens, locale) do
      {:ok, _tokens, nil} -> :ok
      _another_day -> {:error, :not_a_day}
    end
  end

  defp excepted([]) do
    []
  end

  defp excepted(days) do
    [except: days]
  end

  defp ruled(tokens, locale, options) do
    reference = today(options)

    with {:ok, tokens, length} <- Lasting.split(tokens, locale),
         {:ok, tokens, bounds} <- Bounds.split(tokens, locale, reference) do
      if repeats?(tokens, locale) and unread?(tokens, locale) do
        {:error, :not_a_day}
      else
        bounds =
          Map.merge(bounds, %{
            length: length,
            away: options[:away],
            timed?: options[:timed?],
            except?: Keyword.fetch!(options, :except?)
          })

        build(tokens, bounds, locale, reference)
      end
    end
  end

  defp today(options) do
    Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)
  end

  defp unread?(tokens, locale) do
    {spacing, _spent} = find_spacing(tokens, locale)

    numbered?(tokens) or PeriodEnds.left_over?(tokens, locale) or
      Unread.day?(tokens, spacing, locale)
  end

  defp repeats?(tokens, locale) do
    tokens
    |> words(locale)
    |> Enum.any?(&Lexicon.every?(&1, locale))
  end

  defp build(tokens, bounds, locale, reference) do
    tokens =
      tokens
      |> in_months(locale)
      |> Enum.flat_map(&WeekdayOnDay.apart/1)
      |> Enum.flat_map(&part_ordinal/1)
      |> MonthDays.mark(locale)
      |> Enum.map(&in_one_list/1)

    {spacing, spent} = find_spacing(tokens, locale)

    {_months, days} = SkyRepeats.months(spend(tokens, spent))

    case holiday(days, locale) do
      {:ok, nil} -> build(tokens, {spacing, spent}, bounds, locale, reference)
      {:ok, holiday} -> each_year(holiday, tokens, spacing, bounds, reference, locale)
      {:error, _reason} = error -> error
    end
  end

  defp in_months(tokens, locale) do
    if repeats?(tokens, locale) do
      PeriodEnds.in_months(tokens, locale)
    else
      tokens
    end
  end

  # `last Christmas` is one day.
  defp holiday(tokens, locale) do
    if repeats?(tokens, locale) do
      HolidayRepeats.holiday(tokens)
    else
      {:ok, nil}
    end
  end

  # `every Easter until 2035`
  defp each_year(holiday, tokens, spacing, bounds, reference, locale) do
    begins = bounds.start || start_date(tokens)
    from = begins || reference
    {months, _tokens} = SkyRepeats.months(tokens)

    with :ok <- none_left_out(tokens, locale),
         {:ok, interval} <- years_apart(holiday, spacing, tokens, locale),
         {:ok, bound} <- bound(%{interval: interval}, bounds, from, tokens),
         {:ok, rule} <- SkyRepeats.in_months({:holiday, holiday, interval, bound}, months) do
      rule = moved(rule, days_of(bounds.away))

      {:ok, {:recurrence, rule, from, stated(begins, bounds) ++ there(holiday, tokens)}}
    end
  end

  # `every Christmas except the first two` would have those as well.
  defp none_left_out(tokens, locale) do
    if LeftOut.unread?(tokens, locale) do
      {:error, :not_a_day}
    else
      :ok
    end
  end

  defp there({_event, {:sky, _zone}}, tokens) do
    SkyRepeats.zone(tokens)
  end

  defp there(_holiday, _tokens) do
    []
  end

  defp years_apart({event, {:sky, _zone}}, spacing, tokens, locale) do
    SkyRepeats.apart(event, spacing, tokens, locale)
  end

  defp years_apart(_holiday, spacing, _tokens, _locale) do
    years_apart(spacing)
  end

  defp years_apart(nil) do
    {:ok, 1}
  end

  defp years_apart({:year, interval}) do
    {:ok, interval}
  end

  defp years_apart(_spacing) do
    {:error, :not_a_day}
  end

  defp build(tokens, {spacing, spent}, bounds, locale, reference) do
    with {:ok, facts} <- facts(spend(tokens, spent), spacing, locale),
         {:ok, {frequency, parts}} <- compose(facts),
         {:ok, frequency, interval} <- space(frequency, facts),
         {:ok, parts, frequency, away} <- days_away({frequency, parts}, interval, bounds) do
      begins = bounds.start || start_date(tokens)
      from = begins || reference
      repeats = rule(frequency, interval, parts)

      with {:ok, {kind, limit}} <- bound(repeats, bounds, from, tokens) do
        rule = moved(Map.put(repeats, kind, limit), away)
        from = anchor(from, frequency, interval, parts, away)

        {:ok, {:recurrence, rule, from, stated(begins, bounds)}}
      end
    end
  end

  # The day that a line leaves out is one of those it counts from, so with one of
  # those the rule is of these too.
  defp days_away({frequency, parts} = rule, interval, %{away: away, except?: except?}) do
    case DaysAway.moved(rule, away, interval) do
      {:error, _reason} = error -> error
      {:ok, {frequency, parts}} when is_nil(away) or not except? -> {:ok, parts, frequency, nil}
      _moved -> {:ok, parts, frequency, days_of(away)}
    end
  end

  defp days_of({:clock, days}) do
    days
  end

  defp days_of(away) do
    away
  end

  defp moved(rule, away) when away in [nil, 0] do
    rule
  end

  defp moved(rule, away) do
    {:moved, rule, away}
  end

  # What the line itself says of when a repeat begins and ends, apart from what
  # follows from the day it is read on.
  defp stated(begins, %{finish: finish, length: length}) do
    Enum.reject([from: begins, until: finish] ++ length, fn {_name, value} -> is_nil(value) end)
  end

  # The `23rd` of `the 23rd of January` is a day and no position.
  defp part_weekday(%Token{kind: :temporal, value: %{day: _day}} = token) do
    [token]
  end

  defp part_weekday(token) do
    part_ordinal(token)
  end

  # The date scanner reads `2nd Monday` as one token in some locales and as two
  # in others. It is two here, so that the position can be read, and spent,
  # apart from the day.
  #
  # The `5th` of `June 5th` is the day of its month and no position.
  defp part_ordinal(%Token{kind: :temporal, source: source} = token) do
    source =
      Regex.replace(
        @day_of_a_month,
        source,
        "\\1"
      )

    token = %{token | source: source}

    case String.split(source, ~r/\s+/u, parts: 2) do
      [first, rest] -> part_ordinal(token, Positions.written(first), first, rest)
      _one_word -> [token]
    end
  end

  # `3. Montag` and `3.er lunes`, as `3rd Monday` is, so that they are in one
  # list with the positions that are words.
  defp part_ordinal(%Token{kind: :ordinal, value: position} = token) when position > 0 do
    [%{token | source: "#{position}th"}]
  end

  defp part_ordinal(token) do
    [token]
  end

  defp part_ordinal(token, nil, _first, _rest) do
    [token]
  end

  # `primo giugno` is a day and no position.
  defp part_ordinal(%Token{value: %{day: day, month: _}} = token, day, _first, _rest) do
    [token]
  end

  defp part_ordinal(token, position, first, rest) do
    [Token.new(:ordinal, position, first), %{token | source: rest}]
  end

  # The 5 of `le 5 et le 10 à 9h` is a day by the words around it, and the 10 by the hour.
  defp in_one_list(%Token{kind: :ordinal, value: day, source: source} = token) do
    if source == "#{day}" do
      %{token | source: "#{day}th"}
    else
      token
    end
  end

  defp in_one_list(token) do
    token
  end

  # The word that says how far apart the occurrences fall is spent on that:
  # `every second week on Friday` is no second Friday.
  defp spend(tokens, nil) do
    tokens
  end

  defp spend(tokens, index) do
    List.update_at(tokens, index, &%{&1 | kind: :word, value: "", source: "", said: nil})
  end

  defp facts(tokens, spacing, locale) do
    words =
      tokens
      |> words(locale)
      |> WeekdayList.split(locale)

    with {:ok, words, excluded, exception_position} <- Excluded.split(words, locale),
         {:ok, months, month_words} <- Positions.months(words, tokens, locale),
         # A Japanese month is a number and its counter — `11月` — and CLDR's
         # abbreviation for Monday is that same counter on its own. Once the
         # pair has been read as November its words are spent, so they are
         # blanked before the weekday is looked for.
         remaining = blank(words, month_words),
         {:ok, ordinals, ordinal_position} <- Positions.ordinals(remaining, tokens, locale),
         :ok <- of_workdays(remaining, ordinal_position, locale) do
      {days, weekday_position} = WeekdayList.find(remaining, locale)

      # `1st June` is one day, and `every June 1` one in each year.
      every? = Enum.any?(words, &Lexicon.every?(&1, locale))

      without(
        %{
          days: days,
          months: months,
          ordinals: ordinals,
          # Whether the ordinal names a position or a day of the month comes
          # down to where it sits. `4th Thursday` puts it before the weekday
          # and means the fourth one; `Friday the 13th` puts it after and means
          # the 13th day.
          trailing?: after?(ordinal_position, weekday_position),
          working: working(remaining, locale),
          coarser_period?: coarser_period?(tokens),
          names_a_month?: Enum.any?(tokens, &(&1.kind == :unit and &1.value == "month")),
          month_day?: every? and MonthDays.named?(tokens, locale),
          alone?: MonthDays.alone?(tokens, locale),
          date: every? && MonthDays.date(tokens),
          spacing: spacing
        },
        excluded,
        # `every Monday except Friday the 13th` leaves out one date and not a
        # weekday, which no rule here says.
        after?(ordinal_position, exception_position)
      )
    end
  end

  # `the 15th business day`, where `the 15th or the next business day` counts
  # none of them.
  defp of_workdays(words, ordinal, locale) when is_integer(ordinal) do
    working = Enum.find_index(words, &Lexicon.weekday?(&1, locale))

    if is_integer(working) and working > ordinal and
         words
         |> Enum.slice((ordinal + 1)..(working - 1)//1)
         |> Enum.any?(&(&1 in @next_workday)) do
      {:error, :not_a_day}
    else
      :ok
    end
  end

  defp of_workdays(_words, _none, _locale) do
    :ok
  end

  defp after?(ordinal_position, other_position)
       when is_integer(ordinal_position) and is_integer(other_position) do
    ordinal_position > other_position
  end

  defp after?(_ordinal_position, _other_position) do
    false
  end

  defp working(words, locale) do
    if Enum.any?(words, &Lexicon.weekday?(&1, locale)) do
      @working_week
    else
      []
    end
  end

  # The facts with the days left out taken from the days the line is about,
  # whichever way it says which those are.
  defp without(facts, [], _dated?) do
    {:ok, facts}
  end

  defp without(_facts, _excluded, true) do
    :error
  end

  defp without(%{days: [_ | _] = days} = facts, excluded, _dated?) do
    left(%{facts | days: days -- excluded}, :days)
  end

  defp without(%{working: [_ | _] = working} = facts, excluded, _dated?) do
    left(%{facts | working: working -- excluded}, :working)
  end

  defp without(%{spacing: {:day, 1}, ordinals: []} = facts, excluded, _dated?) do
    left(%{facts | days: Enum.to_list(1..7) -- excluded, spacing: nil}, :days)
  end

  defp without(_facts, _excluded, _dated?) do
    :error
  end

  defp left(facts, kind) do
    if Enum.empty?(Map.fetch!(facts, kind)) do
      :error
    else
      {:ok, facts}
    end
  end

  # Replaces the words at `indices` with an empty string, which matches no name
  # and no lexicon entry, so later lookups skip them while every other word
  # keeps the position the ordinal and the weekday are compared by.
  defp blank(words, indices) do
    spent = MapSet.new(indices)

    Enum.with_index(words, fn word, index ->
      if MapSet.member?(spent, index) do
        ""
      else
        word
      end
    end)
  end

  # `every Friday the 13th` — day 13 of each month, kept only when it is a
  # Friday. `BYDAY` filters rather than selects once `BYMONTHDAY` is present.
  defp compose(%{days: [weekday], ordinals: [_ | _] = month_days, trailing?: true}) do
    {:ok, {:month, %{bymonthday: month_days, byday: by_day([weekday])}}}
  end

  # `every Monday and Friday the 13th` may mean every Monday as well, which no
  # one rule says, so it is refused rather than answered with half of it.
  defp compose(%{days: [_, _ | _], ordinals: [_ | _], trailing?: true}) do
    :error
  end

  # An ordinal that picks a weekday out of a month runs from the first to the
  # fifth, or backwards from the last to the fifth-last. No month holds a
  # sixth Monday, let alone a twenty-first — but RFC 5545 takes the number
  # without complaint and answers with no dates at all, so `21st Monday` and
  # `6th Thursday of November` showed the reader an empty answer and said
  # nothing about why.
  #
  # So those are refused before anything else is made of the line, and not
  # left to the clauses below that read no ordinal.
  defp compose(%{days: [_ | _], ordinals: [_ | _] = ordinals} = facts) do
    if Enum.all?(ordinals, &(&1 in -5..-1 or &1 in 1..5)) do
      positioned(facts, %{byday: by_day(facts.days, ordinals)})
    else
      :error
    end
  end

  # `last working day of June` — the working days of June, then the last.
  defp compose(%{working: [_ | _] = working, ordinals: [_ | _] = ordinals} = facts) do
    positioned(facts, %{byday: by_day(working), bysetpos: ordinals})
  end

  # Only a line that says `every` repeats on a day of the month: `last day of
  # every month`, `the 1st and 15th of the month`, `毎月15日`.
  defp compose(%{ordinals: [_ | _], month_day?: true} = facts) do
    month_days(facts)
  end

  # A position the line gives to something else: `the last payment every month`.
  defp compose(%{ordinals: [_ | _]}) do
    :error
  end

  # `every December 25`.
  defp compose(%{days: [], working: [], date: {month, day}, spacing: spacing}) do
    if is_nil(spacing) or match?({:year, _interval}, spacing) do
      {:ok, {:year, %{bymonth: [month], bymonthday: [day]}}}
    else
      :error
    end
  end

  # `every Monday in June` — every Monday, but only in that month. Without
  # this the month was read and then dropped: the phrase fell through to the
  # weekly rule below and answered with the next five Mondays from today,
  # which is a plausible-looking answer to a question nobody asked.
  defp compose(%{days: [_ | _] = days, months: [_ | _] = months}) do
    {:ok, {:year, %{bymonth: months, byday: by_day(days)}}}
  end

  defp compose(%{days: [_ | _] = days}) do
    {:ok, {:week, %{byday: by_day(days)}}}
  end

  # `every workday` — the working week, Monday to Friday. Two phrasings reach
  # here and both want this rule: a word that names the working days on its
  # own (`every workday`, `jeden Werktag`, `毎平日`), and one qualifying a
  # period (`chaque jour ouvrable`, `cada día laborable`, `todos los días
  # laborables`), where the period reader sees only the `day` beside the
  # marker and would otherwise answer with five consecutive dates, the
  # weekend among them.
  #
  # Which is why these stand before the period clauses rather than after them,
  # and why they need no marker of their own in the facts: a line reaches
  # `compose/1` only once `recurring?/3` has found an `every` marker or an
  # ordinal, and every ordinal paired with these words was spent on
  # `BYSETPOS` above — `last weekday of every month` is the last of them
  # rather than all of them. So a bare `workdays`, with neither, never
  # arrives, and is still the count it always was.
  #
  # The line may name no period but a day, because these words qualify a day
  # and nothing else. `every working month` and `every business month` are
  # prose, and read without this they answered with the working week.
  #
  # It is the period the line names anywhere that decides, not the one beside
  # the marker: `every working month` has nothing beside the marker, since
  # `working` stands between it and the month, so `period` is nil there just
  # as it is for `every workday`. And it cannot be adjacency to the weekday
  # word either, because French and Spanish put the qualifier behind the noun
  # — `jour ouvrable`, `día laborable` — where English puts it in front.
  defp compose(%{working: [_ | _] = working, coarser_period?: false, months: [_ | _] = months}) do
    {:ok, {:year, %{bymonth: months, byday: by_day(working)}}}
  end

  defp compose(%{working: [_ | _] = working, coarser_period?: false}) do
    {:ok, {:week, %{byday: by_day(working)}}}
  end

  # `every month` — a period with nothing else said about it repeats on its
  # own terms, from the day the question is asked on. Last in the group, so a
  # phrase that also names a weekday or a position keeps the richer reading:
  # `last weekday of every month` names a month here too, and is the last
  # weekday of it rather than simply monthly.
  #
  # A day may be kept to a month, as `every day in June` is.
  defp compose(%{spacing: {:day, _interval}, months: [_ | _] = months, working: []}) do
    {:ok, {:day, %{bymonth: months}}}
  end

  defp compose(%{spacing: {frequency, _interval}, working: []}) do
    {:ok, {frequency, %{}}}
  end

  defp compose(_facts) do
    :error
  end

  # `4th Thursday of November` is one in the year, and the first Monday of a
  # quarter is in its first month where the last is in its last. Anything else
  # comes round by the month.
  defp positioned(%{months: [_ | _] = months}, days) do
    {:ok, {:year, Map.put(days, :bymonth, months)}}
  end

  defp positioned(%{spacing: {:quarter, 1}, ordinals: ordinals}, days) do
    with {:ok, months} <- quarter_months(ordinals) do
      {:ok, {:month, Map.put(days, :bymonth, months)}}
    end
  end

  defp positioned(_facts, days) do
    {:ok, {:month, days}}
  end

  defp month_days(%{ordinals: ordinals} = facts) do
    if Enum.all?(ordinals, &(&1 == -1 or &1 in 1..31)) do
      days_within(facts, %{bymonthday: ordinals})
    else
      :error
    end
  end

  defp days_within(%{months: [_ | _] = months}, days) do
    {:ok, {:year, Map.put(days, :bymonth, months)}}
  end

  defp days_within(%{spacing: {:quarter, _interval}, ordinals: ordinals}, days) do
    with {:ok, months} <- quarter_months(ordinals) do
      {:ok, {:month, Map.put(days, :bymonth, months)}}
    end
  end

  defp days_within(%{spacing: {:year, _interval}, ordinals: [1]}, _days) do
    {:ok, {:year, %{bymonth: [1], bymonthday: [1]}}}
  end

  defp days_within(%{spacing: {:year, _interval}, ordinals: [-1]}, _days) do
    {:ok, {:year, %{bymonth: [12], bymonthday: [31]}}}
  end

  defp days_within(%{spacing: {:month, _interval}}, days) do
    {:ok, {:month, days}}
  end

  defp days_within(%{spacing: nil, names_a_month?: true}, days) do
    {:ok, {:month, days}}
  end

  # `every 15th`
  defp days_within(%{spacing: nil, alone?: true}, days) do
    {:ok, {:month, days}}
  end

  defp days_within(_facts, _days) do
    :error
  end

  # `first and last Monday of every quarter` is in two sets of months.
  defp quarter_months(ordinals) do
    cond do
      Enum.all?(ordinals, &(&1 > 0)) -> {:ok, [1, 4, 7, 10]}
      Enum.all?(ordinals, &(&1 < 0)) -> {:ok, [3, 6, 9, 12]}
      true -> :error
    end
  end

  # How often the rule comes round, from how often its days do and how far
  # apart the line says they fall. The two have to be of a kind: a rule cannot
  # say every other working day, so that is refused rather than answered with
  # each of them.
  defp space(frequency, %{spacing: nil}) do
    {:ok, frequency, 1}
  end

  defp space(frequency, %{spacing: {frequency, interval}}) do
    {:ok, frequency, interval}
  end

  # `first Monday of every year` is one in the year and not one in each month,
  # unless the line names the month as well.
  defp space(:month, %{
         spacing: {:year, interval},
         ordinals: [_ | _],
         trailing?: false,
         names_a_month?: false
       }) do
    {:ok, :year, interval}
  end

  # `every other Monday in June` counts weeks and keeps to the month.
  defp space(:year, %{spacing: {:week, interval}, ordinals: []}) when interval > 1 do
    {:ok, :week, interval}
  end

  # Composed with the months of the quarter in it, which is all it needs.
  defp space(:month, %{spacing: {:quarter, 1}, ordinals: [_ | _], trailing?: false}) do
    {:ok, :month, 1}
  end

  # `the end of every other quarter` is six months from the next.
  defp space(:month, %{
         spacing: {:quarter, interval},
         days: [],
         working: [],
         ordinals: [_ | _]
       }) do
    {:ok, :month, 3 * interval}
  end

  defp space(_frequency, %{spacing: {:quarter, _interval}}) do
    :error
  end

  defp space(frequency, %{spacing: {_period, 1}}) do
    {:ok, frequency, 1}
  end

  defp space(_frequency, _facts) do
    :error
  end

  @doc false
  # How many days a repeat with no end is answered with.
  @spec default_count() :: unquote(@default_count)
  def default_count do
    @default_count
  end

  @doc false
  # The rule of what comes round, with no end yet.
  @spec rule(atom(), pos_integer(), map()) :: map()
  def rule(:quarter, interval, parts) do
    rule(:month, 3 * interval, parts)
  end

  def rule(frequency, 1, parts) do
    Map.put(parts, :freq, frequency)
  end

  def rule(frequency, interval, parts) do
    Map.merge(parts, %{freq: frequency, interval: interval})
  end

  # RFC 5545 counts an interval from the week or month the rule starts in, so
  # `every other Monday` asked on a Saturday passed over the Monday two days
  # on. It is counted from the first date the line names instead.
  #
  # `Occurrences` finds the first of the days that are so many months or working days
  # from another.
  @doc false
  @spec anchor(Date.t(), atom(), pos_integer(), map(), integer() | tuple() | nil) :: Date.t()
  def anchor(from, _frequency, _interval, _parts, away) when is_tuple(away) do
    from
  end

  def anchor(from, frequency, interval, parts, nil) do
    anchor(from, frequency, interval, parts)
  end

  def anchor(from, frequency, interval, parts, away) do
    from
    |> Date.add(-away)
    |> anchor(frequency, interval, parts)
    |> Date.add(away)
  end

  defp anchor(from, frequency, interval, parts) when interval > 1 and parts != %{} do
    once = Map.put(rule(frequency, 1, parts), :count, 1)

    case occurrences(once, from) do
      {:ok, set} -> first_date(Tempo.IntervalSet.members(set), from)
      {:error, _reason} -> from
    end
  end

  defp anchor(from, _frequency, _interval, _parts) do
    from
  end

  defp first_date([first | _rest], from) do
    start = Tempo.Interval.from(first)

    case Tempo.to_date(start) do
      {:ok, date} -> date
      _no_date -> from
    end
  end

  defp first_date([], from) do
    from
  end

  defp by_day(days, ordinals \\ [nil]) do
    for ordinal <- ordinals, day <- days do
      {ordinal, day}
    end
  end

  # The frequency the line repeats at, read from the unit of time in it.
  #
  # The unit is CLDR's, so this needs no word of any locale: `every month`,
  # `jeden Monat` and `cada mes` all arrive as the same `month` identifier,
  # and a locale nobody here has seen works for free.
  # Whether the line names a period longer than a day, adjacency aside.
  #
  # `find_period/2` answers what the line repeats at, which needs the marker
  # standing beside the period; this answers what the line mentions at all,
  # which is what tells `every working day` from `every working month`. Unit
  # tokens only — the Japanese marker-and-period pairings below are single
  # words, and no Japanese phrase puts one beside `平日`.
  defp coarser_period?(tokens) do
    tokens
    |> Enum.filter(&(&1.kind == :unit))
    |> Enum.map(&Map.get(@frequencies, &1.value))
    |> Enum.reject(&is_nil/1)
    |> Enum.any?(&(elem(&1, 0) != :day))
  end

  # How often the line repeats, and the token that says how far apart when one
  # does. A count stands in front of the period, `every 2 weeks on Monday`, or
  # of the weekday itself, `every other Monday`.
  defp find_spacing(tokens, locale) do
    period = find_period(tokens, locale)

    case period || {nil, nil} do
      {{_frequency, interval}, _spent} when interval > 1 -> period
      other -> weekday_spacing(tokens, locale) || date_spacing(tokens, locale) || other
    end
  end

  # `every other June 5` and `jedes zweite Weihnachten` count years.
  defp date_spacing(tokens, locale) do
    tokens
    |> Enum.with_index()
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.find_value(fn [{apart, index}, {date, _last}] ->
      if match?(%{month: _month, day: _day}, date.value) and
           marker_ends_at?(tokens, index - 1, locale) do
        interval = interval(apart, locale)

        interval && {{:year, interval}, index}
      end
    end)
  end

  defp interval(%Token{kind: kind, value: position}, _locale)
       when kind in [:ordinal, :number] and position in 2..100 do
    position
  end

  defp interval(%Token{source: source}, locale) do
    case Lexicon.interval(String.downcase(source), locale) do
      {:ok, interval} when interval > 1 -> interval
      _no_interval -> nil
    end
  end

  # Only the first day named may be spaced apart, since the rest of its list
  # goes with it. `every Monday and every other Friday` is two rules, and the
  # frequency given it is one that no rule has.
  defp weekday_spacing(tokens, locale) do
    within_period? = within_period?(tokens, locale)

    spacings =
      for {token, index} <- Enum.with_index(tokens),
          frequency = weekday_frequency(token, locale) do
        {frequency, weekday_interval(tokens, index, within_period?, locale)}
      end

    case Enum.split_while(spacings, &(not spaced_apart?(&1))) do
      {_together, []} -> nil
      {[], [{frequency, {interval, spent}} | _rest]} -> {{frequency, interval}, spent}
      {_together, [{_frequency, {interval, spent}} | _rest]} -> {{"MIXED", interval}, spent}
    end
  end

  defp spaced_apart?({_frequency, {interval, _spent}}) do
    interval > 1
  end

  defp spaced_apart?({_frequency, nil}) do
    false
  end

  # Mondays come round by the week and working days by the day.
  defp weekday_frequency(token, locale) do
    word =
      [token]
      |> words(locale)
      |> List.first("")

    cond do
      Lexicon.weekday?(word, locale) -> :day
      WeekdayList.weekday?(String.trim_trailing(word, ","), locale) -> :week
      true -> nil
    end
  end

  # A position in front of a weekday is one in the month, `every first Monday`,
  # but for the second. `every second Monday` is every other one, which is the
  # only way German has to say it, unless the line names a period for it to be
  # second in: `every second Monday of the month`.
  defp weekday_interval(tokens, index, within_period?, locale) do
    position = position(preceding(tokens, index - 1), locale)

    cond do
      is_nil(position) -> interval_before(tokens, index, locale)
      position != 2 or within_period? -> nil
      marker_ends_at?(tokens, index - 2, locale) -> {2, index - 1}
      true -> nil
    end
  end

  defp position(%Token{kind: :ordinal, value: value}, _locale) do
    value
  end

  defp position(%Token{source: source}, locale) do
    case Lexicon.ordinal(String.downcase(source), locale) do
      {:ok, position} -> position
      :error -> nil
    end
  end

  defp position(nil, _locale) do
    nil
  end

  # Whether the line names a month, or any period of one or longer, which
  # Japanese does inside the marker: `毎月第二月曜日`.
  defp within_period?(tokens, locale) do
    words =
      tokens
      |> words(locale)
      |> WeekdayList.split(locale)

    not match?({:ok, [], _words}, Positions.months(words, tokens, locale)) or
      Enum.any?(tokens, &(named_period(&1, locale) in @holding_periods))
  end

  defp named_period(%Token{kind: :unit, value: unit}, _locale) do
    unit
  end

  defp named_period(%Token{source: source}, locale) do
    case Lexicon.period(String.downcase(source), locale) do
      {:ok, {unit, _interval}} -> unit
      :error -> nil
    end
  end

  defp find_period(tokens, locale) do
    tokens
    |> Enum.with_index()
    |> Enum.find_value(&period_at(&1, tokens, locale))
  end

  defp period_at({%Token{kind: :unit, value: unit}, index}, tokens, locale) do
    scaled(Map.get(@frequencies, unit), interval_before(tokens, index, locale))
  end

  # Japanese writes the marker joined to the period it repeats, so `毎月` is
  # "every month" in one word and there is no unit token beside it to read.
  # The pairing is authored in the lexicon, where the markers themselves
  # already are, and answers with the same CLDR unit identifier `every month`
  # resolves to — so the frequency table above is the only one, and the four
  # Japanese forms are not a second way of saying how often a month comes
  # round.
  defp period_at({%Token{kind: :word} = token, _index}, _tokens, locale) do
    case Lexicon.period(String.downcase(token.source), locale) do
      {:ok, {unit, interval}} -> scaled(Map.get(@frequencies, unit), {interval, nil})
      :error -> nil
    end
  end

  defp period_at({_token, _index}, _tokens, _locale) do
    nil
  end

  defp scaled({frequency, step}, {interval, spent}) do
    {{frequency, step * interval}, spent}
  end

  defp scaled(_frequency, _interval) do
    nil
  end

  # How many periods apart the occurrences fall and the token that says so, or
  # `nil` when the line does not say that the period repeats at all.
  #
  # The marker has to stand immediately in front of the unit, or in front of
  # a count that multiplies it, and that adjacency is doing real work rather
  # than saving a search. A period is a noun like any other, so the line has
  # to say `every` for it to be a recurrence: `last month` and `last week`
  # name one occasion and are prose, and they reach here all the same because
  # `last` is a position the matcher reads, which is what makes the line look
  # recurring in the first place.
  #
  # Between the marker and the period may stand a count, and nothing else.
  # `every other week`, `every second week` and `alle zwei Wochen` all space
  # their occurrences out, and the lexicon reads the word that says so.
  #
  # A word it cannot read stops the line rather than being stepped over,
  # which is what keeps `every single day` from answering daily. Nothing is
  # stepped over for the article forms either: `tous les` is a marker of two
  # words rather than a marker and an article, so `marker_ends_at?/3` reads
  # the pair and the adjacency is as strict as it ever was.
  defp interval_before(tokens, index, locale) do
    repeats = count(preceding(tokens, index - 1), locale)

    cond do
      marker_ends_at?(tokens, index - 1, locale) -> {1, nil}
      repeats && marker_ends_at?(tokens, index - 2, locale) -> {repeats, index - 1}
      true -> nil
    end
  end

  # Whether a recurrence marker ends at `index`.
  #
  # In most locales the marker is one word — `every`, `jeden`, `chaque`,
  # `cada` — and in French and Spanish it is two, because `tous` and `todos`
  # mean "every" only with the definite article behind them: `tous les mois`,
  # `todos los meses`, where `tous mois` is not French at all. So the pair is
  # one entry in the lexicon rather than an article this matcher steps over,
  # and the rule that nothing may stand between the marker and the period
  # still holds — which is what `every single day` depends on.
  defp marker_ends_at?(tokens, index, locale) do
    last = preceding(tokens, index)

    every?(last, locale) or every?(preceding(tokens, index - 1), last, locale)
  end

  # `Enum.at/2` counts from the end of the list for a negative index, which
  # would make the last token of the line look like the one before the first.
  defp preceding(_tokens, index) when index < 0 do
    nil
  end

  defp preceding(tokens, index) do
    Enum.at(tokens, index)
  end

  defp count(%Token{kind: :number, value: value}, _locale) when is_integer(value) and value > 0 do
    value
  end

  defp count(%Token{kind: :ordinal, value: value}, _locale) when value > 1 do
    value
  end

  # A count may be spelled rather than written, and the word carrying it is
  # not always a word token: `second` is a unit of time as well as a position,
  # so `every second week` hands it over as a unit and `cada segundo mes`
  # does the same. The surface form is what is read, whatever the tokenizer
  # made of it, and the lexicon decides whether it counts.
  defp count(%Token{} = token, locale) do
    case Lexicon.interval(String.downcase(token.source), locale) do
      {:ok, count} -> count
      :error -> nil
    end
  end

  defp count(_token, _locale) do
    nil
  end

  defp every?(%Token{} = token, locale) do
    token.source
    |> String.downcase()
    |> Lexicon.every?(locale)
  end

  defp every?(_token, _locale) do
    false
  end

  defp every?(%Token{} = first, %Token{} = second, locale) do
    joined = String.downcase("#{first.source} #{second.source}")

    Lexicon.every?(joined, locale)
  end

  defp every?(_first, _second, _locale) do
    false
  end

  # The end the line states, the length it goes on for, or the end of the year
  # it names; otherwise take a handful.
  defp bound(repeats, %{length: [times: count]} = bounds, _from, _tokens) do
    cond do
      not is_nil(bounds.finish) ->
        {:error, :no_dates}

      # `every week 3 times` is how often in one, and `every day at 9am 3 times` is three days.
      not bounds.timed? and plain?(repeats) ->
        {:error, {:unexpected, Integer.to_string(count)}}

      true ->
        {:ok, {:count, count}}
    end
  end

  defp bound(_repeats, bounds, from, tokens) do
    finish = earliest(bounds.finish, Lasting.last_day(from, bounds.length))
    year = find_year(tokens)

    cond do
      not is_nil(finish) and finish.year > @last_year -> {:error, :too_many_days}
      not is_nil(finish) -> {:ok, {:until, finish}}
      is_nil(year) -> {:ok, {:count, @default_count}}
      year > @last_year -> {:error, :too_many_days}
      true -> {:ok, {:until, %Date{year: year, month: 12, day: 31}}}
    end
  end

  # `every day`, and neither `every 2 days` nor `every Monday`.
  defp plain?(repeats) do
    Map.keys(repeats) == [:freq]
  end

  defp earliest(nil, date) do
    date
  end

  defp earliest(date, nil) do
    date
  end

  defp earliest(date, other) do
    Enum.min([date, other], Date)
  end

  defp start_date(tokens) do
    year = find_year(tokens)

    if not is_nil(year) do
      %Date{year: year, month: 1, day: 1}
    end
  end

  # A four-digit number is a year. A one- or two-digit one is a day of the
  # month — `Friday the 13th`.
  #
  # The year is also looked for inside a date, because the scanner claims one
  # before this ever sees it: `in June 2026` arrives as a single temporal token
  # and not as the word `June` beside the number `2026`. Reading only bare
  # numbers meant the year of `every Monday in June 2026` was silently dropped
  # along with its month, and the phrase answered from today.
  defp find_year(tokens) do
    Enum.find_value(tokens, fn token ->
      cond do
        token.kind == :number and is_integer(token.value) and token.value > 1900 ->
          token.value

        token.kind == :temporal and is_map(token.value) ->
          Map.get(token.value, :year)

        true ->
          nil
      end
    end)
  end

  @doc """
  Materialises a recurrence into the dates it names.

  ### Arguments

  * `rule` is a `t:rule/0`: a map, or `{:holiday, holiday, interval, bound}`
    for a day with a name, whose date no such rule can give. `{:moved, rule, away}`
    has the days of either, each so many days later, `{:several, rules}` those of
    more than one, `{:in_months, rule, months}` those in some months, and
    `{:stretch, rule, last}` all from each to another day.

  * `from` is the date to start searching at.

  ### Returns

  * `{:ok, interval_set}` on success.

  * `{:error, :no_dates}` when the rule ends before its first date.

  * `{:error, :too_many_days}` when it has more dates than can be listed.

  * `{:error, reason}` when the rule cannot be read.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> rule = %{freq: :week, byday: [{nil, 5}], count: 2}
      iex> {:ok, fridays} = Reckon.Temporal.Recurrence.occurrences(rule, ~D[2026-06-01])
      iex> Reckon.Value.format(fridays, locale: english)
      {:ok, "Jun 5, 2026, Jun 12, 2026"}

  """
  @spec occurrences(rule() | tuple(), Date.t()) :: {:ok, Tempo.t()} | {:error, term()}
  def occurrences(rule, %Date{} = from)
      when is_tuple(rule) and elem(rule, 0) in [:moved, :several, :stretch, :in_months] do
    Occurrences.set(rule, from)
  end

  def occurrences({:holiday, _holiday, _interval, _bound} = rule, %Date{} = from) do
    HolidayRepeats.days(rule, from)
  end

  def occurrences(rule, %Date{} = from) do
    with {:ok, start} <- Tempo.from_elixir(from),
         {:ok, rule} <- until(rule),
         {:ok, recurrence} <- Tempo.RRule.from_rule(rule, from: start) do
      recurrence
      |> Tempo.to_interval()
      |> listed()
    end
  end

  defp until(%{until: date} = rule) do
    with {:ok, until} <- Tempo.from_elixir(date) do
      {:ok, %{rule | until: until}}
    end
  end

  defp until(rule) do
    {:ok, rule}
  end

  defp listed({:ok, %Tempo{form: {:all, []}}}) do
    {:error, :no_dates}
  end

  defp listed({:error, %Tempo.ConversionError{reason: :too_many_values}}) do
    {:error, :too_many_days}
  end

  defp listed(result) do
    result
  end
end
