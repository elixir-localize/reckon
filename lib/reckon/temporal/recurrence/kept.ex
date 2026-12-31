defmodule Reckon.Temporal.Recurrence.Kept do
  @moduledoc false

  # The dates of a repeat that are kept, each with the times it comes at.
  #
  # A rule that lists so many dates lists as many without the ones left out, so it
  # is asked for more until there are enough. A date with two times is two of them.

  alias Reckon.Sky
  alias Reckon.Temporal.Recurrence
  alias Reckon.Temporal.Recurrence.{Hourly, LeftOut, Occurrences, TimesOfDay}
  alias Reckon.Temporal.Window

  @most_doubled 12

  @doc false
  @spec days(String.t() | tuple(), Date.t(), keyword(), keyword()) ::
          {:ok, Tempo.t()} | {:error, term()}
  def days({:clock, every}, _from, stated, options) do
    {zone, stated} = Keyword.pop(stated, :zone)

    with {:ok, now} <- now_there(options, zone),
         {:ok, moments} <- Hourly.moments(every, DateTime.to_naive(now), stated) do
      moments
      |> Enum.map(&whole(on_clock(&1, zone)))
      |> Tempo.IntervalSet.new()
    end
  end

  def days(rule, from, stated, options) do
    context = %{
      except: Keyword.get(stated, :except, []),
      slots: slots(stated),
      zone: Keyword.get(stated, :zone),
      now: over_before(stated, options)
    }

    if Enum.empty?(context.except) and context.slots == [:day] do
      Recurrence.occurrences(rule, from)
    else
      with {:ok, from} <- begins(rule, from, context),
           {:ok, occurrences} <- kept(rule, from, context) do
        placed(occurrences)
      end
    end
  end

  # When in a day it comes.
  defp slots(stated) do
    case Keyword.take(stated, [:at, :during, :part]) do
      [at: times] -> Enum.map(times, &{:at, &1})
      [during: spans] -> Enum.map(spans, &{:during, &1})
      [part: parts] -> Enum.map(parts, &{:part, &1})
      [] -> [:day]
    end
  end

  # Where a repeat begins today, a time that is over is not one of it.
  defp over_before(stated, options) do
    if is_nil(options[:reference_datetime]) or Keyword.has_key?(stated, :from) do
      nil
    else
      now(options)
    end
  end

  defp now(options) do
    Keyword.get_lazy(options, :reference_datetime, &DateTime.utc_now/0)
  end

  defp now_there(options, nil) do
    {:ok, now(options)}
  end

  defp now_there(options, zone) do
    case DateTime.shift_zone(now(options), zone) do
      {:ok, there} -> {:ok, there}
      {:error, reason} -> {:error, {:unknown_zone, zone, reason}}
    end
  end

  # Today where the clock is may be another day than the reader's. One that is every
  # so many weeks is counted from its own first day.
  defp begins(_rule, from, %{zone: zone, now: now}) when is_nil(zone) or is_nil(now) do
    {:ok, from}
  end

  defp begins(rule, from, %{zone: zone, now: now}) do
    case DateTime.shift_zone(now, zone) do
      {:ok, there} -> {:ok, moved(rule, from, Date.diff(there, now))}
      {:error, reason} -> {:error, {:unknown_zone, zone, reason}}
    end
  end

  defp moved(rule, from, days) do
    if Occurrences.spaced?(rule) do
      from
    else
      Date.add(from, days)
    end
  end

  defp kept(rule, from, context) do
    case Occurrences.limit(rule) do
      {:until, _last} -> filtered(rule, from, context)
      {:count, count} -> filled(rule, from, context, count, count, 0)
    end
  end

  defp filled(rule, from, context, wanted, asked, doubled) do
    with {:ok, occurrences} <-
           filtered(Occurrences.with_limit(rule, {:count, asked}), from, context) do
      if length(occurrences) >= wanted or doubled == @most_doubled do
        {:ok, Enum.take(occurrences, wanted)}
      else
        filled(rule, from, context, wanted, asked * 2, doubled + 1)
      end
    end
  end

  defp filtered(rule, from, context) do
    with {:ok, found} <- Occurrences.list(rule, from) do
      occurrences =
        found
        |> without(context.except)
        |> Enum.flat_map(fn occurrence ->
          Enum.flat_map(context.slots, &on_day(occurrence, &1, context.zone))
        end)
        |> Enum.reject(&over?(&1, context))

      {:ok, occurrences}
    end
  end

  # `3 days before every New Year's Day except 2028` leaves out the New Year's Day of
  # 2028, and not a day in it.
  defp without(found, except) do
    kept =
      found
      |> Enum.map(&elem(&1, 0))
      |> LeftOut.without(except)
      |> MapSet.new()

    Enum.filter(found, fn {base, _first, _last} -> MapSet.member?(kept, base) end)
  end

  # A day is not over while it is today.
  defp over?(_occurrence, %{now: nil}) do
    false
  end

  defp over?(_occurrence, %{slots: [:day]}) do
    false
  end

  # A time that is now is not over, and hours that end now are.
  defp over?(interval, %{slots: [{:at, _time} | _]} = context) do
    interval
    |> Tempo.Interval.from()
    |> against_now(context) == :lt
  end

  defp over?(interval, context) do
    interval
    |> Tempo.Interval.to()
    |> against_now(context) != :gt
  end

  defp against_now(moment, %{zone: zone, now: now}) do
    {:ok, moment} = Tempo.to_elixir(moment)

    if is_nil(zone) do
      NaiveDateTime.compare(moment, DateTime.to_naive(now))
    else
      DateTime.compare(moment, now)
    end
  end

  defp placed([]) do
    {:error, :no_dates}
  end

  defp placed(occurrences) do
    Tempo.IntervalSet.new(occurrences)
  end

  # The sun does not set on every day in Tromsø, and the moon misses one each month.
  defp on_day({_base, date, _last}, {_kind, {:sky, event, nil, place}}, zone) do
    case Sky.on(event, date, place) do
      {:ok, {from, to}} -> [between({clock_of(from, zone), clock_of(to, zone)}, nil, %{})]
      {:ok, at} -> [whole(clock_of(at, zone))]
      {:error, _reason} -> []
    end
  end

  defp on_day(occurrence, slot, zone) do
    [interval(occurrence, slot, zone)]
  end

  # To the minute, as a sunset is written. The reader's own clock is not said.
  defp clock_of(at, zone) do
    at = %{at | second: 0, microsecond: {0, 0}}

    if is_nil(zone) do
      DateTime.to_naive(at)
    else
      at
    end
  end

  defp interval(occurrence, :day, _zone) do
    Occurrences.interval(occurrence)
  end

  defp interval({_base, date, _last}, {:at, time}, zone) do
    date
    |> TimesOfDay.moment(time)
    |> on_clock(zone)
    |> whole()
  end

  defp interval({_base, date, _last}, {:during, span}, zone) do
    between(TimesOfDay.hours(date, span), zone, %{})
  end

  defp interval({_base, date, _last}, {:part, {_name, from, before} = part}, zone) do
    span = {Tuple.delete_at(from, 0), Tuple.delete_at(before, 0)}

    between(TimesOfDay.hours(date, span), zone, %{part: part, day: date})
  end

  defp between({from, to}, zone, metadata) do
    Tempo.Interval.new!(
      from: Tempo.from_elixir!(on_clock(from, zone)),
      to: Tempo.from_elixir!(on_clock(to, zone)),
      metadata: metadata
    )
  end

  defp on_clock(moment, nil) do
    moment
  end

  defp on_clock(moment, zone) do
    {:ok, there} =
      Window.at(NaiveDateTime.to_date(moment), NaiveDateTime.to_time(moment), zone)

    there
  end

  defp whole(value) do
    value
    |> Tempo.from_elixir!()
    |> Tempo.to_interval!()
  end
end
