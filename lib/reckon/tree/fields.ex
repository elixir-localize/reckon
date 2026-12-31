defmodule Reckon.Tree.Fields do
  @moduledoc false

  # What a day or a time of a tree is resolved from: the fields that
  # `Reckon.Temporal.resolve/2` takes, which are those the scanner reads as well. What a
  # tree leaves to the reader, such as the first day of a week, is filled in here.

  alias Reckon.Locales
  alias Reckon.Temporal.{Holidays, Week}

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
    :in_zone,
    :here,
    :repeats
  ]

  @offsets %{
    -2 => :day_before_yesterday,
    -1 => :yesterday,
    0 => :today,
    1 => :tomorrow,
    2 => :day_after_tomorrow
  }

  @type context :: %{
          required(:locale) => Locales.tag(),
          required(:today) => Date.t(),
          optional(:zone) => String.t()
        }

  @doc false
  # Whether a tree names a day or a time, which a line may count from or to.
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

  @doc false
  # Whether its fields say all of it. What is in a zone is put there once it is worked out,
  # unless it is a time, and an event of the sun or the moon has to be looked for.
  @spec whole?(term()) :: boolean()
  def whole?({:sky, _event, _day, _zone}) do
    false
  end

  def whole?({:in_zone, {:time, _hour, _minute, _second}, _zone}) do
    true
  end

  def whole?({:in_zone, value, _zone}) do
    match?({:at, _day, _time}, value) and moment?(value)
  end

  def whole?(tree) do
    moment?(tree)
  end

  @doc false
  # The fields of a day or a time, as `Reckon.Temporal.resolve/2` takes them.
  @spec of(Reckon.Tree.t(), context()) :: map() | tuple()
  def of(:now, _context) do
    {:deictic, :now}
  end

  def of({:here, moment}, context) do
    Map.put(of(moment, context), :of_now, true)
  end

  # `3rd Friday` is a place in a month, and no day where the month is not said.
  def of({:repeats, day}, context) do
    Map.put(of(day, context), :repeats, true)
  end

  def of({:relative, :week, offset}, context) do
    {:week, offset, Week.first_day(context.locale)}
  end

  def of({:relative, :weekend, offset}, context) do
    {:weekend, offset, Week.weekend(context.locale)}
  end

  def of({:relative, :day, offset}, _context) when is_map_key(@offsets, offset) do
    {:deictic, @offsets[offset]}
  end

  def of({:relative, unit, offset}, _context) do
    {:deictic, {unit, offset}}
  end

  def of({:nth, position, :weekend, period}, context) do
    {:weekend_of, period(period, context), position, Week.weekend(context.locale)}
  end

  def of({:nth, position, :week, {:year, :nearest}}, context) do
    {:week_of, :year, position, Week.week_rule(context.locale)}
  end

  def of({:nth, position, :week, period}, context) do
    {:week_of, period(period, context), position, Week.week_rule(context.locale)}
  end

  def of({:nth, position, :iso_week, period}, context) do
    {:week_of, period(period, context), position, :iso}
  end

  def of({:nth, -1, :day, {:month, _year, _month} = month}, context) do
    Map.put(of(month, context), :day, -1)
  end

  def of({:nth, position, :day, period}, context) do
    {:period_day, period(period, context), position}
  end

  def of({:nth, position, {:weekday, weekday}, period}, context) do
    {:period_day, period(period, context), {:weekday, position, weekday}}
  end

  def of({:nth, position, :workday, period}, context) do
    {:period_day, period(period, context), {:workday, position, Week.weekend(context.locale)}}
  end

  def of({:weekday_in, weekday, week}, context) do
    {:period_day, period(week, context), {:weekday, weekday}}
  end

  def of({:week_of, day}, context) do
    {:week_with, of(day, context), Week.first_day(context.locale)}
  end

  def of({:stretch, part, period}, context) do
    {:stretch, part, of(period, context)}
  end

  def of({:sky, _event, _day, _zone} = event, context) do
    sky(event, context)
  end

  def of({:day_part, part, day}, context) do
    {:day_part, of(day, context), part}
  end

  def of({:time, 24, minute, second}, _context) do
    %{hour: 0, minute: minute, second: second, end_of_day: true}
  end

  def of({:time, hour, 0, 0}, _context) do
    %{hour: hour, minute: 0}
  end

  def of({:time, hour, minute, 0}, _context) do
    %{hour: hour, minute: minute}
  end

  def of({:time, hour, minute, second}, _context) do
    %{hour: hour, minute: minute, second: second}
  end

  # The end of a day, or an hour of the night that runs on from it.
  def of({:at, day, {:time, hour, minute, second}}, context) when hour >= 24 do
    {:at, of(day, context), %{hour: hour, minute: minute, second: second}}
  end

  def of({:at, day, time}, context) do
    time = of(time, context)

    case of(day, context) do
      %{} = fields -> Map.merge(fields, time)
      day -> {:at, day, time}
    end
  end

  def of({:in_zone, value, zone}, context) do
    case of(value, context) do
      {:at, day, time} -> {:at, day, Map.put(time, :time_zone, zone)}
      %{} = fields -> Map.put(fields, :time_zone, zone)
      another -> another
    end
  end

  def of({:in_calendar, calendar, day}, context) do
    Map.put(of(day, context), :calendar, calendar)
  end

  def of({:named_day, weekday, day}, context) do
    Map.put(of(day, context), :day_of_week, weekday)
  end

  def of({:weekday, side, weekday}, _context) do
    dated(%{day_of_week: weekday, relative: side(side)})
  end

  def of({:day, :coming, day}, _context) do
    dated(%{day: day})
  end

  def of({:day, side, day}, _context) do
    dated(%{day: day, relative: side})
  end

  def of({:holiday, year, name}, context) do
    holiday = {name, Holidays.territory(context.locale)}

    if is_integer(year) do
      Holidays.fields(holiday, year, context.today)
    else
      in_year(year, Holidays.fields(holiday, nil, context.today))
    end
  end

  def of({:date, year, month, day}, _context) do
    in_year(year, %{month: month, day: day})
  end

  def of({:year, year}, _context) do
    in_year(year, %{})
  end

  def of({part, year, number}, _context) when part in [:month, :quarter, :half] do
    in_year(year, %{part => number})
  end

  @spec sky(Reckon.Tree.t(), context()) :: {:sky, atom(), map()}
  defp sky({:sky, event, day, zone}, context) do
    {:sky, event, %{date: sky_day(day, context), zone: zone}}
  end

  defp sky_day(day, _context) when day in [nil, :next, :last] do
    day
  end

  defp sky_day({way, day, {:quantity, count, unit}}, context) when way in [:add, :sub] do
    {:counted, way, of(day, context), count, unit}
  end

  defp sky_day(day, context) do
    of(day, context)
  end

  # `the first weekend of next month` counts in a period that may be a week.
  defp period({:relative, :week, offset}, context) do
    {{:week, Week.first_day(context.locale)}, offset}
  end

  defp period({:relative, unit, offset}, _context) when unit in [:month, :quarter, :year] do
    {unit, offset}
  end

  defp period(period, context) do
    of(period, context)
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
