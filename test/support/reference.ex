defmodule Reckon.Reference do
  @moduledoc """
  What a `t:Reckon.Tree.t/0` means, worked out a second time.

  This is the arithmetic and the calendar of the grammar with nothing in it from
  Reckon, Localize, Tempo or Unity: `Date`, `DateTime` and numbers alone. A test
  compares it with the answer of a line, so an answer is checked by something
  that cannot be wrong in the same way.

  A value is one of:

  * `{:number, number}`, `{:percent, number}` and `{:money, code, number}`.

  * `{:quantity, number, dimensions}`, in the base unit of each dimension.

  * `{:days, first, last}` for a date, a week, a month or any other run of days.

  * `{:clock, seconds}` for a time of day, and `{:moment, naive}` or
    `{:moment, utc, zone}` for a time on a day.

  * `{:length, months, seconds}` for the time between two others, and `{:hours, from,
    to}` for its ends on another clock.

  * `{:dates, dates}`, whose members are days, moments, or pairs of the moments
    something begins and ends at, `{:weekday, number}`, `{:rate, money, dimensions}` and
    `true` or `false`.

  """

  alias Reckon.Grammar.Words
  alias Reckon.Tags

  @units %{
    "second" => {1, :time},
    "minute" => {60, :time},
    "hour" => {3600, :time},
    "day" => {86_400, :time},
    "night" => {1, :night},
    "week" => {604_800, :time},
    "fortnight" => {1_209_600, :time},
    "month" => {1, :months},
    "quarter" => {3, :months},
    "decade" => {120, :months},
    "year" => {12, :months},
    "meter" => {1, :length},
    "kilometer" => {1000, :length},
    "centimeter" => {0.01, :length},
    "foot" => {0.3048, :length},
    "inch" => {0.0254, :length},
    "mile" => {1609.344, :length},
    "ounce" => {0.028349523125, :mass},
    "gram" => {0.001, :mass},
    "milligram" => {0.000001, :mass},
    "kilogram" => {1, :mass},
    "pound" => {0.45359237, :mass},
    "stone" => {6.35029318, :mass},
    "liter" => {1, :volume},
    "milliliter" => {0.001, :volume},
    "cubic-meter" => {1000, :volume},
    "fluid-ounce" => {0.0295735295625, :volume},
    "tablespoon" => {0.01478676478125, :volume},
    "osaji" => {0.015, :volume},
    "kilometer-per-hour" => {1000 / 3600, %{length: 1, time: -1}},
    "gallon-imperial" => {4.54609, :volume},
    "mile-per-gallon-imperial" => {1609.344 / 4.54609, %{length: 1, volume: -1}},
    "fluid-ounce-imperial" => {0.0284130625, :volume},
    "gallon" => {3.785411784, :volume},
    "mile-per-gallon" => {1609.344 / 3.785411784, %{length: 1, volume: -1}},
    "watt" => {1, :power},
    "kilowatt" => {1000, :power},
    "metric-horsepower" => {75 * 9.80665, :power},
    "zentner" => {50, :mass},
    "go-jp" => {0.18039068, :volume},
    "sho-jp" => {1.8039068, :volume},
    "tsubo" => {400 / 121, {:length, 2}},
    "watt-hour" => {3600, %{power: 1, time: 1}},
    "kilowatt-hour" => {3_600_000, %{power: 1, time: 1}},
    "square-meter" => {1, {:length, 2}},
    "square-foot" => {0.09290304, {:length, 2}},
    "meter-per-second" => {1, %{length: 1, time: -1}},
    "kilobyte" => {0.001, :data},
    "megabyte" => {1, :data},
    "megabit" => {0.125, :data},
    "gigabyte" => {1000, :data}
  }

  # The first day of the week, and how many of the days of a year its first week
  # has. From the CLDR charts.
  @weeks %{
    en: {7, 1},
    "en-GB": {1, 4},
    "en-AU": {1, 1},
    de: {1, 4},
    fr: {1, 4},
    es: {1, 4},
    it: {1, 4},
    ja: {7, 1}
  }

  # The hours that CLDR has for the parts of a day. A German and a French night begins
  # at midnight, at the end of the day that it is the night of.
  @parts %{
    en: %{
      morning: {{:time, 0, 0, 0}, {:time, 12, 0, 0}},
      afternoon: {{:time, 12, 0, 0}, {:time, 18, 0, 0}},
      evening: {{:time, 18, 0, 0}, {:time, 21, 0, 0}},
      night: {{:time, 21, 0, 0}, {:time, 24, 0, 0}}
    },
    de: %{
      morning: {{:time, 5, 0, 0}, {:time, 10, 0, 0}},
      afternoon: {{:time, 13, 0, 0}, {:time, 18, 0, 0}},
      evening: {{:time, 18, 0, 0}, {:time, 24, 0, 0}},
      night: {{:time, 24, 0, 0}, {:time, 29, 0, 0}}
    },
    fr: %{
      morning: {{:time, 4, 0, 0}, {:time, 12, 0, 0}},
      afternoon: {{:time, 12, 0, 0}, {:time, 18, 0, 0}},
      evening: {{:time, 18, 0, 0}, {:time, 24, 0, 0}},
      night: {{:time, 24, 0, 0}, {:time, 28, 0, 0}}
    },
    es: %{
      morning: {{:time, 6, 0, 0}, {:time, 12, 0, 0}},
      afternoon: {{:time, 12, 0, 0}, {:time, 20, 0, 0}},
      night: {{:time, 20, 0, 0}, {:time, 24, 0, 0}}
    },
    it: %{
      morning: {{:time, 6, 0, 0}, {:time, 12, 0, 0}},
      afternoon: {{:time, 12, 0, 0}, {:time, 18, 0, 0}},
      evening: {{:time, 18, 0, 0}, {:time, 24, 0, 0}},
      night: {{:time, 24, 0, 0}, {:time, 30, 0, 0}}
    },
    ja: %{
      morning: {{:time, 4, 0, 0}, {:time, 12, 0, 0}},
      afternoon: {{:time, 12, 0, 0}, {:time, 24, 0, 0}},
      evening: {{:time, 16, 0, 0}, {:time, 19, 0, 0}},
      night: {{:time, 19, 0, 0}, {:time, 23, 0, 0}}
    }
  }

  @zone_database Tz.TimeZoneDatabase

  @type context :: %{now: DateTime.t(), locale: atom(), names: map(), lines: map()}

  @doc """
  The value of a tree.

  ### Arguments

  * `tree` is a `t:Reckon.Tree.t/0`.

  * `context` has the moment it is `:now`, the `:locale`, the values of the
    `:names` a sheet has declared and those of its `:lines`.

  ### Returns

  * A value, as the module describes them.

  """
  @spec value(Reckon.Tree.t(), context()) :: term()
  # A part names no hour, so what is counted from it or to it is counted in days.
  def value({:day_part, part, day}, context) do
    {:days, day, day} = value(day, context)

    {:day_part, hours(part, context), day}
  end

  def value({sign, {:day_part, part, day}, {:quantity, _count, unit} = length}, context)
      when sign in [:add, :sub] do
    if unit in ["hour", "minute", "second"] do
      :refused
    else
      {:days, day, day} = value({sign, day, length}, context)

      {:day_part, hours(part, context), day}
    end
  end

  def value({:until, unit, {:day_part, _part, day}}, context) do
    value({:until, unit, day}, context)
  end

  def value({:span, {:day_part, _part, from}, {:day_part, _other, to}}, context) do
    value({:span, from, to}, context)
  end

  def value({:span, {:weekday, :coming, _} = from, {:weekday, :coming, _} = to}, context) do
    {:days, from, from} = value(from, context)
    {:days, to, to} = value(to, context)

    # `Monday to Wednesday` is to the Wednesday after the Monday.
    if Date.before?(to, from) do
      {:length, 0, (Date.diff(to, from) + 7) * 86_400}
    else
      {:length, 0, Date.diff(to, from) * 86_400}
    end
  end

  def value({:number, number}, _context) do
    {:number, number}
  end

  def value({:percent, number}, _context) do
    {:percent, number}
  end

  def value({:money, code, %Decimal{} = number}, _context) do
    {:money, code, Decimal.to_float(number)}
  end

  def value({:money, code, number}, _context) do
    {:money, code, number}
  end

  # A fluid ounce and a gallon are of another size in Britain and Australia.
  def value({:quantity, number, unit}, %{locale: locale})
      when locale in [:"en-GB", :"en-AU"] and unit in ["fluid-ounce", "mile-per-gallon"] do
    quantity(number, unit <> "-imperial")
  end

  def value({:quantity, number, unit}, _context) do
    quantity(number, unit)
  end

  def value({:length, parts}, _context) do
    {:length, parts[:month], parts[:day] * 86_400}
  end

  def value({:unit, unit}, context) do
    value({:quantity, 1, unit}, context)
  end

  def value({:variable, name}, context) do
    case Map.fetch!(context.names, name) do
      :now -> value(:now, context)
      value -> value
    end
  end

  def value({:line, number}, context) do
    Map.fetch!(context.lines, number)
  end

  # ── Now ──

  # `Monday at 9am to Friday at 5pm` is to the Friday after the Monday.
  def value(
        {:span, {:at, {:weekday, :coming, _}, _} = from, {:at, {:weekday, :coming, _}, _} = to},
        context
      ) do
    {:moment, from} = value(from, context)
    {:moment, to} = value(to, context)

    if NaiveDateTime.before?(to, from) do
      between({:moment, from}, {:moment, NaiveDateTime.add(to, 7, :day)})
    else
      between({:moment, from}, {:moment, to})
    end
  end

  def value({:lasting, moment, {:quantity, count, unit}}, context) do
    {:moment, from} = value(moment, context)

    {:dates, [{from, NaiveDateTime.add(from, count, String.to_existing_atom(unit))}]}
  end

  # `now` is the same moment on every clock.
  def value({:span, :now, {:in_zone, {:time, _, _, _}, _} = there}, context) do
    {:length, 0, Integer.mod(DateTime.diff(instant(there, context), context.now), 86_400)}
  end

  def value({:span, {:time, _, _, _} = time, :now}, context) do
    {:clock, seconds} = value(time, context)

    {:length, 0, Integer.mod(clock(DateTime.to_time(context.now)) - seconds, 86_400)}
  end

  def value({:sub, {:time, _, _, _} = time, :now}, context) do
    {:clock, seconds} = value(time, context)

    {:length, 0, abs(clock(DateTime.to_time(context.now)) - seconds)}
  end

  # ── Arithmetic ──

  def value({:at_price, count, price}, context) do
    at_price(value(count, context), value(price, context), context)
  end

  def value({:on, {:tax, name, nil}, base}, context) do
    {:percent, rate} = Map.fetch!(context.names, name)

    scale(value(base, context), rate / 100)
  end

  def value({operation, {:percent, rate}, base}, context) when operation in [:of, :on, :off] do
    share =
      case operation do
        :of -> rate / 100
        :on -> 1 + rate / 100
        :off -> 1 - rate / 100
      end

    scale(value(base, context), share)
  end

  def value({:of, share, base}, context) do
    {:number, share} = value(share, context)

    scale(value(base, context), share)
  end

  def value({:what_percent, :percent_of, part, whole}, context) do
    {part, whole} = alike(value(part, context), value(whole, context))

    {:percent, part / whole * 100}
  end

  def value({:what_percent, :percent_more, part, whole}, context) do
    {part, whole} = alike(value(part, context), value(whole, context))

    {:percent, (part - whole) / whole * 100}
  end

  def value({:what_percent, :percent_off, part, whole}, context) do
    {part, whole} = alike(value(part, context), value(whole, context))

    {:percent, (whole - part) / whole * 100}
  end

  def value({:factorial, value}, context) do
    {:number, number} = value(value, context)

    {:number, Enum.reduce(1..number//1, 1, &(&1 * &2))}
  end

  def value({:aggregate, wanted, {:through, from, to}}, _context) do
    {:number, aggregate(wanted, Enum.to_list(from..to))}
  end

  def value({:aggregate, wanted, values}, context) do
    values = Enum.map(values, &value(&1, context))
    numbers = Enum.map(values, &elem(&1, tuple_size(&1) - 1 - measured(&1)))

    put_amount(hd(values), aggregate(wanted, numbers))
  end

  def value({:zone_difference, a, b}, context) do
    [a, b] =
      Enum.map([a, b], fn zone ->
        there = DateTime.shift_zone!(context.now, zone, @zone_database)

        there.utc_offset + there.std_offset
      end)

    {:length, 0, abs(a - b)}
  end

  def value({:difference, a, b}, context) do
    {:number, a} = value(a, context)
    {:number, b} = value(b, context)

    {:number, max(a, b) - min(a, b)}
  end

  def value({:whole, part, {:percent, rate}}, context) do
    scale(value(part, context), 100 / rate)
  end

  # `a` is to `b` as `c` is to the answer.
  def value({:proportion, {:number, a}, {:number, b}, {:number, c}}, _context) do
    {:number, b * c / a}
  end

  def value({operation, left, right}, context)
      when operation in [:add, :sub, :mul, :div, :mod, :pow] do
    arithmetic(operation, value(left, context), value(right, context), context)
  end

  def value({:finance, kind, amounts}, _context) do
    %{principal: {:money, code, principal}, rate: {:percent, rate}, years: {:number, years}} =
      amounts

    {:money, code, finance(kind, principal, rate / 100, years)}
  end

  # ── Days ──

  def value({:date, year, month, day}, context) do
    day(dated(year, context, &Date.new!(&1, month, day)))
  end

  def value({:holiday, side, name}, context) when side in [:next, :last] do
    today = today(context)
    days = Enum.map((today.year - 1)..(today.year + 1), &holiday(name, &1, context.locale))

    day =
      if side == :next do
        Enum.find(days, &Date.after?(&1, today))
      else
        days
        |> Enum.reverse()
        |> Enum.find(&Date.before?(&1, today))
      end

    {:days, day, day}
  end

  def value({:holiday, year, name}, context) do
    day(dated(year, context, &holiday(name, &1, context.locale)))
  end

  def value({:day, side, number}, context) do
    {first, step} =
      if side == :last do
        {Date.add(today(context), -1), -1}
      else
        {today(context), 1}
      end

    first
    |> Stream.iterate(&Date.add(&1, step))
    |> Enum.find(&(&1.day == number))
    |> day()
  end

  def value({:named_day, weekday, {:day, side, number}}, context) do
    {first, step} =
      if side == :coming do
        {today(context), 1}
      else
        {Date.add(today(context), -1), -1}
      end

    day =
      first
      |> Stream.iterate(&Date.add(&1, step))
      |> Enum.find(&(&1.day == number and Date.day_of_week(&1) == weekday))

    {:days, day, day}
  end

  def value({:named_day, weekday, date}, context) do
    {:days, day, day} = value(date, context)
    ^weekday = Date.day_of_week(day)

    {:days, day, day}
  end

  def value({:month, side, month}, context) when side in [:next, :last] do
    today = today(context)
    years = (today.year - 1)..(today.year + 1)
    months = Enum.map(years, &Date.new!(&1, month, 1))
    this = Date.beginning_of_month(today)

    first =
      if side == :next do
        Enum.find(months, &Date.after?(&1, this))
      else
        months
        |> Enum.reverse()
        |> Enum.find(&Date.before?(&1, this))
      end

    month(first)
  end

  def value({:month, year, month}, context) do
    month(period_dated(year, context, month, month))
  end

  def value({:quarter, year, quarter}, context) do
    months(period_dated(year, context, quarter * 3 - 2, quarter * 3 - 1), 3)
  end

  def value({:half, year, half}, context) do
    months(period_dated(year, context, half * 6 - 5, half * 6 - 3), 6)
  end

  def value({:year, year}, context) do
    months(Date.new!(year(year, context), 1, 1), 12)
  end

  def value({:decade, year}, _context) do
    months(Date.new!(year, 1, 1), 120)
  end

  def value({:approximate, year}, context) do
    value(year, context)
  end

  # The weekday to come may be today, and the next and the last are not.
  def value({:weekday, side, weekday}, context) do
    today = today(context)

    offset =
      case side do
        :last -> -(Integer.mod(Date.day_of_week(today) - weekday - 1, 7) + 1)
        :coming -> Integer.mod(weekday - Date.day_of_week(today), 7)
        :next -> Integer.mod(weekday - Date.day_of_week(today) - 1, 7) + 1
      end

    day(Date.add(today, offset))
  end

  def value({:relative, unit, offset}, context) do
    today = today(context)

    case unit do
      :day -> day(Date.add(today, offset))
      :week -> week(Date.add(today, offset * 7), context)
      :weekend -> weekend(today, offset)
      :month -> month(Date.shift(Date.beginning_of_month(today), month: offset))
      :quarter -> months(Date.shift(quarter(today), month: offset * 3), 3)
      :year -> months(Date.new!(today.year + offset, 1, 1), 12)
    end
  end

  def value({:week_of, day}, context) do
    {:days, first, _last} = value(day, context)

    week(first, context)
  end

  def value({:weekday_in, weekday, week}, context) do
    {:days, first, last} = value(week, context)

    first
    |> Date.range(last)
    |> Enum.find(&(Date.day_of_week(&1) == weekday))
    |> day()
  end

  # The last day of a month that has no year is the one nearest today.
  def value({:nth, -1, :day, {:month, :nearest, month}}, context) do
    day(dated(:nearest, context, &Date.end_of_month(Date.new!(&1, month, 1))))
  end

  def value({:nth, position, :day, period}, context) do
    {:days, first, last} = value(period, context)

    if position < 0 do
      day(Date.add(last, position + 1))
    else
      day(Date.add(first, position - 1))
    end
  end

  def value({:stretch, _part, period}, context) do
    value(period, context)
  end

  def value({:nth, position, {:weekday, weekday}, period}, context) do
    {:days, first, last} = value(period, context)

    first
    |> Date.range(last)
    |> Enum.filter(&(Date.day_of_week(&1) == weekday))
    |> Enum.at(index(position))
    |> day()
  end

  def value({:nth, position, :workday, period}, context) do
    {:days, first, last} = value(period, context)

    first
    |> Date.range(last)
    |> Enum.filter(&(Date.day_of_week(&1) in 1..5))
    |> Enum.at(index(position))
    |> day()
  end

  # A weekend is where its Saturday is.
  def value({:nth, position, :weekend, period}, context) do
    {:days, saturday, saturday} = value({:nth, position, {:weekday, 6}, period}, context)

    {:days, saturday, Date.add(saturday, 1)}
  end

  # The first week of a period is the first with enough of its days in it.
  def value({:nth, position, :iso_week, period}, context) do
    value({:nth, position, :week, period}, %{context | locale: :de})
  end

  def value({:nth, position, :week, period}, context) do
    {first_day, enough} = Map.fetch!(@weeks, context.locale)
    {:days, first, last} = near_week_period(period, position, context)
    start = Date.beginning_of_week(first, starting(first_day))

    weeks =
      start
      |> Date.range(last, 7)
      |> Enum.filter(&(days_in(&1, first, last) >= enough))

    index =
      if position < 0 do
        position
      else
        position - 1
      end

    monday = Enum.at(weeks, index)

    {:days, monday, Date.add(monday, 6)}
  end

  # A day's place among the weeks is the one whose first and last day it is between.
  def value({:place_in_year, :day, day}, context) do
    {:days, day, day} = value(day, context)

    {:number, Date.diff(day, Date.new!(day.year - 1, 12, 31))}
  end

  def value({:place_in_year, :iso_week, day}, context) do
    {:days, day, day} = value(day, context)
    {_year, week} = :calendar.iso_week_number(Date.to_erl(day))

    {:number, week}
  end

  def value({:place_in_year, :week, day}, context) do
    {:days, day, day} = value(day, context)
    {first_day, enough} = Map.fetch!(@weeks, context.locale)

    # The week belongs to the year that has the day which is the last that may be in
    # the year before.
    start = Date.beginning_of_week(day, starting(first_day))
    decides = Date.add(start, 7 - enough)

    {:number, div(Date.day_of_year(decides) - 1, 7) + 1}
  end

  def value({:leap_year?, {:year, year}}, _context) do
    (rem(year, 4) == 0 and rem(year, 100) != 0) or rem(year, 400) == 0
  end

  def value({:weekday_of, day}, context) do
    {:days, day, day} = value(day, context)

    {:weekday, Date.day_of_week(day)}
  end

  # ── Times ──

  def value(:now, context) do
    {:moment, DateTime.to_naive(context.now)}
  end

  def value({:time, hour, minute, second}, _context) do
    {:clock, hour * 3600 + minute * 60 + second}
  end

  def value({:at, day, time}, context) do
    {:days, day, day} = value(day, context)
    {:clock, seconds} = value(time, context)

    {:moment, moment(day, seconds)}
  end

  # The hours of today in one place, as the clocks of another have them.
  def value({:convert, {:span, from, {:in_zone, to, there}}, {:zone, zone}}, context) do
    [from, to] =
      Enum.map([from, to], fn time ->
        {:clock, seconds} = value(time, context)

        today(context)
        |> DateTime.new!(Time.from_seconds_after_midnight(seconds), there, @zone_database)
        |> DateTime.shift_zone!(zone, @zone_database)
        |> DateTime.to_time()
      end)

    {:hours, from, to}
  end

  # `in Berlin` after a time is where the time is.
  def value({:in_zone, _time, zone} = there, context) do
    {:moment, DateTime.shift_zone!(instant(there, context), "Etc/UTC"), zone}
  end

  def value({:convert, value, {:zone, zone}}, context) do
    {:moment, DateTime.shift_zone!(instant(value, context), "Etc/UTC"), zone}
  end

  def value({:convert, day, {:calendar, _calendar}}, context) do
    value(day, context)
  end

  def value({:convert, {:span, from, to}, {:unit, unit}}, context) do
    until(value(from, context), value(to, context), unit)
  end

  def value({:convert, period, {:unit, "day"}}, context)
      when elem(period, 0) in [:month, :year] do
    {:days, first, last} = value(period, context)

    value({:quantity, Date.diff(last, first) + 1, "day"}, context)
  end

  # An amount a day by the month or the year, which have no number of days.
  def value(
        {:convert, {:div, {:money, _, _}, {:unit, length}} = rate,
         {:div, {:currency, _code}, {:unit, period}}},
        context
      )
      when length in ["hour", "day", "week"] and period in ["month", "year"] do
    value({:per, rate, period}, context)
  end

  # The same amount in another unit. Miles a gallon and litres for a distance are
  # one over the other.
  def value({:convert, value, {:unit, unit}}, context) do
    case value(value, context) do
      {:quantity, number, dimensions} = amount ->
        inverse = Map.new(dimensions, fn {name, power} -> {name, -power} end)

        if map_size(dimensions) == 2 and unit =~ "-per-" and elem(measure(unit), 1) == inverse do
          {:quantity, 1 / number, inverse}
        else
          amount
        end

      amount ->
        amount
    end
  end

  def value({:convert, value, target}, context)
      when elem(target, 0) in [:preferred, :div] do
    value(value, context)
  end

  def value({:span, from, {:in_zone, {:time, _, _, _} = to, _there}}, context) do
    between(value(from, context), value(to, context))
  end

  # `du 3 au 5` is to the fifth after that third, on the fourth of a month as well, and
  # `June to September` to the September after that June.
  def value({:span, from, {:day, :coming, day}}, context) do
    {first, day} = {value(from, context), {:day, :coming, day}}
    between(first, value(day, from_the_day(first, context)))
  end

  def value({:span, {:month, :nearest, _} = from, {:month, :nearest, _} = to}, context) do
    {:days, first, _last} = days = value(from, context)
    between(days, value(later_than(to, first), context))
  end

  def value({:span, from, to}, context) do
    between(value(from, context), value(to, context))
  end

  # Both spans are of the same day, and share from the later start to the
  # earlier end.
  def value({:both, {:span, from, to}, {:span, other_from, other_to}}, context) do
    [from, to, other_from, other_to] =
      Enum.map([from, to, other_from, other_to], fn time ->
        {:clock, seconds} = value(time, context)
        seconds
      end)

    {:length, 0, min(to, other_to) - max(from, other_from)}
  end

  def value({:neg, value}, context) do
    scale(value(value, context), -1)
  end

  # A year is 365.2425 days where money is paid by one.
  def value({:per, rate, period}, context) when period in ["month", "year"] do
    {:rate, code, amount, %{time: 1}} = value(rate, context)

    {:rate, code, amount * 365.2425 * 86_400 / 12, %{months: 1}}
  end

  def value({:until, "night", moment}, context) do
    {:quantity, seconds, _time} = value({:until, "day", moment}, context)

    {:quantity, seconds / 86_400, %{night: 1}}
  end

  def value({:until, unit, moment}, context) do
    to = ahead(moment, context)
    {from, to} = clocked(start_of(to, context), to, unit, context)

    if gone?(from, to) do
      :refused
    else
      until(from, to, unit)
    end
  end

  def value({:since, unit, moment}, context) do
    from = value(past(moment), context)

    until(from, start_of(from, context), unit)
  end

  # ── Working days, Monday to Friday in every one of these places ──

  def value({:workday?, day}, context) do
    {:days, day, day} = value(day, context)

    workday?(day)
  end

  def value({:weekdays_between, weekday, from, to}, context) do
    {:days, first, _last} = value(from, context)
    {:days, _first, last} = value(later_than(to, first), context)

    {:number, Enum.count(Date.range(first, last, 1), &(Date.day_of_week(&1) == weekday))}
  end

  def value({:phases_between, event, from, to}, context) do
    {:days, first, _last} = value(from, context)
    {:days, _first, last} = value(to, context)

    {:number, Enum.count(Date.range(first, last), &in_phase?(event, &1, context.now.time_zone))}
  end

  def value({:workdays_between, {:relative, :day, 0} = today, {:sub, period, day}}, context) do
    {:days, first, first} = value(today, context)
    {:days, last, last} = value({:sub, future(period), day}, context)

    {:number, Enum.count(Date.range(first, last), &workday?/1)}
  end

  def value({:workdays_between, from, to}, context) do
    {:days, first, _last} = value(from, context)
    {:days, _first, last} = value(to, context)

    if Date.before?(last, first) do
      :refused
    else
      {:number, Enum.count(Date.range(first, last), &workday?/1)}
    end
  end

  def value({:workdays, count, from}, context) do
    {:days, day, day} = value(from, context)
    step = div(count, abs(count))

    day
    |> Stream.iterate(&Date.add(&1, step))
    |> Stream.drop(1)
    |> Stream.filter(&workday?/1)
    |> Enum.at(abs(count) - 1)
    |> day()
  end

  # ── Days that come round ──

  # The day and the hour are those of the place that is named.
  def value({:repeat, every, which, [at, {:zone, zone}]}, context) do
    now = DateTime.shift_zone!(context.now, zone, @zone_database)
    {:dates, dates} = value({:repeat, every, which, [at]}, %{context | now: now})

    {:dates, dates, zone}
  end

  # What comes round within a day begins now, or at the time that is stated.
  def value({:repeat, {count, unit}, [], bounds}, context) when unit in ["hour", "minute"] do
    step = count * Map.fetch!(%{"hour" => 3600, "minute" => 60}, unit)
    now = %{DateTime.to_naive(context.now) | second: 0, microsecond: {0, 0}}

    moments =
      case bounds[:during] do
        nil ->
          now |> beginning(bounds[:from], step) |> Stream.iterate(&NaiveDateTime.add(&1, step))

        {from, to} ->
          within_days(now, from, to, step)
      end

    cond do
      Keyword.has_key?(bounds, :until) ->
        until = timed(NaiveDateTime.to_date(now), bounds[:until], nil)
        {:dates, Enum.take_while(moments, &(not NaiveDateTime.after?(&1, until)))}

      Keyword.has_key?(bounds, :for) ->
        {days, "day"} = bounds[:for]
        ending = NaiveDateTime.add(now, days, :day)
        {:dates, Enum.take_while(moments, &NaiveDateTime.before?(&1, ending))}

      true ->
        {:dates, Enum.take(moments, Keyword.get(bounds, :times, 5))}
    end
  end

  # The days of every week and those of every month, and one that is both comes once.
  def value({:repeat, :several, [any: kinds], bounds}, context) do
    found =
      Enum.flat_map(kinds, fn {every, which} ->
        {:dates, dates} = value({:repeat, every, which, bounds}, context)
        dates
      end)

    {:dates, found |> Enum.uniq() |> Enum.sort_by(&on_day/1, Date) |> first_of(bounds)}
  end

  # The days of all of them.
  def value({:repeat, every, [any: several], bounds}, context) do
    found =
      Enum.flat_map(several, fn which ->
        {:dates, dates} = value({:repeat, every, which, bounds}, context)
        dates
      end)

    {:dates, found |> Enum.sort_by(&on_day/1, Date) |> first_of(bounds)}
  end

  def value({:repeat, every, [_, {:away, away} | _] = which, bounds}, context) do
    moved(every, which, away, bounds, context)
  end

  # Those of a year ago on that are not over, each with as many days as it lasts.
  def value({:repeat, every, [first, {:lasts, lasts}], []}, context) do
    lasting(every, [first], lasts, context)
  end

  def value({:repeat, every, [first, second, {:lasts, lasts}], []}, context) do
    lasting(every, [first, second], lasts, context)
  end

  # Those of a year ago on that are not over, each to the next day there is of the last.
  def value({:repeat, every, [first, {:through, last}], []}, context) do
    stretches(every, [first], last, context)
  end

  def value({:repeat, every, [first, second, {:through, last}], []}, context) do
    stretches(every, [first, second], last, context)
  end

  def value({:repeat, {interval, "year"}, [holiday: name], bounds}, context) do
    today = today(context)
    until = Keyword.get(bounds, :until)

    dates =
      today.year
      |> Stream.iterate(&(&1 + 1))
      |> Stream.map(&holiday(name, &1, context.locale))
      |> Stream.reject(&Date.before?(&1, today))
      |> Stream.take_every(interval)
      |> kept(bounds, context)

    if is_nil(until) do
      {:dates, Enum.take(dates, Keyword.get(bounds, :times, 5))}
    else
      {:dates, Enum.take_while(dates, &(not Date.after?(on_day(&1), until)))}
    end
  end

  # A day has the moon in a phase where it is past the angle by the next midnight, and the
  # sun is at a solstice on the day that Astro says.
  def value({:repeat, every, [phase: event, months: months], []}, context) do
    {:dates, dates} = value({:repeat, every, [phase: event], [times: 80]}, context)

    {:dates, dates |> Enum.filter(&(&1.month in months)) |> Enum.take(5)}
  end

  def value({:repeat, {interval, _unit}, [phase: event], bounds}, context) do
    until = Keyword.get(bounds, :until, ~D[9999-12-31])

    dates =
      bounds
      |> Keyword.get(:from, today(context))
      |> Stream.iterate(&Date.add(&1, 1))
      |> Stream.filter(&in_phase?(event, &1, context.now.time_zone))
      |> Stream.take_every(interval)
      |> Stream.take_while(&(not Date.after?(&1, until)))

    if Keyword.has_key?(bounds, :until) do
      {:dates, dates |> kept(bounds, context) |> Enum.to_list()}
    else
      {:dates, dates |> kept(bounds, context) |> Enum.take(Keyword.get(bounds, :times, 5))}
    end
  end

  # `every year` is this day of each.
  def value({:repeat, {1, "year"}, [], bounds}, context) do
    today = today(context)

    value({:repeat, {1, "year"}, [days: [today.day], months: [today.month]], bounds}, context)
  end

  def value({:repeat, {interval, unit}, which, bounds}, context) do
    today = today(context)
    from = Keyword.get(bounds, :from, today)

    until =
      case Keyword.get(bounds, :for) do
        {count, unit} -> Date.add(later(from, count, unit), -1)
        nil -> Keyword.get(bounds, :until, Date.add(from, 366 * 6 * years(interval, unit)))
      end

    dates =
      from
      |> Date.range(until)
      |> Stream.filter(&(chosen?(&1, which) and placed?(&1, which)))
      |> Stream.chunk_by(&period(&1, unit))
      |> Stream.flat_map(&in_position(&1, Keyword.get(which, :position)))
      |> spaced(interval, unit, which)
      |> kept(bounds, context)

    if Keyword.has_key?(bounds, :until) or Keyword.has_key?(bounds, :for) do
      {:dates, Enum.to_list(dates)}
    else
      {:dates, Enum.take(dates, Keyword.get(bounds, :times, 5))}
    end
  end

  # The moon is new where the angle begins again.
  defp in_phase?(:new_moon, day, zone) do
    [from, to] = angles(day, zone)

    to < from
  end

  defp in_phase?(:full_moon, day, zone) do
    [from, to] = angles(day, zone)

    from < 180 and to >= 180
  end

  defp in_phase?(:june_solstice, day, zone) do
    {:ok, at} = Astro.solstice(day.year, :june)

    DateTime.to_date(DateTime.shift_zone!(at, zone, @zone_database)) == day
  end

  # Those of the moon as a day begins and as it ends.
  defp angles(day, zone) do
    for date <- [day, Date.add(day, 1)] do
      date
      |> DateTime.new!(~T[00:00:00], zone, @zone_database)
      |> Astro.lunar_phase_at()
    end
  end

  # Every day of the repeat from a year ago on that is not left out, each moved, and
  # those from today.
  defp moved(every, which, away, bounds, context) do
    unmoved = Keyword.delete(which, :away)
    asked = [{:times, 70} | Keyword.take(bounds, [:except])]
    {:dates, dates} = value({:repeat, every, unmoved, asked}, a_year_ago(context))

    moved =
      dates
      |> Enum.map(&so_far(&1, away))
      |> Enum.reject(&Date.before?(&1, today(context)))
      |> Enum.dedup()
      |> kept(Keyword.take(bounds, [:at]), context)

    {:dates, Enum.take(moved, 5)}
  end

  defp a_year_ago(context) do
    %{context | now: DateTime.add(context.now, -366, :day)}
  end

  defp so_far(date, days) when is_integer(days) do
    Date.add(date, days)
  end

  defp so_far(date, {count, "workday"}) do
    step = div(count, abs(count))

    date
    |> Stream.iterate(&Date.add(&1, step))
    |> Stream.drop(1)
    |> Stream.filter(&workday?/1)
    |> Enum.at(abs(count) - 1)
  end

  defp so_far(date, {count, "month"}) do
    Date.shift(date, month: count)
  end

  defp lasting(every, which, {count, unit}, context) do
    {:dates, dates} = value({:repeat, every, which, [times: 70]}, a_year_ago(context))

    lasting =
      for first <- dates,
          to = Date.add(later(first, count, unit), -1),
          not Date.before?(to, today(context)) do
        {first, to}
      end

    {:dates, Enum.take(lasting, 5)}
  end

  # Those from a year ago on that are not over, each to the next day that is the last.
  defp stretches(every, which, last, context) do
    {:dates, dates} = value({:repeat, every, which, [times: 7]}, a_year_ago(context))

    stretches =
      for first <- dates,
          to =
            first
            |> Stream.iterate(&Date.add(&1, 1))
            |> Enum.find(&left_out?(last, &1, context)),
          not Date.before?(to, today(context)) do
        {first, to}
      end

    {:dates, Enum.take(stretches, 5)}
  end

  defp beginning(now, nil, _step) do
    now
  end

  defp beginning(now, from, step) do
    now
    |> NaiveDateTime.to_date()
    |> timed(from, nil)
    |> Stream.iterate(&NaiveDateTime.add(&1, step))
    |> Enum.find(&(not NaiveDateTime.before?(&1, now)))
  end

  # All of three weeks, which is more than any rule asks for.
  defp within_days(now, from, to, step) do
    for day <- Enum.map(0..20, &Date.add(NaiveDateTime.to_date(now), &1)),
        second <- 0..86_399//step,
        moment = NaiveDateTime.add(timed(day, from, nil), second),
        not NaiveDateTime.after?(moment, timed(day, to, nil)),
        not NaiveDateTime.before?(moment, now) do
      moment
    end
  end

  # ── Days with a name ──

  defp holiday("Christmas Day", year, _locale) do
    Date.new!(year, 12, 25)
  end

  defp holiday("New Year’s Eve", year, _locale) do
    Date.new!(year, 12, 31)
  end

  defp holiday("Halloween", year, _locale) do
    Date.new!(year, 10, 31)
  end

  # The anonymous Gregorian computus, as Meeus gives it.
  defp holiday("Easter Sunday", year, _locale) do
    a = rem(year, 19)
    {b, c} = {div(year, 100), rem(year, 100)}
    {d, e} = {div(b, 4), rem(b, 4)}
    g = div(8 * b + 13, 25)
    h = rem(19 * a + b - d - g + 15, 30)
    {i, k} = {div(c, 4), rem(c, 4)}
    l = rem(32 + 2 * e + 2 * i - h - k, 7)
    m = div(a + 11 * h + 22 * l, 451)
    n = h + l - 7 * m + 114

    Date.new!(year, div(n, 31), rem(n, 31) + 1)
  end

  # The fourth Sunday of Lent in Britain, and a Sunday of May elsewhere.
  defp holiday("Mother’s Day", year, :"en-GB") do
    Date.add(holiday("Easter Sunday", year, :"en-GB"), -21)
  end

  defp holiday("Mother’s Day", year, locale) do
    sundays = Enum.filter(Date.range(Date.new!(year, 5, 1), Date.new!(year, 5, 31)), &sunday?/1)

    case locale do
      :fr -> List.last(sundays)
      :es -> List.first(sundays)
      _second -> Enum.at(sundays, 1)
    end
  end

  defp sunday?(date) do
    Date.day_of_week(date) == 7
  end

  # ── Helpers ──

  # A distance at a speed is a time, and one at so many miles a gallon is fuel.
  defp at_price({:quantity, _, %{length: 1} = of} = distance, {:quantity, _, per} = rate, context)
       when map_size(of) == 1 and is_map_key(per, :length) do
    if per.length == 1 do
      arithmetic(:div, distance, rate, context)
    else
      arithmetic(:mul, distance, rate, context)
    end
  end

  defp at_price(
         {:quantity, _, %{length: 1, time: -1}} = speed,
         {:quantity, _, of} = distance,
         context
       )
       when is_map_key(of, :length) do
    arithmetic(:div, distance, speed, context)
  end

  # `€20/hour from 9am to 5pm`
  defp at_price({:length, 0, seconds}, price, context) do
    at_price({:quantity, seconds, %{time: 1}}, price, context)
  end

  defp at_price(count, price, context) do
    arithmetic(:mul, count, price, context)
  end

  # A temperature is on a scale of its own, with its own zero.
  defp measured({:quantity, _number, _dimensions}) do
    1
  end

  defp measured(_amount) do
    0
  end

  defp put_amount({:quantity, _number, dimensions}, number) do
    {:quantity, number, dimensions}
  end

  defp put_amount({:money, code, _number}, number) do
    {:money, code, number}
  end

  defp put_amount({:number, _number}, number) do
    {:number, number}
  end

  defp aggregate(:sum, numbers) do
    Enum.sum(numbers)
  end

  defp aggregate(:average, numbers) do
    Enum.sum(numbers) / length(numbers)
  end

  # The middle one, or half way between the two that are.
  defp aggregate(:median, numbers) do
    sorted = Enum.sort(numbers)
    count = length(numbers)

    (Enum.at(sorted, div(count - 1, 2)) + Enum.at(sorted, div(count, 2))) / 2
  end

  defp aggregate(:minimum, numbers) do
    Enum.min(numbers)
  end

  defp aggregate(:maximum, numbers) do
    Enum.max(numbers)
  end

  defp quantity(number, "celsius") do
    {:quantity, number + 273.15, %{temperature: 1}}
  end

  defp quantity(number, "fahrenheit") do
    quantity((number - 32) * 5 / 9, "celsius")
  end

  defp quantity(number, unit) do
    {factor, dimensions} = measure(unit)

    {:quantity, number * factor, dimensions}
  end

  # The size of a unit in those of its dimensions.
  defp measure(unit) do
    case Map.fetch(@units, unit) do
      {:ok, {factor, %{} = dimensions}} -> {factor, dimensions}
      {:ok, {factor, {dimension, power}}} -> {factor, %{dimension => power}}
      {:ok, {factor, dimension}} -> {factor, %{dimension => 1}}
      :error -> compound(unit)
    end
  end

  # `square-kilometer-per-hour`, `per-kilometer`, `kilometer-hour` and
  # `liter-per-100-kilometer`
  defp compound("per-" <> under) do
    raised(measure(under), -1)
  end

  defp compound("square-" <> unit) do
    case String.split(unit, "-per-", parts: 2) do
      [_unit] -> raised(measure(unit), 2)
      [over, under] -> product(raised(measure(over), 2), raised(measure(under), -1))
    end
  end

  defp compound(unit) do
    case String.split(unit, "-per-", parts: 2) do
      [over, "100-" <> under] ->
        product({0.01, %{}}, measure("#{over}-per-#{under}"))

      [over, under] ->
        product(measure(over), raised(measure(under), -1))

      [unit] ->
        [first, second] = String.split(unit, "-", parts: 2)
        product(measure(first), measure(second))
    end
  end

  defp raised({factor, dimensions}, power) do
    {factor ** power, Map.new(dimensions, fn {name, by} -> {name, by * power} end)}
  end

  defp product({factor, dimensions}, {by, others}) do
    {factor * by, combined(dimensions, others)}
  end

  defp combined(dimensions, others) do
    dimensions
    |> Map.merge(others, fn _name, one, other -> one + other end)
    |> Map.reject(fn {_name, power} -> power == 0 end)
  end

  # The numbers of two values of one kind.
  defp alike({:number, a}, {:number, b}) do
    {a, b}
  end

  defp alike({:money, code, a}, {:money, code, b}) do
    {a, b}
  end

  defp alike({:quantity, a, same}, {:quantity, b, same}) do
    {a, b}
  end

  defp scale({:number, number}, by) do
    {:number, number * by}
  end

  defp scale({:money, code, number}, by) do
    {:money, code, number * by}
  end

  defp scale({:percent, number}, by) do
    {:percent, number * by}
  end

  defp scale({:rate, code, number, of}, by) do
    {:rate, code, number * by, of}
  end

  defp scale({:quantity, number, dimensions}, by) do
    {:quantity, number * by, dimensions}
  end

  # A percentage added to an amount is of the amount.
  defp arithmetic(operation, {:percent, left}, {:percent, right}, _context)
       when operation in [:add, :sub] do
    {:percent, number(operation, left, right)}
  end

  defp arithmetic(:mul, base, {:percent, rate}, _context) do
    scale(base, rate / 100)
  end

  defp arithmetic(:mul, {:percent, rate}, base, _context) do
    scale(base, rate / 100)
  end

  defp arithmetic(:div, {:percent, rate}, {:number, by}, _context) do
    {:percent, rate / by}
  end

  # `20 hours + 6pm`, a length before what it moves.
  defp arithmetic(:add, {:quantity, _, %{time: 1}} = length, at, context)
       when elem(at, 0) in [:clock, :days, :moment] do
    arithmetic(:add, at, length, context)
  end

  defp arithmetic(operation, {:rate, code, left, of}, {:rate, code, right, of}, _context)
       when operation in [:add, :sub] do
    {:rate, code, number(operation, left, right), of}
  end

  defp arithmetic(:div, {:rate, code, left, of}, {:rate, code, right, of}, _context) do
    {:number, left / right}
  end

  defp arithmetic(operation, {:rate, code, left, of}, {:number, right}, _context)
       when operation in [:mul, :div] do
    {:rate, code, number(operation, left, right), of}
  end

  defp arithmetic(:div, {:money, code, left}, {:money, code, right}, _context) do
    {:number, left / right}
  end

  defp arithmetic(:div, {:number, left}, {:quantity, right, per}, _context) do
    {:quantity, left / right, Map.new(per, fn {name, power} -> {name, -power} end)}
  end

  defp arithmetic(:add, base, {:percent, rate}, _context) do
    scale(base, 1 + rate / 100)
  end

  defp arithmetic(:sub, base, {:percent, rate}, _context) do
    scale(base, 1 - rate / 100)
  end

  # Taken away, or added, for as long as it takes.
  defp arithmetic(:mod, {:number, left}, {:number, right} = by, context) do
    cond do
      left >= right -> arithmetic(:mod, {:number, left - right}, by, context)
      left < 0 -> arithmetic(:mod, {:number, left + right}, by, context)
      true -> {:number, left}
    end
  end

  defp arithmetic(operation, {:number, left}, {:number, right}, _context) do
    {:number, number(operation, left, right)}
  end

  defp arithmetic(operation, {:money, code, left}, {:money, code, right}, _context)
       when operation in [:add, :sub] do
    {:money, code, number(operation, left, right)}
  end

  defp arithmetic(operation, {:money, code, left}, {:number, right}, _context)
       when operation in [:mul, :div] do
    {:money, code, number(operation, left, right)}
  end

  defp arithmetic(:mul, {:number, _left} = left, right, context) do
    arithmetic(:mul, right, left, context)
  end

  defp arithmetic(:div, {:money, code, amount}, {:quantity, per, dimensions}, _context) do
    {:rate, code, amount / per, dimensions}
  end

  defp arithmetic(:div, {:money, code, amount}, {:rate, code, each, of}, _context) do
    {:quantity, amount / each, of}
  end

  defp arithmetic(:mul, {:rate, code, amount, of}, {:quantity, length, of}, _context) do
    {:money, code, amount * length}
  end

  defp arithmetic(:mul, {:quantity, _length, _of} = length, {:rate, _, _, _} = rate, context) do
    arithmetic(:mul, rate, length, context)
  end

  defp arithmetic(operation, {:quantity, left, same}, {:quantity, right, same}, _context)
       when operation in [:add, :sub] do
    {:quantity, number(operation, left, right), same}
  end

  defp arithmetic(operation, {:quantity, left, of}, {:number, right}, _context)
       when operation in [:mul, :div] do
    {:quantity, number(operation, left, right), of}
  end

  # Hours a day are a share of a day, which so many days make hours again.
  defp arithmetic(:div, {:quantity, left, %{time: 1} = same}, {:quantity, right, same}, _context) do
    {:share, left / right, same}
  end

  defp arithmetic(:mul, {:share, share, same}, {:quantity, length, same}, _context) do
    {:quantity, share * length, same}
  end

  # What is done each day is done for the days of a mean month.
  defp arithmetic(
         :mul,
         {:share, _, %{time: 1}} = each,
         {:quantity, months, %{months: 1}},
         context
       ) do
    arithmetic(:mul, each, mean(months), context)
  end

  defp arithmetic(
         :mul,
         {:quantity, _, %{time: -1}} = each,
         {:quantity, months, %{months: 1}},
         context
       ) do
    arithmetic(:mul, each, mean(months), context)
  end

  defp arithmetic(:div, {:quantity, left, of}, {:quantity, right, per}, _context) do
    dimensions =
      of
      |> Map.merge(Map.new(per, fn {name, power} -> {name, -power} end), fn _, a, b -> a + b end)
      |> Map.reject(fn {_name, power} -> power == 0 end)

    # Alike, they leave a number.
    if dimensions == %{} do
      {:number, left / right}
    else
      {:quantity, left / right, dimensions}
    end
  end

  # A length of time forward or back. Months are counted in the calendar, and
  # what is left of the day after them is the last day of its month.
  defp arithmetic(operation, at, {:quantity, amount, dimensions}, _context)
       when operation in [:add, :sub] do
    amount =
      if operation == :sub do
        -amount
      else
        amount
      end

    moved(at, amount, Map.keys(dimensions))
  end

  defp arithmetic(:mul, {:quantity, left, of}, {:quantity, right, by}, _context) when of != by do
    dimensions =
      of
      |> Map.merge(by, fn _name, a, b -> a + b end)
      |> Map.reject(fn {_name, power} -> power == 0 end)

    {:quantity, left * right, dimensions}
  end

  defp arithmetic(:mul, {:quantity, left, same}, {:quantity, right, same}, _context) do
    {:quantity, left * right, Map.new(same, fn {name, power} -> {name, power * 2} end)}
  end

  # Months first, and then the days.
  defp arithmetic(:add, {:days, _, _} = day, {:length, months, seconds}, _context) do
    day
    |> moved(months, [:months])
    |> moved(seconds, [:time])
  end

  # The time from one day or one time to another, in either order.
  # `17:30 - 17:00` is half an hour, and `6:00 - 22:00` the eight of a night.
  defp arithmetic(:sub, {:clock, left}, {:clock, right}, _context) do
    apart = abs(left - right)

    {:length, 0, min(apart, 86_400 - apart)}
  end

  defp arithmetic(:sub, left, right, _context) do
    between(earlier(left, right), later(left, right))
  end

  defp mean(months) do
    {:quantity, months * 365.2425 * 86_400 / 12, %{time: 1}}
  end

  defp number(:add, left, right) do
    left + right
  end

  defp number(:sub, left, right) do
    left - right
  end

  defp number(:mul, left, right) do
    left * right
  end

  defp number(:div, left, right) do
    left / right
  end

  defp number(:pow, left, right) do
    :math.pow(left, right)
  end

  # The far end of a span is looked for from its near end on.
  defp from_the_day({:days, first, _last}, context) do
    %{context | now: DateTime.new!(first, ~T[00:00:00])}
  end

  defp from_the_day({:moment, moment}, context) do
    %{context | now: DateTime.from_naive!(moment, "Etc/UTC")}
  end

  defp from_the_day(_another, context) do
    context
  end

  defp index(position) do
    if position < 0 do
      position
    else
      position - 1
    end
  end

  # The end of a count that has no year is the next after its beginning.
  defp later_than({:sub, period, day}, _first) do
    {:sub, future(period), day}
  end

  defp later_than({:month, :nearest, month}, first) do
    year = Enum.find(first.year..(first.year + 1), &Date.after?(Date.new!(&1, month, 28), first))

    {:month, year, month}
  end

  defp later_than(moment, _first) do
    moment
  end

  # A period moved by as many months as it has is another of its kind, and by any
  # other number is a month.
  defp moved({:days, first, last}, months, [:months]) when first != last do
    {:length, whole, _days} = whole_months(first, Date.add(last, 1), 0)
    first = Date.shift(first, month: trunc(months))

    if rem(trunc(months), whole) == 0 do
      months(first, whole)
    else
      month(first)
    end
  end

  defp moved({:days, first, last}, seconds, [:time]) when first != last do
    moved({:days, first, first}, seconds, [:time])
  end

  defp moved({:days, day, day}, months, [:months]) do
    day(Date.shift(day, month: trunc(months)))
  end

  defp moved({:days, day, day}, seconds, [:time]) when rem(trunc(seconds), 86_400) != 0 do
    moved({:moment, NaiveDateTime.new!(day, ~T[00:00:00])}, seconds, [:time])
  end

  defp moved({:days, day, day}, seconds, [:time]) do
    day(Date.add(day, div(trunc(seconds), 86_400)))
  end

  defp moved({:moment, at, zone}, seconds, [:time]) do
    {:moment, DateTime.add(at, trunc(seconds), :second), zone}
  end

  defp moved({:moment, at}, seconds, [:time]) do
    {:moment, NaiveDateTime.add(at, trunc(seconds), :second)}
  end

  defp moved({:clock, clock}, seconds, [:time]) do
    {:clock, Integer.mod(clock + trunc(seconds), 86_400)}
  end

  defp earlier({:days, left, _} = first, {:days, right, _} = second) do
    if Date.after?(left, right) do
      second
    else
      first
    end
  end

  defp earlier(left, _right) do
    left
  end

  defp later({:days, _, _} = left, right) do
    if earlier(left, right) == left do
      right
    else
      left
    end
  end

  defp later(_left, right) do
    right
  end

  defp between({:days, from, _}, {:days, to, _}) do
    whole_months(from, to, 0)
  end

  # Round the clock where the end comes first, `22:00 to 6:00`.
  defp between({:clock, from}, {:clock, to}) do
    if to > from do
      {:length, 0, to - from}
    else
      {:length, 0, to - from + 86_400}
    end
  end

  defp between({:moment, from}, {:moment, to}) do
    months =
      0
      |> Stream.iterate(&(&1 + 1))
      |> Enum.find(&NaiveDateTime.after?(NaiveDateTime.shift(from, month: &1 + 1), to))

    {:length, months, NaiveDateTime.diff(to, NaiveDateTime.shift(from, month: months))}
  end

  defp between({:moment, from}, {:clock, to}) do
    {clock, _microsecond} = NaiveDateTime.to_gregorian_seconds(from)

    between({:clock, Integer.mod(clock, 86_400)}, {:clock, to})
  end

  # Whole months first, and then the days that are left.
  defp whole_months(from, to, months) do
    next = Date.shift(from, month: months + 1)

    if Date.after?(next, to) do
      {:length, months, Date.diff(to, Date.shift(from, month: months)) * 86_400}
    else
      whole_months(from, to, months + 1)
    end
  end

  # A day counts from midnight, and a time from this moment.
  defp start_of({:days, _first, _last}, context) do
    day(today(context))
  end

  defp start_of({:clock, _seconds}, context) do
    {:clock, clock(DateTime.to_time(context.now))}
  end

  defp start_of({:moment, _at}, context) do
    {:moment, DateTime.to_naive(context.now)}
  end

  defp until(from, to, :length) do
    between(from, to)
  end

  defp until(from, to, unit) do
    counted(between(from, to), {from, to}, unit)
  end

  # Months and years are counted in the calendar and can leave days over.
  defp counted({:length, months, 0}, _ends, unit)
       when unit == "month" or (unit == "year" and rem(months, 12) == 0) do
    {:quantity, months, %{months: 1}}
  end

  defp counted(length, _ends, unit) when unit in ["month", "year"] do
    length
  end

  defp counted(_length, {{:days, from, _}, {:days, to, _}}, _unit) do
    {:quantity, Date.diff(to, from) * 86_400, %{time: 1}}
  end

  defp counted(_length, {{:moment, %NaiveDateTime{} = from}, {:moment, to}}, _unit) do
    {:quantity, NaiveDateTime.diff(to, from), %{time: 1}}
  end

  defp counted({:length, 0, seconds}, _ends, _unit) do
    {:quantity, seconds, %{time: 1}}
  end

  # Hours to a day are counted from this moment to its midnight.
  defp clocked(_today, {:days, day, _}, unit, context)
       when unit in ["hour", "minute", "second"] do
    {{:moment, DateTime.to_naive(context.now)}, {:moment, NaiveDateTime.new!(day, ~T[00:00:00])}}
  end

  defp clocked(from, to, _unit, _context) do
    {from, to}
  end

  defp gone?({:days, from, _}, {:days, to, _}) do
    Date.before?(to, from)
  end

  defp gone?({:moment, %NaiveDateTime{} = from}, {:moment, %NaiveDateTime{} = to}) do
    NaiveDateTime.before?(to, from)
  end

  defp gone?(_from, _to) do
    false
  end

  # `until the end of March` is to the next one there is.
  defp ahead({:variable, name}, context) do
    value(Map.fetch!(context.names, name), context)
  end

  defp ahead({:nth, -1, :day, {:month, :nearest, month}}, context) do
    day(dated(:future, context, &Date.end_of_month(Date.new!(&1, month, 1))))
  end

  defp ahead(moment, context) do
    value(future(moment), context)
  end

  # `until March 3` is to the next one, and `since March 3` from the last. A period
  # is counted to its first day, and from it.
  defp future({:month, :nearest, month}) do
    {:date, :future, month, 1}
  end

  defp future({:quarter, :nearest, quarter}) do
    {:date, :future, quarter * 3 - 2, 1}
  end

  defp future({:holiday, :nearest, name}) do
    {:holiday, :future, name}
  end

  defp future({:date, :nearest, month, day}) do
    {:date, :future, month, day}
  end

  defp future({:at, day, time}) do
    {:at, future(day), time}
  end

  defp future(moment) do
    moment
  end

  defp past({:month, :nearest, month}) do
    {:date, :past, month, 1}
  end

  defp past({:quarter, :nearest, quarter}) do
    {:date, :past, quarter * 3 - 2, 1}
  end

  defp past({:holiday, :nearest, name}) do
    {:holiday, :past, name}
  end

  defp past({:date, :nearest, month, day}) do
    {:date, :past, month, day}
  end

  defp past({:weekday, :coming, weekday}) do
    {:weekday, :last, weekday}
  end

  defp past(moment) do
    moment
  end

  defp finance(:future_value, principal, rate, years) do
    principal * :math.pow(1 + rate, years)
  end

  defp finance(:interest, principal, rate, years) do
    finance(:future_value, principal, rate, years) - principal
  end

  # Paid monthly at the nominal yearly rate.
  defp finance(:repayment, principal, rate, years) do
    monthly = rate / 12

    principal * monthly / (1 - :math.pow(1 + monthly, -years * 12))
  end

  defp today(context) do
    DateTime.to_date(context.now)
  end

  defp day(%Date{} = day) do
    {:days, day, day}
  end

  defp month(first) do
    months(first, 1)
  end

  defp months(first, count) do
    {:days, first, Date.add(Date.shift(first, month: count), -1)}
  end

  defp quarter(today) do
    Date.new!(today.year, div(today.month - 1, 3) * 3 + 1, 1)
  end

  defp week(day, context) do
    {first_day, _enough} = Map.fetch!(@weeks, context.locale)
    first = Date.beginning_of_week(day, starting(first_day))

    {:days, first, Date.add(first, 6)}
  end

  # The Saturday and the Sunday of a week that begins on Monday.
  defp weekend(today, offset) do
    saturday = Date.add(Date.beginning_of_week(today), 5 + offset * 7)

    {:days, saturday, Date.add(saturday, 1)}
  end

  defp starting(1) do
    :monday
  end

  defp starting(7) do
    :sunday
  end

  defp days_in(monday, first, last) do
    monday
    |> Date.range(Date.add(monday, 6))
    |> Enum.count(&(Date.compare(&1, first) != :lt and Date.compare(&1, last) != :gt))
  end

  # A week with no year is the one nearest today, whatever year has it.
  defp near_week_period({:year, :nearest}, position, context) do
    today = today(context)

    (today.year - 1)..(today.year + 1)
    |> Enum.min_by(fn year ->
      {:days, first, _last} = value({:nth, position, :week, {:year, year}}, context)

      abs(Date.diff(first, today))
    end)
    |> then(&value({:year, &1}, context))
  end

  defp near_week_period(period, _position, context) do
    value(period, context)
  end

  # A period that has no year is the one whose middle is nearest today.
  defp period_dated(:nearest, context, first_month, middle_month) do
    middle = dated(:nearest, context, &Date.new!(&1, middle_month, 15))

    Date.new!(middle.year, first_month, 1)
  end

  defp period_dated(year, context, first_month, _middle_month) do
    dated(year, context, &Date.new!(&1, first_month, 1))
  end

  # The year of a date that has none is the one that puts it nearest today.
  defp dated(:nearest, context, date) do
    today = today(context)

    (today.year - 1)..(today.year + 1)
    |> Enum.map(date)
    |> Enum.min_by(&abs(Date.diff(&1, today)))
  end

  defp dated(:past, context, date) do
    today = today(context)

    today.year..(today.year - 1)//-1
    |> Enum.map(date)
    |> Enum.find(&(not Date.after?(&1, today)))
  end

  defp dated(:future, context, date) do
    today = today(context)

    today.year..(today.year + 1)
    |> Enum.map(date)
    |> Enum.find(&(not Date.before?(&1, today)))
  end

  defp dated(year, context, date) do
    date.(year(year, context))
  end

  defp year({:relative, offset}, context) do
    today(context).year + offset
  end

  defp year(year, _context) when is_integer(year) do
    year
  end

  defp clock(%Time{} = time) do
    {seconds, _microsecond} = Time.to_seconds_after_midnight(time)

    seconds
  end

  defp moment(day, seconds) do
    day
    |> NaiveDateTime.new!(~T[00:00:00])
    |> NaiveDateTime.add(seconds, :second)
  end

  defp instant(:now, context) do
    context.now
  end

  # A time with a zone and no day is on the reader's.
  defp instant({:in_zone, moment, zone}, context) do
    case value(moment, context) do
      {:clock, seconds} -> in_zone(moment(today(context), seconds), zone)
      {:moment, at} -> in_zone(at, zone)
    end
  end

  defp instant(moment, context) do
    {:moment, at} = value(moment, context)

    in_zone(at, "Etc/UTC")
  end

  defp in_zone(at, <<sign, hours::binary-size(2), ":", minutes::binary-size(2)>>)
       when sign in [?+, ?-] do
    seconds = String.to_integer(hours) * 3600 + String.to_integer(minutes) * 60

    offset =
      if sign == ?+ do
        -seconds
      else
        seconds
      end

    at
    |> NaiveDateTime.add(offset, :second)
    |> DateTime.from_naive!("Etc/UTC")
  end

  defp in_zone(at, zone) do
    DateTime.from_naive!(at, zone, @zone_database)
  end

  # The days that are not left out, at the time they come. One whose time is over is
  # not one of them, unless the repeat says what it begins on.
  defp kept(dates, bounds, context) do
    except = Keyword.get(bounds, :except, [])
    now = still_to_come(bounds, context)

    dates
    |> placed_in_all(except)
    |> Stream.reject(fn date -> Enum.any?(except, &left_out?(&1, date, context)) end)
    |> Stream.flat_map(&times(&1, bounds, context))
    |> Stream.reject(&over?(&1, now))
  end

  # The first or the last of a repeat that ends.
  defp placed_in_all(dates, except) do
    case for {:place, place, :all} <- except, do: place do
      [] -> dates
      [1] -> Stream.drop(dates, 1)
      [-1] -> dates |> Enum.to_list() |> Enum.drop(-1)
    end
  end

  # The hours of a part of the day are its own here, by the language of the line.
  defp hours({name, _from, _before}, context) do
    Map.fetch!(@parts[Tags.language(context.locale)], name)
  end

  # Each of the times it comes at in a day.
  defp times(date, bounds, context) do
    cond do
      Keyword.has_key?(bounds, :part) ->
        [timed(date, nil, hours(bounds[:part], context))]

      Keyword.has_key?(bounds, :at) ->
        for at <- List.wrap(bounds[:at]), do: timed(date, at, nil)

      true ->
        for during <- List.wrap(bounds[:during] || [nil]), do: timed(date, nil, during)
    end
  end

  defp still_to_come(bounds, context) do
    if not Keyword.has_key?(bounds, :from) do
      context.now
    end
  end

  # A day of every month, of which the last is counted back.
  defp left_out?({:date, :every, :every, day}, date, _context) do
    day in [date.day, date.day - Date.days_in_month(date) - 1]
  end

  defp left_out?({:date, year, month, day}, date, _context) do
    {date.month, date.day} == {month, day} and year in [:every, date.year]
  end

  defp left_out?({:weekday, place, weekday}, date, _context) do
    weekday?(date, {place, weekday})
  end

  defp left_out?({:place, _place, :all}, _date, _context) do
    false
  end

  defp left_out?({:through, {:year, from}, {:year, to}}, date, _context) do
    date.year in from..to
  end

  defp left_out?({:through, {:date, year, _, _} = from, to}, date, _context)
       when is_integer(year) do
    [from, to] = for {:date, year, month, day} <- [from, to], do: Date.new!(year, month, day)

    date in Date.range(from, to)
  end

  # From one day of the year to another, looked for a day at a time.
  defp left_out?({:through, from, to}, date, context) do
    first =
      date
      |> Stream.iterate(&Date.add(&1, -1))
      |> Enum.find(&left_out?(first_of(from), &1, context))

    first
    |> Stream.iterate(&Date.add(&1, 1))
    |> Stream.take_while(&(Date.diff(&1, date) <= 0))
    |> Enum.all?(&(not after?(to, &1, context)))
  end

  defp left_out?({:month, year, month}, date, _context) do
    date.month == month and year in [:every, date.year]
  end

  defp left_out?({:year, year}, date, _context) do
    date.year == year
  end

  defp left_out?({:weekday, weekday}, date, _context) do
    Date.day_of_week(date) == weekday
  end

  defp left_out?({:away, days, day}, date, context) do
    left_out?(day, Date.add(date, -days), context)
  end

  defp left_out?({:holiday, :every, name}, date, context) do
    holiday(name, date.year, context.locale) == date
  end

  defp first_of({:month, :every, month}) do
    {:date, :every, month, 1}
  end

  defp first_of(day) do
    day
  end

  # Whether a day is the one after the last.
  defp after?({:month, :every, _month} = last, date, context) do
    left_out?(last, Date.add(date, -1), context) and not left_out?(last, date, context)
  end

  defp after?(last, date, context) do
    left_out?(last, Date.add(date, -1), context)
  end

  defp timed(date, nil, nil) do
    date
  end

  defp timed(date, {:time, hour, minute, second}, nil) do
    moment(date, hour * 3600 + minute * 60 + second)
  end

  # What ends before it begins ends on the next day.
  defp timed(date, nil, {start, finish}) do
    from = timed(date, start, nil)
    to = timed(date, finish, nil)

    if NaiveDateTime.after?(to, from) do
      {from, to}
    else
      {from, timed(Date.add(date, 1), finish, nil)}
    end
  end

  defp over?(_value, nil) do
    false
  end

  defp over?(%Date{}, _now) do
    false
  end

  defp over?({_from, to}, now) do
    not NaiveDateTime.after?(to, now)
  end

  defp over?(at, now) do
    NaiveDateTime.before?(at, now)
  end

  # A repeat with an end has every day before it.
  defp first_of(dates, bounds) do
    if Keyword.has_key?(bounds, :until) or Keyword.has_key?(bounds, :for) do
      dates
    else
      Enum.take(dates, Keyword.get(bounds, :times, 5))
    end
  end

  defp on_day({from, _to}) do
    on_day(from)
  end

  defp on_day(%NaiveDateTime{} = at) do
    NaiveDateTime.to_date(at)
  end

  defp on_day(%Date{} = day) do
    day
  end

  defp workday?(day) do
    Date.day_of_week(day) in 1..5
  end

  defp chosen?(day, which) do
    months = Keyword.get(which, :months)
    days = Keyword.get(which, :days)

    (is_nil(months) or day.month in months) and
      (is_nil(days) or day.day in days or (day.day - Date.days_in_month(day) - 1) in days)
  end

  defp placed?(day, which) do
    case Keyword.get(which, :weekdays) do
      nil -> true
      weekdays -> Enum.any?(weekdays, &weekday?(day, &1))
    end
  end

  # `last working day of the month`
  defp in_position(days, nil) do
    days
  end

  defp in_position(days, positions) do
    for {day, index} <- Enum.with_index(days),
        (index + 1) in positions or (index - length(days)) in positions do
      day
    end
  end

  defp weekday?(day, {nil, weekday}) do
    Date.day_of_week(day) == weekday
  end

  # By its place in the month.
  defp weekday?(day, {position, weekday}) do
    from_start = div(day.day - 1, 7) + 1
    from_end = -div(Date.days_in_month(day) - day.day, 7) - 1

    Date.day_of_week(day) == weekday and position in [from_start, from_end]
  end

  defp period(day, "day") do
    day
  end

  defp period(day, "week") do
    Date.beginning_of_week(day)
  end

  defp period(day, "month") do
    Date.beginning_of_month(day)
  end

  defp period(day, "year") do
    day.year
  end

  defp later(day, count, unit) do
    case unit do
      "day" -> Date.add(day, count)
      "week" -> Date.add(day, 7 * count)
      "month" -> Date.shift(day, month: count)
      "year" -> Date.shift(day, month: 12 * count)
    end
  end

  # Every second Tuesday, or every third day, from the first there is.
  defp spaced(dates, 1, _unit, _which) do
    dates
  end

  defp spaced(dates, interval, "year", _which) do
    dates
    |> Stream.transform(nil, fn day, first ->
      first = first || day.year

      if rem(day.year - first, interval) == 0 do
        {[day], first}
      else
        {[], first}
      end
    end)
  end

  # Every second month is on the day it begins, unless the day is stated.
  defp spaced(dates, interval, "month", which) do
    dates
    |> Stream.transform(nil, fn day, first ->
      first = first || day
      months = (day.year - first.year) * 12 + day.month - first.month

      if rem(months, interval) == 0 and (not Enum.empty?(which) or day.day == first.day) do
        {[day], first}
      else
        {[], first}
      end
    end)
  end

  # The weeks of `every other weekend` are counted, and else the days.
  defp spaced(dates, interval, unit, which) do
    counted =
      if Keyword.has_key?(which, :weekdays) do
        &period(&1, unit)
      else
        & &1
      end

    length = Map.fetch!(%{"day" => 1, "week" => 7}, unit) * interval

    Stream.transform(dates, nil, fn day, first ->
      first = first || counted.(day)

      if rem(Date.diff(counted.(day), first), length) == 0 do
        {[day], first}
      else
        {[], first}
      end
    end)
  end

  # A leap day comes in one year of four.
  defp years(interval, "year") do
    interval * 4
  end

  defp years(_interval, _unit) do
    1
  end

  # ── Reckon's own values, in the same terms ──

  @doc """
  The value of a line, as `value/2` would give it.

  ### Arguments

  * `value` is the `:value` of a `Reckon.Line`.

  * `locale` is the line's, which a weekday is named in.

  ### Returns

  * A value, as the module describes them.

  """
  @spec canonical(term(), atom()) :: term()
  def canonical(value, locale \\ :en)

  def canonical(value, locale) when is_binary(value) do
    weekday =
      Enum.find(1..7, fn day ->
        Words.said(:weekday, day, Tags.language(locale), nil)
        |> List.wrap()
        |> Enum.member?(value)
      end)

    {:weekday, weekday}
  end

  def canonical(value, _locale) do
    plain(value)
  end

  defp plain(value) when is_number(value) do
    {:number, value}
  end

  defp plain(value) when is_boolean(value) do
    value
  end

  defp plain(%Tempo{metadata: %{part: part}} = day) do
    {:ok, date} = Tempo.to_date(day)

    {_name, from, before} = part

    {:day_part, {from, before}, date}
  end

  defp plain({:weekday, _day} = weekday) do
    weekday
  end

  defp plain(%Reckon.Percentage{value: value}) do
    {:percent, value}
  end

  defp plain(%Money{amount: amount, currency: code}) do
    {:money, code, Decimal.to_float(amount)}
  end

  defp plain(%Reckon.Rate{amount: amount, per: per}) do
    {:money, code, amount} = plain(amount)
    {:quantity, count, dimensions} = plain(per)

    {:rate, code, amount / count, dimensions}
  end

  # `5 feet and 10.9 inches`
  defp plain(%Localize.Unit{name: name, value: [_ | _] = values}) do
    {:quantity, _, dimensions} = quantity(0, hd(String.split(name, "-and-")))

    amounts =
      name
      |> String.split("-and-")
      |> Enum.zip_with(values, fn unit, value -> elem(quantity(value, unit), 1) end)

    {:quantity, Enum.sum(amounts), dimensions}
  end

  defp plain(%Localize.Unit{name: name, value: value}) do
    quantity(value, name)
  end

  defp plain(%Reckon.Temporal.Week{first: first, days: days}) do
    {:days, first, Date.add(first, days - 1)}
  end

  defp plain(%Reckon.Temporal.Window{place: :another, from: from, to: to}) do
    {:hours, DateTime.to_time(from), DateTime.to_time(to)}
  end

  defp plain(%Reckon.Temporal.Window{from: from, to: to}) do
    {:length, 0, DateTime.diff(to, from)}
  end

  # Written as ISO 8601 has it, `P1M10D`.
  defp plain(%Tempo.Duration{} = length) do
    [_whole, months, days] = Regex.run(~r/^P(\d+)M(\d+)D$/, to_string(length))

    {:length, String.to_integer(months), String.to_integer(days) * 86_400}
  end

  defp plain(%Localize.Duration{} = length) do
    {:length, length.year * 12 + length.month,
     length.day * 86_400 + length.hour * 3600 + length.minute * 60 + length.second}
  end

  defp plain(%Reckon.Temporal.Moment{at: at}) do
    plain(at)
  end

  defp plain(%DateTime{} = at) do
    {:moment, DateTime.shift_zone!(at, "Etc/UTC"), at.time_zone}
  end

  defp plain(%Date{} = day) do
    day(Date.convert!(day, Calendar.ISO))
  end

  # Several days at a time say which is the last of them.
  defp plain(value) do
    case intervals(value) do
      [%{metadata: %{through: _last}} | _rest] = stretches ->
        {:dates,
         Enum.map(stretches, &{Tempo.to_date!(Tempo.Interval.from(&1)), &1.metadata.through})}

      _days ->
        written(value)
    end
  end

  defp intervals(%Tempo{form: {:all, _members}} = set) do
    Tempo.IntervalSet.members(set)
  end

  defp intervals(_value) do
    []
  end

  defp written(value) do
    written = to_string(value)

    case Regex.run(~r/^\{(.*)\}(?:\[(.*)\])?$/, written, capture: :all_but_first) do
      [members] -> {:dates, members(members)}
      [members, zone] -> {:dates, members(members), zone}
      nil -> iso(written)
    end
  end

  defp members(written) do
    written
    |> String.split(",")
    |> Enum.map(&member/1)
  end

  # `2027Y6M7D/2027Y6M8D` is a day, and `2027Y6M7DT9H/T17H` two moments, the second
  # on the day of the first where it says none. What lasts a second or a minute is
  # one moment.
  defp member(written) do
    [from | to] = Enum.map(String.split(written, "/"), &parts/1)

    case Enum.map([from | Enum.map(to, &completed(&1, from))], &found/1) do
      [{:days, first, _last} | _rest] -> first
      [{:moment, at}] -> at
      [{:moment, from}, {:moment, to}] -> lasting(from, to, NaiveDateTime.diff(to, from))
    end
  end

  # What is left out before the first part that is written is as it was.
  defp completed(parts, from) do
    ["year", "month", "day", "hour", "minute"]
    |> Enum.take_while(&is_nil(parts[&1]))
    |> Enum.reduce(parts, &Map.put(&2, &1, from[&1]))
  end

  defp lasting(from, _to, seconds) when seconds in [1, 60] do
    from
  end

  defp lasting(from, to, _seconds) do
    {from, to}
  end

  # The ISO 8601-2 that a value is written in: `2027Y6M5D`, `2027Y33M`, `T9H30M`.
  defp iso(written) do
    written
    |> parts()
    |> found()
  end

  defp parts(written) do
    ~r/^(?:(?<year>-?\d+)Y)?(?:(?<month>\d+)M)?(?:(?<day>-?\d+)D)?(?:T(?:(?<hour>\d+)H)?(?:(?<minute>\d+)M)?(?:(?<second>\d+)S)?)?(?:Z.*|\[.*)?$/
    |> Regex.named_captures(written)
    |> Map.new(fn {name, digits} -> {name, integer(digits)} end)
  end

  defp integer("") do
    nil
  end

  defp integer(digits) do
    String.to_integer(digits)
  end

  defp found(%{"year" => nil} = parts) do
    {:clock, seconds(parts)}
  end

  defp found(%{"month" => nil} = parts) do
    months(Date.new!(parts["year"], 1, 1), 12)
  end

  # The quarters are the months from 33.
  defp found(%{"month" => month} = parts) when month > 12 do
    months(Date.new!(parts["year"], (month - 33) * 3 + 1, 1), 3)
  end

  defp found(%{"day" => nil} = parts) do
    month(Date.new!(parts["year"], parts["month"], 1))
  end

  defp found(%{"day" => day} = parts) when day < 0 do
    first = Date.new!(parts["year"], parts["month"], 1)

    day(Date.add(Date.end_of_month(first), day + 1))
  end

  defp found(parts) do
    day = Date.new!(parts["year"], parts["month"], parts["day"])

    if is_nil(parts["hour"]) do
      day(day)
    else
      {:moment, moment(day, seconds(parts))}
    end
  end

  defp seconds(parts) do
    (parts["hour"] || 0) * 3600 + (parts["minute"] || 0) * 60 + (parts["second"] || 0)
  end

  @doc """
  Whether two values are the same, to one part in a million.

  ### Arguments

  * `left` and `right` are two values.

  ### Returns

  * `true` or `false`.

  """
  @spec same?(term(), term()) :: boolean()
  def same?(left, right) when is_number(left) and is_number(right) do
    abs(left - right) <= 1.0e-6 * max(abs(left), 1.0e-6)
  end

  # Hours a week are a number of weeks a week, however they are written.
  def same?({:share, share, _of}, right) do
    same?({:number, share}, right)
  end

  def same?({:number, _} = left, {:quantity, right, dimensions})
      when map_size(dimensions) == 0 do
    same?(left, {:number, right})
  end

  def same?(%module{} = left, %module{} = right) do
    module.compare(left, right) == :eq
  end

  def same?(left, right) when is_tuple(left) and is_tuple(right) do
    same?(Tuple.to_list(left), Tuple.to_list(right))
  end

  def same?([left | more_left], [right | more_right]) do
    same?(left, right) and same?(more_left, more_right)
  end

  def same?(left, right) do
    left == right
  end
end
