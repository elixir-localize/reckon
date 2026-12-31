defmodule Reckon.Tree.Build do
  @moduledoc false

  # What the parser and its recognisers make a `t:Reckon.Tree.t/0` with. Each function takes
  # nodes, or what a token holds, and gives the one node that a line which means the same
  # has in every language.

  alias Reckon.{Percentage, Rate, SalesTax, Tree}
  alias Reckon.Sky.Phases
  alias Reckon.Temporal.{Recurrence, Zones}

  @powers %{2 => "square-", 3 => "cubic-"}

  @periods [:day, :week, :weekend, :month, :quarter, :year]

  # Every whole number up to this is a float exactly.
  @exact 9_007_199_254_740_992

  @moments [
    :date,
    :holiday,
    :month,
    :quarter,
    :half,
    :year,
    :weekday,
    :named_day,
    :relative,
    :stretch,
    :day_part,
    :week_of,
    :time,
    :at,
    :in_zone,
    :in_calendar,
    :here
  ]

  # ── Values ──

  @doc false
  @spec number(number() | Decimal.t()) :: Tree.t()
  def number(number) do
    {:number, plain(number)}
  end

  @doc false
  @spec percent(number() | Decimal.t()) :: Tree.t()
  def percent(number) do
    {:percent, plain(number)}
  end

  @doc false
  @spec share(pos_integer(), pos_integer()) :: Tree.t()
  def share(part, parts) do
    {:div, {:number, part}, {:number, parts}}
  end

  @doc false
  @spec quantity(number() | Decimal.t(), String.t()) :: Tree.t()
  def quantity(count, unit) do
    {:quantity, plain(count), unit}
  end

  @doc false
  @spec tax(SalesTax.t()) :: Tree.t()
  def tax(%SalesTax{name: name, rate: rate}) do
    {:tax, name, rate && rate.value}
  end

  @doc false
  @spec zone(Zones.t()) :: Tree.t()
  def zone(%Zones{name: zone}) do
    {:zone, zone}
  end

  @doc false
  # The amounts of a loan or a deposit, without those that the line does not say.
  @spec finance(atom(), map()) :: Tree.t()
  def finance(kind, slots) do
    amounts =
      slots
      |> Enum.reject(fn {_name, value} -> is_nil(value) end)
      |> Map.new(fn {name, value} -> {name, financial(value)} end)

    {:finance, kind, amounts}
  end

  defp financial(value) when is_atom(value) do
    value
  end

  defp financial(value) do
    amount(value)
  end

  @doc false
  # The node of a value that a question was read with.
  @spec amount(number() | struct()) :: Tree.t()
  def amount(%Percentage{value: value}) do
    {:percent, plain(value)}
  end

  def amount(%Money{} = money) do
    money(money)
  end

  def amount(%Rate{amount: amount, per: per}) do
    {:div, money(amount), {:unit, per.name}}
  end

  def amount(%Localize.Unit{name: name, value: value}) do
    {:quantity, plain(value), name}
  end

  def amount(number) do
    {:number, plain(number)}
  end

  @doc false
  @spec money(Money.t()) :: Tree.t()
  def money(%Money{currency: code, amount: amount}) do
    {:money, code, plain(amount)}
  end

  # A whole number is an integer, whatever it was written as. A float has the digits of
  # one no further than this, and `1e40` would have forty of its own.
  defp plain(%Decimal{} = number) do
    if Decimal.integer?(number) do
      Decimal.to_integer(number)
    else
      Decimal.normalize(number)
    end
  end

  defp plain(number) when is_float(number) do
    if abs(number) < @exact and number == trunc(number) do
      trunc(number)
    else
      number
    end
  end

  defp plain(number) do
    number
  end

  defp negative(%Decimal{} = number) do
    Decimal.negate(number)
  end

  defp negative(number) do
    -number
  end

  # ── Operations ──

  @doc false
  # A value and what is done to it with another, by the name of the operation in the tree.
  @spec operation(atom(), Tree.t(), Tree.t()) :: Tree.t()
  # `a third of 90` is a third of 90 however the parser works it out.
  def operation(:div, {:mul, value, {:number, part}}, {:number, parts})
      when is_integer(part) and is_integer(parts) and part < parts do
    {:of, share(part, parts), value}
  end

  def operation(:mul, {:number, number}, {:unit, unit}) do
    {:quantity, number, unit}
  end

  def operation(:mul, {:number, number}, {:unit_or_currency, unit, _code}) do
    {:quantity, number, unit}
  end

  # `50 m²`
  def operation(:mul, {:number, number}, {:pow, {:unit, unit}, {:number, power}})
      when is_map_key(@powers, power) do
    {:quantity, number, @powers[power] <> unit}
  end

  # A place beside a time says where the time is.
  def operation(:mul, value, {:zone, zone}) do
    {:in_zone, value, zone}
  end

  # `London 5:45`
  def operation(:mul, {:zone, zone} = place, value) do
    if moment?(value) do
      {:in_zone, value, zone}
    else
      {:mul, place, value}
    end
  end

  def operation(operator, left, right) when operator in [:add, :sub] do
    {operator, one(left), one(right)}
  end

  def operation(operator, left, right) do
    {operator, left, right}
  end

  # `a week from Friday` has one week, though it is written with no number.
  defp one({:unit, unit}) do
    {:quantity, 1, unit}
  end

  defp one(node) do
    node
  end

  @doc false
  @spec negated(Tree.t()) :: Tree.t()
  def negated({:number, number}) do
    {:number, plain(negative(number))}
  end

  def negated(value) do
    {:neg, value}
  end

  @doc false
  # A value in what the line asks for it in, or up to where that is a day or a time:
  # `9am to 5pm`.
  @spec converted(Tree.t(), Tree.t()) :: Tree.t()
  def converted(value, target) do
    if moment?(target) do
      {:span, value, target}
    else
      in_target(value, unambiguous(target, value))
    end
  end

  # `€30/日は年にいくら` asks for a rate by another unit, as `€30/day is what per
  # year` does.
  defp in_target({:div, {:money, _code, _amount}, {:unit, _per}} = rate, {:unit, unit}) do
    {:per, rate, unit}
  end

  defp in_target(value, target) do
    {:convert, value, target}
  end

  # `pounds` are a weight after a weight, and money after money.
  defp unambiguous({:unit_or_currency, unit, _code}, {:quantity, _number, _unit}) do
    {:unit, unit}
  end

  defp unambiguous({:unit_or_currency, _unit, code}, {:money, _code, _number}) do
    {:currency, code}
  end

  defp unambiguous(target, _value) do
    target
  end

  @doc false
  @spec moment?(Tree.t()) :: boolean()
  def moment?({operator, left, _right}) when operator in [:add, :sub] do
    moment?(left)
  end

  def moment?({:weekday_in, _day, _week}) do
    true
  end

  def moment?({:day, _side, _day}) do
    true
  end

  def moment?({:nth, _position, _part, _period}) do
    true
  end

  def moment?(tree) when is_tuple(tree) do
    elem(tree, 0) in @moments
  end

  def moment?(tree) do
    tree == :now
  end

  @doc false
  # Whether a node is of a day or a time that the line names, and not of one that is worked
  # out or that only its zone is said of.
  @spec named_moment?(Tree.t()) :: boolean()
  def named_moment?({:in_zone, value, _zone}) do
    named_moment?(value)
  end

  def named_moment?({operator, _left, _right}) when operator in [:add, :sub] do
    false
  end

  def named_moment?(node) do
    moment?(node)
  end

  # ── Questions ──

  @doc false
  # How long there is from one moment to another, of which today or now is left out.
  # `either?` where it does not matter which is first.
  @spec counted(String.t() | :length, Tree.t() | nil, Tree.t() | nil, boolean()) :: Tree.t()
  def counted(unit, nil, to, _either?) do
    {:until, unit, to}
  end

  def counted(unit, from, nil, _either?) do
    {:since, unit, from}
  end

  def counted(:length, from, to, either?) do
    between(from, to, either?)
  end

  def counted(unit, from, to, either?) do
    {:convert, between(from, to, either?), {:unit, unit}}
  end

  defp between(from, to, true) do
    {:sub, from, to}
  end

  defp between(from, to, false) do
    {:span, from, to}
  end

  @doc false
  @spec lasting(Tree.t(), pos_integer()) :: Tree.t()
  def lasting(moment, minutes) do
    if rem(minutes, 60) == 0 do
      {:lasting, moment, {:quantity, div(minutes, 60), "hour"}}
    else
      {:lasting, moment, {:quantity, minutes, "minute"}}
    end
  end

  # ── Days and times ──

  @doc false
  # The day or the time of the fields that a token has.
  @spec moment(term()) :: Tree.t()
  def moment({:deictic, :now}) do
    :now
  end

  def moment({:deictic, {unit, offset}}) do
    {:relative, unit, offset}
  end

  def moment({:deictic, day}) do
    offsets = %{
      day_before_yesterday: -2,
      yesterday: -1,
      today: 0,
      tomorrow: 1,
      day_after_tomorrow: 2
    }

    {:relative, :day, offsets[day]}
  end

  def moment({:week, offset, _first_day}) do
    {:relative, :week, offset}
  end

  def moment({:weekend, offset, _days}) do
    {:relative, :weekend, offset}
  end

  def moment({:weekend_of, {period, offset}, position, _days}) do
    {:nth, position, :weekend, {:relative, period, offset}}
  end

  def moment({:weekend_of, period, position, _days}) do
    {:nth, position, :weekend, moment(period)}
  end

  def moment({:week_of, :year, position, _week}) do
    {:nth, position, :week, {:year, :nearest}}
  end

  def moment({:week_of, period, position, :iso}) do
    {:nth, position, :iso_week, moment(period)}
  end

  def moment({:week_of, period, position, _week}) do
    {:nth, position, :week, moment(period)}
  end

  def moment({:week_with, day, _first_day}) do
    {:week_of, moment(day)}
  end

  def moment({:period_day, {{:week, _first_day}, offset}, {:weekday, day}}) do
    {:weekday_in, day, {:relative, :week, offset}}
  end

  def moment({:period_day, {period, offset}, {:weekday, position, weekday}}) do
    {:nth, position, {:weekday, weekday}, {:relative, period, offset}}
  end

  def moment({:period_day, period, {:weekday, position, weekday}}) do
    {:nth, position, {:weekday, weekday}, moment(period)}
  end

  def moment({:period_day, period, {:workday, position, _weekend}}) do
    {:nth, _first, :day, period} = moment({:period_day, period, 1})

    {:nth, position, :workday, period}
  end

  def moment({:period_day, {{:week, _first_day}, offset}, position}) do
    {:nth, position, :day, {:relative, :week, offset}}
  end

  def moment({:period_day, {period, offset}, position}) do
    {:nth, position, :day, {:relative, period, offset}}
  end

  def moment({:period_day, period, position}) do
    {:nth, position, :day, moment(period)}
  end

  def moment({:day_before, period}) do
    {:sub, moment(period), {:quantity, 1, "day"}}
  end

  def moment({:stretch, part, period}) do
    {:stretch, part, moment(period)}
  end

  def moment({:counted, side, day, count, unit}) do
    {side, moment(day), {:quantity, count, unit}}
  end

  def moment({:day_part, day, part}) do
    {:day_part, part, moment(day)}
  end

  def moment({:at, day, time}) do
    {zone, time} = Map.pop(time, :time_zone)

    in_zone({:at, moment(day), moment(time)}, zone)
  end

  def moment(%{time_zone: zone} = fields) do
    fields
    |> Map.drop([:time_zone, :zone_abbr, :utc_offset, :std_offset])
    |> moment()
    |> in_zone(zone)
  end

  # What `Reckon.NamedValues` says of a name's value.
  def moment(%{of_now: true} = fields) do
    {:here, moment(Map.delete(fields, :of_now))}
  end

  def moment(%{hour: _hour} = fields) do
    {time, day} = Map.split(fields, [:hour, :minute, :second, :end_of_day])
    day = Map.delete(day, :calendar)

    if map_size(day) == 0 do
      time(time)
    else
      {:at, moment(Map.put(day, :calendar, fields[:calendar])), time(time)}
    end
  end

  # The period that a week or a day is counted in.
  def moment({unit, offset}) when unit in @periods do
    {:relative, unit, offset}
  end

  def moment(fields) when is_map(fields) do
    {calendar, fields} = Map.pop(fields, :calendar)
    day = day(fields)

    if calendar in [nil, Calendar.ISO, Calendrical.Gregorian] do
      day
    else
      {:in_calendar, calendar, day}
    end
  end

  defp in_zone(value, nil) do
    value
  end

  defp in_zone(value, zone) do
    {:in_zone, value, zone}
  end

  defp time(%{hour: hour} = fields) do
    hour =
      if fields[:end_of_day] do
        24
      else
        hour
      end

    {:time, hour, fields[:minute] || 0, fields[:second] || 0}
  end

  # `3rd Friday` is a place in a month, and no day where the month is not said.
  defp day(%{repeats: true} = fields) do
    {:repeats, day(Map.delete(fields, :repeats))}
  end

  defp day(%{holiday: {name, _territory}} = fields) do
    {:holiday, year(fields), name}
  end

  defp day(%{day_of_week: day, day: _day} = fields) do
    {:named_day, day, day(Map.delete(fields, :day_of_week))}
  end

  defp day(%{day_of_week: day, relative: side}) do
    {:weekday, side(side), day}
  end

  defp day(%{day: day} = fields)
       when not is_map_key(fields, :month) and not is_map_key(fields, :year) do
    {:day, fields[:relative] || :coming, day}
  end

  defp day(%{month: month, day: -1} = fields) do
    {:nth, -1, :day, {:month, year(fields), month}}
  end

  defp day(%{month: month, day: day} = fields) do
    {:date, year(fields), month, day}
  end

  defp day(%{month: month} = fields) do
    {:month, year(fields), month}
  end

  defp day(%{quarter: quarter} = fields) do
    {:quarter, year(fields), quarter}
  end

  defp day(%{half: half} = fields) do
    {:half, year(fields), half}
  end

  defp day(%{} = fields) do
    {:year, year(fields)}
  end

  defp side(:this) do
    :coming
  end

  defp side(side) do
    side
  end

  defp year(%{year: year}) do
    year
  end

  defp year(%{relative: {:year, offset}}) do
    {:relative, offset}
  end

  defp year(%{relative: :this}) do
    {:relative, 0}
  end

  defp year(%{relative: side}) do
    side
  end

  defp year(_fields) do
    :nearest
  end

  # ── What repeats ──

  @doc false
  # What comes round, by its rule and what the line says of its bounds. One within a day
  # has times for its ends.
  @spec repeat(Recurrence.rule() | tuple(), keyword()) :: Tree.t()
  def repeat({:clock, every}, stated) do
    {:repeat, every, [], Enum.map(stated, &bound/1)}
  end

  def repeat({:moved, rule, away}, stated) do
    {:repeat, every, which, bounds} = repeat(rule, stated)

    {:repeat, every, which ++ [away: how_far(away)], bounds}
  end

  def repeat({:from, rule, _first}, stated) do
    repeat(rule, stated)
  end

  def repeat({:several, rules}, stated) do
    [{:repeat, every, _which, bounds} | _more] = repeats = Enum.map(rules, &repeat(&1, stated))

    if Enum.all?(repeats, &(elem(&1, 1) == every)) do
      {:repeat, every, [any: Enum.map(repeats, &elem(&1, 2))], bounds}
    else
      {:repeat, :several, [any: Enum.flat_map(repeats, &kinds/1)], bounds}
    end
  end

  def repeat({:stretch, rule, {:for, length, _from_when}}, stated) do
    {:repeat, every, which, bounds} = repeat(rule, stated)

    {:repeat, every, which ++ [lasts: length], bounds}
  end

  def repeat({:stretch, rule, last}, stated) do
    {:repeat, every, which, bounds} = repeat(rule, stated)

    {:repeat, every, which ++ [through: every_year(last)], bounds}
  end

  def repeat({:in_months, rule, months}, stated) do
    {:repeat, every, which, bounds} = repeat(rule, stated)

    {:repeat, every, which ++ [months: months], bounds}
  end

  def repeat({:holiday, {event, {:sky, _zone}}, interval, bound}, stated) do
    unit = Atom.to_string(Phases.body_unit(event))

    {:repeat, {interval, unit}, [phase: event], bounds(last(bound), stated)}
  end

  def repeat({:holiday, {name, _territory}, interval, bound}, stated) do
    {:repeat, {interval, "year"}, [holiday: name], bounds(last(bound), stated)}
  end

  def repeat(rule, stated) do
    which =
      for {name, key} <- [
            weekdays: :byday,
            days: :bymonthday,
            months: :bymonth,
            position: :bysetpos
          ],
          is_map_key(rule, key) do
        {name, Map.fetch!(rule, key)}
      end

    every = {Map.get(rule, :interval, 1), Atom.to_string(rule.freq)}

    {:repeat, every, which, bounds(rule[:until], stated)}
  end

  defp last({:until, date}) do
    date
  end

  defp last({:count, _count}) do
    nil
  end

  defp kinds({:repeat, :several, [any: kinds], _bounds}) do
    kinds
  end

  defp kinds({:repeat, every, [any: several], _bounds}) do
    Enum.map(several, &{every, &1})
  end

  defp kinds({:repeat, every, which, _bounds}) do
    [{every, which}]
  end

  defp how_far(days) when is_integer(days) do
    days
  end

  defp how_far({:workday, count, _territory}) do
    {count, "workday"}
  end

  defp how_far({unit, count}) do
    {count, Atom.to_string(unit)}
  end

  defp every_year({month, day}) when is_integer(month) do
    {:date, :every, month, day}
  end

  defp every_year({name, _territory}) do
    {:holiday, :every, name}
  end

  # The end that a named year has is in the rule alone. The one that a length has
  # follows from the length.
  defp bounds(until, stated) do
    stated = Enum.map(stated, &bound/1)

    if is_nil(until) or Keyword.has_key?(stated, :until) or Keyword.has_key?(stated, :for) do
      stated
    else
      stated ++ [until: until]
    end
  end

  defp bound({:at, times}) do
    {:at, one_or_more(Enum.map(times, &clock/1))}
  end

  defp bound({:during, spans}) do
    {:during, one_or_more(Enum.map(spans, &hours/1))}
  end

  defp bound({:part, parts}) do
    {:part, one_or_more(parts)}
  end

  defp bound({name, {_hour, _minute, _second} = time}) when name in [:from, :until] do
    {name, clock(time)}
  end

  defp bound({:except, days}) do
    {:except, Enum.map(days, &left_out/1)}
  end

  defp bound(stated) do
    stated
  end

  # The golden hour has its two times on each day.
  defp hours({:sky, _event, _day, _place} = time) do
    time
  end

  defp hours({from, to}) do
    {clock(from), clock(to)}
  end

  defp clock({:sky, _event, _day, _place} = time) do
    time
  end

  defp clock({hour, minute, second}) do
    {:time, hour, minute, second}
  end

  defp one_or_more([one]) do
    one
  end

  defp one_or_more(several) do
    several
  end

  defp left_out({:through, from, to}) do
    {:through, left_out(from), left_out(to)}
  end

  defp left_out({:away, away, day}) do
    {:away, how_far(away), left_out(day)}
  end

  defp left_out(%Date{} = date) do
    {:date, date.year, date.month, date.day}
  end

  defp left_out({:holiday, :every, {name, _territory}}) do
    {:holiday, :every, name}
  end

  defp left_out(day) do
    day
  end
end
