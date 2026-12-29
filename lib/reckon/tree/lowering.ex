defmodule Reckon.Tree.Lowering do
  @moduledoc false

  # What the evaluator takes, from a tree. It is the other way from
  # `Reckon.Tree.from_ast/2`, and `Reckon.GrammarTest` holds that the two give
  # one answer to every phrase of the grammar. What a tree leaves to the reader, such as
  # the first day of a week, is filled in from the locale.

  alias Localize.Unit
  alias Reckon.{Locales, Percentage, Rate, SalesTax}
  alias Reckon.Temporal.{Holidays, Zones}
  alias Reckon.Tokenizer.{HolidayNames, PeriodParts}
  alias Reckon.Tree.{Period, Repeats}

  @moments [
    :date,
    :holiday,
    :day,
    :month,
    :quarter,
    :half,
    :year,
    :weekday,
    :named_day,
    :relative,
    :nth,
    :stretch,
    :day_part,
    :weekday_in,
    :week_of,
    :time,
    :at,
    :in_calendar,
    :in_zone
  ]

  @offsets %{
    -2 => :day_before_yesterday,
    -1 => :yesterday,
    0 => :today,
    1 => :tomorrow,
    2 => :day_after_tomorrow
  }

  @type context :: %{locale: Locales.tag(), today: Date.t()}

  @doc false
  # The tree has to be one that `Reckon.Tree.valid?/1` accepts.
  @spec to_ast(Reckon.Tree.t(), context()) :: Reckon.Parser.ast()
  def to_ast(tree, context) do
    node(tree, context)
  end

  defp node({:number, number}, _context) do
    {:number, number}
  end

  defp node({:percent, number}, _context) do
    {:percentage, number}
  end

  defp node({:quantity, number, unit}, _context) do
    {:binary, :mul, {:number, number}, {:unit, unit}}
  end

  defp node({:length, parts}, _context) do
    {:duration, parts}
  end

  defp node({:money, code, number}, _context) do
    {:money, money(code, number)}
  end

  defp node({:tax, name, rate}, _context) do
    {:tax, %SalesTax{name: name, rate: rate && Percentage.new(rate)}}
  end

  defp node({:line, line}, _context) do
    {:line_ref, line}
  end

  defp node({kind, _value} = leaf, _context)
       when kind in [:unit, :variable, :currency, :calendar] do
    leaf
  end

  defp node({:unit_or_currency, _unit, _code} = leaf, _context) do
    leaf
  end

  defp node({:zone, zone}, _context) do
    {:zone, %Zones{name: zone}}
  end

  defp node({:preferred, usage}, context) do
    {:preference, context.locale, usage}
  end

  # `a third of 90` divides last, so that it is 30 and no fraction of it.
  defp node({:of, {:div, {:number, part}, {:number, parts}}, value}, context)
       when is_integer(part) and is_integer(parts) and part < parts do
    {:binary, :div, {:binary, :mul, node(value, context), {:number, part}}, {:number, parts}}
  end

  defp node({preposition, rate, value}, context) when preposition in [:of, :on, :off] do
    {:phrase, preposition, node(rate, context), node(value, context)}
  end

  # Two times are apart whichever is first, and a length of daylight is no time.
  defp node({:sub, {:sky, one, _, _} = from, {:sky, another, _, _} = to}, context)
       when one != :daylight and another != :daylight do
    between(:length, from, to, true, context)
  end

  defp node({operator, left, right}, context) when operator in [:add, :sub, :mul, :div] do
    {:binary, operator, node(left, context), node(right, context)}
  end

  defp node({operator, left, right}, context) when operator in [:mod, :pow] do
    {:binary, operator, node(left, context), node(right, context)}
  end

  defp node({:at_price, count, price}, context) do
    {:binary, :at, node(count, context), node(price, context)}
  end

  defp node({:both, one, another}, context) do
    {:binary, :intersect, node(one, context), node(another, context)}
  end

  defp node({:together, one, another}, context) do
    {:together, node(one, context), node(another, context)}
  end

  defp node({:lasting, moment, {:quantity, count, "hour"}}, context) do
    {:lasting, node(moment, context), count * 60}
  end

  defp node({:lasting, moment, {:quantity, count, "minute"}}, context) do
    {:lasting, node(moment, context), count}
  end

  defp node({:span, {:sky, _, _, _} = from, {:sky, _, _, _} = to}, context) do
    between(:length, from, to, false, context)
  end

  defp node({:span, from, to}, context) do
    {:convert, node(from, context), node(to, context)}
  end

  defp node({:convert, {:span, from, to} = span, {:unit, unit}}, context) do
    if moment?(from) and moment?(to) do
      between(unit, from, to, false, context)
    else
      {:convert, node(span, context), {:unit, unit}}
    end
  end

  defp node({:convert, {:sub, from, to} = apart, {:unit, unit}}, context) do
    if moment?(from) and moment?(to) do
      between(unit, from, to, true, context)
    else
      {:convert, node(apart, context), {:unit, unit}}
    end
  end

  defp node({:convert, {:year, year}, {:unit, unit}}, context) when is_integer(year) do
    within({:year, year}, unit, context)
  end

  defp node({:convert, value, {:unit, unit}}, context) do
    if Period.period?(value) do
      within(value, unit, context)
    else
      {:convert, node(value, context), {:unit, unit}}
    end
  end

  defp node({:convert, value, target}, context) do
    {:convert, node(value, context), node(target, context)}
  end

  defp node({:per, rate, unit}, context) do
    {:inversion, :rate, %{rate: amount(rate), target: unit, locale: context.locale}}
  end

  defp node({:neg, value}, context) do
    {:neg, node(value, context)}
  end

  defp node({:factorial, value}, context) do
    {:factorial, node(value, context)}
  end

  defp node({:until, unit, moment}, context) do
    {:countdown, :between, %{unit: unit, from: nil, to: moment(moment, context), either?: false}}
  end

  defp node({:since, unit, moment}, context) do
    {:countdown, :between, %{unit: unit, from: moment(moment, context), to: nil, either?: false}}
  end

  defp node({:workdays, count, from}, context) do
    working(:shift, %{count: count, date: moment(from, context)}, context)
  end

  defp node({:workdays_between, from, to}, context) do
    case Period.days(from, to, context) do
      {:ok, {first, last}} ->
        working(:between, %{from: Period.fields(first), to: Period.fields(last)}, context)

      :error ->
        working(:between, %{from: moment(from, context), to: moment(to, context)}, context)
    end
  end

  defp node({:workday?, day}, context) do
    working(:workday?, %{date: moment(day, context)}, context)
  end

  defp node({:weekdays_between, weekday, from, to}, context) do
    {first, last} = Period.ends(from, to, context)

    {:occasions, weekday, %{first: first, last: last, said: {from, to}}}
  end

  defp node({:weekday_of, day}, context) do
    if moment?(day) do
      working(:day_of_week, %{date: moment(day, context)}, context)
    else
      {:weekday_of, node(day, context)}
    end
  end

  defp node({:place_in_year, part, day}, context) do
    {:place_in_year, part, node(day, context)}
  end

  defp node({:leap_year?, {:year, year}}, _context) do
    {:leap_year, year}
  end

  defp node({:approximate, {:year, year}}, _context) do
    {:uncertain, [year: year, qualifications: %{year: :approximate}]}
  end

  defp node({:decade, year}, _context) do
    {:uncertain, [year: {:mask, Integer.digits(div(year, 10)) ++ [:x]}]}
  end

  defp node({:repeat, _every, _which, _bounds} = repeat, context) do
    Repeats.to_ast(repeat, context)
  end

  defp node({:what_percent, kind, part, whole}, context) do
    asked(kind, %{part: amount(part), whole: amount(whole)}, context)
  end

  defp node({:difference, one, another}, context) do
    asked(:difference, %{part: amount(one), whole: amount(another)}, context)
  end

  defp node({:whole, part, rate}, context) do
    asked(:whole, %{part: amount(part), percentage: amount(rate)}, context)
  end

  defp node({:proportion, a, b, c}, context) do
    asked(:proportion, %{a: amount(a), b: amount(b), c: amount(c)}, context)
  end

  defp node({:aggregate, _wanted, {:through, _from, _to}} = aggregate, _context) do
    aggregate
  end

  defp node({:aggregate, wanted, values}, context) do
    {:aggregate, wanted, Enum.map(values, &node(&1, context))}
  end

  defp node({:zone_difference, one, another}, _context) do
    {:zone_difference, %Zones{name: one}, %Zones{name: another}}
  end

  defp node({:finance, kind, amounts}, _context) do
    slots = Map.new(amounts, fn {name, value} -> {name, financial(value)} end)

    {:finance, kind, Map.put_new(slots, :frequency, nil)}
  end

  defp node({:sky, _event, _day, _zone} = event, context) do
    sky(event, context)
  end

  # The value of the name says whether it is somewhere already.
  defp node({:in_zone, {kind, _name} = named, zone}, _context) when kind in [:variable, :line] do
    {:binary, :there, node(named, nil), {:zone, %Zones{name: zone}}}
  end

  # A place beside a time is where the clock is, and beside anything else what it is put in.
  defp node({:in_zone, value, zone}, context) do
    case value do
      {:time, _hour, _minute, _second} -> clock_there(value, zone, context)
      {:at, _day, _time} -> clock_there(value, zone, context)
      _another -> {:binary, :mul, node(value, context), {:zone, %Zones{name: zone}}}
    end
  end

  # The time of a day that is worked out first, `3 days after June 5 at 9am`.
  defp node({:at, day, time} = moment, context) do
    if moment?(day) do
      {:temporal, moment(moment, context)}
    else
      {:at_time, node(day, context), {:temporal, moment(time, context)}}
    end
  end

  defp node(moment, context) do
    {:temporal, moment(moment, context)}
  end

  defp clock_there({:at, day, _time} = value, zone, context) do
    if moment?(day) do
      {:temporal, moment({:in_zone, value, zone}, context)}
    else
      {:binary, :mul, node(value, context), {:zone, %Zones{name: zone}}}
    end
  end

  defp clock_there(value, zone, context) do
    {:temporal, moment({:in_zone, value, zone}, context)}
  end

  defp between(unit, from, to, either?, context) do
    {:countdown, :between,
     %{
       unit: unit,
       from: moment(from, context),
       to: moment(to, context),
       either?: either?
     }}
  end

  defp within(period, unit, context) do
    {first, last} = Period.ends(period, period, context)

    {:countdown, :within, %{unit: unit, period: period, first: first, last: last}}
  end

  defp working(kind, slots, context) do
    locale = context.locale

    {:workdays, kind, Map.merge(slots, %{territory: Holidays.territory(locale), locale: locale})}
  end

  defp asked(kind, slots, context) do
    {:inversion, kind, Map.put(slots, :locale, context.locale)}
  end

  @doc false
  # What names a day or a time, which a line may count from or to.
  @spec moment?(term()) :: boolean()
  def moment?(:now) do
    true
  end

  def moment?({:sky, _event, _day, _zone}) do
    true
  end

  def moment?({kind, value, _place}) when kind in [:in_zone, :at] do
    moment?(value)
  end

  def moment?(tree) do
    is_tuple(tree) and elem(tree, 0) in @moments
  end

  defp financial(value) when is_atom(value) do
    value
  end

  defp financial(value) do
    amount(value)
  end

  defp amount({:percent, value}) do
    Percentage.new(value)
  end

  defp amount({:money, code, number}) do
    money(code, number)
  end

  defp amount({:div, {:money, code, number}, {:unit, unit}}) do
    %Rate{amount: money(code, number), per: unit(1, unit)}
  end

  defp amount({:quantity, number, unit}) do
    unit(number, unit)
  end

  defp amount({:number, number}) do
    number
  end

  defp money(code, number) when is_float(number) do
    Money.new!(code, Decimal.from_float(number))
  end

  defp money(code, number) do
    Money.new!(code, number)
  end

  defp unit(number, name) do
    Unit.new!(number, name)
  end

  # ── Days and times ──

  @doc false
  # The fields of a day or a time, as `Reckon.Temporal.resolve/2` takes them.
  @spec moment(Reckon.Tree.t(), context()) :: map() | tuple()
  def moment(:now, _context) do
    {:deictic, :now}
  end

  def moment({:relative, :week, offset}, context) do
    {:week, offset, PeriodParts.first_day(context.locale)}
  end

  def moment({:relative, :weekend, offset}, context) do
    {:weekend, offset, PeriodParts.weekend(context.locale)}
  end

  def moment({:relative, :day, offset}, _context) when is_map_key(@offsets, offset) do
    {:deictic, @offsets[offset]}
  end

  def moment({:relative, unit, offset}, _context) do
    {:deictic, {unit, offset}}
  end

  def moment({:nth, position, :weekend, period}, context) do
    {:weekend_of, period(period, context), position, PeriodParts.weekend(context.locale)}
  end

  def moment({:nth, position, :week, {:year, :nearest}}, context) do
    {:week_of, :year, position, PeriodParts.week_rule(context.locale)}
  end

  def moment({:nth, position, :week, period}, context) do
    {:week_of, period(period, context), position, PeriodParts.week_rule(context.locale)}
  end

  def moment({:nth, position, :iso_week, period}, context) do
    {:week_of, period(period, context), position, :iso}
  end

  def moment({:nth, -1, :day, {:month, _year, _month} = month}, context) do
    Map.put(moment(month, context), :day, -1)
  end

  def moment({:nth, position, :day, period}, context) do
    {:period_day, period(period, context), position}
  end

  def moment({:nth, position, {:weekday, weekday}, period}, context) do
    {:period_day, period(period, context), {:weekday, position, weekday}}
  end

  def moment({:weekday_in, weekday, week}, context) do
    {:period_day, period(week, context), {:weekday, weekday}}
  end

  def moment({:week_of, day}, context) do
    {:week_with, moment(day, context), PeriodParts.first_day(context.locale)}
  end

  def moment({:stretch, part, period}, context) do
    {:stretch, part, moment(period, context)}
  end

  def moment({:sky, _event, _day, _zone} = event, context) do
    sky(event, context)
  end

  def moment({:day_part, part, day}, context) do
    {:day_part, moment(day, context), part}
  end

  def moment({:time, 24, minute, second}, _context) do
    %{hour: 0, minute: minute, second: second, end_of_day: true}
  end

  def moment({:time, hour, 0, 0}, _context) do
    %{hour: hour, minute: 0}
  end

  def moment({:time, hour, minute, 0}, _context) do
    %{hour: hour, minute: minute}
  end

  def moment({:time, hour, minute, second}, _context) do
    %{hour: hour, minute: minute, second: second}
  end

  # The end of a day, or an hour of the night that runs on from it.
  def moment({:at, day, {:time, hour, minute, second}}, context) when hour >= 24 do
    {:at, moment(day, context), %{hour: hour, minute: minute, second: second}}
  end

  def moment({:at, day, time}, context) do
    time = moment(time, context)

    case moment(day, context) do
      %{} = fields -> Map.merge(fields, time)
      day -> {:at, day, time}
    end
  end

  def moment({:in_zone, value, zone}, context) do
    case moment(value, context) do
      {:at, day, time} -> {:at, day, Map.put(time, :time_zone, zone)}
      %{} = fields -> Map.put(fields, :time_zone, zone)
      another -> another
    end
  end

  def moment({:in_calendar, calendar, day}, context) do
    Map.put(moment(day, context), :calendar, calendar)
  end

  def moment({:named_day, weekday, day}, context) do
    Map.put(moment(day, context), :day_of_week, weekday)
  end

  def moment({:weekday, side, weekday}, _context) do
    dated(%{day_of_week: weekday, relative: side(side)})
  end

  def moment({:day, :coming, day}, _context) do
    dated(%{day: day})
  end

  def moment({:day, side, day}, _context) do
    dated(%{day: day, relative: side})
  end

  def moment({:holiday, year, name}, context) do
    holiday = {name, Holidays.territory(context.locale)}

    if is_integer(year) do
      HolidayNames.fields(holiday, year, context.today)
    else
      in_year(year, HolidayNames.fields(holiday, nil, context.today))
    end
  end

  def moment({:date, year, month, day}, _context) do
    in_year(year, %{month: month, day: day})
  end

  def moment({:year, year}, _context) do
    in_year(year, %{})
  end

  def moment({part, year, number}, _context) when part in [:month, :quarter, :half] do
    in_year(year, %{part => number})
  end

  @spec sky(Reckon.Tree.t(), context()) :: {:sky, atom(), map()}
  defp sky({:sky, event, day, zone}, context) do
    {:sky, event, %{date: sky_day(day, context), zone: zone, locale: context.locale}}
  end

  defp sky_day(day, _context) when day in [nil, :next, :last] do
    day
  end

  defp sky_day({way, day, {:quantity, count, unit}}, context) when way in [:add, :sub] do
    {:counted, way, moment(day, context), count, unit}
  end

  defp sky_day(day, context) do
    moment(day, context)
  end

  # `the first weekend of next month` counts in a period that may be a week.
  defp period({:relative, :week, offset}, context) do
    {{:week, PeriodParts.first_day(context.locale)}, offset}
  end

  defp period({:relative, unit, offset}, _context) when unit in [:month, :quarter, :year] do
    {unit, offset}
  end

  defp period(period, context) do
    moment(period, context)
  end

  defp side(:coming) do
    :this
  end

  defp side(side) do
    side
  end

  defp in_year(:nearest, fields) do
    dated(fields)
  end

  defp in_year({:relative, 0}, fields) do
    dated(Map.put(fields, :relative, :this))
  end

  defp in_year({:relative, offset}, fields) do
    dated(Map.put(fields, :relative, {:year, offset}))
  end

  defp in_year(side, fields) when side in [:next, :last] do
    dated(Map.put(fields, :relative, side))
  end

  defp in_year(year, fields) do
    dated(Map.put(fields, :year, year))
  end

  defp dated(fields) do
    Map.put(fields, :calendar, Calendar.ISO)
  end
end
