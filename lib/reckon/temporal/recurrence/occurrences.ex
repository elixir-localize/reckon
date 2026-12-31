defmodule Reckon.Temporal.Recurrence.Occurrences do
  @moduledoc false

  # The days of the repeats that no one rule says, which are made of those that one
  # does:
  #
  #   * `{:moved, rule, away}` is each day of a rule so far on: `3 days before every
  #     Christmas`.
  #
  #   * `{:several, rules}` is the days of all of them: `every June 5 and July 10`.
  #
  #   * `{:from, rule, first}` is one of several that has a first day of its own: the
  #     Mondays of `every other Monday and Christmas`.
  #
  #   * `{:stretch, rule, to}` is from each day of a rule to the next one there is
  #     of another: `every June 5 to July 10`.
  #
  #   * `{:in_months, rule, months}` is the days of a rule that are in one of those months:
  #     `every full moon in June`.
  #
  # The number of days there are, or the last of them, is in each rule, and is that
  # of the whole.

  alias Reckon.Sky.Phases
  alias Reckon.Temporal.Holidays
  alias Reckon.Temporal.Recurrence
  alias Reckon.Temporal.Recurrence.{Lasting, Moved}

  @type limit :: {:count, pos_integer()} | {:until, Date.t()}

  @typedoc "The day a repeat counts from, and the first and the last day of what comes round."
  @type occurrence :: {Date.t(), Date.t(), Date.t()}

  # Days off work are moved to the working day before them, so that several are one.
  @several_as_one 5

  # The full moons of a year are 13 at the most, and a February may have none.
  @most_in_a_year 14

  # Enough for one of them to be on the day that is wanted or after it.
  @first_few 8

  # A month in which a day is the shortest is less than one that lasts.
  @days %{"day" => 1, "week" => 7, "month" => 31, "quarter" => 92, "year" => 365}
  @shortest %{week: 7, month: 28, year: 365}

  @doc false
  @spec set(tuple(), Date.t()) :: {:ok, Tempo.t()} | {:error, term()}
  def set(rule, from) do
    case list(rule, from) do
      {:ok, []} -> {:error, :no_dates}
      {:ok, found} -> found |> Enum.map(&interval/1) |> Tempo.IntervalSet.new()
      {:error, _reason} = error -> error
    end
  end

  @doc false
  @spec interval(occurrence()) :: Tempo.t()
  def interval({_base, day, day}) do
    day
    |> Tempo.from_elixir!()
    |> Tempo.to_interval!()
  end

  def interval({_base, first, last}) do
    Tempo.Interval.new!(
      from: Tempo.from_elixir!(first),
      to: Tempo.from_elixir!(Date.add(last, 1)),
      metadata: %{through: last}
    )
  end

  @doc false
  @spec list(Recurrence.rule() | tuple(), Date.t()) :: {:ok, [occurrence()]} | {:error, term()}
  def list({:moved, rule, days}, from) when is_integer(days) do
    with {:ok, found} <- rule |> ending(days) |> list(Moved.begins(from, days)) do
      {:ok, moved(found, days)}
    end
  end

  def list({:moved, rule, away}, from) do
    few = with_limit(every(rule), {:count, @first_few})

    with {:ok, found} <- list(few, Moved.begins(from, away)) do
      case Enum.find(moved(found, away), &ahead?(&1, from)) do
        {base, _first, _last} -> list_from(rule, away, base)
        nil -> {:ok, []}
      end
    end
  end

  def list({:several, rules}, from) do
    found = Enum.map(rules, &list(&1, from))

    case Enum.find(found, &match?({:error, _reason}, &1)) do
      nil ->
        {:ok, found |> Enum.flat_map(&elem(&1, 1)) |> in_order() |> within(limit(hd(rules)))}

      error ->
        error
    end
  end

  def list({:from, rule, first}, from) do
    list(rule, Enum.max([first, from], Date))
  end

  def list({:in_months, rule, months}, from) do
    asked =
      case limit(rule) do
        {:count, count} -> {:count, (count + 1) * @most_in_a_year}
        {:until, last} -> {:until, last}
      end

    with {:ok, found} <- rule |> with_limit(asked) |> list(from) do
      {:ok,
       found
       |> Enum.filter(fn {_base, first, _last} -> first.month in months end)
       |> within(limit(rule))}
    end
  end

  # `every June 5 for 3 days`. One that has begun is not over, unless the line says from
  # when they are.
  def list({:stretch, rule, {:for, length, begun?}}, from) do
    first =
      if begun? or spaced?(rule) do
        from
      else
        Date.add(from, 1 - days(length))
      end

    with {:ok, found} <- list(rule, first) do
      {:ok, Enum.map(found, fn {base, day, _last} -> {base, day, last_of(day, length)} end)}
    end
  end

  # One that has begun is not over.
  def list({:stretch, rule, to}, from) do
    with {:ok, earlier} <- one_before(rule, from),
         {:ok, found} <- list(rule, from) do
      {:ok,
       (earlier ++ found)
       |> Enum.flat_map(&through(&1, to))
       |> Enum.reject(fn {_base, _first, last} -> Date.before?(last, from) end)
       |> within(limit(rule))}
    end
  end

  def list(rule, from) do
    case Recurrence.occurrences(rule, from) do
      {:ok, set} -> {:ok, set |> Tempo.IntervalSet.members() |> Enum.flat_map(&day/1)}
      {:error, :no_dates} -> {:ok, []}
      {:error, _reason} = error -> error
    end
  end

  defp last_of(day, {count, unit}) do
    Lasting.last_day(day, for: {count, unit})
  end

  defp day(interval) do
    first = Tempo.Interval.from(interval)

    case Tempo.to_date(first) do
      {:ok, date} -> [{date, date, date}]
      {:error, _reason} -> []
    end
  end

  defp list_from(rule, away, base) do
    asked =
      case limit(rule) do
        {:count, count} -> {:count, count * @several_as_one}
        {:until, last} -> {:until, Moved.ends(last, away)}
      end

    with {:ok, found} <- rule |> with_limit(asked) |> list(base) do
      {:ok, found |> moved(away) |> in_order() |> within(limit(rule))}
    end
  end

  defp moved(found, away) do
    Enum.map(found, fn {base, first, last} ->
      {base, Moved.shift(first, away), Moved.shift(last, away)}
    end)
  end

  defp ending(rule, days) do
    case limit(rule) do
      {:until, last} -> with_limit(rule, {:until, Date.add(last, -days)})
      {:count, _count} -> rule
    end
  end

  defp ahead?({_base, first, _last}, from) do
    not Date.before?(first, from)
  end

  defp in_order(found) do
    found
    |> Enum.sort_by(fn {_base, first, _last} -> first end, Date)
    |> Enum.dedup_by(fn {_base, first, _last} -> first end)
  end

  defp within(found, {:count, count}) do
    Enum.take(found, count)
  end

  defp within(found, {:until, until}) do
    Enum.reject(found, fn {_base, first, _last} -> Date.after?(first, until) end)
  end

  # Every stretch is less than a year.
  defp one_before(rule, from) do
    with {:ok, found} <- rule |> with_limit({:count, 1}) |> list(Date.shift(from, year: -1)) do
      {:ok, Enum.filter(found, fn {_base, first, _last} -> Date.before?(first, from) end)}
    end
  end

  defp through({base, first, _last}, to) do
    last =
      [first.year, first.year + 1]
      |> Enum.flat_map(&in_year(to, &1))
      |> Enum.find(&Date.after?(&1, first))

    if is_nil(last) do
      []
    else
      [{base, first, last}]
    end
  end

  defp in_year({month, day}, year) when is_integer(month) do
    first = Date.new!(year, month, 1)

    [Date.new!(year, month, min(day, Date.days_in_month(first)))]
  end

  defp in_year(holiday, year) do
    case Holidays.day(holiday, year, Date.new!(year, 1, 1)) do
      {:ok, day} -> [day]
      {:error, _reason} -> []
    end
  end

  @doc false
  # Whether a length is less than what is between any day of a rule and the next.
  @spec shorter?({pos_integer(), String.t()}, Recurrence.rule() | tuple()) :: boolean()
  def shorter?(length, rule) do
    days(length) < apart(rule)
  end

  defp days({count, unit}) do
    count * Map.get(@days, unit, @days["year"])
  end

  # A month of the moon, and a year of the sun of which there may be two in one.
  defp apart({:holiday, {event, {:sky, _zone}}, interval, _limit}) do
    cond do
      Phases.body(event) == :moon -> interval * @shortest.month
      Phases.once?(event) -> interval * @shortest.year
      true -> interval * div(@shortest.year, 2)
    end
  end

  defp apart({:holiday, _holiday, interval, _limit}) do
    interval * @days["year"]
  end

  defp apart({kind, rule, _how}) when kind in [:moved, :in_months] do
    apart(rule)
  end

  defp apart(rule) when is_tuple(rule) do
    0
  end

  defp apart(rule) do
    days = Map.values(Map.take(rule, [:byday, :bymonthday, :bymonth]))

    cond do
      not placed?(rule) -> 0
      Enum.any?(days, &match?([_, _ | _], &1)) -> closest(rule)
      true -> Map.get(rule, :interval, 1) * Map.get(@shortest, rule.freq, 0)
    end
  end

  # The fewest days from one Monday or Friday, or one 1st or 15th, to the next.
  defp closest(%{freq: :week, byday: days}) do
    days
    |> Enum.map(fn {_position, day} -> day end)
    |> closest(7)
  end

  defp closest(%{freq: :month, bymonthday: days} = rule) when not is_map_key(rule, :byday) do
    if Enum.any?(days, &(&1 < 0)) do
      0
    else
      closest(days, 28)
    end
  end

  defp closest(_rule) do
    0
  end

  defp closest(days, period) do
    [first | _more] = days = Enum.sort(days)

    days
    |> Enum.zip_with(Enum.drop(days, 1) ++ [first + period], &(&2 - &1))
    |> Enum.min()
  end

  # A weekday of a month or a year is one of it with its place there.
  defp placed?(%{freq: :week} = rule) do
    is_map_key(rule, :byday)
  end

  defp placed?(%{bymonthday: _days}) do
    true
  end

  defp placed?(%{bysetpos: _positions}) do
    true
  end

  defp placed?(rule) do
    rule
    |> Map.get(:byday, [])
    |> Enum.any?(fn {position, _day} -> not is_nil(position) end)
  end

  @doc false
  # How many days a rule has, or the last there may be.
  @spec limit(Recurrence.rule() | tuple()) :: limit()
  def limit({:holiday, _holiday, _interval, limit}) do
    limit
  end

  def limit({:several, rules}) do
    limit(hd(rules))
  end

  def limit({_kind, rule, _how}) do
    limit(rule)
  end

  def limit(%{count: count}) do
    {:count, count}
  end

  def limit(%{until: last}) do
    {:until, last}
  end

  @doc false
  @spec with_limit(Recurrence.rule() | tuple(), limit()) :: Recurrence.rule() | tuple()
  def with_limit({:holiday, holiday, interval, _limit}, limit) do
    {:holiday, holiday, interval, limit}
  end

  def with_limit({:several, rules}, limit) do
    {:several, Enum.map(rules, &with_limit(&1, limit))}
  end

  def with_limit({kind, rule, how}, limit) do
    {kind, with_limit(rule, limit), how}
  end

  def with_limit(rule, {kind, value}) do
    rule
    |> Map.drop([:count, :until])
    |> Map.put(kind, value)
  end

  @doc false
  # Whether a rule leaves out some of the weeks, months or years.
  @spec spaced?(Recurrence.rule() | tuple()) :: boolean()
  def spaced?(rule) do
    every(rule) != rule
  end

  # The rule that leaves out none.
  defp every({:holiday, holiday, _interval, limit}) do
    {:holiday, holiday, 1, limit}
  end

  defp every({:several, rules}) do
    {:several, Enum.map(rules, &every/1)}
  end

  defp every({kind, rule, how}) do
    {kind, every(rule), how}
  end

  defp every(rule) do
    Map.delete(rule, :interval)
  end
end
