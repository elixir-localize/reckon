defmodule Reckon.Tree.Repeats do
  @moduledoc false

  # The rule of a repeat from its tree, whose first day and whose last follow from what
  # the tree says of its bounds and from today.

  alias Reckon.Temporal.{Holidays, Recurrence}
  alias Reckon.Temporal.Recurrence.Lasting

  @frequencies %{"day" => :day, "week" => :week, "month" => :month, "year" => :year}
  @parts [weekdays: :byday, days: :bymonthday, months: :bymonth, position: :bysetpos]

  @doc false
  @spec rule(Reckon.Tree.t(), Reckon.Tree.Fields.context()) ::
          {tuple() | map(), Date.t(), keyword()}
  def rule({:repeat, {_count, unit} = every, [], bounds}, context)
      when unit in ["hour", "minute", "second"] do
    {{:clock, every}, context.today, stated(bounds, context)}
  end

  def rule({:repeat, every, which, bounds}, context) do
    stated = stated(bounds, context)
    first = Keyword.get(stated, :from, context.today)
    context = Map.put(context, :zone, stated[:zone] || context.zone)

    rules =
      for {every, which} <- kinds(every, which) do
        of_kind(every, which, stated, {first, context})
      end

    {rule, from} = together(rules)

    {rule, from, stated}
  end

  defp kinds(:several, any: kinds) do
    kinds
  end

  defp kinds(every, any: several) do
    Enum.map(several, &{every, &1})
  end

  defp kinds(every, which) do
    [{every, which}]
  end

  defp together([one]) do
    one
  end

  defp together(rules) do
    from =
      rules
      |> Enum.map(&elem(&1, 1))
      |> Enum.min(Date)

    {{:several, Enum.map(rules, &begun(&1, from))}, from}
  end

  defp begun({rule, from}, from) do
    rule
  end

  defp begun({rule, first}, _from) do
    {:from, rule, first}
  end

  defp of_kind({interval, unit}, which, stated, {first, context}) do
    {away, which} = Keyword.pop(which, :away)
    {lasts, which} = Keyword.pop(which, :lasts)
    {through, which} = Keyword.pop(which, :through)
    away = how_far(away, context)

    {rule, from} =
      limited({interval, unit}, which, limit(stated, first), {first, away, context})

    {stretched(moved(rule, away), lasts, through, {stated, context}), from}
  end

  defp limited({interval, "year"}, [holiday: name], limit, {first, _away, context}) do
    {{:holiday, {name, Holidays.territory(context.locale)}, interval, limit}, first}
  end

  # The day a moon is full on is that of the place the line names, or else the reader's.
  defp limited({interval, _unit}, [phase: event], limit, {first, _away, context}) do
    {{:holiday, {event, {:sky, context.zone}}, interval, limit}, first}
  end

  defp limited(every, [phase: event, months: months], limit, context) do
    {rule, first} = limited(every, [phase: event], limit, context)

    {{:in_months, rule, months}, first}
  end

  defp limited({interval, unit}, which, {kind, limit}, {first, away, _context}) do
    parts = for {name, key} <- @parts, value = which[name], into: %{}, do: {key, value}
    frequency = Map.fetch!(@frequencies, unit)
    rule = Recurrence.rule(frequency, interval, parts)

    {Map.put(rule, kind, limit), Recurrence.anchor(first, frequency, interval, parts, away)}
  end

  defp limit(stated, first) do
    ends = Enum.reject([stated[:until], Lasting.last_day(first, length_of(stated))], &is_nil/1)

    cond do
      not is_nil(stated[:times]) -> {:count, stated[:times]}
      Enum.empty?(ends) -> {:count, Recurrence.default_count()}
      true -> {:until, Enum.min(ends, Date)}
    end
  end

  defp length_of(stated) do
    Keyword.take(stated, [:for])
  end

  defp moved(rule, nil) do
    rule
  end

  defp moved(rule, away) do
    {:moved, rule, away}
  end

  defp stretched(rule, nil, nil, _context) do
    rule
  end

  defp stretched(rule, nil, through, {_stated, context}) do
    {:stretch, rule, every_year(through, context)}
  end

  defp stretched(rule, lasts, nil, {stated, _context}) do
    {:stretch, rule, {:for, lasts, Keyword.has_key?(stated, :from)}}
  end

  defp every_year({:date, :every, month, day}, _context) do
    {month, day}
  end

  defp every_year({:holiday, :every, name}, context) do
    {name, Holidays.territory(context.locale)}
  end

  defp how_far({count, "workday"}, context) do
    {:workday, count, Holidays.territory(context.locale)}
  end

  defp how_far({count, "month"}, _context) do
    {:month, count}
  end

  defp how_far({count, "year"}, _context) do
    {:year, count}
  end

  defp how_far(days, _context) do
    days
  end

  # ── What the line says of its bounds ──

  defp stated(bounds, context) do
    Enum.map(bounds, &bound(&1, context))
  end

  defp bound({:during, spans}, _context) do
    {:during, Enum.map(List.wrap(spans), &hours/1)}
  end

  defp bound({:at, times}, _context) do
    {:at, Enum.map(List.wrap(times), &clock/1)}
  end

  defp bound({:part, parts}, _context) do
    {:part, List.wrap(parts)}
  end

  defp bound({name, {:time, _hour, _minute, _second} = time}, _context) do
    {name, clock(time)}
  end

  defp bound({:except, days}, context) do
    {:except, Enum.map(days, &left_out(&1, context))}
  end

  defp bound(bound, _context) do
    bound
  end

  defp hours({:sky, _event, _day, _place} = time) do
    time
  end

  defp hours({from, to}) do
    {clock(from), clock(to)}
  end

  defp clock({:sky, _event, _day, _place} = time) do
    time
  end

  defp clock({:time, hour, minute, second}) do
    {hour, minute, second}
  end

  defp left_out({:through, from, to}, context) do
    {:through, left_out(from, context), left_out(to, context)}
  end

  defp left_out({:away, away, day}, context) do
    {:away, how_far(away, context), left_out(day, context)}
  end

  defp left_out({:holiday, year, name}, context) do
    {:holiday, year, {name, Holidays.territory(context.locale)}}
  end

  defp left_out({:date, year, month, day}, _context) when is_integer(year) and day > 0 do
    Date.new!(year, month, day)
  end

  defp left_out(day, _context) do
    day
  end
end
