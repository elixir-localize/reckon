defmodule Reckon.Temporal.Recurrence.Kept do
  @moduledoc false

  # The dates of a repeat that are kept, each with the times it comes at.
  #
  # A rule that lists so many dates lists as many without the ones left out, so it
  # is asked for more until there are enough. A date with two times is two of them.

  alias Reckon.Locales
  alias Reckon.Temporal.Recurrence
  alias Reckon.Temporal.Recurrence.{DayParts, Hourly, LeftOut, Moved, TimesOfDay}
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
      slots: slots(stated, options),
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
  defp slots(stated, options) do
    locale = Locales.from(options)

    case Keyword.take(stated, [:at, :during, :part]) do
      [at: times] -> Enum.map(times, &{:at, &1})
      [during: spans] -> Enum.map(spans, &{:during, &1})
      [part: parts] -> Enum.map(parts, &{:part, &1, DayParts.minutes(&1, locale)})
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
    {rule, _days} = Moved.apart(rule)

    if is_binary(rule) and rule =~ "INTERVAL" do
      from
    else
      Date.add(from, days)
    end
  end

  defp kept(rule, from, context) do
    case count(rule) do
      nil -> filtered(rule, from, context)
      count -> filled(rule, from, context, count, count, 0)
    end
  end

  defp filled(rule, from, context, wanted, asked, doubled) do
    with {:ok, occurrences} <- filtered(with_count(rule, asked), from, context) do
      if length(occurrences) >= wanted or doubled == @most_doubled do
        {:ok, Enum.take(occurrences, wanted)}
      else
        filled(rule, from, context, wanted, asked * 2, doubled + 1)
      end
    end
  end

  defp filtered(rule, from, context) do
    with {:ok, set} <- Recurrence.occurrences(rule, from) do
      occurrences =
        set
        |> Tempo.IntervalSet.members()
        |> Enum.flat_map(&date/1)
        |> without(context.except, rule)
        |> Enum.flat_map(fn date ->
          Enum.map(context.slots, &interval(date, &1, context.zone))
        end)
        |> Enum.reject(&over?(&1, context))

      {:ok, occurrences}
    end
  end

  # `3 days before every New Year's Day except 2028` leaves out the New Year's Day of
  # 2028, and not a day in it.
  defp without(dates, except, rule) do
    {_rule, days} = Moved.apart(rule)

    dates
    |> Enum.map(&Date.add(&1, -days))
    |> LeftOut.without(except)
    |> Enum.map(&Date.add(&1, days))
  end

  defp date(interval) do
    first = Tempo.Interval.from(interval)

    case Tempo.to_date(first) do
      {:ok, date} -> [date]
      {:error, _reason} -> []
    end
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

  defp count({:moved, rule, _days}) do
    count(rule)
  end

  defp count({:holiday, _holiday, _interval, {:count, count}}) do
    count
  end

  defp count({:holiday, _holiday, _interval, _until}) do
    nil
  end

  defp count(rule) do
    case Regex.run(~r/COUNT=(\d+)/, rule) do
      [_all, count] -> String.to_integer(count)
      nil -> nil
    end
  end

  defp with_count({:moved, rule, days}, count) do
    {:moved, with_count(rule, count), days}
  end

  defp with_count({:holiday, holiday, interval, _count}, count) do
    {:holiday, holiday, interval, {:count, count}}
  end

  defp with_count(rule, count) do
    String.replace(rule, ~r/COUNT=\d+/, "COUNT=#{count}")
  end

  defp placed([]) do
    {:error, :no_dates}
  end

  defp placed(occurrences) do
    Tempo.IntervalSet.new(occurrences)
  end

  defp interval(date, :day, _zone) do
    whole(date)
  end

  defp interval(date, {:at, time}, zone) do
    date
    |> TimesOfDay.moment(time)
    |> on_clock(zone)
    |> whole()
  end

  defp interval(date, {:during, span}, zone) do
    between(TimesOfDay.hours(date, span), zone, %{})
  end

  defp interval(date, {:part, part, {from, before}}, zone) do
    span = {{div(from, 60), rem(from, 60), 0}, {div(before, 60), rem(before, 60), 0}}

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
