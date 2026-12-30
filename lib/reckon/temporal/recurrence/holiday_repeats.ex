defmodule Reckon.Temporal.Recurrence.HolidayRepeats do
  @moduledoc false

  # `every Easter`, `every other Christmas`, `every Thanksgiving until 2030`: a day
  # with a name in each year, which no rule of months and days can say where the
  # day moves.

  alias Reckon.Temporal.Holidays
  alias Reckon.Temporal.Recurrence.SkyRepeats
  alias Reckon.Token

  @type rule ::
          {:holiday, Holidays.holiday() | SkyRepeats.day(), interval :: pos_integer(),
           {:count, pos_integer()} | {:until, Date.t()}}

  @doc false
  # The holiday that a repeat is of, `nil` where there is none, and an error where
  # the line names another day beside it.
  @spec holiday([Token.t()]) ::
          {:ok, Holidays.holiday() | SkyRepeats.day() | nil} | {:error, :not_a_day}
  def holiday(tokens) do
    {named, others} = Enum.split_with(tokens, &holiday?/1)

    case named do
      [] ->
        {:ok, nil}

      [%Token{value: %{holiday: holiday} = fields}]
      when not is_map_key(fields, :relative) ->
        if Enum.any?(others, &placed?/1) do
          {:error, :not_a_day}
        else
          {:ok, holiday}
        end

      _several_or_one_in_its_year ->
        {:error, :not_a_day}
    end
  end

  @doc false
  # The days there are of a rule, from a date on.
  @spec days(rule(), Date.t()) :: {:ok, Tempo.t()} | {:error, term()}
  def days({:holiday, {_event, {:sky, _zone}}, _interval, _limit} = rule, from) do
    case SkyRepeats.days(rule, from) do
      {:ok, []} -> {:error, :no_dates}
      {:ok, days} -> Tempo.IntervalSet.new(Enum.map(days, &whole_day/1))
      {:error, _reason} = error -> error
    end
  end

  def days({:holiday, holiday, interval, bound}, from) do
    with {:ok, first} <- Holidays.on_or_after(holiday, from) do
      case bounded(holiday, first, interval, bound) do
        [] -> {:error, :no_dates}
        days -> Tempo.IntervalSet.new(Enum.map(days, &whole_day/1))
      end
    end
  end

  defp whole_day(date) do
    date
    |> Tempo.from_elixir!()
    |> Tempo.to_interval!()
  end

  defp bounded(holiday, first, interval, {:count, count}) do
    first.year
    |> Stream.iterate(&(&1 + interval))
    |> Stream.take(count)
    |> Enum.flat_map(&in_year(holiday, &1))
  end

  defp bounded(holiday, first, interval, {:until, last}) do
    first.year..last.year//interval
    |> Enum.flat_map(&in_year(holiday, &1))
    |> Enum.reject(&Date.after?(&1, last))
  end

  defp in_year(holiday, year) do
    case Holidays.day(holiday, year, Date.new!(year, 1, 1)) do
      {:ok, day} -> [day]
      {:error, _reason} -> []
    end
  end

  defp holiday?(%Token{value: %{holiday: _holiday}}) do
    true
  end

  defp holiday?(_token) do
    false
  end

  # `im Jahr 2027`
  defp placed?(%Token{kind: :temporal, value: %{year: _year} = fields}) do
    match?([_ | _], Map.keys(fields) -- [:calendar, :year])
  end

  defp placed?(%Token{kind: kind}) do
    kind in [:temporal, :ordinal]
  end
end
