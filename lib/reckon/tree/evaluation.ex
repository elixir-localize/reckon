defmodule Reckon.Tree.Evaluation do
  @moduledoc false

  # The value of a tree that a caller has made. It may have the right shape and still ask
  # for a day where it has a number, or name a unit that there is none of, so each of its
  # nodes is looked at before anything is worked out.

  alias Localize.Unit
  alias Reckon.{Evaluator, Locales, Tree}
  alias Reckon.Sky.Phases
  alias Reckon.Temporal.Holidays
  alias Reckon.Tree.{Fields, Period}

  @type clock :: [reference_datetime: DateTime.t(), reference_date: Date.t()]

  @shorter ["hour", "minute", "second"]
  @longer ["day", "week", "month", "year"]
  @counts [:until, :since]
  @of_named [:workdays, :day_part, :stretch]
  @numbered [:weekdays, :days, :months, :position]
  @hours [:at, :during, :part]
  @no_ends [:time, :stretch, :day_part]
  @places [-5, -4, -3, -2, -1, 1, 2, 3, 4, 5]
  @of_a_day [:workday?, :week_of]
  @phases Phases.events()
  @asked [:difference, :whole]

  @doc false
  @spec value(term(), Locales.tag(), clock()) ::
          {:ok, Evaluator.value(), Tree.t()} | {:error, term()}
  def value(tree, locale, clock) do
    with :ok <- tree(tree, locale),
         {:ok, value} <- Evaluator.eval(whole(tree), %{}, [{:locale, locale} | clock]) do
      {:ok, value, tree}
    end
  end

  @doc false
  # `early June` is June where nothing is done to it.
  @spec whole(Tree.t()) :: Tree.t()
  def whole({:stretch, _part, period}) do
    period
  end

  def whole(tree) do
    tree
  end

  defp tree(tree, locale) do
    if Tree.valid?(tree) do
      tree
      |> Tree.nodes()
      |> Enum.find_value(:ok, &wrong(&1, locale))
    else
      {:error, :not_a_tree}
    end
  end

  # What is wrong with one node, and `nil` where nothing is.
  defp wrong({:variable, name}, _locale) do
    {:error, {:unbound_variable, name}}
  end

  defp wrong({:line, line}, _locale) do
    {:error, {:dangling_line_reference, line}}
  end

  defp wrong({:quantity, _number, unit}, _locale) do
    unit(unit)
  end

  defp wrong({:unit, unit}, _locale) do
    unit(unit)
  end

  defp wrong({:money, code, _number}, _locale) do
    currency(code)
  end

  defp wrong({:currency, code}, _locale) do
    currency(code)
  end

  defp wrong({:zone, zone}, _locale) do
    zone(zone)
  end

  defp wrong({:in_zone, _value, zone}, _locale) do
    zone(zone)
  end

  defp wrong({:zone_difference, one, another}, _locale) do
    zone(one) || zone(another)
  end

  defp wrong({:date, year, month, day}, _locale) when is_integer(year) do
    date(year, month, day)
  end

  defp wrong({:date, _year, month, day}, _locale) do
    date(2028, month, day)
  end

  defp wrong({:holiday, _year, name}, locale) do
    holiday(name, locale)
  end

  defp wrong({:named_day, _weekday, day}, _locale) do
    needs(elem(day, 0) in [:date, :day])
  end

  defp wrong({:nth, _position, _part, period}, _locale) do
    needs(Period.period?(period))
  end

  defp wrong({:weekday_in, _weekday, week}, _locale) do
    needs(match?({:relative, :week, _offset}, week))
  end

  defp wrong({kind, _unit, {:sky, event, _day, _zone}}, _locale) when kind in @counts do
    needs(event not in [:moon_phase, :daylight])
  end

  defp wrong({kind, unit, moment}, _locale) when kind in @counts do
    needs(Fields.moment?(moment)) || (unit != :length && unit(unit)) || nil
  end

  defp wrong({kind, _name, moment}, _locale) when kind in @of_named do
    needs(day?(moment))
  end

  defp wrong({kind, day}, _locale) when kind in @of_a_day do
    needs(day?(day))
  end

  defp wrong({:workdays_between, from, to}, _locale) do
    needs(first?(from) and last?(to))
  end

  defp wrong({between, _day, from, to}, _locale)
       when between in [:weekdays_between, :phases_between] do
    needs(first?(from) and last?(to))
  end

  defp wrong({:at, day, time}, _locale) do
    needs(match?({:time, _hour, _minute, _second}, time) and not sky?(day))
  end

  defp wrong({:in_calendar, calendar, day}, _locale) do
    needs(day?(day) and Code.ensure_loaded?(calendar))
  end

  defp wrong({:lasting, _moment, length}, _locale) do
    needs(match?({:quantity, count, unit} when count > 0 and unit in ["hour", "minute"], length))
  end

  defp wrong({:sky, _event, day, _zone}, _locale) when is_tuple(day) do
    needs(day_of_sky?(day))
  end

  defp wrong({:leap_year?, {:year, year}}, _locale) do
    needs(is_integer(year))
  end

  defp wrong({:what_percent, _kind, part, whole}, _locale) do
    needs(amount?(part) and amount?(whole))
  end

  defp wrong({kind, one, another}, _locale) when kind in @asked do
    needs(amount?(one) and amount?(another))
  end

  defp wrong({:proportion, a, b, c}, _locale) do
    needs(Enum.all?([a, b, c], &match?({:number, _number}, &1)))
  end

  defp wrong({:per, rate, unit}, _locale) do
    needs(match?({:div, {:money, _code, _number}, {:unit, _unit}}, rate)) || unit(unit)
  end

  defp wrong({:finance, _kind, amounts}, _locale) do
    needs(financial?(amounts))
  end

  defp wrong({:repeat, every, which, bounds}, locale) do
    needs(once?(bounds) and repeat?(every, which, bounds)) ||
      zone(Keyword.get(bounds, :zone, "Etc/UTC")) || no_day(which, bounds, locale)
  end

  defp wrong(_node, _locale) do
    nil
  end

  # A day by the calendar, which one of the sun or the moon is not.
  defp day?(moment) do
    Fields.moment?(moment) and not time_alone?(moment) and not sky?(moment)
  end

  defp sky?(tree) do
    Enum.any?(Tree.nodes(tree), &match?({:sky, _event, _day, _zone}, &1))
  end

  # The ends of what is counted. `until June` is to the day before it.
  defp first?(from) do
    day?(from) and not Enum.any?(Tree.nodes(from), &(is_tuple(&1) and elem(&1, 0) in @no_ends))
  end

  defp last?({:sub, period, {:quantity, 1, "day"}}) do
    first?(period)
  end

  defp last?(to) do
    first?(to)
  end

  defp time_alone?({:in_zone, value, _zone}) do
    time_alone?(value)
  end

  defp time_alone?(value) do
    match?({:time, _hour, _minute, _second}, value)
  end

  # `sunset in 5 weeks`
  defp day_of_sky?({way, day, {:quantity, count, unit}}) when way in [:add, :sub] do
    is_integer(count) and unit in @longer and day?(day)
  end

  # `sunset on the summer solstice`
  defp day_of_sky?({:sky, event, day, nil}) do
    event in @phases and (not is_tuple(day) or day_of_sky?(day))
  end

  defp day_of_sky?(day) do
    day?(day)
  end

  defp needs(true) do
    nil
  end

  defp needs(false) do
    {:error, :not_a_tree}
  end

  defp unit(name) do
    case Unit.new(1, name) do
      {:ok, _unit} -> nil
      {:error, _reason} -> {:error, {:unknown_unit, name}}
    end
  end

  defp currency(code) do
    case Money.new(code, 1) do
      %Money{} -> nil
      {:error, _reason} -> {:error, {:unknown_currency, code}}
    end
  end

  defp zone(name) do
    if match?({:error, _reason}, DateTime.now(name)) do
      {:error, {:unknown_zone, name}}
    end
  end

  defp date(year, month, day) do
    if day > 0 and not Calendar.ISO.valid_date?(year, month, day) do
      {:error, {:no_such_day, day}}
    end
  end

  defp holiday(name, locale) do
    if not Holidays.known?({name, Holidays.territory(locale)}) do
      {:error, {:unknown_holiday, name}}
    end
  end

  defp amount?({:div, {:money, _code, _number}, {:unit, _unit}}) do
    true
  end

  defp amount?(tree) do
    elem(tree, 0) in [:number, :percent, :money, :quantity]
  end

  defp financial?(%{principal: {:money, _, _}, rate: {:percent, _}, years: {:number, _}} = said) do
    is_atom(said[:compounding]) and is_atom(said[:frequency])
  end

  defp financial?(_amounts) do
    false
  end

  # ── Repeats ──

  # Each bound is said once, and one of the times, the hours and the parts of a day.
  defp once?(bounds) do
    names = Keyword.keys(bounds)

    Enum.uniq(names) == names and Enum.count(names, &(&1 in @hours)) < 2
  end

  defp repeat?(:several, [any: kinds], bounds) do
    Enum.all?(kinds, fn {every, which} -> repeat?(every, which, bounds) end)
  end

  defp repeat?({_interval, unit}, [], bounds) when unit in @shorter do
    Enum.all?(bounds, &in_a_day?/1)
  end

  defp repeat?({_interval, unit} = every, [any: [_ | _] = several], bounds)
       when unit in @longer do
    Enum.all?(several, &(is_list(&1) and repeat?(every, &1, bounds)))
  end

  # A holiday is a day by itself, and so is that of a full moon.
  defp repeat?({interval, unit}, [phase: event, months: months], bounds) do
    interval == 1 and which?({:months, months}, unit) and
      repeat?({interval, unit}, [phase: event], bounds)
  end

  defp repeat?({_interval, unit}, which, bounds) do
    unit in @longer and
      (is_nil(which[:holiday] || which[:phase]) or Enum.all?(@numbered, &is_nil(which[&1]))) and
      Enum.all?(which, &which?(&1, unit)) and Enum.all?(bounds, &on_days?/1)
  end

  # A weekday has a place in a month or a year, and none in a week.
  defp which?({:weekdays, [_ | _] = days}, unit) do
    places =
      if unit in ["month", "year"] do
        [nil | @places]
      else
        [nil]
      end

    Enum.all?(days, fn
      {position, day} -> day in 1..7 and position in places
      _other -> false
    end)
  end

  defp which?({:days, [_ | _] = days}, _unit) do
    Enum.all?(days, &(&1 in -31..-1//1 or &1 in 1..31))
  end

  defp which?({:months, [_ | _] = months}, _unit) do
    Enum.all?(months, &(&1 in 1..12))
  end

  defp which?({:position, [_ | _] = positions}, _unit) do
    Enum.all?(positions, &(&1 in -366..-1//1 or &1 in 1..366))
  end

  defp which?({:holiday, name}, "year") do
    is_binary(name)
  end

  defp which?({:phase, event}, unit) do
    event in Phases.names() and unit == Atom.to_string(Phases.body_unit(event))
  end

  defp which?({:away, {count, unit}}, _unit) do
    is_integer(count) and count != 0 and unit in ["workday", "month", "year"]
  end

  defp which?({:away, days}, _unit) do
    is_integer(days) and days != 0
  end

  defp which?({:lasts, {count, unit}}, _unit) do
    is_integer(count) and count > 0 and unit in @longer
  end

  defp which?({:through, day}, _unit) do
    match?({:date, :every, _month, _day}, day) or match?({:holiday, :every, _name}, day)
  end

  defp which?(_another, _unit) do
    false
  end

  # Only what comes round within a day begins and ends at a time.
  defp in_a_day?({name, end_of}) when name in [:from, :until] do
    match?({:time, _hour, _minute, _second}, end_of)
  end

  defp in_a_day?({name, _bound}) do
    name in [:for, :times, :zone, :during]
  end

  defp on_days?({name, end_of}) when name in [:from, :until] do
    is_struct(end_of, Date)
  end

  defp on_days?({:for, {_count, unit}}) do
    unit in @longer
  end

  defp on_days?(_bound) do
    true
  end

  # A day that there is none of, among those that a repeat has and leaves out.
  defp no_day(which, bounds, locale) do
    (which ++ Keyword.get(bounds, :except, []))
    |> List.flatten()
    |> Enum.find_value(&no_such_day(&1, locale))
  end

  defp no_such_day({:any, kinds}, locale) do
    Enum.find_value(kinds, fn
      {_every, which} -> no_day(which, [], locale)
      which -> no_day(List.wrap(which), [], locale)
    end)
  end

  defp no_such_day({:holiday, name}, locale) when is_binary(name) do
    holiday(name, locale)
  end

  defp no_such_day({:holiday, _year, name}, locale) do
    holiday(name, locale)
  end

  defp no_such_day({:through, day}, locale) do
    no_such_day(day, locale)
  end

  defp no_such_day({:through, from, to}, locale) do
    no_such_day(from, locale) || no_such_day(to, locale)
  end

  defp no_such_day({:away, _away, day}, locale) do
    no_such_day(day, locale)
  end

  defp no_such_day({:date, _year, :every, _day}, _locale) do
    nil
  end

  defp no_such_day({:date, _year, _month, _day} = date, locale) do
    wrong(date, locale)
  end

  defp no_such_day(_another, _locale) do
    nil
  end
end
