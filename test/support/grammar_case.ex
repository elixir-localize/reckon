defmodule Reckon.GrammarCase do
  @moduledoc """
  What `Reckon.Grammar` says of a line, against what Reckon makes of it.

  Each function returns what is wrong, so that a failure lists every phrase and
  not the first alone.

  """

  alias Reckon.{Grammar, Parser, Reference, Sheet, Tags, Tokenizer, Tree}

  # A Sunday in the last week of a year, a leap day, the last evening of a month
  # the first moment of a quarter, and a day between the two of `du 3 au 5`.
  # `June 1 to 5, 2027` has half a date before a whole one, and `Saturday, June 5`
  # a day that a name does not have beside it.
  @half_dates [:days_of_one_month, :nights_between, :named_day, :short_weekday_and_date]

  @clocks [
    ~U[2026-12-27 12:00:00Z],
    ~U[2028-02-29 09:30:00Z],
    ~U[2027-03-31 23:10:00Z],
    ~U[2027-07-01 00:00:00Z],
    ~U[2027-08-04 10:00:00Z]
  ]

  # What another English says is something else: the dollar is its own, the day of a
  # date in figures comes first, the week begins on Monday, and a season is of the
  # hemisphere.
  @regional [
    :money,
    :numeric_date,
    :end_of_every_week,
    :start_of_every_week,
    :solstices,
    :solstices_in_year,
    :days_until_solstice,
    :sunset_on_solstice,
    :days_between_solstices,
    :every_solstice
  ]

  # What the sheets of a few rules declare on the lines before the one read.
  @declared %{
    "price" => {:number, 12},
    "Preis" => {:number, 12},
    "prix" => {:number, 12},
    "precio" => {:number, 12},
    "prezzo" => {:number, 12},
    "価格" => {:number, 12},
    "total" => {:money, :EUR, 80},
    "Summe" => {:money, :EUR, 80},
    "totale" => {:money, :EUR, 80},
    "合計" => {:money, :EUR, 80},
    "budget" => {:money, :EUR, 80},
    "Budget" => {:money, :EUR, 80},
    "presupuesto" => {:money, :EUR, 80},
    "予算" => {:money, :EUR, 80},
    "launch" => {:date, 2027, 6, 5},
    "Start" => {:date, 2027, 6, 5},
    "départ" => {:date, 2027, 6, 5},
    "salida" => {:date, 2027, 6, 5},
    "partenza" => {:date, 2027, 6, 5},
    "開始" => {:date, 2027, 6, 5},
    "meeting" => {:clock, 64_800},
    "Treffen" => {:clock, 64_800},
    "réunion" => {:clock, 64_800},
    "reunión" => {:clock, 64_800},
    "riunione" => {:clock, 64_800},
    "会議" => {:clock, 64_800},
    "arrival" => :now,
    "Ankunft" => :now,
    "arrivée" => :now,
    "llegada" => :now,
    "arrivo" => :now,
    "到着" => :now,
    "VAT" => {:percent, 20},
    "MwSt" => {:percent, 20},
    "TVA" => {:percent, 20},
    "IVA" => {:percent, 20},
    "消費税" => {:percent, 20}
  }

  @unit_seconds %{"minute" => 60, "hour" => 3600, "day" => 86_400}

  # The answers that are stated here, since no arithmetic gives them.
  @totals %{sum: 90, average: 30, median: 20, count: 3, minimum: 10, maximum: 60}

  # Astro is tested against Skyfield, so the sky is as it says. What is checked is
  # that it was asked for the right event, on the right day, in the right place.
  @tokyo {139.6917, 35.6895}
  # The angle of each phase, and how long after the moment it is asked of it can
  # be. From one to the next is thirty days at the most.
  @month 30 * 86_400
  @phases %{
    next_new_moon: {0, 0, @month},
    next_waxing_crescent: {45, 0, @month},
    next_first_quarter: {90, 0, @month},
    next_waxing_gibbous: {135, 0, @month},
    next_full_moon: {180, 0, @month},
    next_waning_gibbous: {225, 0, @month},
    next_last_quarter: {270, 0, @month},
    next_waning_crescent: {315, 0, @month},
    last_full_moon: {180, -@month, 0},
    last_new_moon: {0, -@month, 0}
  }

  # When the sun is at each, by the month and the day of it that it is on in any year of
  # now, or on the day before it or after it.
  @seasons %{
    next_march_equinox: [{3, 20}],
    next_june_solstice: [{6, 21}],
    next_september_equinox: [{9, 23}],
    next_december_solstice: [{12, 21}],
    next_solstice: [{6, 21}, {12, 21}],
    next_equinox: [{3, 20}, {9, 23}],
    last_solstice: [{6, 21}, {12, 21}],
    last_equinox: [{3, 20}, {9, 23}]
  }

  @around_periods %{
    en: {"every Monday in *", "days until *"},
    de: {"jeden Montag im *", "Tage bis *"},
    fr: {"tous les lundis de *", "jours jusqu'à *"},
    es: {"todos los lunes de *", "días hasta *"},
    it: {"tutti i lunedì di *", "giorni fino a *"},
    ja: {"*の毎週月曜日", "*まで何日"}
  }

  # The first is a repeat inside the period, and the others say something of it.
  @with_periods %{
    en:
      {"first Monday of *",
       ["workdays in *", "days in *", "last day of *", "* + 1 week", "how many Mondays in *"] ++
         ["3 days after *", "* to June 5, 2030", "weeks in *", "€20 per day in *", "days since *"]},
    de:
      {"erster Montag im *",
       ["Arbeitstage im *", "Tage im *", "letzter Tag *", "* + 1 Woche"] ++
         ["wie viele Montage im *", "3 Tage nach *", "Tage seit *"]},
    fr:
      {"premier lundi de *",
       ["jours ouvrables en *", "jours en *", "dernier jour de *", "* + 1 semaine"] ++
         ["combien de lundis en *", "3 jours après *", "jours depuis *"]},
    es:
      {"primer lunes de *",
       ["días laborables en *", "días en *", "último día de *", "* + 1 semana"] ++
         ["cuántos lunes en *", "3 días después de *", "días desde *"]},
    it:
      {"primo lunedì di *",
       ["giorni lavorativi in *", "giorni in *", "ultimo giorno di *", "* + 1 settimana"] ++
         ["quanti lunedì in *", "3 giorni dopo *", "giorni da *"]},
    ja: {"*の最初の月曜日", ["*の営業日", "*の日数", "*の最終日", "* + 1週間", "*の月曜日は何回", "*の3日後", "*から何日"]}
  }

  # The first is the Monday after the day, and the others say something of it. The
  # `9h le` of French is left out: nine hours of work on a day is as usual.
  @with_days %{
    en:
      {"first Monday after *",
       ["days until *", "days since *", "3 days after *", "2 weeks before *", "* + 1 month"] ++
         ["workdays until *", "every Monday until *", "every day from *"] ++
         ["every 2 weeks starting *", "what day of the week is *", "week of *", "9am on *"] ++
         ["€20 per day until *", "is * a workday"]},
    de:
      {"erster Montag nach *",
       ["Tage bis *", "Tage seit *", "3 Tage nach *", "2 Wochen vor *", "* + 1 Monat"] ++
         ["Arbeitstage bis *", "jeden Montag bis *", "jeden Tag ab *", "9 Uhr am *"] ++
         ["welcher Wochentag ist *", "20 € pro Tag bis *", "ist * ein Arbeitstag"]},
    fr:
      {"premier lundi après *",
       ["jours jusqu'au *", "jours depuis *", "3 jours après *", "2 semaines avant *"] ++
         ["* + 1 mois", "tous les lundis jusqu'au *", "tous les jours à partir du *"] ++
         ["quel jour de la semaine *", "20 € par jour jusqu'au *", "* est-il un jour ouvrable"]},
    es:
      {"primer lunes después de *",
       ["días hasta *", "días desde *", "3 días después de *", "2 semanas antes de *"] ++
         ["* + 1 mes", "todos los lunes hasta *", "todos los días desde *"] ++
         ["qué día de la semana es *", "20 € al día hasta *", "es * un día laborable"]},
    it:
      {"primo lunedì dopo il *",
       ["giorni fino al *", "giorni dal *", "3 giorni dopo il *", "2 settimane prima del *"] ++
         ["* + 1 mese", "tutti i lunedì fino al *", "tutti i giorni a partire dal *"] ++
         ["che giorno della settimana è il *", "20 € al giorno fino al *"] ++
         ["il * è un giorno lavorativo"]},
    ja:
      {"*以降の最初の月曜日",
       ["*まで何日", "*から何日", "*の3日後", "*の2週間前", "* + 1か月", "*まで毎週月曜日"] ++
         ["*から毎日", "*は何曜日", "*の午前9時", "1日20ユーロ *まで", "*は営業日ですか"]}
  }

  @shares_of_days 4

  # A day beside a repeat that no word joins to it, which is used or refused.
  @beside_a_repeat %{
    en: ["* every Monday", "every Monday *"],
    de: ["* jeden Montag", "jeden Montag *"],
    fr: ["* tous les lundis", "tous les lundis *"],
    es: ["* cada lunes", "cada lunes *"],
    it: ["* ogni lunedì", "ogni lunedì *"],
    ja: ["*毎週月曜日", "毎週月曜日*"]
  }

  # What has a word before the day already, after which another says nothing: `9am
  # on by the 15th`.
  @placed_already %{
    en: ~r/^(?:at|on|by|due|rent|before)\b/iu,
    de: ~r/^(?:am|bis|der|zum|Miete)\b/iu,
    fr: ~r/^(?:au|avant|loyer|d'ici)\b/iu,
    es: ~r/^(?:al|antes|alquiler|para)\b/iu,
    it: ~r/^(?:al|alle|entro|affitto|prima|il|a)\b/iu,
    ja: ~r/(?:に|まで|から)$/u
  }

  # `im um 1955` is no German, and neither `in l'anno prossimo` nor `in verso il 1955`
  # Italian.
  @joined_already ~r/^(?:um \d|verso il |l'anno )/

  @in_already ~r/^(?:in|im|en|au|a|nel|verso il)\s|に$/u

  # What takes a day that has been.
  @not_ahead ~r/since|seit|depuis|desde \*|giorni dal? |から何日/u

  # A rate in a period is not one for all of it.
  @with_a_rate ~r/€|ユーロ/u

  # Years that are long ago or not exact, as Tempo writes them.
  @years %{
    {:decade, 1990} => "199XY",
    {:year, 0} => "0Y",
    {:year, -599} => "-599Y",
    {:approximate, {:year, 1955}} => "1955Y~"
  }

  @doc """
  The phrases whose tree is not that of their rule.

  """
  @spec wrong_trees(atom(), atom()) :: [tuple()]
  def wrong_trees(section, locale) do
    now = hd(@clocks)

    for {rule, slots, phrases} <- cells(section, locale),
        phrase <- phrases,
        tree = Grammar.tree(rule, slots, Tags.language(locale)),
        read = read(phrase, locale, now),
        read != tree or not valid?(rule, tree) do
      {rule.name, phrase, read: read, expected: tree}
    end
  end

  @doc """
  The phrases whose answer is not the one that `Reckon.Reference` works out.

  """
  @spec wrong_answers(atom(), atom()) :: [tuple()]
  def wrong_answers(section, locale) do
    for {rule, slots, [phrase | _others]} <- cells(section, locale),
        now <- @clocks,
        tree = Grammar.tree(rule, slots, Tags.language(locale)),
        line = line(phrase, locale, now),
        not right?(rule.name, slots, tree, line, %{now: now, locale: locale}) do
      {rule.name, phrase, now, line.formatted || line.error}
    end
  end

  @doc """
  The phrases whose tree has another answer than their line.

  """
  @spec wrong_evaluations(atom(), atom()) :: [tuple()]
  def wrong_evaluations(section, locale) do
    for {rule, _slots, [phrase | _others]} <- cells(section, locale),
        not String.contains?(phrase, "\n"),
        now <- Enum.take(@clocks, 2),
        line = line(phrase, locale, now),
        not is_nil(line.tree),
        answer = Reckon.evaluate(line.tree, locale: locale, reference_datetime: now),
        answer != {:ok, line.formatted} do
      {rule.name, phrase, line: line.formatted, tree: answer}
    end
  end

  @doc """
  The phrases that a mark, a label or a capital makes something else of.

  """
  @spec wrong_variants(atom(), atom()) :: [tuple()]
  def wrong_variants(section, locale) do
    now = hd(@clocks)

    for {rule, slots, [phrase | _others]} <- cells(section, locale),
        not String.contains?(phrase, "\n"),
        tree = Grammar.tree(rule, slots, Tags.language(locale)),
        variant <- variants(phrase),
        read = read(variant, locale, now),
        read != tree do
      {rule.name, variant, read: read, expected: tree}
    end
  end

  # The reader's own time zone says nothing of a line that names a place, so the answer to
  # one is the same wherever it is read. The rule of a sunset once took the sunrise of
  # `from sunrise to sunset in Berlin` from where the reader was.
  @spec wrong_places(atom(), atom()) :: [tuple()]
  def wrong_places(section, locale) do
    now = hd(@clocks)

    for {rule, slots, phrases} <- cells(section, locale),
        phrase <- phrases,
        tree = Grammar.tree(rule, slots, Tags.language(locale)),
        named?(tree),
        zone <- ["Australia/Sydney", "America/Los_Angeles"],
        there = answer_in(phrase, locale, now, zone),
        here = answer_in(phrase, locale, now, nil),
        there != here do
      {rule.name, phrase, zone: zone, read: there, expected: here}
    end
  end

  defp named?({:sky, _event, _day, place}) do
    not is_nil(place)
  end

  defp named?({:in_zone, _value, _zone}) do
    true
  end

  defp named?({:zone, _zone}) do
    true
  end

  defp named?(tree) when is_tuple(tree) do
    tree
    |> Tuple.to_list()
    |> Enum.any?(&named?/1)
  end

  defp named?([_ | _] = trees) do
    Enum.any?(trees, &named?/1)
  end

  defp named?(_leaf) do
    false
  end

  defp answer_in(phrase, locale, now, zone) do
    sheet = Sheet.new(phrase, locale: locale, zone: zone, reference_datetime: now)
    line = List.last(sheet.lines)

    {line.formatted, line.error}
  end

  # What is added to a phrase has to change what it says, or have it refused: a
  # tree without it is an answer to something else.
  @spec wrong_additions(atom(), atom()) :: [tuple()]
  def wrong_additions(section, locale) do
    now = hd(@clocks)

    for {rule, slots, [phrase | _others]} <- cells(section, locale),
        not String.contains?(phrase, "\n"),
        tree = Grammar.tree(rule, slots, Tags.language(locale)),
        tree != :refused,
        addition <- [" * 2", " + 10%", " - 3", " + €7", " / (2 + 1)" | plus_five(locale)],
        read(phrase <> addition, locale, now) == tree do
      {rule.name, phrase <> addition, read: tree}
    end
  end

  defp plus_five(locale) do
    Map.fetch!(
      %{
        en: [" plus 5"],
        de: [" plus 5"],
        fr: [" plus 5"],
        es: [" más 5"],
        it: [" più 5"],
        ja: []
      },
      locale
    )
  end

  # What a rule says of numbers it says of money and of measures: the phrase with
  # them in place of its numbers has the same tree with them in it, or is refused.
  @spec wrong_kinds(atom(), atom()) :: [tuple()]
  def wrong_kinds(section, locale) do
    now = hd(@clocks)

    for {rule, slots, phrases} <- cells(section, locale),
        phrase <- phrases,
        not String.contains?(phrase, "\n"),
        tree = Grammar.tree(rule, slots, Tags.language(locale)),
        tree != :refused,
        kind <- [:money, :length],
        {of_kind, factorial} = with_kind(phrase, tree, kind, locale),
        expected = said_loudly(factorial),
        of_kind != phrase,
        line = line(of_kind, locale, now),
        not is_nil(line.formatted) and line.tree != expected do
      {rule.name, of_kind, read: line.tree, expected: expected}
    end
  end

  # `€5!` and `(€2 + €1)!` have no factorial, and are euros said loudly.
  defp said_loudly({:factorial, {kind, _code, _amount} = value})
       when kind in [:money, :quantity] do
    value
  end

  defp said_loudly({:factorial, {:add, {kind, _, _}, _right} = sum})
       when kind in [:money, :quantity] do
    sum
  end

  defp said_loudly(tree) do
    tree
  end

  defp with_kind(phrase, tree, kind, locale) do
    tree
    |> whole_numbers()
    |> Enum.uniq()
    |> Enum.reduce({phrase, tree}, fn number, {phrase, tree} ->
      pattern = alone(number, locale)

      if phrase =~ pattern do
        {Regex.replace(pattern, phrase, said_of(kind, number, locale)),
         of_kind(tree, number, kind)}
      else
        {phrase, tree}
      end
    end)
  end

  # A period beside another phrase: `last day of` it and `days in` it have its
  # tree, and inside a repeat and a countdown `every Monday in` it has the days of
  # it, and `days until` it has its tree, or the line is refused. What the period
  # is read as beside another phrase is where a part of it is most easily lost.
  @spec wrong_periods(atom(), atom()) :: [tuple()]
  def wrong_periods(section, locale) do
    now = hd(@clocks)
    language = Tags.language(locale)
    {repeat, countdown} = Map.fetch!(@around_periods, language)
    {ordinal, frames} = Map.fetch!(@with_periods, language)
    holding = Enum.map(frames, &{&1, :holds})

    for {rule, slots, phrases} <- cells(section, locale),
        phrase <- phrases,
        not String.contains?(phrase, "\n"),
        tree = Grammar.tree(rule, slots, Tags.language(locale)),
        period?(tree),
        {:days, first, last} <- [Reference.value(tree, %{now: now, locale: locale})],
        first != last,
        not (phrase =~ @joined_already),
        {frame, law} <- [{repeat, :through}, {ordinal, :first}, {countdown, :until} | holding],
        said = String.replace(frame, "*", phrase),
        line = line(said, locale, now),
        wrong_period?({frame, law, phrase}, line, tree, {first, last}, DateTime.to_date(now)) do
      {rule.name, said, read: line.tree, days: {first, last}}
    end
  end

  # The other phrases are many, so they are dealt out to this many tests.
  @spec shares_of_days() :: Range.t()
  def shares_of_days do
    0..(@shares_of_days - 1)
  end

  # A single day beside another phrase, which has the day in its tree or is
  # refused.
  @spec wrong_days(atom(), atom()) :: [tuple()]
  def wrong_days(section, locale) do
    Enum.flat_map(shares_of_days(), &wrong_days(section, locale, &1))
  end

  @spec wrong_days(atom(), atom(), non_neg_integer()) :: [tuple()]
  def wrong_days(section, locale, share) do
    now = hd(@clocks)
    language = Tags.language(locale)
    beside = share_of(beside_days(language), share)
    placed = Map.fetch!(@placed_already, language)

    for {rule, slots, phrases} <- cells(section, locale),
        phrase <- phrases,
        not String.contains?(phrase, "\n") and not (phrase =~ placed),
        tree = Grammar.tree(rule, slots, language),
        day?(tree),
        {:days, day, last} <- [Reference.value(tree, %{now: now, locale: locale})],
        day == last,
        {frame, law} <- beside,
        said = String.replace(frame, "*", phrase),
        line = line(said, locale, now),
        wrong_day?({frame, law}, line, tree, {day, DateTime.to_date(now)}, language) do
      {rule.name, said, read: line.tree, day: day}
    end
  end

  defp beside_days(language) do
    {monday, frames} = Map.fetch!(@with_days, language)

    [{monday, :monday_after} | Enum.map(frames, &{&1, :holds})] ++
      Enum.map(Map.fetch!(@beside_a_repeat, language), &{&1, :beside})
  end

  defp share_of(phrases, share) do
    phrases
    |> Enum.drop(share)
    |> Enum.take_every(@shares_of_days)
  end

  # A plain day ahead is answered in every phrase but the ones that are always
  # refused, so that a usual line is not lost to a refusal.
  defp wrong_day?({_frame, :beside}, %{formatted: nil}, _tree, _days, _language) do
    false
  end

  defp wrong_day?({frame, _law}, %{formatted: nil}, tree, {day, today}, _language) do
    plain?(tree) and Date.diff(day, today) > 7 and not (frame =~ @not_ahead)
  end

  defp wrong_day?({_frame, law}, line, tree, {day, _today}, language) do
    not of_day?(law, line.tree, tree, day, language)
  end

  defp plain?({:day, _which, _day}) do
    true
  end

  defp plain?({:date, _year, _month, _day}) do
    true
  end

  defp plain?(_tree) do
    false
  end

  defp day?(tree) when is_tuple(tree) do
    elem(tree, 0) in [:date, :weekday, :named_day, :relative, :nth, :weekday_in, :day]
  end

  defp day?(_tree) do
    false
  end

  # `以降` has the day itself as well.
  defp of_day?(:monday_after, read, tree, day, language) do
    first =
      if language == :ja do
        0
      else
        1
      end

    holds?(read, tree) or
      Enum.any?(coming(day), fn day ->
        monday = Date.add(day, first + Integer.mod(1 - Date.day_of_week(day) - first, 7))

        read == {:date, monday.year, monday.month, monday.day}
      end)
  end

  # `every Monday Friday` is both days, and `every Monday the 15th` each Monday
  # that is one. `jeden Montag morgen` is its morning.
  defp of_day?(:beside, {:repeat, _step, parts, stated} = read, tree, day, _language) do
    holds?(read, tree) or Enum.any?(coming(day), &holds?(read, &1)) or
      elem(tree, 0) == :weekday or its_week?(parts, stated, day) or
      Keyword.has_key?(stated, :part) or
      (parts[:days] == [day.day] and is_nil(parts[:months]))
  end

  defp of_day?(:beside, read, tree, day, _language) do
    holds?(read, tree) or holds?(read, day)
  end

  # `every 2 weeks starting Monday` is on Mondays, from the coming one.
  defp of_day?(:holds, {:repeat, _step, [weekdays: [{nil, weekday}]], []}, tree, day, _language) do
    elem(tree, 0) == :weekday and weekday == Date.day_of_week(day)
  end

  # `every Monday until Friday` is all of the days from the one to the other.
  defp of_day?(
         :holds,
         {:repeat, {1, "week"}, [weekdays: weekdays], []},
         {:weekday, _, last},
         _,
         _
       ) do
    weekdays == for(weekday <- 1..last, do: {nil, weekday})
  end

  defp of_day?(:holds, read, tree, day, _language) do
    holds?(read, tree) or Enum.any?(coming(day), &holds?(read, &1))
  end

  # `every Monday Monday of next week` is that Monday.
  defp its_week?(parts, stated, day) do
    parts[:weekdays] == [{nil, Date.day_of_week(day)}] and
      match?(
        [{:from, first}, {:until, last}] when is_struct(first, Date) and is_struct(last, Date),
        stated
      ) and
      day in Date.range(stated[:from], stated[:until])
  end

  # A day with no year is the nearest alone, and the coming one in a repeat.
  defp coming(day) do
    [day, Date.shift(day, year: 1)]
  end

  # A whole month, quarter or year ahead is answered in every phrase, unless it
  # has a word before it already: `days in in January`.
  defp wrong_period?({frame, _law, phrase}, %{formatted: nil}, tree, {first, _last}, today) do
    whole?(tree) and Date.after?(first, today) and
      not (frame =~ @not_ahead or frame =~ @with_a_rate or phrase =~ @in_already)
  end

  defp wrong_period?({frame, law, phrase}, line, tree, days, today) do
    not (seconds?(phrase) and frame =~ "+") and not all_of?(law, line.tree, tree, days, today)
  end

  # `1990s + 1 week` is a sum of seconds, where `the 1990s` are years.
  defp seconds?(phrase) do
    phrase =~ ~r/^\d+s$/
  end

  defp whole?({:month, _year, _month}) do
    true
  end

  # `the first quarter + 1 week` is no sum of days, where `Q1 2027` begins on one.
  defp whole?({:quarter, year, _quarter}) do
    is_integer(year)
  end

  defp whole?({:year, _year}) do
    true
  end

  defp whole?({:relative, part, _offset}) when part in [:month, :quarter, :year] do
    true
  end

  defp whole?(_tree) do
    false
  end

  defp all_of?(:through, read, tree, {first, last}, today) do
    through?(read, tree, first, last, today)
  end

  defp all_of?(:first, {:nth, 1, {:weekday, 1}, read}, tree, _days, _today) do
    read == tree
  end

  defp all_of?(:first, read, tree, days, today) do
    all_of?(:through, read, tree, days, today)
  end

  defp all_of?(:until, read, tree, _days, _today) do
    read == {:until, "day", tree}
  end

  defp all_of?(:holds, read, tree, _days, _today) do
    holds?(read, tree)
  end

  # The last day of a year is the last of its December.
  defp holds?({:nth, -1, :day, {:month, year, 12}}, {:year, year}) do
    true
  end

  defp holds?(tree, tree) do
    true
  end

  defp holds?(%Date{}, _tree) do
    false
  end

  defp holds?(read, tree) when is_tuple(read) do
    read
    |> Tuple.to_list()
    |> holds?(tree)
  end

  defp holds?(read, tree) when is_list(read) do
    Enum.any?(read, &holds?(&1, tree))
  end

  defp holds?(_read, _tree) do
    false
  end

  # `週末の毎日` is every weekend.
  defp period?({:relative, :weekend, 0}) do
    false
  end

  defp period?(tree) when is_tuple(tree) do
    elem(tree, 0) in [
      :month,
      :quarter,
      :half,
      :year,
      :decade,
      :approximate,
      :relative,
      :nth,
      :stretch,
      :week_of
    ]
  end

  defp period?(_tree) do
    false
  end

  defp through?(_read, {:stretch, _part, _period}, _first, _last, _today) do
    false
  end

  defp through?({:repeat, {1, _unit}, which, bounds}, _tree, first, last, today) do
    case {Keyword.get(which, :months), Keyword.take(bounds, [:from, :until])} do
      {nil, [from: from, until: until]} -> same_days?({from, until}, {first, last}, today)
      {[month], []} -> month == first.month and last == Date.end_of_month(first)
      {[month], [from: from, until: _]} -> month == first.month and from.year == first.year
      _no_bounds -> false
    end
  end

  defp through?(_read, _tree, _first, _last, _today) do
    false
  end

  # A quarter with no year is the nearest alone, and in a repeat what is left of
  # this one or the coming one.
  defp same_days?({from, until}, {first, last}, today) do
    {from, until} == {first, last} or
      ({from, until} == {today, last} and not Date.before?(today, first)) or
      {from, until} == {Date.shift(first, year: 1), Date.shift(last, year: 1)}
  end

  # Not a part of another number, and with nothing counted or measured after it.
  defp alone(number, :ja) do
    ~r/(?<![\d.,:\/€-])(?<!分の)#{number}(?![\d:%]|[.,\/]\d|\s?(?:ユーロ|時|分|日|月|年|人|個|km|キロ|泊))/u
  end

  defp alone(number, _locale) do
    ~r/(?<![\d.,:\/€$£¥-])#{number}(?![\d:]|[.,\/]\d|\s?%|\s?[€\p{L}])/u
  end

  defp said_of(:length, number, _locale) do
    "#{number} km"
  end

  defp said_of(:money, number, locale) when locale in [:en, :"en-GB", :"en-AU"] do
    "€#{number}"
  end

  defp said_of(:money, number, :ja) do
    "#{number}ユーロ"
  end

  defp said_of(:money, number, _locale) do
    "#{number} €"
  end

  # The unit after a power may be of all of it, `5^2 km`, so only a root is asked
  # about here.
  defp whole_numbers({:pow, value, {:number, 0.5}}) do
    whole_numbers(value)
  end

  defp whole_numbers({:pow, _value, _power}) do
    []
  end

  defp whole_numbers({:number, number}) when is_integer(number) do
    [number]
  end

  defp whole_numbers(tree) when is_tuple(tree) do
    tree
    |> Tuple.to_list()
    |> whole_numbers()
  end

  defp whole_numbers(trees) when is_list(trees) do
    Enum.flat_map(trees, &whole_numbers/1)
  end

  defp whole_numbers(_tree) do
    []
  end

  defp of_kind({:number, number}, number, :money) do
    {:money, :EUR, number}
  end

  defp of_kind({:number, number}, number, :length) do
    {:quantity, number, "kilometer"}
  end

  defp of_kind(tree, number, kind) when is_tuple(tree) do
    tree
    |> Tuple.to_list()
    |> of_kind(number, kind)
    |> List.to_tuple()
  end

  defp of_kind(trees, number, kind) when is_list(trees) do
    Enum.map(trees, &of_kind(&1, number, kind))
  end

  defp of_kind(tree, _number, _kind) do
    tree
  end

  # A name reads as its value does: a phrase says the same with a name for its
  # amount or its date.
  @spec wrong_names(atom(), atom()) :: [tuple()]
  def wrong_names(section, locale) do
    now = hd(@clocks)

    for {rule, slots, [phrase | _others]} <- cells(section, locale),
        not String.contains?(phrase, "\n"),
        rule.name not in @half_dates,
        Grammar.tree(rule, slots, Tags.language(locale)) != :refused,
        {value, named} <- named(phrase, locale),
        said = line(phrase, locale, now),
        by_name = line("#{name(locale)} = #{value}\n#{named}", locale, now),
        by_name.formatted != said.formatted do
      {rule.name, named, answer: by_name.formatted || by_name.error, expected: said.formatted}
    end
  end

  # The first amount, date, time and length of a phrase, and the phrase without each.
  defp named(phrase, locale) do
    for pattern <- [amount(locale), date(locale), time(locale), length_of_time(locale)],
        [value] <- [Regex.run(pattern, phrase)],
        value != phrase do
      {value, String.replace(phrase, value, name(locale), global: false)}
    end
  end

  defp name(:ja) do
    "予算"
  end

  defp name(_locale) do
    "budget"
  end

  defp amount(locale) when locale in [:en, :ja] do
    ~r/(?<![-−\p{L}])€\d+(?:,\d{3})*(?:\.\d+)?(?!\d|,\d)/u
  end

  defp amount(_locale) do
    ~r/(?<![-−\d.,])(?:\d{1,3}(?:[.\s]\d{3})+|\d+)(?:,\d+)? ?€/u
  end

  # `3時半` and `9 Uhr abends` have the rest of the time after the hour.
  defp time(:en) do
    ~r/(?<![\d:])\d{1,2}(?::\d\d)? ?(?:am|pm)\b/
  end

  defp time(:de) do
    ~r/(?<![\d:])\d{1,2}(?::\d\d)? Uhr\b(?! abends)/
  end

  defp time(:fr) do
    ~r/(?<![\d:])\d{1,2}h(?:\d\d)?\b/
  end

  defp time(:es) do
    ~r/(?<![\d:])\d{1,2}:\d\d(?![\d:])/
  end

  defp time(:it) do
    time(:es)
  end

  defp time(:ja) do
    ~r/(?<![\d:午前後])\d{1,2}時(?!間|半|\d|\p{Han}+分)(?!.*分前)/u
  end

  defp length_of_time(:en) do
    ~r/(?<![\d:.,])\d+ (?:hours?|minutes|days?|weeks?)\b/
  end

  defp length_of_time(:de) do
    ~r/(?<![\d:.,])\d+ (?:Stunden?|Minuten|Tagen?|Wochen?)\b/
  end

  defp length_of_time(:fr) do
    ~r/(?<![\d:.,])\d+ (?:heures?|minutes|jours?|semaines?)\b/
  end

  defp length_of_time(:es) do
    ~r/(?<![\d:.,])\d+ (?:horas?|minutos|días?|semanas?)\b/u
  end

  defp length_of_time(:it) do
    ~r/(?<![\d:.,])\d+ (?:or[ae]|minuti|giorn[oi]|settiman[ae])\b/u
  end

  defp length_of_time(:ja) do
    ~r/(?<![\d:.,])\d+(?:時間|分間|日間|週間)(?!半)/u
  end

  defp date(:en) do
    ~r/(?:January|March|May|June|December) \d{1,2}, \d{4}/
  end

  defp date(:de) do
    ~r/(?<!\d)\d{1,2}\. (?:Januar|März|Mai|Juni|Dezember) \d{4}/u
  end

  defp date(:fr) do
    ~r/(?<!\d)\d{1,2}(?:er)? (?:janvier|mars|mai|juin|décembre) \d{4}/u
  end

  defp date(:es) do
    ~r/(?<!\d)\d{1,2} de (?:enero|marzo|mayo|junio|diciembre) de \d{4}/u
  end

  defp date(:it) do
    ~r/(?<!\d)\d{1,2} (?:gennaio|marzo|maggio|giugno|dicembre) \d{4}/u
  end

  defp date(:ja) do
    ~r/\d{4}年\d{1,2}月\d{1,2}日/u
  end

  defp cells(section, locale) do
    for %{section: ^section} = rule <- Grammar.rules(),
        slots <- Grammar.cells(rule),
        phrases = Grammar.phrases(rule, slots, Tags.language(locale)),
        is_list(phrases),
        locale in Grammar.languages() or rule.name not in @regional do
      {rule, slots, phrases}
    end
  end

  defp variants(phrase) do
    [
      phrase <> ".",
      phrase <> "?",
      "Test: " <> phrase,
      phrase <> " // test",
      "  " <> phrase <> "  ",
      String.replace(phrase, " ", "\u00A0"),
      capitalized(phrase)
    ] ++ exclaimed(phrase)
  end

  # `5!` is a factorial, and `5!!` no other.
  defp exclaimed(phrase) do
    if phrase =~ ~r/[\d)!]$/ do
      []
    else
      [phrase <> "!"]
    end
  end

  defp capitalized(phrase) do
    {first, rest} = String.split_at(phrase, 1)

    String.upcase(first) <> rest
  end

  # A line that needs a rate of exchange has a tree and, with no rates, no
  # answer. The sheet keeps neither, so it is parsed here.
  defp read(phrase, locale, now) do
    case line(phrase, locale, now) do
      %{formatted: nil, error: {:no_exchange_rate, _from, _to}} -> parsed(phrase, locale, now)
      %{formatted: nil} -> :refused
      line -> line.tree
    end
  end

  defp parsed(phrase, locale, now) do
    today = DateTime.to_date(now)
    said = String.replace_suffix(phrase, " // test", "")
    locale = Tags.tag(locale)
    {:ok, tokens} = Tokenizer.tokenize(said, locale: locale)
    {:ok, tree} = Parser.parse(tokens, locale: locale, reference_date: today)

    tree
  end

  defp line(phrase, locale, now) do
    phrase
    |> Sheet.new(locale: locale, reference_datetime: now)
    |> Map.fetch!(:lines)
    |> List.last()
  end

  # A total has no tree, since it is of the lines above.
  defp valid?(%{name: :total}, nil) do
    true
  end

  defp valid?(_rule, tree) do
    tree == :refused or Tree.valid?(tree)
  end

  defp right?(_name, _slots, :refused, line, _context) do
    is_nil(line.formatted) and not is_nil(line.error)
  end

  defp right?(:money_in_currency, _slots, _tree, line, _context) do
    not is_nil(line.formatted) or match?({:no_exchange_rate, :EUR, :USD}, line.error)
  end

  defp right?(:total, %{kind: kind}, _tree, line, _context) do
    line.value == Map.fetch!(@totals, kind)
  end

  defp right?(_name, _slots, year, line, _context) when is_map_key(@years, year) do
    to_string(line.value) == Map.fetch!(@years, year)
  end

  # Less the length that was added, it is how long the sun is up.
  defp right?(name, slots, {:add, {:sky, :daylight, _day, _place} = sky, length}, line, context) do
    {:quantity, count, unit} = length
    {:length, 0, seconds} = Reference.canonical(line.value, context.locale)
    less = Localize.Duration.new_from_seconds(seconds - count * Map.fetch!(@unit_seconds, unit))

    right?(name, slots, sky, %{line | value: less}, context)
  end

  # The second is the first there is after the first.
  defp right?(_name, _slots, {:convert, {:span, from, to}, {:unit, "day"}}, line, context)
       when elem(from, 0) == :sky and elem(to, 0) == :sky do
    first = nearest_of(elem(from, 1), context.now)
    second = nearest_of(elem(to, 1), first)
    days = Date.diff(DateTime.to_date(second), DateTime.to_date(first))

    abs(line.value.value - days) <= 1
  end

  # On the day in the place that the moon is full.
  defp right?(_name, _slots, {:sky, event, {:sky, phase, nil, nil}, place}, line, context) do
    {_point, zone} = where(place)
    day = phase |> nearest_of(context.now) |> DateTime.shift_zone!(zone) |> DateTime.to_date()

    Enum.any?(-1..1, fn away ->
      {:ok, at} = in_the_sky(event, Date.add(day, away), place)

      (away == 0 or is_map_key(@seasons, phase)) and abs(DateTime.diff(line.value, at)) <= 60
    end)
  end

  # What the sun does on each of the days, each as on a day that is asked for alone.
  defp right?(
         _name,
         _slots,
         {:repeat, every, which, [{_when, {:sky, event, nil, place}}, {:zone, zone}]},
         line,
         context
       ) do
    there = %{context | now: now_in(place, context.now)}
    {:dates, days} = Reference.value({:repeat, every, which, [times: 6]}, there)
    {:dates, times, ^zone} = Reference.canonical(line.value, context.locale)

    # The first of them may be over by now.
    length(times) == 5 and
      Enum.any?([Enum.take(days, 5), Enum.drop(days, 1)], fn days ->
        days
        |> Enum.zip(times)
        |> Enum.all?(fn {day, time} -> in_the_sky_on?(event, day, place, time) end)
      end)
  end

  # The last of a year is less than a month before its end.
  defp right?(_name, _slots, {:sky, event, {:year, year}, nil}, line, _context)
       when event in [:last_full_moon, :last_new_moon] do
    {angle, _from, _until} = Map.fetch!(@phases, event)
    left = DateTime.diff(DateTime.new!(Date.new!(year + 1, 1, 1), ~T[00:00:00]), line.value.at)

    left in 0..@month and abs(Astro.lunar_phase_at(line.value.at) - angle) < 0.1
  end

  # From one time to the other.
  defp right?(_name, _slots, {:sky, event, {:date, year, month, day}, place}, line, context)
       when event in [:golden_hour, :morning_golden_hour] do
    {point, zone} = where(place)
    date = Date.new!(year, month, day)
    options = [time_zone: zone, solar_elevation: 84]

    {{:ok, from}, {:ok, to}} =
      if event == :golden_hour do
        {Astro.sunset(point, date, options), in_the_sky(:sunset, date, place)}
      else
        {in_the_sky(:sunrise, date, place), Astro.sunrise(point, date, options)}
      end

    {:dates, [{start, finish}], ^zone} = Reference.canonical(line.value, context.locale)

    near?(start, from) and near?(finish, to)
  end

  # From one to the other is the time between them, to the minute.
  defp right?(_name, _slots, {:span, {:sky, _, _, _} = from, to}, line, context) do
    {:sky, first, {:date, year, month, day}, place} = from
    {:sky, second, _same_day, _same_place} = to
    {:ok, start} = in_the_sky(first, Date.new!(year, month, day), place)
    {:ok, finish} = in_the_sky(second, Date.new!(year, month, day), place)
    {:length, 0, seconds} = Reference.canonical(line.value, context.locale)

    abs(DateTime.diff(finish, start) - seconds) <= 120
  end

  # The tree has the day that is so far from the first of the clocks.
  defp right?(:every_weekday_from_counted, slots, {:repeat, step, days, _from}, line, context) do
    {count, unit} = slots.length
    from = Date.shift(DateTime.to_date(context.now), [{unit, count}])

    right?(:counted, slots, {:repeat, step, days, [from: from]}, line, context)
  end

  # Two answers are each right, and more of them are two and those after them. Each day
  # is the next there is.
  defp right?(name, slots, {:together, one, another}, line, context) do
    case line.value do
      [first, second] ->
        right?(name, slots, next(one), %{line | value: first}, context) and
          right?(name, slots, next(another), %{line | value: second}, context)

      [first | [_, _ | _] = others] ->
        right?(name, slots, next(one), %{line | value: first}, context) and
          right?(name, slots, another, %{line | value: others}, context)

      _one_answer ->
        false
    end
  end

  # On another clock it is the same moment.
  defp right?(name, slots, {:convert, {:sky, event, _, _} = sky, {:zone, zone}}, line, context)
       when is_map_key(@seasons, event) do
    line.value.at.time_zone == zone and right?(name, slots, sky, line, context)
  end

  defp right?(name, slots, {:convert, {:sky, _, _, _} = sky, {:zone, zone}}, line, context) do
    line.value.time_zone == zone and right?(name, slots, sky, line, context)
  end

  # A length beside a time of the sky is taken off again, or put back, and what is left
  # has to be the time.
  defp right?(name, slots, {way, {:sky, _event, _day, _place} = sky, length}, line, context)
       when way in [:add, :sub] do
    {:quantity, count, unit} = length
    back = if way == :add, do: -count, else: count
    value = shift(line.value, back * Map.fetch!(@unit_seconds, unit))

    right?(name, slots, sky, %{line | value: value}, context)
  end

  # The time that is as far off as was answered has to be the time of the event, and the
  # next one. The moon is counted to in days.
  defp right?(_name, _slots, {:until, _unit, {:sky, event, nil, nil}}, line, context)
       when is_map_key(@seasons, event) do
    day = nearest_season(event, DateTime.to_date(context.now))

    abs(line.value.value - Date.diff(day, DateTime.to_date(context.now))) <= 1
  end

  defp right?(_name, _slots, {:until, _unit, {:sky, event, nil, nil}}, line, context) do
    {phase, 0, _later} = Map.fetch!(@phases, event)
    {:ok, at} = Astro.date_time_lunar_phase_at_or_after(context.now, phase)

    line.value.value == Date.diff(DateTime.to_date(at), DateTime.to_date(context.now))
  end

  defp right?(_name, _slots, {:until, _unit, {:sky, event, nil, place}}, line, context) do
    seconds = seconds(Reference.canonical(line.value, context.locale))
    at = DateTime.add(context.now, seconds)
    {_point, zone} = where(place)
    day = DateTime.to_date(DateTime.shift_zone!(at, zone))
    {:ok, sky} = in_the_sky(event, day, place)

    seconds in 0..90_000 and abs(DateTime.diff(at, sky)) <= 90
  end

  # Six in the evening there is as far off as was answered.
  defp right?(:how_long_until_time_there, _slots, {_until, _unit, there}, line, context) do
    {:in_zone, {:time, hour, 0, 0}, zone} = there
    {:length, 0, seconds} = Reference.canonical(line.value, context.locale)
    at = DateTime.shift_zone!(DateTime.add(context.now, seconds), zone)

    seconds in 0..86_400 and at.hour == hour and at.minute == 0
  end

  # On its side of now, and less than a day and a half away.
  defp right?(_name, _slots, {:sky, event, side, place}, line, context)
       when side in [:next, :last] do
    {_point, zone} = where(place)
    at = line.value.at
    {:ok, sky} = in_the_sky(event, DateTime.to_date(DateTime.shift_zone!(at, zone)), place)
    away = DateTime.diff(at, context.now)
    ahead = if side == :next, do: away, else: -away

    ahead in 0..129_600 and abs(DateTime.diff(at, sky)) <= 60
  end

  defp right?(_name, _slots, {:sky, event, nil, place}, line, context) when not is_nil(place) do
    {_point, zone} = where(place)

    {:ok, at} =
      in_the_sky(event, DateTime.to_date(DateTime.shift_zone!(context.now, zone)), place)

    abs(DateTime.diff(line.value, at)) <= 60
  end

  # A day that is counted from another is worked out as a sum is, and asked for as a date.
  # Today is the day it is in the place.
  defp right?(name, slots, {:sky, event, {way, _from, _length} = day, place}, line, context)
       when way in [:add, :sub] and not is_map_key(@phases, event) do
    there = Map.merge(context, %{now: now_in(place, context.now), names: @declared, lines: %{}})
    {:days, date, date} = Reference.value(day, there)

    tree = {:sky, event, {:date, date.year, date.month, date.day}, place}

    right?(name, slots, tree, line, context)
  end

  defp right?(_name, _slots, {:sky, :moon_phase, {:date, year, month, day}, _zone}, line, _) do
    phase = Astro.lunar_phase_at(DateTime.new!(Date.new!(year, month, day), ~T[12:00:00]))

    line.formatted =~ Astro.lunar_phase_emoji(phase)
  end

  # The sunset may be after midnight, and the length is given to the minute.
  defp right?(_name, _slots, {:sky, :daylight, {:date, year, month, day}, zone}, line, context) do
    date = Date.new!(year, month, day)
    {:ok, up} = Astro.sunrise(@tokyo, date, time_zone: zone)
    {:ok, down} = Astro.sunset(@tokyo, date, time_zone: zone)
    {:length, 0, seconds} = Reference.canonical(line.value, context.locale)

    abs(DateTime.diff(down, up) - seconds) <= 120
  end

  # A solstice is within a day of the same date in every year, so this asks Astro nothing.
  defp right?(_name, _slots, {:sky, event, _year, _zone} = tree, line, context)
       when is_map_key(@seasons, event) do
    day = nearest_season(event, DateTime.to_date(phase_from(tree, context)))

    abs(Date.diff(DateTime.to_date(line.value.at), day)) <= 1
  end

  # The moon is in the phase asked for, and is not in it again before.
  defp right?(_name, _slots, {:sky, event, _month, _zone} = tree, line, context)
       when is_map_key(@phases, event) do
    {phase, sooner, later} = Map.fetch!(@phases, event)
    start = phase_from(tree, context)
    seconds = DateTime.diff(line.value.at, start)
    off = abs(Astro.lunar_phase_at(line.value.at) - phase)

    min(off, 360 - off) < 0.1 and seconds >= sooner and seconds <= later
  end

  # The middle of a city is not in one place in every table.
  defp right?(_name, _slots, {:sky, event, {:date, year, month, day}, zone}, line, _context) do
    {:ok, at} = in_the_sky(event, Date.new!(year, month, day), zone)

    abs(DateTime.diff(line.value, at)) <= 60
  end

  defp right?(_name, _slots, tree, line, context) do
    context = Map.merge(context, %{names: @declared, lines: %{1 => {:number, 12}}})

    case Reference.value(tree, context) do
      :refused -> is_nil(line.formatted)
      expected -> answered?(expected, tree, line, context)
    end
  end

  defp near?(at, sky) do
    abs(NaiveDateTime.diff(at, DateTime.to_naive(sky))) <= 60
  end

  defp nearest_of(event, from) when is_map_key(@seasons, event) do
    event
    |> nearest_season(DateTime.to_date(from))
    |> DateTime.new!(~T[12:00:00])
  end

  defp nearest_of(event, from) do
    {phase, 0, _later} = Map.fetch!(@phases, event)
    {:ok, at} = Astro.date_time_lunar_phase_at_or_after(from, phase)

    at
  end

  defp seconds({:length, 0, seconds}) do
    seconds
  end

  defp seconds({:quantity, seconds, %{time: 1}}) do
    seconds
  end

  defp shift(%{at: at} = moment, seconds) do
    %{moment | at: DateTime.add(at, seconds)}
  end

  defp shift(at, seconds) do
    DateTime.add(at, seconds)
  end

  defp now_in(nil, now) do
    now
  end

  defp now_in(place, now) do
    {_point, zone} = where(place)

    DateTime.shift_zone!(now, zone)
  end

  @doc """
  The tree of one of several days, each of which is the next there is.

  """
  @spec next(tuple() | atom()) :: tuple() | atom()
  def next({:date, :nearest, month, day}) do
    {:date, :future, month, day}
  end

  def next({:holiday, :nearest, name}) do
    {:holiday, :future, name}
  end

  def next({way, day, length}) when way in [:add, :sub] do
    {way, next(day), length}
  end

  def next({:at, day, time}) do
    {:at, next(day), time}
  end

  def next({:in_zone, moment, zone}) do
    {:in_zone, next(moment), zone}
  end

  def next({:workdays, count, day}) do
    {:workdays, count, next(day)}
  end

  def next(day) do
    day
  end

  # Several answers are not one.
  defp answered?(_expected, _tree, %{value: [%Tempo{} | _more]}, _context) do
    false
  end

  defp answered?(expected, tree, line, context) do
    not is_nil(line.formatted) and unit?(tree, line.value) and
      Reference.same?(expected, Reference.canonical(line.value, context.locale))
  end

  defp nearest_season(event, from) do
    days =
      for year <- (from.year - 1)..(from.year + 1), {month, day} <- Map.fetch!(@seasons, event) do
        Date.new!(year, month, day)
      end

    if String.starts_with?(Atom.to_string(event), "last") do
      days |> Enum.filter(&(Date.compare(&1, from) != :gt)) |> List.last()
    else
      Enum.find(days, &(Date.compare(&1, from) != :lt))
    end
  end

  defp phase_from({:sky, _event, nil, _zone}, context) do
    context.now
  end

  defp phase_from({:sky, _event, month, _zone}, context) do
    {:days, first, _last} =
      Reference.value(month, Map.merge(context, %{names: @declared, lines: %{}}))

    DateTime.new!(first, ~T[00:00:00])
  end

  defp in_the_sky_on?(:golden_hour, day, place, {start, finish}) do
    {point, zone} = where(place)
    {:ok, from} = Astro.sunset(point, day, time_zone: zone, solar_elevation: 84)
    {:ok, to} = in_the_sky(:sunset, day, place)

    minute?(start, from) and minute?(finish, to)
  end

  defp in_the_sky_on?(event, day, place, time) do
    {:ok, at} = in_the_sky(event, day, place)

    minute?(time, at)
  end

  # Written to the minute, for a city whose middle is not in one place in every table.
  defp minute?(at, sky) do
    NaiveDateTime.diff(DateTime.to_naive(sky), at) in -30..90
  end

  defp in_the_sky(:sunrise, date, place) do
    {point, zone} = where(place)

    Astro.sunrise(point, date, time_zone: zone)
  end

  defp in_the_sky(:sunset, date, place) do
    {point, zone} = where(place)

    Astro.sunset(point, date, time_zone: zone)
  end

  defp in_the_sky(:moonrise, date, place) do
    {point, zone} = where(place)

    Astro.moonrise(point, date, time_zone: zone)
  end

  defp in_the_sky(:solar_noon, date, place) do
    {point, zone} = where(place)

    with {:ok, noon} <- Astro.solar_noon(point, date) do
      DateTime.shift_zone(noon, zone)
    end
  end

  defp in_the_sky(:moonset, date, place) do
    {point, zone} = where(place)

    Astro.moonset(point, date, time_zone: zone)
  end

  defp where({:point, point, zone}) do
    {point, zone}
  end

  defp where("Europe/Berlin" = zone) do
    {{13.405, 52.52}, zone}
  end

  defp where("Asia/Tokyo" = zone) do
    {@tokyo, zone}
  end

  # The answer is in the unit that was asked for, except where the calendar
  # leaves days over.
  defp unit?({:convert, _value, {:unit, unit}}, %Localize.Unit{name: name}) do
    name in [unit, unit <> "-imperial"]
  end

  defp unit?({:convert, _value, {:unit, _unit}}, value) do
    is_struct(value, Localize.Duration)
  end

  defp unit?(_tree, _value) do
    true
  end
end
