defmodule Reckon.Connectives do
  @moduledoc """
  Every kind of value on each side of every word that can stand between two.

  `Reckon.Grammar` says what is read. This says that nothing else is: each pair a
  connective does not join is refused, or is an amount beside a remark, where the
  remark is a number, a day or a time that nothing is done to.

  """

  alias Reckon.{Reference, Sheet}

  @now ~U[2026-12-27 12:00:00Z]

  @kinds [:number, :money, :percent, :length, :time, :clock, :date, :speed, :rate]

  # The two values of each kind, which differ so that it shows which is which.
  @written %{
    en: %{
      number: {"20", "30"},
      money: {"€20", "€30"},
      percent: {"20%", "30%"},
      length: {"20 km", "30 km"},
      time: {"20 hours", "30 hours"},
      clock: {"6pm", "7pm"},
      date: {"June 5, 2027", "June 5, 2028"},
      speed: {"20 km/h", "30 km/h"},
      rate: {"€20/hour", "€30/hour"}
    },
    de: %{
      number: {"20", "30"},
      money: {"20 €", "30 €"},
      percent: {"20 %", "30 %"},
      length: {"20 km", "30 km"},
      time: {"20 Stunden", "30 Stunden"},
      clock: {"18 Uhr", "19 Uhr"},
      date: {"5. Juni 2027", "5. Juni 2028"},
      speed: {"20 km/h", "30 km/h"},
      rate: {"20 €/Stunde", "30 €/Stunde"}
    },
    fr: %{
      number: {"20", "30"},
      money: {"20 €", "30 €"},
      percent: {"20 %", "30 %"},
      length: {"20 km", "30 km"},
      time: {"20 heures", "30 heures"},
      clock: {"18:00", "19:00"},
      date: {"5 juin 2027", "5 juin 2028"},
      speed: {"20 km/h", "30 km/h"},
      rate: {"20 €/heure", "30 €/heure"}
    },
    es: %{
      number: {"20", "30"},
      money: {"20 €", "30 €"},
      percent: {"20 %", "30 %"},
      length: {"20 km", "30 km"},
      time: {"20 horas", "30 horas"},
      clock: {"18:00", "19:00"},
      date: {"5 de junio de 2027", "5 de junio de 2028"},
      speed: {"20 km/h", "30 km/h"},
      rate: {"20 €/hora", "30 €/hora"}
    },
    it: %{
      number: {"20", "30"},
      money: {"20 €", "30 €"},
      percent: {"20 %", "30 %"},
      length: {"20 km", "30 km"},
      time: {"20 ore", "30 ore"},
      clock: {"18:00", "19:00"},
      date: {"5 giugno 2027", "5 giugno 2028"},
      speed: {"20 km/h", "30 km/h"},
      rate: {"20 €/ora", "30 €/ora"}
    },
    ja: %{
      number: {"20", "30"},
      money: {"20ユーロ", "30ユーロ"},
      percent: {"20%", "30%"},
      length: {"20km", "30km"},
      time: {"20時間", "30時間"},
      clock: {"18時", "19時"},
      date: {"2027年6月5日", "2028年6月5日"},
      speed: {"20km/h", "30km/h"},
      rate: {"時給20ユーロ", "時給30ユーロ"}
    }
  }

  # The same kinds written another way: with decimals, in other units, by ISO 8601.
  @also %{
    en: %{
      number: {"7.5", "1,250"},
      money: {"€12.50", "€1,250"},
      percent: {"2.5%", "7.5%"},
      length: {"12 m", "7 m"},
      time: {"45 minutes", "90 minutes"},
      clock: {"6:30 PM", "19:45"},
      date: {"2027-06-05", "2028-06-05"},
      speed: {"12 m/s", "7 m/s"},
      rate: {"€12.50/day", "€1,250/day"}
    },
    de: %{
      number: {"7,5", "1.250"},
      money: {"12,50 €", "1.250 €"},
      percent: {"2,5 %", "7,5 %"},
      length: {"12 m", "7 m"},
      time: {"45 Minuten", "90 Minuten"},
      clock: {"18:30", "19:45"},
      date: {"2027-06-05", "2028-06-05"},
      speed: {"12 m/s", "7 m/s"},
      rate: {"12,50 €/Tag", "1.250 €/Tag"}
    },
    fr: %{
      number: {"7,5", "1 250"},
      money: {"12,50 €", "1 250 €"},
      percent: {"2,5 %", "7,5 %"},
      length: {"12 m", "7 m"},
      time: {"45 minutes", "90 minutes"},
      clock: {"18:30", "19:45"},
      date: {"2027-06-05", "2028-06-05"},
      speed: {"12 m/s", "7 m/s"},
      rate: {"12,50 €/jour", "1 250 €/jour"}
    },
    es: %{
      number: {"7,5", "1250"},
      money: {"12,50 €", "1250 €"},
      percent: {"2,5 %", "7,5 %"},
      length: {"12 m", "7 m"},
      time: {"45 minutos", "90 minutos"},
      clock: {"18:30", "19:45"},
      date: {"2027-06-05", "2028-06-05"},
      speed: {"12 m/s", "7 m/s"},
      rate: {"12,50 €/día", "1250 €/día"}
    },
    it: %{
      number: {"7,5", "1.250"},
      money: {"12,50 €", "1.250 €"},
      percent: {"2,5 %", "7,5 %"},
      length: {"12 m", "7 m"},
      time: {"45 minuti", "90 minuti"},
      clock: {"18:30", "19:45"},
      date: {"2027-06-05", "2028-06-05"},
      speed: {"12 m/s", "7 m/s"},
      rate: {"12,50 €/giorno", "1.250 €/giorno"}
    },
    ja: %{
      number: {"7.5", "1,250"},
      money: {"12.50ユーロ", "1,250ユーロ"},
      percent: {"2.5%", "7.5%"},
      length: {"12m", "7m"},
      time: {"45分間", "90分間"},
      clock: {"18時30分", "19:45"},
      date: {"2027-06-05", "2028-06-05"},
      speed: {"12m/s", "7m/s"},
      rate: {"12.50ユーロ/日", "1,250ユーロ/日"}
    }
  }

  @words %{
    en: [
      plus: ["+", "plus"],
      minus: ["-"],
      less: ["minus"],
      times: ["×", "times"],
      divided: ["/", "÷", "divided by"],
      per: ["per"],
      of: ["of", "out of"],
      on: ["on"],
      off: ["off"],
      at: ["at"],
      for: ["for"],
      in: ["in"],
      to: ["to"],
      until: ["until"],
      after: ["after", "from"],
      before: ["before"],
      by: ["by"],
      more: ["more than"],
      beside: ["with", "without", "over", "or", "than"],
      listed: ["and"],
      nothing: ["as"],
      comma: [","]
    ],
    de: [
      plus: ["+", "plus"],
      minus: ["-"],
      less: ["minus"],
      times: ["×", "mal"],
      divided: ["/", "geteilt durch", "durch"],
      per: ["pro"],
      of: ["von"],
      surface: ["auf"],
      at: ["bei"],
      convert: ["zu"],
      for: ["für"],
      in: ["in"],
      to: ["bis"],
      after: ["nach"],
      starting: ["ab"],
      before: ["vor"],
      more: ["mehr als"],
      beside: ["ohne", "seit", "gegen", "zum", "oder"],
      listed: ["und"],
      comma: [","]
    ],
    fr: [
      plus: ["+", "plus"],
      minus: ["-"],
      less: ["moins"],
      times: ["×", "fois"],
      divided: ["/", "divisé par"],
      of: ["de"],
      surface: ["sur"],
      convert: ["à"],
      for: ["pour"],
      in: ["en"],
      after: ["après"],
      before: ["avant"],
      more: ["de plus que"],
      beside: ["avec", "sans", "depuis", "dès", "ou"],
      listed: ["et"],
      comma: [","]
    ],
    es: [
      plus: ["+", "más"],
      minus: ["-"],
      less: ["menos"],
      times: ["×"],
      divided: ["/", "dividido por", "entre"],
      of: ["de"],
      surface: ["sobre"],
      convert: ["a"],
      in: ["en"],
      after: ["después de"],
      starting: ["desde"],
      before: ["antes de"],
      more: ["más que"],
      beside: ["o"],
      without: ["sin"],
      listed: ["y"],
      comma: [","]
    ],
    it: [
      plus: ["+", "più"],
      minus: ["-"],
      less: ["meno"],
      times: ["×"],
      divided: ["/", "diviso"],
      of: ["di"],
      surface: ["su"],
      convert: ["a"],
      in: ["in"],
      after: ["dopo"],
      starting_or_each: ["da"],
      before: ["prima di"],
      more: ["più di"],
      beside: ["o", "con", "senza"],
      listed: ["e"],
      comma: [","]
    ],
    ja: [
      plus: ["+"],
      times: ["×"],
      divided: ["÷"],
      of_reversed: ["の"],
      for: ["で"],
      beside: ["が", "以内", "へ"],
      pause: ["、"],
      topic: ["は"],
      listed: ["と"],
      nothing: ["後", "前"]
    ]
  }

  @kilometers {:quantity, 20, "kilometer"}
  @further {:quantity, 30, "kilometer"}

  @written_values %{
    number: {{:number, 20}, {:number, 30}},
    money: {{:money, :EUR, 20}, {:money, :EUR, 30}},
    percent: {{:percent, 20}, {:percent, 30}},
    length: {@kilometers, @further},
    time: {{:quantity, 20, "hour"}, {:quantity, 30, "hour"}},
    clock: {{:time, 18, 0, 0}, {:time, 19, 0, 0}},
    date: {{:date, 2027, 6, 5}, {:date, 2028, 6, 5}},
    speed: {{:div, @kilometers, {:unit, "hour"}}, {:div, @further, {:unit, "hour"}}},
    rate:
      {{:div, {:money, :EUR, 20}, {:unit, "hour"}}, {:div, {:money, :EUR, 30}, {:unit, "hour"}}}
  }

  @also_values %{
    number: {{:number, 7.5}, {:number, 1250}},
    money: {{:money, :EUR, Decimal.new("12.5")}, {:money, :EUR, 1250}},
    percent: {{:percent, 2.5}, {:percent, 7.5}},
    length: {{:quantity, 12, "meter"}, {:quantity, 7, "meter"}},
    time: {{:quantity, 45, "minute"}, {:quantity, 90, "minute"}},
    clock: {{:time, 18, 30, 0}, {:time, 19, 45, 0}},
    date: {{:date, 2027, 6, 5}, {:date, 2028, 6, 5}},
    speed:
      {{:div, {:quantity, 12, "meter"}, {:unit, "second"}},
       {:div, {:quantity, 7, "meter"}, {:unit, "second"}}},
    rate:
      {{:div, {:money, :EUR, Decimal.new("12.5")}, {:unit, "day"}},
       {:div, {:money, :EUR, 1250}, {:unit, "day"}}}
  }

  # Two days with one of these between them are two answers.
  @both ~w(and or und oder et ou y o e と 、 ,)

  # Where one of two amounts of a kind is said to be so much of the other, `20 of
  # 30`.
  @share [en: :of, de: :of, es: :of, it: :of, it: :surface, fr: :surface]

  # What so much an hour comes to by a time or a day.
  @ended ~w(speed-clock speed-date rate-clock rate-date)a

  @alike ~w(number-number money-money length-length time-time)a

  # Before what so many cost together, `3 for €10`.
  @together ~w(number-money length-money time-money)a

  # The pairs that one language does not join though the others do: `20 à 30 €` is
  # from twenty to thirty, and `5. Juni 2027 zu 19 Uhr` is nothing.
  @unjoined %{
    {:de, :at} => [:"date-clock"],
    # A number that a speed has nothing to do with is refused.
    {:en, :for} => [:"speed-number"],
    {:de, :for} => [:"speed-number"],
    {:fr, :for} => [:"speed-number"],
    {:de, :convert} => ~w(number-clock clock-clock date-clock date-date)a,
    {:es, :convert} => ~w(number-money)a,
    {:it, :convert} => ~w(number-money)a,
    {:fr, :convert} => ~w(number-money)a,
    {:ja, :for} => ~w(clock-number date-number speed-number)a,
    {:ja, :beside} => ~w(clock-number date-number)a
  }

  @operations %{
    plus: :add,
    minus: :sub,
    less: :sub,
    times: :mul,
    divided: :div,
    per: :div,
    of: :of,
    on: :on,
    surface: :on,
    off: :off,
    at: :at_price,
    convert: :at_price,
    for: :mul,
    in: :div,
    to: :span,
    until: :span
  }

  @of ~w(percent-number percent-money percent-percent percent-length percent-time percent-speed
         percent-rate)a

  # The pairs that each connective joins, whichever language it is said in.
  @joined %{
    plus: ~w(number-number number-percent money-money money-percent percent-percent length-percent
             length-length time-percent time-time time-clock time-date clock-time date-time
             speed-percent speed-speed rate-percent rate-rate)a,
    minus:
      ~w(number-number number-percent money-money money-percent percent-percent length-percent
              length-length time-percent time-time clock-time clock-clock date-time date-date
              speed-percent speed-speed rate-percent rate-rate)a,
    times: ~w(number-number number-money number-percent number-length number-time number-speed
              number-rate money-number money-percent percent-number percent-money percent-percent
              percent-length percent-time percent-speed percent-rate length-number length-percent
              length-length length-time length-speed time-number time-percent time-length time-speed
              time-rate speed-number speed-percent speed-length speed-time speed-speed rate-number
              rate-percent rate-time)a,
    divided: ~w(number-number number-length number-time number-speed money-number money-money
                money-length money-time money-speed money-rate percent-number length-number
                length-length length-time length-speed time-number time-length time-time time-speed
                speed-number speed-length speed-time speed-speed rate-number rate-rate)a,
    of: @of,
    on: @of -- [:"percent-percent"],
    surface: @of -- [:"percent-percent"],
    off: @of -- [:"percent-percent"],
    at: ~w(number-money length-speed time-speed time-rate)a,
    convert: ~w(number-money length-speed time-speed time-rate)a,
    for: ~w(speed-time rate-time)a,
    in: ~w(length-time)a,
    to: ~w(clock-clock date-date)a,
    until: ~w(clock-clock date-date)a
  }

  # An amount beside a number, a day or a time that nothing is done to.
  @first ~w(money-number money-clock money-date percent-number percent-clock percent-date
            length-number length-clock length-date time-number clock-number date-number
            speed-number speed-clock speed-date rate-number rate-clock rate-date)a
  @second ~w(clock-money clock-percent clock-length clock-speed clock-rate date-money
             date-percent date-length date-speed date-rate)a

  # When an amount was, `€20 after 7pm`.
  @dated ~w(money-clock money-date percent-clock percent-date length-clock length-date
            speed-clock speed-date rate-clock rate-date)a

  @doc "The languages the connectives are given in."
  def locales do
    Map.keys(@words)
  end

  @doc "Every pair that is not read as it is said here."
  def wrong(locale) do
    for {role, words} <- Map.fetch!(@words, locale),
        word <- words,
        left <- @kinds,
        right <- @kinds,
        set <- [:written, :also],
        phrase = phrase(locale, {set, left}, word, {set, right}),
        got = read(phrase, locale),
        role = role(role, word, {left, right}),
        not expected?(role, {set, left}, {set, right}, got, locale) do
      {phrase, got}
    end
  end

  @doc "How many pairs there are."
  def count(locale) do
    words =
      @words
      |> Map.fetch!(locale)
      |> Enum.flat_map(fn {_role, words} -> words end)

    2 * length(words) * length(@kinds) ** 2
  end

  defp role(_role, word, {:date, :date}) when word in @both do
    :both
  end

  # `20 et 5 juin 2028` says the month of both once.
  defp role(_role, word, {:number, :date})
       when word in ["oder", "und", "ou", "et", "o", "e", "y", ","] do
    :one_month
  end

  # `5. Juni 2027 von 19 Uhr`, `5 juin 2027 depuis 19:00`
  defp role(_role, word, {:date, :clock}) when word in ["von", "seit", "depuis", "dès"] do
    :after
  end

  # `18 Uhr bei 30` has a remark, which `um 30` is not.
  defp role(:at, "bei", {kind, :number}) when kind in [:clock, :date] do
    :beside
  end

  # `18:00 depuis 30` is no remark either.
  defp role(:beside, word, {kind, :number})
       when word in ["seit", "depuis", "dès"] and kind in [:clock, :date] do
    :starting
  end

  # `6:30 PM over 90 minutes` is as long as `for 90 minutes`.
  defp role(_role, word, {:clock, :time}) when word in ["over", "sur"] do
    :for
  end

  # `20 km without June 5, 2028` leaves out a day that it has not.
  defp role(:beside, word, {kind, left_out})
       when word in ["without", "ohne"] and kind in [:length, :speed] and
              left_out in [:clock, :date] do
    :without
  end

  # `45 minutes dès 19:45`
  defp role(:beside, "dès", {:time, kind}) when kind in [:clock, :date] do
    :after
  end

  # `18時後2028年6月5日`
  defp role(:nothing, "後", {:clock, :date}) do
    :after_on
  end

  defp role(:nothing, "前", {:clock, :date}) do
    :before_on
  end

  defp role(role, _word, _kinds) do
    role
  end

  defp phrase(locale, left, word, right) do
    {first, _second} = written(locale, left)
    {_first, second} = written(locale, right)

    case {locale, word} do
      {:ja, word} -> first <> word <> second
      {_locale, ","} -> first <> ", " <> second
      {_locale, word} -> Enum.join([first, word, second], " ")
    end
  end

  defp written(locale, {:written, kind}) do
    @written
    |> Map.fetch!(locale)
    |> Map.fetch!(kind)
  end

  defp written(locale, {:also, kind}) do
    @also
    |> Map.fetch!(locale)
    |> Map.fetch!(kind)
  end

  defp read(phrase, locale) do
    [line] = Sheet.new(phrase, locale: locale, reference_datetime: @now).lines

    if is_nil(line.formatted) do
      :refused
    else
      {line.tree, line.value}
    end
  end

  defp expected?(:one_month, {:written, _number}, {:written, _date}, got, locale)
       when locale in [:de, :fr, :es, :it] do
    match?({{:together, {:date, 2028, 6, 20}, {:date, 2028, 6, 5}}, [_, _]}, got)
  end

  defp expected?(:one_month, _left, _right, got, _locale) do
    got == :refused
  end

  defp expected?(:both, _left, _right, got, _locale) do
    {first, second} = @written_values.date

    match?({{:together, ^first, ^second}, [_, _]}, got) and
      Enum.map(elem(got, 1), &Tempo.to_date!/1) == [~D[2027-06-05], ~D[2028-06-05]]
  end

  # The tree is the one stated, and the answer is what that tree works out to.
  defp expected?(role, left, right, got, locale) do
    case {tree(locale, role, left, right), got} do
      {:refused, :refused} -> true
      {tree, {tree, value}} -> worked_out?(tree, value, locale)
      _other -> false
    end
  end

  defp worked_out?({:together, one, another}, [first, second], locale) do
    worked_out?(one, first, locale) and worked_out?(another, second, locale)
  end

  defp worked_out?(tree, value, locale) do
    context = %{now: @now, locale: locale, names: %{}, lines: %{}}

    tree
    |> by_rate()
    |> Reference.value(context)
    |> Reference.same?(Reference.canonical(value, locale))
  end

  # Hours of money are nothing until they are hours at a rate.
  defp by_rate({:div, {:mul, left, {:money, _, _} = money}, unit}) do
    {:mul, left, {:div, money, unit}}
  end

  defp by_rate(tree) do
    tree
  end

  defp tree(locale, role, {set, left_kind}, {set, right_kind}) do
    pair = :"#{left_kind}-#{right_kind}"
    left = value(set, left_kind, 1)
    right = value(set, right_kind, 2)
    {first, _second} = written(locale, {set, left_kind})
    {_first, second} = written(locale, {set, right_kind})

    as_lengths(role, pair, {hours(first, left), hours(second, right)}) ||
      in_language(locale, role, pair, {left, right}) ||
      of_amounts(role, pair, left, right) ||
      in_general(role, pair, left, right)
  end

  # What is said in some of the languages and not in the others.
  # `las 18:00 de 5 de junio`, `18:00 à 5 juin`
  defp in_language(locale, role, :"clock-date", {left, right})
       when {locale, role} in [{:fr, :convert}, {:es, :of}, {:it, :of}] do
    {:at, right, left}
  end

  # `18時30分、90分間` is a time and how long it lasts, whichever comes first, where that is
  # no more than a day.
  defp in_language(:ja, :pause, :"clock-time", {clock, {:quantity, _, "minute"} = length}) do
    today(clock, length)
  end

  defp in_language(:ja, role, :"time-clock", {length, clock})
       when role in [:pause, :of_reversed] do
    today(clock, length)
  end

  # `20 € e 30`
  defp in_language(:it, :listed, :"money-number", {{:money, code, amount}, {:number, cents}})
       when cents in 0..99 do
    {:money, code, amount |> Decimal.add(Decimal.new(1, cents, -2)) |> Decimal.normalize()}
  end

  # `bis` is until, and is to where there is a beginning.
  defp in_language(:de, :to, pair, {left, right}) when pair in @ended or pair == :"date-clock" do
    other(:until, pair, left, right)
  end

  defp in_language(locale, role, pair, {left, right}) do
    cond do
      pair in Map.get(@unjoined, {locale, role}, []) ->
        :refused

      # `10 m sur 12 m` is an area.
      {locale, role} in @share and pair in @alike and {locale, pair} != {:fr, :"length-length"} ->
        {:what_percent, :percent_of, left, right}

      role == :for ->
        for_so_many(locale, pair, left, right)

      true ->
        nil
    end
  end

  defp today(clock, length) do
    {:lasting, {:at, {:relative, :day, 0}, clock}, length}
  end

  # `20時間で30km` is a speed with its time first.
  defp for_so_many(:ja, :"time-length", left, right) do
    {:div, right, left}
  end

  # `18:30 für 90 Minuten`
  defp for_so_many(locale, :"clock-time", clock, {:quantity, _, "minute"} = length)
       when locale != :ja do
    today(clock, length)
  end

  defp for_so_many(locale, pair, _left, right) when locale != :ja and pair in @together do
    right
  end

  defp for_so_many(_locale, _pair, _left, _right) do
    nil
  end

  defp of_amounts(role, :"money-money", left, right) when role in [:listed, :comma, :pause] do
    {:add, left, right}
  end

  defp of_amounts(_role, _pair, _left, _right) do
    nil
  end

  defp in_general(role, pair, left, right) do
    if pair in joined(role) do
      operation(Map.fetch!(@operations, role), left, right)
    else
      other(role, pair, left, right)
    end
  end

  # `18:30 + 19:45` are no times of a day. One with a word for the hour is.
  defp hours(written, {:time, hour, minute, 0} = time) do
    cond do
      not (written =~ ~r/^\d+:\d\d$/) -> time
      minute == 0 -> {:quantity, hour, "hour"}
      true -> {:quantity, hour + minute / 60, "hour"}
    end
  end

  defp hours(_written, value) do
    value
  end

  defp as_lengths(:plus, :"clock-clock", {{:quantity, _, _} = left, {:quantity, _, _} = right}) do
    {:add, left, right}
  end

  defp as_lengths(role, :"clock-number", {{:quantity, _, _} = left, right})
       when role in [:times, :divided] do
    {Map.fetch!(@operations, role), left, right}
  end

  defp as_lengths(:times, :"number-clock", {left, {:quantity, _, _} = right}) do
    {:mul, left, right}
  end

  defp as_lengths(_role, _pair, _values) do
    nil
  end

  defp joined(:per) do
    joined(:divided)
  end

  defp joined(:less) do
    joined(:minus)
  end

  defp joined(role) do
    Map.get(@joined, role, [])
  end

  # A product with a rate is put as it is read, from the left.
  defp operation(:mul, left, {:div, amount, unit}) do
    {:div, {:mul, left, amount}, unit}
  end

  defp operation(operation, left, right) do
    {operation, left, right}
  end

  # Two times are answered in order of the clock.
  defp other(:listed, :"clock-clock", left, right) do
    [first, second] = Enum.sort([left, right])

    {:together, first, second}
  end

  # `20 - 7pm` and `20 to 7pm` begin at eight in the evening.
  defp other(role, :"number-clock", {:number, 20}, right) when role in [:to, :convert] do
    {:span, {:time, 20, 0, 0}, right}
  end

  defp other(:minus, :"number-clock", {:number, 20}, right) do
    {:sub, {:time, 20, 0, 0}, right}
  end

  defp other(:convert, pair, left, right) when pair in [:"clock-clock", :"date-date"] do
    {:span, left, right}
  end

  # Italian has one word for `from` and for what each of something costs: `20 ore da
  # 30 €/ora`.
  defp other(:starting_or_each, :"time-rate", left, right) do
    {:at_price, left, right}
  end

  defp other(:for, :"speed-length", left, right) do
    {:at_price, left, right}
  end

  defp other(role, pair, left, right)
       when role in [:by, :surface] and pair == :"length-length" do
    {:mul, left, right}
  end

  defp other(role, :"clock-date", left, right) when role in [:on, :comma] do
    {:at, right, left}
  end

  defp other(role, :"date-clock", left, right)
       when role in [:at, :convert, :comma, :of_reversed] do
    {:at, left, right}
  end

  defp other(role, pair, left, right)
       when role in [:after, :starting, :starting_or_each] and
              pair in [:"time-clock", :"time-date"] do
    {:add, right, left}
  end

  defp other(role, pair, left, right)
       when role in [:before, :until] and pair in [:"time-clock", :"time-date"] do
    {:sub, right, left}
  end

  defp other(:more, pair, left, right)
       when pair in [:"number-number", :"money-money", :"length-length", :"time-time"] do
    {:add, right, left}
  end

  defp other(:more, pair, left, right) when pair in @of and pair != :"percent-percent" do
    {:on, left, right}
  end

  defp other(:of_reversed, pair, left, {:percent, _} = right)
       when pair not in [:"clock-percent", :"date-percent"] do
    {:of, right, left}
  end

  # `6pm at 30` is no hour and no remark.
  defp other(role, pair, _left, _right)
       when role in [:at, :starting, :starting_or_each] and
              pair in [:"clock-number", :"date-number"] do
    :refused
  end

  defp other(role, pair, left, _right)
       when role in [:at, :for, :by, :surface, :starting, :starting_or_each, :beside, :pause] and
              pair in @first do
    left
  end

  defp other(role, pair, _left, right)
       when role in [:at, :for, :by, :surface, :starting, :starting_or_each, :beside, :pause] and
              pair in @second do
    right
  end

  # `June 5, 2027 until 7pm` and `by 7pm` are that day at seven.
  defp other(role, :"date-clock", left, right) when role in [:until, :by] do
    {:at, left, right}
  end

  # `June 5, 2027 before 7pm` is the hours of that day until then, and `after 7pm` those
  # that are left of it.
  defp other(:before, :"date-clock", date, clock) do
    hours_of(date, {:time, 0, 0, 0}, clock)
  end

  defp other(role, :"date-clock", date, clock)
       when role in [:after, :starting, :starting_or_each] do
    hours_of(date, clock, {:time, 24, 0, 0})
  end

  defp other(:after_on, :"clock-date", clock, date) do
    hours_of(date, clock, {:time, 24, 0, 0})
  end

  defp other(:before_on, :"clock-date", clock, date) do
    hours_of(date, {:time, 0, 0, 0}, clock)
  end

  # `€20/hour until 7pm`, for as many hours as that is from now.
  # Nothing says what a part of a day is paid.
  defp other(:until, pair, {:div, _amount, {:unit, unit}} = left, right) when pair in @ended do
    if {unit, elem(right, 0)} == {"day", :time} do
      :refused
    else
      {:mul, left, {:until, unit, right}}
    end
  end

  defp other(role, pair, left, _right)
       when role in [:on, :until, :after, :before, :comma] and pair in @dated do
    left
  end

  # `18時の時給30ユーロ`, and `時給20ユーロは19時` with its topic first. `30ユーロ/日`
  # has no word for a wage before it.
  defp other(role, pair, _left, {:div, _amount, {:unit, "hour"}} = right)
       when role in [:of_reversed, :topic] and pair in [:"clock-rate", :"date-rate"] do
    right
  end

  defp other(:topic, pair, {:div, _amount, {:unit, "hour"}} = left, _right)
       when pair in [:"rate-clock", :"rate-date"] do
    left
  end

  # `slept 20 hours on June 5`
  defp other(:on, :"time-date", left, _right) do
    left
  end

  defp other(:comma, pair, _left, right) when pair in @second do
    right
  end

  defp other(_role, _pair, _left, _right) do
    :refused
  end

  defp hours_of(date, {:time, from, from_minute, 0} = time, {:time, to, to_minute, 0}) do
    minutes = (to - from) * 60 + to_minute - from_minute

    length =
      if rem(minutes, 60) == 0 do
        {:quantity, div(minutes, 60), "hour"}
      else
        {:quantity, minutes, "minute"}
      end

    {:lasting, {:at, date, time}, length}
  end

  defp value(:also, kind, side) do
    @also_values
    |> Map.fetch!(kind)
    |> elem(side - 1)
  end

  defp value(:written, kind, side) do
    @written_values
    |> Map.fetch!(kind)
    |> elem(side - 1)
  end
end
