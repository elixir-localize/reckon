defmodule Reckon.JoinedTimes do
  @moduledoc """
  Every way of saying a time beside every kind of day, every repeat and every other time,
  inside every phrase that says something of a time.

  The days are those of `Reckon.JoinedDays`. What a line means is a tree that is made here
  from its parts, and its answer is what `Reckon.Reference` works out from that, so nothing
  is taken from the engine.

  Each function returns what is wrong, and a line that is refused is wrong.

  """

  alias Reckon.{GrammarCase, JoinedDays, Reference, Sheet}

  @times %{
    hour: {:time, 9, 0, 0},
    half: {:time, 9, 30, 0},
    quarter: {:time, 9, 15, 0},
    clock: {:time, 14, 45, 0},
    noon: {:time, 12, 0, 0},
    evening: {:time, 18, 0, 0},
    late: {:time, 22, 0, 0},
    midnight: {:time, 0, 0, 0}
  }

  # As the subject of a phrase, and when something is.
  @said %{
    en: [
      hour: {"9am", "at 9am"},
      half: {"half past 9", "at half past 9"},
      quarter: {"9:15am", "at 9:15am"},
      clock: {"14:45", "at 14:45"},
      noon: {"noon", "at noon"},
      evening: {"6 in the evening", "at 6 in the evening"},
      late: {"10pm", "at 10pm"},
      midnight: {"midnight", "at midnight"}
    ],
    de: [
      hour: {"9 Uhr", "um 9 Uhr"},
      half: {"halb 10", "um halb 10"},
      quarter: {"Viertel nach 9", "um Viertel nach 9"},
      clock: {"14:45 Uhr", "um 14:45 Uhr"},
      noon: {"12 Uhr mittags", "um 12 Uhr mittags"},
      evening: {"6 Uhr abends", "um 6 Uhr abends"},
      late: {"22 Uhr", "um 22 Uhr"},
      midnight: {"Mitternacht", "um Mitternacht"}
    ],
    fr: [
      hour: {"9h", "à 9h"},
      half: {"9h et demie", "à 9h et demie"},
      quarter: {"9h15", "à 9h15"},
      clock: {"14:45", "à 14:45"},
      noon: {"midi", "à midi"},
      evening: {"6h du soir", "à 6h du soir"},
      late: {"22h", "à 22h"},
      midnight: {"minuit", "à minuit"}
    ],
    es: [
      hour: {"las 9:00", "a las 9:00"},
      half: {"las 9 y media", "a las 9 y media"},
      quarter: {"las 9 y cuarto", "a las 9 y cuarto"},
      clock: {"las 14:45", "a las 14:45"},
      noon: {"el mediodía", "al mediodía"},
      evening: {"las 6 de la tarde", "a las 6 de la tarde"},
      late: {"las 22:00", "a las 22:00"},
      midnight: {"medianoche", "a medianoche"}
    ],
    it: [
      hour: {"le 9:00", "alle 9:00"},
      half: {"le 9 e mezza", "alle 9 e mezza"},
      quarter: {"le 9 e un quarto", "alle 9 e un quarto"},
      clock: {"le 14:45", "alle 14:45"},
      noon: {"mezzogiorno", "a mezzogiorno"},
      evening: {"le 6 di sera", "alle 6 di sera"},
      late: {"le 22:00", "alle 22:00"},
      midnight: {"mezzanotte", "a mezzanotte"}
    ],
    ja: [
      hour: {"9時", "9時"},
      half: {"9時半", "9時半"},
      quarter: {"9時15分", "9時15分"},
      clock: {"14:45", "14:45"},
      noon: {"正午", "正午"},
      evening: {"午後6時", "午後6時"},
      late: {"22時", "22時"},
      midnight: {"午前0時", "午前0時"}
    ]
  }

  # What is said of one moment: `$` is the time alone, or a day and its time.
  @of_a_moment %{
    en: [
      alone: "$",
      before: "3 hours before $",
      after: "3 hours after $",
      plus: "$ + 3 hours",
      minus: "$ - 3 hours",
      until: "hours until $",
      how_long: "how long until $",
      place: "$ in Tokyo",
      lasting: "$ for 2 hours"
    ],
    de: [
      alone: "$",
      before: "3 Stunden vor $",
      after: "3 Stunden nach $",
      plus: "$ + 3 Stunden",
      minus: "$ - 3 Stunden",
      until: "Stunden bis $",
      how_long: "wie lange bis $",
      place: "$ in Tokio",
      lasting: "$ für 2 Stunden"
    ],
    fr: [
      alone: "$",
      before: "3 heures avant $",
      after: "3 heures après $",
      plus: "$ + 3 heures",
      minus: "$ - 3 heures",
      until: "heures jusqu'à $",
      how_long: "combien de temps jusqu'à $",
      place: "$ à Tokyo",
      lasting: "$ pendant 2 heures"
    ],
    es: [
      alone: "$",
      before: "3 horas antes de $",
      after: "3 horas después de $",
      plus: "$ + 3 horas",
      minus: "$ - 3 horas",
      until: "horas hasta $",
      how_long: "cuánto falta para $",
      place: "$ en Tokio",
      lasting: "$ durante 2 horas"
    ],
    it: [
      alone: "$",
      before: "3 ore prima di $",
      after: "3 ore dopo $",
      plus: "$ + 3 ore",
      minus: "$ - 3 ore",
      until: "ore fino a $",
      how_long: "quanto manca a $",
      place: "$ a Tokyo",
      lasting: "$ per 2 ore"
    ],
    ja: [
      alone: "$",
      before: "$の3時間前",
      after: "$の3時間後",
      plus: "$ + 3時間",
      minus: "$ - 3時間",
      until: "$まで何時間",
      place: "東京の$",
      lasting: "$から2時間"
    ]
  }

  # A time on a day, `*`, where `@` is the time as it is said there and `$` the time alone.
  @on_a_day %{
    en: ["* @", "* $"],
    de: ["* @", "* $"],
    fr: ["* @"],
    es: ["* @"],
    it: ["* @"],
    ja: ["*の@", "*@"]
  }

  # The time first, and then the day with the word that it has there.
  @time_first %{
    en: "@ %",
    de: "@ %",
    fr: "@ %",
    es: "@ %",
    it: "@ %"
  }

  @there %{
    en: [
      weekday: "on Monday",
      date: "on June 5",
      christmas: "on Christmas",
      tomorrow: "tomorrow",
      named_day: "on Friday the 13th",
      month_day: "on the 13th",
      next_weekday: "next Friday"
    ],
    de: [
      weekday: "am Montag",
      date: "am 5. Juni",
      christmas: "an Weihnachten",
      tomorrow: "morgen",
      named_day: "am Freitag, den 13.",
      month_day: "am 13.",
      next_weekday: "am nächsten Freitag"
    ],
    fr: [
      weekday: "lundi",
      date: "le 5 juin",
      christmas: "à Noël",
      tomorrow: "demain",
      named_day: "le vendredi 13",
      month_day: "le 13",
      next_weekday: "vendredi prochain"
    ],
    es: [
      weekday: "del lunes",
      date: "del 5 de junio",
      christmas: "de Navidad",
      tomorrow: "de mañana",
      named_day: "del viernes 13",
      month_day: "del 13",
      next_weekday: "del próximo viernes"
    ],
    it: [
      weekday: "di lunedì",
      date: "del 5 giugno",
      christmas: "di Natale",
      tomorrow: "di domani",
      named_day: "di venerdì 13",
      month_day: "del 13",
      next_weekday: "di venerdì prossimo"
    ],
    ja: []
  }

  # Two times, `$1` and `$2` alone and `@1` and `@2` where something is at them.
  @two_times %{
    en: ["$1 and $2", "@1 and $2", "@1 and @2"],
    de: ["$1 und $2", "@1 und $2", "@1 und @2"],
    fr: ["$1 et $2", "@1 et $2", "@1 et @2"],
    es: ["$1 y $2", "@1 y $2", "@1 y @2"],
    it: ["$1 e $2", "@1 e $2", "@1 e @2"],
    ja: ["$1と$2"]
  }

  # One time on each of two clocks.
  @both_places %{
    en: "$ in Berlin and Tokyo",
    de: "$ in Berlin und Tokio",
    fr: "$ à Berlin et Tokyo",
    es: "$ en Berlín y Tokio",
    it: "$ a Berlino e Tokyo",
    ja: "ベルリンと東京の$"
  }

  # A day that something goes on until a time.
  @only_until %{
    en: "* until $",
    de: "* bis $",
    fr: "* jusqu'à $",
    es: "* hasta $",
    it: "* fino a $",
    ja: "*の$まで"
  }

  # What the hours from one time to another come to, `~`, whichever is said first.
  @paid %{
    en: ["~ at $20/hour", "$20/hour ~"],
    de: ["~ zu 20 $/Stunde", "20 $/Stunde ~"],
    fr: ["~ à 20 $/heure", "20 $/heure ~"],
    es: ["~ a 20 $/hora", "20 $/hora ~"],
    it: ["~ a 20 $/ora", "20 $/ora ~"],
    ja: ["~まで時給20ドル", "時給20ドルで~まで"]
  }

  @rate {:div, {:money, :USD, 20}, {:unit, "hour"}}

  # Each of two times on a clock of its own.
  @two_places %{
    en: "$1 in Berlin and $2 in Tokyo",
    de: "$1 in Berlin und $2 in Tokio",
    fr: "$1 à Berlin et $2 à Tokyo",
    es: "$1 en Berlín y $2 en Tokio",
    it: "$1 a Berlino e $2 a Tokyo",
    ja: "ベルリンの$1と東京の$2"
  }

  @spans %{
    en: ["$1 to $2", "from $1 to $2", "from $1 until $2", "between $1 and $2"],
    de: ["$1 bis $2", "von $1 bis $2", "zwischen $1 und $2"],
    fr: ["de $1 à $2", "de $1 jusqu'à $2", "entre $1 et $2"],
    es: ["de $1 a $2", "desde $1 hasta $2", "entre $1 y $2"],
    it: ["da $1 a $2", "da $1 fino a $2", "tra $1 e $2"],
    ja: ["$1から$2", "$1から$2まで"]
  }

  # Two moments on days of their own.
  @two_moments %{
    en: [and: "$1 and $2", span: "$1 to $2", span: "from $1 to $2", span: "from $1 until $2"],
    de: [and: "$1 und $2", span: "$1 bis $2", span: "von $1 bis $2"],
    fr: [and: "$1 et $2", span: "de $1 à $2", span: "de $1 jusqu'à $2"],
    es: [and: "$1 y $2", span: "de $1 a $2", span: "desde $1 hasta $2"],
    it: [and: "$1 e $2", span: "da $1 a $2", span: "da $1 fino a $2"],
    ja: [and: "$1と$2", span: "$1から$2", span: "$1から$2まで"]
  }

  # A repeat, `*`, with one time.
  @of_a_repeat %{
    en: [
      at: "* @",
      at: "@ *",
      times: "* @ 3 times",
      until: "* @ until March 1, 2030",
      for: "* @ for 2 weeks",
      place: "* @ in Tokyo",
      lasting: "* @ for 2 hours",
      before: "3 hours before * @",
      after: "3 hours after * @"
    ],
    de: [
      at: "* @",
      at: "@ *",
      times: "* @ 3 Mal",
      until: "* @ bis 1. März 2030",
      for: "* @ für 2 Wochen",
      place: "* @ in Tokio",
      lasting: "* @ für 2 Stunden",
      before: "3 Stunden vor * @",
      after: "3 Stunden nach * @"
    ],
    fr: [
      at: "* @",
      at: "@ *",
      times: "* @ 3 fois",
      until: "* @ jusqu'au 1er mars 2030",
      for: "* @ pendant 2 semaines",
      place: "* @ à Tokyo",
      lasting: "* @ pendant 2 heures",
      before: "3 heures avant * @",
      after: "3 heures après * @"
    ],
    es: [
      at: "* @",
      at: "@ *",
      times: "* @ 3 veces",
      until: "* @ hasta el 1 de marzo de 2030",
      for: "* @ durante 2 semanas",
      place: "* @ en Tokio",
      lasting: "* @ durante 2 horas",
      before: "3 horas antes de * @",
      after: "3 horas después de * @"
    ],
    it: [
      at: "* @",
      at: "@ *",
      times: "* @ 3 volte",
      until: "* @ fino al 1º marzo 2030",
      for: "* @ per 2 settimane",
      place: "* @ a Tokyo",
      lasting: "* @ per 2 ore",
      before: "3 ore prima di * @",
      after: "3 ore dopo * @"
    ],
    ja: [
      at: "*の@",
      at: "*@",
      times: "*の@を3回",
      until: "2030年3月1日まで*の@",
      for: "*の@を2週間",
      place: "東京の*@",
      lasting: "*の@から2時間",
      before: "*の@の3時間前",
      after: "*の@の3時間後"
    ]
  }

  # The hours from nine until five, however they are written.
  @hours %{
    en: ["9 to 5", "from 9 to 5", "9-5", "9am-5pm", "9am to 5pm", "9:00-17:00", "9 to 17"],
    de: ["9 bis 17", "von 9 bis 17", "9-17", "9-17 Uhr", "9 bis 17 Uhr", "9:00-17:00"],
    fr: ["de 9 à 17", "9-17", "9h-17h", "de 9h à 17h", "9:00-17:00"],
    es: ["de 9 a 17", "9-17", "de 9:00 a 17:00", "de las 9 a las 17", "9:00-17:00"],
    it: ["dalle 9 alle 17", "9-17", "dalle 9:00 alle 17:00", "9:00-17:00"],
    ja: ["9時から17時", "9時から17時まで", "9時〜17時", "9:00〜17:00", "9:00-17:00"]
  }

  # The hours on one side of a time, `$`.
  @sides %{
    en: [before: "before $", before: "until $", after: "after $", after: "from $"],
    de: [before: "vor $", before: "bis $", after: "nach $", after: "ab $"],
    fr: [
      before: "avant $",
      before: "jusqu'à $",
      after: "après $",
      after: "à partir de $"
    ],
    es: [
      before: "antes de $",
      before: "hasta $",
      after: "después de $",
      after: "desde $"
    ],
    it: [before: "prima di $", before: "fino a $", after: "dopo $", after: "da $"],
    ja: [before: "$前", before: "$まで", after: "$以降", after: "$から"]
  }

  # Both ends of a day, `before 9am and after 6 in the evening`.
  @both_sides %{en: " and ", de: " und ", fr: " et ", es: " y ", it: " e ", ja: "と"}

  @workdays Enum.map(1..5, &{nil, &1})

  @repeats %{
    weekday: {{1, "week"}, [weekdays: [{nil, 1}]]},
    two_weekdays: {{1, "week"}, [weekdays: [{nil, 2}, {nil, 5}]]},
    workdays: {{1, "week"}, [weekdays: @workdays]},
    weekend: {{1, "week"}, [weekdays: [{nil, 6}, {nil, 7}]]},
    other_weekday: {{2, "week"}, [weekdays: [{nil, 3}]]},
    every_day: {{1, "day"}, []},
    month_day: {{1, "month"}, [days: [15]]},
    last_day: {{1, "month"}, [days: [-1]]},
    first_weekday: {{1, "month"}, [weekdays: [{1, 1}]]},
    date: {{1, "year"}, [days: [5], months: [6]]},
    holiday: {{1, "year"}, [holiday: "Christmas Day"]},
    named_day: {{1, "month"}, [weekdays: [{nil, 5}], days: [13]]}
  }

  # Those that come round within two weeks: of the others that is how long each lasts.
  @every_two_weeks [:weekday, :two_weekdays, :workdays, :weekend, :every_day]

  @place "Asia/Tokyo"
  @until ~D[2030-03-01]
  @length {:quantity, 3, "hour"}

  @doc """
  What is wrong with the lines that have one time and no day.

  """
  @spec wrong_times(atom(), DateTime.t()) :: [tuple()]
  def wrong_times(locale, now) do
    ones =
      for {time, {alone, at}} <- @said[locale],
          {frame, words} <- @of_a_moment[locale] ++ [alone: at],
          # What lasts has a day.
          frame != :lasting,
          words == at or not length?(time, frame, locale),
          frame not in [:until, :how_long] or not now?(@times[time], now) do
        {put(words, [{"$", alone}]), framed(frame, @times[time])}
      end

    twos =
      for {one, another} <- pairs(@said[locale]),
          {kind, frames} <- [together: @two_times[locale], span: @spans[locale]],
          kind == :together or not either_half?(one, another, locale),
          words <- frames,
          not (String.starts_with?(words, "$1") and length?(elem(one, 0), :alone, locale)) do
        {put(words, two(one, another)), no_day(kind, time(one), time(another))}
      end

    places =
      for {{one, {alone, _at}}, {another, {other_alone, _other_at}}} <- pairs(@said[locale]) do
        {put(@two_places[locale], [{"$1", alone}, {"$2", other_alone}]),
         {:together, {:in_zone, @times[one], "Europe/Berlin"},
          {:in_zone, @times[another], @place}}}
      end

    wrong(ones ++ twos ++ places ++ in_both(@said[locale], locale), locale, now)
  end

  defp in_both(said, locale) do
    for {time, {alone, _at}} <- said do
      {put(@both_places[locale], [{"$", alone}]), both_places(@times[time])}
    end
  end

  defp both_places(moment) do
    {:together, {:in_zone, moment, "Europe/Berlin"}, {:in_zone, moment, @place}}
  end

  @doc """
  What is wrong with the lines that have a time on a single day.

  """
  @spec wrong_moments(atom(), DateTime.t()) :: [tuple()]
  def wrong_moments(locale, now) do
    on_days =
      for {day, said, tree} <- JoinedDays.single_days(locale),
          {time, {alone, at}} <- @said[locale],
          {words, index} <- Enum.with_index(@on_a_day[locale]),
          {frame, frame_words} <- @of_a_moment[locale],
          # The second way to put a time on a day is asked alone.
          index == 0 or frame == :alone,
          not two_ways?(day, time, index, locale) do
        moment = put(words, [{"*", said}, {"@", at}, {"$", alone}])

        {put(frame_words, [{"$", moment}]), framed(frame, {:at, tree, @times[time]})}
      end

    first =
      for {day, there} <- @there[locale],
          {_day, _said, tree} = List.keyfind(JoinedDays.single_days(locale), day, 0),
          {time, {_alone, at}} <- @said[locale] do
        {put(@time_first[locale], [{"@", at}, {"%", there}]), {:at, tree, @times[time]}}
      end

    until =
      for {_day, said, tree} <- JoinedDays.single_days(locale),
          {time, {alone, _at}} <- @said[locale] do
        {put(@only_until[locale], [{"*", said}, {"$", alone}]), {:at, tree, @times[time]}}
      end

    both =
      for {_day, said, tree} <- JoinedDays.single_days(locale),
          {_alone, at} = @said[locale][:clock] do
        moment = put(hd(@on_a_day[locale]), [{"*", said}, {"@", at}])

        {put(@both_places[locale], [{"$", moment}]), both_places({:at, tree, @times[:clock]})}
      end

    wrong(on_days ++ first ++ until ++ both, locale, now)
  end

  @doc """
  What is wrong with the lines that have two times on a single day.

  """
  @spec wrong_pairs(atom(), DateTime.t()) :: [tuple()]
  def wrong_pairs(locale, now) do
    lines =
      for {_day, said, tree} <- JoinedDays.single_days(locale),
          {one, another} <- some_pairs(@said[locale]),
          {kind, frames} <- [together: tl_or_all(@two_times[locale]), span: @spans[locale]],
          kind == :together or not either_half?(one, another, locale),
          words <- frames do
        {said <> between_words(locale) <> put(words, two(one, another)),
         on_day(kind, tree, time(one), time(another))}
      end

    wrong(lines ++ paid(locale), locale, now)
  end

  defp paid(locale) do
    for {_day, said, tree} <- JoinedDays.single_days(locale),
        {one, another} <- some_pairs(@said[locale]),
        not either_half?(one, another, locale),
        words <- @paid[locale] do
      hours = said <> between_words(locale) <> put(hd(@spans[locale]), two(one, another))

      {put(words, [{"~", hours}]),
       {:at_price, on_day(:span, tree, time(one), time(another)), @rate}}
    end
  end

  @doc """
  What is wrong with the lines that have two times, each on a day of its own.

  """
  @spec wrong_two_moments(atom(), DateTime.t()) :: [tuple()]
  def wrong_two_moments(locale, now) do
    days = Enum.reject(JoinedDays.single_days(locale), fn {day, _, _} -> day == :last_weekday end)
    [on | _more] = @on_a_day[locale]

    lines =
      for {one, first, _first_tree} <- days,
          {another, second, _second_tree} <- days,
          one != another,
          {early, late} <- [{:hour, :late}, {:half, :noon}, {:midnight, :evening}],
          {kind, words} <- @two_moments[locale] do
        [first_tree, second_tree] =
          own_month(trees(kind, one, another, locale), kind, one, another, locale)

        {alone, at} = @said[locale][early]
        {other_alone, other_at} = @said[locale][late]

        {put(words, [
           {"$1", put(on, [{"*", first}, {"@", at}, {"$", alone}])},
           {"$2", put(on, [{"*", second}, {"@", other_at}, {"$", other_alone}])}
         ]),
         two_moments(kind, {:at, first_tree, @times[early]}, {:at, second_tree, @times[late]})}
      end

    # A span that ends before it begins is for its own rules.
    lines
    |> Enum.reject(fn {_phrase, tree} -> backwards?(tree, locale, now) end)
    |> wrong(locale, now)
  end

  @doc """
  What is wrong with the repeats that have a time, or two.

  """
  @spec wrong_repeats(atom(), DateTime.t()) :: [tuple()]
  def wrong_repeats(locale, now) do
    context = context(now, locale)

    wrong_values(repeats_at(locale, context) ++ repeats_twice(locale, context), locale, now)
  end

  @doc """
  What is wrong with the days that have hours, from one to another, with whatever bounds
  a repeat after them.

  """
  @spec wrong_hours(atom(), DateTime.t()) :: [tuple()]
  def wrong_hours(locale, now) do
    context = context(now, locale)
    span = {{:time, 9, 0, 0}, {:time, 17, 0, 0}}

    repeats =
      for {kind, said} <- JoinedDays.repeating_days(locale),
          hours <- @hours[locale],
          {frame, words} <- bounding(locale),
          frame != :for or kind in @every_two_weeks do
        {put(words, [{"*", said}, {"@", hours}]),
         repeated(frame, @repeats[kind], [during: span], context)}
      end

    days =
      for {_day, said, tree} <- JoinedDays.single_days(locale),
          hours <- @hours[locale] do
        {put(hd(@on_a_day[locale]), [{"*", said}, {"@", hours}]),
         {:span, {:at, tree, elem(span, 0)}, elem(span, 1)}}
      end

    wrong_values(repeats, locale, now) ++ wrong(days, locale, now)
  end

  @doc """
  What is wrong with the days that have the hours on one side of a time, or on both.

  """
  @spec wrong_sides(atom(), DateTime.t()) :: [tuple()]
  def wrong_sides(locale, now) do
    context = context(now, locale)

    repeats =
      for {kind, said} <- JoinedDays.repeating_days(locale),
          {time, {alone, _at}} <- @said[locale],
          time != :midnight,
          {side, words} <- @sides[locale],
          not quarter_to?(locale, time, side),
          {frame, frame_words} <- bounding(locale),
          frame != :for or kind in @every_two_weeks,
          # `until 6pm until March` and `from 9am until March`
          frame != :until do
        hours = put(words, [{"$", alone}])

        {put(frame_words, [{"*", said}, {"@", hours}]),
         repeated(frame, @repeats[kind], [during: side(side, @times[time])], context)}
      end

    both =
      for {kind, said} <- JoinedDays.repeating_days(locale) do
        [{:before, before}, _until, {:after, later}, _from] = @sides[locale]

        hours =
          put(before, [{"$", elem(@said[locale][:hour], 0)}]) <>
            @both_sides[locale] <> put(later, [{"$", elem(@said[locale][:evening], 0)}])

        {put(hd(@on_a_day[locale]), [{"*", said}, {"@", hours}]),
         repeat(
           @repeats[kind],
           [during: [side(:before, @times[:hour]), side(:after, @times[:evening])]],
           context
         )}
      end

    wrong_values(repeats ++ both, locale, now) ++ wrong(day_sides(locale), locale, now)
  end

  # `9時15分前` is a quarter to nine.
  defp quarter_to?(locale, time, side) do
    locale == :ja and time == :quarter and side == :before
  end

  # `June 5 until 6pm` is that day at six, and is among the moments.
  defp day_sides(locale) do
    for {_day, said, tree} <- JoinedDays.single_days(locale),
        {time, {alone, _at}} <- @said[locale],
        time != :midnight,
        {{side, words}, index} <- Enum.with_index(@sides[locale]),
        not quarter_to?(locale, time, side),
        index != 1 do
      {put(hd(@on_a_day[locale]), [{"*", said}, {"@", put(words, [{"$", alone}])}]),
       lasting(tree, side(side, @times[time]))}
    end
  end

  defp lasting(day, {{:time, from, from_minute, 0} = time, {:time, to, to_minute, 0}}) do
    minutes = (to - from) * 60 + to_minute - from_minute

    if rem(minutes, 60) == 0 do
      {:lasting, {:at, day, time}, {:quantity, div(minutes, 60), "hour"}}
    else
      {:lasting, {:at, day, time}, {:quantity, minutes, "minute"}}
    end
  end

  defp side(:before, time) do
    {{:time, 0, 0, 0}, time}
  end

  defp side(:after, time) do
    {time, {:time, 24, 0, 0}}
  end

  # The phrases that a repeat and its hours are put in, with the hours after the days and
  # before them.
  defp bounding(locale) do
    Enum.filter(@of_a_repeat[locale], fn {frame, _words} ->
      frame in [:at, :times, :until, :for, :place]
    end)
  end

  defp wrong_values(lines, locale, now) do
    for {phrase, expected} <- lines,
        line = line(phrase, locale, now),
        is_nil(line.formatted) or
          not Reference.same?(expected, Reference.canonical(line.value, locale)) do
      {phrase, read: line.formatted || line.error, tree: line.tree, expected: expected}
    end
  end

  defp repeats_at(locale, context) do
    for {kind, said} <- JoinedDays.repeating_days(locale),
        {time, {_alone, at}} <- @said[locale],
        {frame, words} <- @of_a_repeat[locale],
        frame != :for or kind in @every_two_weeks do
      {put(words, [{"*", said}, {"@", at}]),
       repeated(frame, @repeats[kind], stated(frame, @times[time]), context)}
    end
  end

  # Those that are so long before or after take the time alone.
  defp stated(frame, time) when frame in [:lasting, :before, :after] do
    time
  end

  defp stated(_frame, time) do
    [at: time]
  end

  defp repeats_twice(locale, context) do
    for {kind, said} <- JoinedDays.repeating_days(locale),
        {one, another} <- some_pairs(@said[locale]),
        {bound, frames} <- [at: tl_or_all(@two_times[locale]), during: @spans[locale]],
        bound == :at or not either_half?(one, another, locale),
        words <- frames do
      times = [time(one), time(another)]

      stated =
        if bound == :at do
          [at: Enum.sort(times)]
        else
          [during: List.to_tuple(times)]
        end

      {said <> between_words(locale) <> put(words, two(one, another)),
       repeat(@repeats[kind], stated, context)}
    end
  end

  # ── What a phrase means ──

  defp framed(:alone, moment) do
    moment
  end

  defp framed(frame, moment) when frame in [:before, :minus] do
    {:sub, moment, @length}
  end

  defp framed(frame, moment) when frame in [:after, :plus] do
    {:add, moment, @length}
  end

  defp framed(:until, moment) do
    {:until, "hour", moment}
  end

  defp framed(:how_long, moment) do
    {:until, :length, moment}
  end

  defp framed(:place, moment) do
    {:in_zone, moment, @place}
  end

  defp framed(:lasting, moment) do
    {:lasting, moment, {:quantity, 2, "hour"}}
  end

  # The times of a day are answered in their order.
  defp on_day(:together, day, one, another) do
    [one, another] = Enum.sort([one, another])

    {:together, {:at, day, one}, {:at, day, another}}
  end

  defp on_day(:span, day, one, another) do
    {:span, {:at, day, one}, another}
  end

  # `Monday at 9am to Thursday next week at 5pm` begins on the coming Monday.
  defp trees(:span, one, another, locale)
       when {one, another} in [
              {:weekday, :weekday_next_week},
              {:next_weekday, :weekday}
            ] do
    for day <- [one, another] do
      {_day, _said, tree} = List.keyfind(JoinedDays.single_days(locale), day, 0)
      tree
    end
  end

  defp trees(_kind, one, another, locale) do
    JoinedDays.both(one, another, locale)
  end

  defp no_day(:together, one, another) do
    [one, another] = Enum.sort([one, another])

    {:together, one, another}
  end

  defp no_day(:span, one, another) do
    {:span, one, another}
  end

  # `the 13th at 9am and July 10, 2030 at 10pm` is a moment, and then another.
  defp own_month(trees, :and, :month_day, another, locale) when another != :month_day do
    {_day, _said, tree} = List.keyfind(JoinedDays.single_days(locale), :month_day, 0)
    [tree | tl(trees)]
  end

  defp own_month(trees, _kind, _one, _another, _locale) do
    trees
  end

  defp two_moments(:and, one, another) do
    {:together, one, another}
  end

  defp two_moments(:span, one, another) do
    {:span, one, another}
  end

  defp repeated(frame, repeat, time, context) do
    case frame do
      :at -> repeat(repeat, time, context)
      :times -> repeat(repeat, [{:times, 3} | time], context)
      :until -> repeat(repeat, [{:until, @until} | time], context)
      :for -> repeat(repeat, [{:for, {2, "week"}} | time], context)
      :place -> repeat(repeat, time ++ [zone: @place], context)
      :lasting -> repeat(repeat, [during: {time, later(time, 2)}], context)
      :before -> moved(repeat, time, -3, context)
      :after -> moved(repeat, time, 3, context)
    end
  end

  defp repeat({every, which}, bounds, context) do
    Reference.value({:repeat, every, which, bounds}, context)
  end

  # Those of yesterday on, each moved, that are not over.
  defp moved(repeat, time, hours, context) do
    yesterday = %{context | now: DateTime.add(context.now, -1, :day)}
    {:dates, moments} = repeat(repeat, [times: 8, at: time], yesterday)

    moved =
      moments
      |> Enum.map(&NaiveDateTime.add(&1, hours, :hour))
      |> Enum.reject(&NaiveDateTime.before?(&1, DateTime.to_naive(context.now)))

    {:dates, Enum.take(moved, 5)}
  end

  defp later({:time, hour, minute, second}, hours) do
    {:time, rem(hour + hours, 24), minute, second}
  end

  defp backwards?({:span, from, to}, locale, now) do
    [{:moment, from}, {:moment, to}] =
      Enum.map([from, to], &Reference.value(GrammarCase.next(&1), context(now, locale)))

    not NaiveDateTime.after?(to, from)
  end

  defp backwards?(_together, _locale, _now) do
    false
  end

  # ── Checking ──

  defp wrong(lines, locale, now) do
    context = context(now, locale)

    for {phrase, tree} <- lines,
        expected = expected(tree, context),
        expected != :refused,
        line = line(phrase, locale, now),
        not answered?(line, tree, expected, context) do
      {phrase, read: line.formatted || line.error, tree: line.tree, expected: tree}
    end
  end

  defp expected({:together, one, another}, context) do
    Enum.map([one, another], &Reference.value(GrammarCase.next(&1), context))
  end

  defp expected({:span, one, another}, context) do
    Reference.value({:span, GrammarCase.next(one), GrammarCase.next(another)}, context)
  end

  defp expected(tree, context) do
    Reference.value(tree, context)
  end

  defp answered?(%{formatted: nil}, _tree, _expected, _context) do
    false
  end

  defp answered?(line, tree, expected, context) when is_list(expected) do
    line.tree == tree and is_list(line.value) and
      Reference.same?(expected, Enum.map(line.value, &Reference.canonical(&1, context.locale)))
  end

  defp answered?(line, tree, expected, context) do
    line.tree == tree and
      Reference.same?(expected, Reference.canonical(line.value, context.locale))
  end

  # ── Words ──

  defp pairs(said) do
    for one <- said, another <- said, one != another, do: {one, another}
  end

  # Nothing is left until a time that it is now.
  defp now?({:time, hour, minute, second}, now) do
    {now.hour, now.minute, now.second} == {hour, minute, second}
  end

  # `9h15` is how long something takes where no word says that it is a time.
  defp length?(time, frame, locale) do
    locale == :fr and time in [:hour, :half, :quarter, :late] and
      frame in [:alone, :plus, :minus]
  end

  # `half past 9 to 10pm` is of the evening, and `half past 9 to noon` is not. So is the
  # `9時` of `午後6時から9時`.
  defp either_half?({one, _said}, {another, _other_said}, locale) do
    (locale == :en and :half in [one, another]) or
      (locale == :ja and one == :evening and another in [:hour, :half, :quarter])
  end

  # Each time beside another, once as the first of the two and once as the second.
  defp some_pairs(said) do
    Enum.zip(said, Enum.drop(said, 3) ++ Enum.take(said, 3))
  end

  defp time({time, _said}) do
    @times[time]
  end

  defp two({_one, {alone, at}}, {_another, {other_alone, other_at}}) do
    [{"$1", alone}, {"$2", other_alone}, {"@1", at}, {"@2", other_at}]
  end

  # After a day the first of two times has its word, where a language has one.
  defp tl_or_all([_alone, _first | _more] = frames) do
    tl(frames)
  end

  defp tl_or_all(frames) do
    frames
  end

  defp between_words(:ja) do
    "の"
  end

  defp between_words(_locale) do
    " "
  end

  # `June 5 14:45` is a day and a time, and `June 5 9 in the evening` is nobody's.
  defp two_ways?(_day, time, index, locale) when locale in [:en, :de] do
    index == 1 and time in [:evening, :half, :quarter]
  end

  defp two_ways?(_day, _time, _index, _locale) do
    false
  end

  defp put(words, parts) do
    parts
    |> Enum.reduce(words, fn {mark, said}, words -> String.replace(words, mark, said) end)
    |> contracted()
  end

  defp contracted(words) do
    words
    |> String.replace(" de el ", " del ")
    |> String.replace(" a el ", " al ")
    |> String.replace("jusqu'à à ", "jusqu'à ")
    |> String.replace("jusqu'à le ", "jusqu'au ")
    |> italian()
  end

  # `di le 9:00` is `delle 9:00`, and `a il 13` is `al 13`.
  @doc false
  @spec italian(String.t()) :: String.t()
  def italian(words) do
    Regex.replace(~r/(?<!\p{L})(da|di|a) (il|le|l') ?(?=\d)/u, words, fn _said, word, article ->
      joined = %{"da" => "da", "di" => "de", "a" => "a"}[word]

      case article do
        "il" -> joined <> "l "
        "le" -> joined <> "lle "
        "l'" -> joined <> "ll'"
      end
    end)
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
