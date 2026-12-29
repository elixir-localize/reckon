defmodule Reckon.JoinedDays do
  @moduledoc """
  Every kind of day joined to every other, alone and inside every phrase that says
  something of days.

  The days that come round are joined in one repeat, `every other Monday and the last
  day of every month at 9am`, whose days are those of both. The others are each
  answered, `days until June 5 and next Friday`. What each is alone is in the grammar,
  and what the two are together is worked out here from that and not from the engine.

  Each function returns what is wrong, and a line that is refused is wrong unless it can
  mean two things.

  """

  alias Reckon.{GrammarCase, Reference, Sheet}

  @clocks [~U[2026-12-27 12:00:00Z], ~U[2028-02-29 09:30:00Z]]

  # The days between one of a kind and the next, at the least.
  @apart %{
    weekday: 7,
    two_weekdays: 3,
    workdays: 1,
    weekend: 1,
    other_weekday: 14,
    every_day: 1,
    month_day: 28,
    last_day: 28,
    first_weekday: 28,
    date: 365,
    holiday: 365,
    named_day: 28
  }

  # Between the first two of three.
  @commas %{en: ", ", de: ", ", fr: ", ", es: ", ", it: ", ", ja: "と"}

  # The days of the week that a kind has.
  @weekdays %{
    weekday: [1],
    two_weekdays: [2, 5],
    workdays: [1, 2, 3, 4, 5],
    saturday: [6],
    weekend: [6, 7],
    every_day: [1, 2, 3, 4, 5, 6, 7]
  }

  # How each is said, and how it is where another has said `every`.
  @repeats %{
    en: [
      weekday: {"every Monday", "Monday"},
      two_weekdays: {"every Tuesday and Friday", "Tuesday and Friday"},
      workdays: {"every weekday", nil},
      weekend: {"every weekend", nil},
      other_weekday: {"every other Wednesday", nil},
      every_day: {"every day", nil},
      month_day: {"every 15th", "the 15th"},
      last_day: {"the last day of every month", nil},
      first_weekday: {"the first Monday of every month", nil},
      date: {"every June 5", "June 5"},
      holiday: {"every Christmas", "Christmas"},
      named_day: {"every Friday the 13th", "Friday the 13th"}
    ],
    de: [
      weekday: {"jeden Montag", "Montag"},
      two_weekdays: {"jeden Dienstag und Freitag", "Dienstag und Freitag"},
      workdays: {"jeden Werktag", nil},
      weekend: {"jedes Wochenende", nil},
      other_weekday: {"jeden zweiten Mittwoch", nil},
      every_day: {"jeden Tag", nil},
      month_day: {"jeden 15.", "am 15."},
      last_day: {"am letzten Tag jedes Monats", nil},
      first_weekday: {"am ersten Montag jedes Monats", nil},
      date: {"jeden 5. Juni", "am 5. Juni"},
      holiday: {"jedes Weihnachten", "Weihnachten"},
      named_day: {"jeden Freitag, den 13.", "Freitag, den 13."}
    ],
    fr: [
      weekday: {"chaque lundi", "lundi"},
      two_weekdays: {"chaque mardi et vendredi", "mardi et vendredi"},
      workdays: {"chaque jour ouvrable", nil},
      weekend: {"chaque week-end", nil},
      other_weekday: {"un mercredi sur deux", nil},
      every_day: {"chaque jour", nil},
      month_day: {"chaque 15", "le 15"},
      last_day: {"le dernier jour de chaque mois", nil},
      first_weekday: {"le premier lundi de chaque mois", nil},
      date: {"chaque 5 juin", "le 5 juin"},
      holiday: {"chaque Noël", "Noël"},
      named_day: {"chaque vendredi 13", "vendredi 13"}
    ],
    es: [
      weekday: {"cada lunes", "lunes"},
      two_weekdays: {"cada martes y viernes", "martes y viernes"},
      workdays: {"cada día laborable", nil},
      weekend: {"cada fin de semana", nil},
      other_weekday: {"cada dos miércoles", nil},
      every_day: {"cada día", nil},
      month_day: {"cada 15", "el 15"},
      last_day: {"el último día de cada mes", nil},
      first_weekday: {"el primer lunes de cada mes", nil},
      date: {"cada 5 de junio", "el 5 de junio"},
      holiday: {"cada Navidad", "Navidad"},
      named_day: {"cada viernes 13", "viernes 13"}
    ],
    it: [
      weekday: {"ogni lunedì", "lunedì"},
      two_weekdays: {"ogni martedì e venerdì", "martedì e venerdì"},
      workdays: {"ogni giorno lavorativo", nil},
      weekend: {"ogni fine settimana", nil},
      other_weekday: {"un mercoledì su due", nil},
      every_day: {"ogni giorno", nil},
      month_day: {"ogni 15", "il 15"},
      last_day: {"l'ultimo giorno di ogni mese", nil},
      first_weekday: {"il primo lunedì di ogni mese", nil},
      date: {"ogni 5 giugno", "il 5 giugno"},
      holiday: {"ogni Natale", "Natale"},
      named_day: {"ogni venerdì 13", "venerdì 13"}
    ],
    ja: [
      weekday: {"毎週月曜日", "月曜日"},
      two_weekdays: {"毎週火曜日と金曜日", "火曜日と金曜日"},
      workdays: {"毎週平日", nil},
      weekend: {"毎週末", nil},
      other_weekday: {"隔週水曜日", nil},
      every_day: {"毎日", nil},
      month_day: {"毎月15日", nil},
      last_day: {"毎月最終日", nil},
      first_weekday: {"毎月第1月曜日", nil},
      date: {"毎年6月5日", "6月5日"},
      holiday: {"毎年クリスマス", "クリスマス"},
      named_day: {"毎月13日の金曜日", "13日の金曜日"}
    ]
  }

  @ands %{en: " and ", de: " und ", fr: " et ", es: " y ", it: " e ", ja: "と"}

  @said_of_repeats %{
    en: [
      alone: "*",
      at: "* at 9am",
      times: "* 3 times",
      until: "* until March 1, 2030",
      two_weeks: "* for 2 weeks",
      two_months: "* for 2 months",
      two_days: "* for 2 days",
      before: "3 days before *"
    ],
    de: [
      alone: "*",
      at: "* um 9 Uhr",
      times: "* 3 Mal",
      until: "* bis 1. März 2030",
      two_weeks: "* für 2 Wochen",
      two_months: "* für 2 Monate",
      two_days: "* für 2 Tage",
      before: "3 Tage vor *"
    ],
    fr: [
      alone: "*",
      at: "* à 9h",
      times: "* 3 fois",
      until: "* jusqu'au 1er mars 2030",
      two_weeks: "* pendant 2 semaines",
      two_months: "* pendant 2 mois",
      two_days: "* pendant 2 jours",
      before: "3 jours avant *"
    ],
    es: [
      alone: "*",
      at: "* a las 9",
      times: "* 3 veces",
      until: "* hasta el 1 de marzo de 2030",
      two_weeks: "* durante 2 semanas",
      two_months: "* durante 2 meses",
      two_days: "* durante 2 días",
      before: "3 días antes de *"
    ],
    it: [
      alone: "*",
      at: "* alle 9",
      times: "* 3 volte",
      until: "* fino al 1º marzo 2030",
      two_weeks: "* per 2 settimane",
      two_months: "* per 2 mesi",
      two_days: "* per 2 giorni",
      before: "3 giorni prima di *"
    ],
    ja: [
      alone: "*",
      at: "*の9時",
      times: "*を3回",
      until: "2030年3月1日まで*",
      two_weeks: "*を2週間",
      two_months: "*を2か月間",
      two_days: "*を2日間",
      before: "*の3日前"
    ]
  }

  @christmas {:holiday, :nearest, "Christmas Day"}
  @easter {:holiday, :nearest, "Easter Sunday"}

  @days %{
    christmas: @christmas,
    easter: @easter,
    date: {:date, :nearest, 6, 5},
    date_of_year: {:date, 2030, 7, 10},
    weekday: {:weekday, :coming, 1},
    next_weekday: {:weekday, :next, 5},
    last_weekday: {:weekday, :last, 3},
    weekday_next_week: {:weekday_in, 4, {:relative, :week, 1}},
    tomorrow: {:relative, :day, 1},
    named_day: {:named_day, 5, {:day, :coming, 13}},
    month_day: {:day, :coming, 13}
  }

  @said %{
    en: [
      christmas: "Christmas",
      easter: "Easter",
      date: "June 5",
      date_of_year: "July 10, 2030",
      weekday: "Monday",
      next_weekday: "next Friday",
      last_weekday: "last Wednesday",
      weekday_next_week: "Thursday next week",
      tomorrow: "tomorrow",
      named_day: "Friday the 13th",
      month_day: "the 13th"
    ],
    de: [
      christmas: "Weihnachten",
      easter: "Ostern",
      date: "5. Juni",
      date_of_year: "10. Juli 2030",
      weekday: "Montag",
      next_weekday: "nächsten Freitag",
      last_weekday: "letzten Mittwoch",
      weekday_next_week: "Donnerstag nächste Woche",
      tomorrow: "morgen",
      named_day: "Freitag, den 13.",
      month_day: "dem 13."
    ],
    fr: [
      christmas: "Noël",
      easter: "Pâques",
      date: "5 juin",
      date_of_year: "10 juillet 2030",
      weekday: "lundi",
      next_weekday: "vendredi prochain",
      last_weekday: "mercredi dernier",
      weekday_next_week: "jeudi de la semaine prochaine",
      tomorrow: "demain",
      named_day: "vendredi 13",
      month_day: "le 13"
    ],
    es: [
      christmas: "Navidad",
      easter: "Pascua",
      date: "5 de junio",
      date_of_year: "10 de julio de 2030",
      weekday: "lunes",
      next_weekday: "próximo viernes",
      last_weekday: "miércoles pasado",
      weekday_next_week: "jueves de la próxima semana",
      tomorrow: "mañana",
      named_day: "viernes 13",
      month_day: "el 13"
    ],
    it: [
      christmas: "Natale",
      easter: "Pasqua",
      date: "5 giugno",
      date_of_year: "10 luglio 2030",
      weekday: "lunedì",
      next_weekday: "venerdì prossimo",
      last_weekday: "mercoledì scorso",
      weekday_next_week: "giovedì della prossima settimana",
      tomorrow: "domani",
      named_day: "venerdì 13",
      month_day: "il 13"
    ],
    ja: [
      christmas: "クリスマス",
      easter: "イースター",
      date: "6月5日",
      date_of_year: "2030年7月10日",
      weekday: "月曜日",
      next_weekday: "次の金曜日",
      last_weekday: "先週の水曜日",
      weekday_next_week: "来週の木曜日",
      tomorrow: "明日",
      named_day: "13日の金曜日",
      month_day: "13日"
    ]
  }

  @said_of_days %{
    en: [
      alone: "*",
      at: "* at 9am",
      before: "3 days before *",
      workdays: "2 workdays after *",
      until: "days until *",
      how_long: "how long until *"
    ],
    de: [
      alone: "*",
      at: "* um 9 Uhr",
      before: "3 Tage vor *",
      workdays: "2 Werktage nach *",
      until: "Tage bis *",
      how_long: "wie lange bis *"
    ],
    fr: [
      alone: "*",
      at: "* à 9h",
      before: "3 jours avant *",
      workdays: "2 jours ouvrés après *",
      until: "jours jusqu'à *",
      how_long: "combien de temps jusqu'à *"
    ],
    es: [
      alone: "*",
      at: "* a las 9",
      before: "3 días antes de *",
      workdays: "2 días laborables después de *",
      until: "días hasta *",
      how_long: "cuánto falta para *"
    ],
    it: [
      alone: "*",
      at: "* alle 9",
      before: "3 giorni prima di *",
      workdays: "2 giorni lavorativi dopo *",
      until: "giorni fino a *",
      how_long: "quanto manca a *"
    ],
    ja: [
      alone: "*",
      at: "*の9時",
      before: "*の3日前",
      workdays: "*の2営業日後",
      until: "*まで何日"
    ]
  }

  @doc """
  The single days of a language: what each is called, how it is said and its tree.

  """
  @spec single_days(atom()) :: [{atom(), String.t(), tuple()}]
  def single_days(locale) do
    for {day, said} <- Map.fetch!(@said, locale) do
      {day, said, single(day, locale)}
    end
  end

  @doc """
  The days of a language that come round: what each kind is called and how it is said.

  """
  @spec repeating_days(atom()) :: [{atom(), String.t()}]
  def repeating_days(locale) do
    for {kind, {every, _bare}} <- Map.fetch!(@repeats, locale) do
      {kind, every}
    end
  end

  @spec locales() :: [atom()]
  def locales do
    Map.keys(@ands)
  end

  @doc """
  When the lines are read: a Sunday in the last week of a year, and a leap day.

  """
  @spec clocks() :: [DateTime.t()]
  def clocks do
    @clocks
  end

  @doc """
  The lines with two kinds of day in one repeat, each with the days that it has.

  """
  @spec repeats(atom()) :: [tuple()]
  def repeats(locale) do
    said = Map.fetch!(@repeats, locale)

    for {one, {first, _bare}} <- said,
        {another, forms} <- said,
        one != another,
        {form, second} <- Enum.zip([:every, :bare], Tuple.to_list(forms)),
        not is_nil(second),
        {frame, said} <- Map.fetch!(@said_of_repeats, locale),
        # Three days before every day there is a day as well, and nobody says so.
        frame != :before or :every_day not in [one, another] do
      phrase = said_of(said, first <> Map.fetch!(@ands, locale) <> second)

      {phrase, one, another, form, frame}
    end
  end

  @doc """
  What is wrong with the repeats of a language.

  """
  @spec wrong_repeats(atom(), DateTime.t()) :: [tuple()]
  def wrong_repeats(locale, now) do
    for {phrase, one, another, form, frame} <- repeats(locale),
        not two_ways?(one, another, form, frame),
        context = context(now, locale),
        expected = days_of_both(one, another, form, frame, context),
        line = line(phrase, locale, now),
        not answered?(line, expected, context) do
      {phrase, read: line.formatted || line.error, expected: expected}
    end
  end

  @doc """
  What is wrong with the repeats of a language that have three kinds of day.

  """
  @spec wrong_lists(atom(), DateTime.t()) :: [tuple()]
  def wrong_lists(locale, now) do
    said = Map.fetch!(@repeats, locale)
    context = context(now, locale)

    for {one, {first, _bare}} <- said,
        {two, second} <- said,
        {three, third} <- said,
        kinds = [one, two, three],
        listed?(kinds),
        phrase =
          first <> @commas[locale] <> later(second) <> Map.fetch!(@ands, locale) <> later(third),
        expected = found(:alone, Enum.map(kinds, &of_kind/1), 1, context),
        line = line(phrase, locale, now),
        not answered?(line, expected, context) do
      {phrase, read: line.formatted || line.error, expected: expected}
    end
  end

  # What pairs share or may mean two ways is left to them: a weekday of every other week,
  # a list in a list, and the 15th beside June.
  defp listed?(kinds) do
    length(Enum.uniq(kinds)) == 3 and :two_weekdays not in kinds and
      not (:other_weekday in kinds and :weekday in kinds) and
      not (:date in kinds and :month_day in kinds)
  end

  defp later({every, bare}) do
    bare || every
  end

  defp of_kind(kind) do
    &of?(kind, &1, &2)
  end

  @doc """
  The lines that can mean two things and are not refused.

  """
  @spec unrefused(atom()) :: [tuple()]
  def unrefused(locale) do
    now = hd(@clocks)

    for {phrase, one, another, form, frame} <- repeats(locale),
        two_ways?(one, another, form, frame),
        line = line(phrase, locale, now),
        not is_nil(line.formatted) do
      {phrase, read: line.formatted}
    end
  end

  # `every day 3 times` is how often on each, and is refused alone as well.
  defp two_ways?(one, another, _form, :times) when :every_day in [one, another] do
    true
  end

  defp two_ways?(one, another, form, _frame) do
    two_ways?(one, another, form)
  end

  # The 15th may be June's or that of every month.
  defp two_ways?(:date, :month_day, form) do
    form == :bare
  end

  defp two_ways?(_one, _another, _form) do
    false
  end

  # Where there are none, there is nothing to answer.
  defp answered?(%{formatted: nil}, expected, _context) do
    Enum.empty?(expected)
  end

  defp answered?(line, expected, context) do
    Reference.same?({:dates, expected}, Reference.canonical(line.value, context.locale))
  end

  # What is said of a bare weekday is what is said of the one before it.
  defp days_of_both(:other_weekday, another, :bare, frame, context)
       when another in [:weekday, :two_weekdays] do
    found(frame, [other_weeks([3 | weekdays(another)])], 1, context)
  end

  # Before a weekend is before its first day.
  defp days_of_both(one, another, form, :before, context) when :weekend in [one, another] do
    [one, another] = Enum.map([one, another], &if_weekend(&1, :saturday))

    days_of_both(one, another, form, :before, context)
  end

  # `jeden 15. und am 5. Juni` has two days of June, which English and Japanese do not
  # say in that order.
  defp days_of_both(:month_day, :date, :bare, frame, %{locale: locale} = context)
       when locale in [:de, :fr, :es, :it] do
    found(frame, [fn day, _begins -> day.month == 6 and day.day in [5, 15] end], 365, context)
  end

  defp days_of_both(one, another, _form, frame, context) do
    found(frame, [&of?(one, &1, &2), &of?(another, &1, &2)], apart(one, another), context)
  end

  defp if_weekend(kind, first_day) do
    if kind == :weekend do
      first_day
    else
      kind
    end
  end

  # Weekdays that have a name are one list, and are as far apart as those are.
  defp apart(one, another) when one in [:weekday, :two_weekdays] and another == :two_weekdays do
    1
  end

  defp apart(:two_weekdays, :weekday) do
    1
  end

  defp apart(one, another) when :saturday in [one, another] do
    7
  end

  defp apart(one, another) do
    Enum.min([@apart[one], @apart[another]])
  end

  defp weekdays(:weekday) do
    [1]
  end

  defp weekdays(:two_weekdays) do
    [2, 5]
  end

  # Whether a day is of a kind, where those of every other week begin on a day.
  defp of?(:other_weekday, day, begins) do
    other_weeks([3]).(day, begins)
  end

  defp of?(kind, day, _begins) when is_map_key(@weekdays, kind) do
    Date.day_of_week(day) in Map.fetch!(@weekdays, kind)
  end

  defp of?(kind, day, _begins) do
    case kind do
      :month_day -> day.day == 15
      :last_day -> day == Date.end_of_month(day)
      :first_weekday -> Date.day_of_week(day) == 1 and day.day <= 7
      :date -> {day.month, day.day} == {6, 5}
      :holiday -> {day.month, day.day} == {12, 25}
      :named_day -> Date.day_of_week(day) == 5 and day.day == 13
    end
  end

  # The weeks are counted from that of the first of the days.
  defp other_weeks(weekdays) do
    fn day, begins ->
      first =
        Enum.find(Date.range(begins, Date.add(begins, 6)), &(Date.day_of_week(&1) in weekdays))

      week = Date.beginning_of_week(first)
      weeks = Integer.floor_div(Date.diff(Date.beginning_of_week(day), week), 7)

      Date.day_of_week(day) in weekdays and rem(weeks, 2) == 0 and not Date.before?(day, first)
    end
  end

  defp found(:alone, kinds, _apart, context) do
    kinds
    |> from(today(context), context)
    |> Enum.take(5)
  end

  defp found(:at, kinds, _apart, context) do
    kinds
    |> from(today(context), context)
    |> Enum.map(&NaiveDateTime.new!(&1, ~T[09:00:00]))
    |> Enum.reject(&NaiveDateTime.before?(&1, DateTime.to_naive(context.now)))
    |> Enum.take(5)
  end

  defp found(:times, kinds, _apart, context) do
    kinds
    |> from(today(context), context)
    |> Enum.take(3)
  end

  defp found(:until, kinds, _apart, context) do
    up_to(kinds, ~D[2030-03-01], context)
  end

  defp found(:before, kinds, _apart, context) do
    kinds
    |> from(Date.add(today(context), 3), context)
    |> Enum.take(5)
    |> Enum.map(&Date.add(&1, -3))
  end

  defp found(:two_days, kinds, apart, context) do
    lasting(kinds, apart, 2, &Date.add(&1, 2), context)
  end

  defp found(:two_weeks, kinds, apart, context) do
    lasting(kinds, apart, 14, &Date.add(&1, 14), context)
  end

  defp found(:two_months, kinds, apart, context) do
    lasting(kinds, apart, 62, &Date.shift(&1, month: 2), context)
  end

  # A length that is less than what is between the days is that of each.
  defp lasting(kinds, apart, days, later, context) when days < apart do
    # Those of every other week have none before the first.
    kinds
    |> since(Date.add(today(context), -days), today(context))
    |> Stream.map(&{&1, Date.add(later.(&1), -1)})
    |> Stream.reject(fn {_first, last} -> Date.before?(last, today(context)) end)
    |> Enum.take(5)
  end

  defp lasting(kinds, _apart, _days, later, context) do
    up_to(kinds, Date.add(later.(today(context)), -1), context)
  end

  defp up_to(kinds, last, context) do
    kinds
    |> from(today(context), context)
    |> Enum.take_while(&(not Date.after?(&1, last)))
  end

  defp from(kinds, first, _context) do
    since(kinds, first, first)
  end

  defp since(kinds, first, begins) do
    first
    |> Date.range(Date.add(first, 366 * 6))
    |> Stream.filter(fn day -> Enum.any?(kinds, & &1.(day, begins)) end)
  end

  defp today(context) do
    DateTime.to_date(context.now)
  end

  @doc """
  What is wrong with the lines of a language that have two single days.

  """
  @spec wrong_days(atom(), DateTime.t()) :: [tuple()]
  def wrong_days(locale, now) do
    said = Map.fetch!(@said, locale)

    for {one, first} <- said,
        {another, second} <- said,
        one != another,
        {frame, words} <- Map.fetch!(@said_of_days, locale),
        phrase = said_of(words, first <> Map.fetch!(@ands, locale) <> second),
        context = context(now, locale),
        trees = Enum.map(both(one, another, locale), &framed(frame, &1)),
        expected = Enum.map(trees, &Reference.value(GrammarCase.next(&1), context)),
        :refused not in expected,
        line = line(phrase, locale, now),
        not each_answered?(line, trees, expected, context) do
      {phrase, read: line.formatted || line.error, tree: line.tree, expected: expected}
    end
  end

  defp each_answered?(%{formatted: nil}, _trees, _expected, _context) do
    false
  end

  defp each_answered?(line, [one, another], expected, context) do
    line.tree == {:together, one, another} and is_list(line.value) and
      Reference.same?(expected, Enum.map(line.value, &Reference.canonical(&1, context.locale)))
  end

  @doc """
  The trees of two days that are said together, where a year, a week or a side that is
  said once is that of both.

  """
  @spec both(atom(), atom(), atom()) :: [tuple()]
  def both(one, another, locale) do
    shared(one, another, single(one, locale), single(another, locale), locale)
  end

  defp shared(one, :date_of_year, first, second, _locale)
       when one in [:christmas, :easter, :date] do
    [put_elem(first, 1, 2030), second]
  end

  # The 13th of `June 5 and the 13th` is of June.
  defp shared(:date, :month_day, first, _second, _locale) do
    [first, {:date, :nearest, 6, 13}]
  end

  defp shared(:date_of_year, :month_day, first, _second, _locale) do
    [first, {:date, 2030, 7, 13}]
  end

  # That of `le 13 et 5 juin` is too, and `the 13th and June 5` has the month first.
  defp shared(:month_day, :date, _first, second, locale) when locale in [:de, :fr, :es, :it] do
    [{:date, :nearest, 6, 13}, second]
  end

  defp shared(:month_day, :date_of_year, _first, second, locale)
       when locale in [:de, :fr, :es, :it] do
    [{:date, 2030, 7, 13}, second]
  end

  defp shared(:weekday, :weekday_next_week, _first, second, locale) when locale != :ja do
    [{:weekday_in, 1, {:relative, :week, 1}}, second]
  end

  defp shared(_one, :weekday, {:weekday_in, _day, _week} = first, _second, :ja) do
    [first, put_elem(first, 1, 1)]
  end

  defp shared(one, :weekday, first, second, locale) do
    if shared_side?(one, locale) do
      [first, put_elem(second, 1, elem(first, 1))]
    else
      [first, second]
    end
  end

  defp shared(_one, _another, first, second, _locale) do
    [first, second]
  end

  # Japanese has no word for the last Wednesday but `先週`.
  defp single(:last_weekday, :ja) do
    {:weekday_in, 3, {:relative, :week, -1}}
  end

  defp single(day, _locale) do
    Map.fetch!(@days, day)
  end

  # `next` before a weekday is of those after it too, and `prochain` after it is not.
  defp shared_side?(:next_weekday, locale) do
    locale in [:en, :de]
  end

  defp shared_side?(:last_weekday, locale) do
    locale in [:en, :de]
  end

  defp shared_side?(_day, _locale) do
    false
  end

  defp framed(:alone, day) do
    day
  end

  defp framed(:at, day) do
    {:at, day, {:time, 9, 0, 0}}
  end

  defp framed(:before, day) do
    {:sub, day, {:quantity, 3, "day"}}
  end

  defp framed(:workdays, day) do
    {:workdays, 2, day}
  end

  defp framed(:until, day) do
    {:until, "day", day}
  end

  defp framed(:how_long, day) do
    {:until, :length, day}
  end

  defp said_of(words, days) do
    words
    |> String.replace("*", days)
    |> Reckon.JoinedTimes.italian()
  end

  defp context(now, locale) do
    %{now: now, locale: locale, names: %{}, lines: %{}}
  end

  defp line(phrase, locale, now) do
    phrase
    |> Sheet.new(locale: locale, reference_datetime: now)
    |> Map.fetch!(:lines)
    |> List.last()
  end
end
