defmodule Reckon.Temporal.Recurrence.Kept do
  @moduledoc false

  # The dates of a repeat that are kept, each with the time it comes at.
  #
  # A rule that lists so many dates lists as many without the ones left out, so it
  # is asked for more until there are enough.

  alias Reckon.Temporal.Recurrence
  alias Reckon.Temporal.Recurrence.LeftOut

  @most_doubled 12

  @doc false
  @spec days(String.t() | tuple(), Date.t(), keyword(), keyword()) ::
          {:ok, Tempo.t()} | {:error, term()}
  def days(rule, from, stated, options) do
    context = %{
      except: Keyword.get(stated, :except, []),
      at: Keyword.get(stated, :at),
      during: Keyword.get(stated, :during),
      now: now(stated, options)
    }

    if Enum.empty?(context.except) and is_nil(context.at) and is_nil(context.during) do
      Recurrence.occurrences(rule, from)
    else
      with {:ok, dates} <- kept(rule, from, context) do
        placed(dates, context)
      end
    end
  end

  # Where a repeat begins today, a time that is over is not one of it.
  defp now(stated, options) do
    moment = Keyword.get(options, :reference_datetime)

    if is_nil(moment) or Keyword.has_key?(stated, :from) do
      nil
    else
      DateTime.to_naive(moment)
    end
  end

  defp kept(rule, from, context) do
    case count(rule) do
      nil -> filtered(rule, from, context)
      count -> filled(rule, from, context, count, count, 0)
    end
  end

  defp filled(rule, from, context, wanted, asked, doubled) do
    with {:ok, dates} <- filtered(with_count(rule, asked), from, context) do
      if length(dates) >= wanted or doubled == @most_doubled do
        {:ok, Enum.take(dates, wanted)}
      else
        filled(rule, from, context, wanted, asked * 2, doubled + 1)
      end
    end
  end

  defp filtered(rule, from, context) do
    with {:ok, set} <- Recurrence.occurrences(rule, from) do
      dates =
        set
        |> Tempo.IntervalSet.members()
        |> Enum.flat_map(&date/1)
        |> Enum.reject(&(LeftOut.left_out?(&1, context.except) or over?(&1, context)))

      {:ok, dates}
    end
  end

  defp date(interval) do
    first = Tempo.Interval.from(interval)

    case Tempo.to_date(first) do
      {:ok, date} -> [date]
      {:error, _reason} -> []
    end
  end

  defp over?(_date, %{now: nil}) do
    false
  end

  defp over?(date, %{during: {_start, _finish} = during, now: now}) do
    {_from, to} = hours(date, during)

    NaiveDateTime.before?(to, now)
  end

  defp over?(date, %{at: at, now: now}) when is_tuple(at) do
    date
    |> moment(at)
    |> NaiveDateTime.before?(now)
  end

  defp over?(_date, _context) do
    false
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

  defp with_count({:holiday, holiday, interval, _count}, count) do
    {:holiday, holiday, interval, {:count, count}}
  end

  defp with_count(rule, count) do
    String.replace(rule, ~r/COUNT=\d+/, "COUNT=#{count}")
  end

  defp placed([], _context) do
    {:error, :no_dates}
  end

  defp placed(dates, context) do
    dates
    |> Enum.map(&interval(&1, context))
    |> Tempo.IntervalSet.new()
  end

  defp interval(date, %{during: {_start, _finish} = during}) do
    {from, to} = hours(date, during)

    Tempo.Interval.new!(from: Tempo.from_elixir!(from), to: Tempo.from_elixir!(to))
  end

  defp interval(date, %{at: nil}) do
    whole(date)
  end

  defp interval(date, %{at: at}) do
    date
    |> moment(at)
    |> whole()
  end

  defp whole(value) do
    value
    |> Tempo.from_elixir!()
    |> Tempo.to_interval!()
  end

  # `10pm to 2am` ends on the next day.
  defp hours(date, {start, finish}) do
    from = moment(date, start)
    to = moment(date, finish)

    if NaiveDateTime.after?(to, from) do
      {from, to}
    else
      {from, NaiveDateTime.add(to, 1, :day)}
    end
  end

  # An hour of 24 is the next midnight.
  defp moment(date, {hour, minute, second}) do
    date
    |> NaiveDateTime.new!(~T[00:00:00])
    |> NaiveDateTime.add(hour * 3600 + minute * 60 + second)
  end
end
