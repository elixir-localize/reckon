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
      divided: ["/", "÷", "divided by", "per"],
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
      nothing: ["and", "as"],
      comma: [","]
    ],
    de: [
      plus: ["+", "plus"],
      minus: ["-"],
      less: ["minus"],
      times: ["×", "mal"],
      divided: ["/", "geteilt durch", "durch", "pro"],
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
      nothing: ["und"],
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
      nothing: ["et"],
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
      nothing: ["y"],
      comma: [","]
    ],
    ja: [
      plus: ["+"],
      times: ["×"],
      divided: ["÷"],
      of_reversed: ["の"],
      for: ["で"],
      beside: ["が", "以内", "へ", "、"],
      topic: ["は"],
      nothing: ["と", "後", "前"]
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

  # The pairs that one language does not join though the others do: `20 à 30 €` is
  # from twenty to thirty, and `5. Juni 2027 zu 19 Uhr` is nothing.
  @unjoined %{
    {:de, :at} => [:"date-clock"],
    {:de, :convert} => ~w(number-clock clock-clock date-clock date-date)a,
    {:es, :convert} => ~w(number-money date-clock)a,
    {:fr, :convert} => ~w(number-money)a
  }

  @operations %{
    plus: :add,
    minus: :sub,
    less: :sub,
    times: :mul,
    divided: :div,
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

  # The tree is the one stated, and the answer is what that tree works out to.
  defp expected?(role, left, right, got, locale) do
    case {tree(locale, role, left, right), got} do
      {:refused, :refused} -> true
      {tree, {tree, value}} -> worked_out?(tree, value, locale)
      _other -> false
    end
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

    cond do
      pair in Map.get(@unjoined, {locale, role}, []) ->
        :refused

      # `20時間で30km` is a speed with its time first.
      {locale, role, pair} == {:ja, :for, :"time-length"} ->
        {:div, right, left}

      pair in joined(role) ->
        operation(Map.fetch!(@operations, role), left, right)

      true ->
        other(role, pair, left, right)
    end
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
       when role in [:after, :starting] and pair in [:"time-clock", :"time-date"] do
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

  defp other(role, pair, left, _right)
       when role in [:at, :for, :by, :surface, :starting, :beside] and pair in @first do
    left
  end

  defp other(role, pair, _left, right)
       when role in [:at, :for, :by, :surface, :starting, :beside] and pair in @second do
    right
  end

  # `€20/hour until 7pm` is a sum of money that nothing adds up.
  defp other(:until, pair, _left, _right)
       when pair in [:"speed-clock", :"speed-date", :"rate-clock", :"rate-date"] do
    :refused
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
