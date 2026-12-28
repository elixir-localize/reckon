defmodule Reckon.Temporal.Recurrence.Moved do
  @moduledoc false

  # How far a day is from the one it is counted from: `3 days before`, `a month
  # after`, `2 workdays before`.
  #
  # Days are a number, below nought for before. Months and years end on the last day
  # of a shorter one, and working days leave out what no one works on, so that two
  # days may be moved to the same one.

  @type away ::
          integer()
          | {:month | :year, integer()}
          | {:workday, integer(), territory :: atom()}

  @type t :: {:moved, String.t() | tuple(), away()}

  # As many days as a month may be shorter than another by.
  @shorter 3

  # Holidays beside weekends: no more days than these are off work in a row.
  @days_off 14

  @doc false
  @spec shift(Date.t(), away()) :: Date.t()
  def shift(date, days) when is_integer(days) do
    Date.add(date, days)
  end

  def shift(date, {:workday, 0, _territory}) do
    date
  end

  def shift(date, {:workday, count, territory}) do
    {:ok, moved} =
      date
      |> Tempo.from_elixir!()
      |> Tempo.add_workdays(count, territory)

    Tempo.to_date!(moved)
  end

  def shift(date, {unit, count}) do
    Date.shift(date, [{unit, count}])
  end

  @doc false
  # The first day that may be moved to a date or to one after it.
  @spec begins(Date.t(), away()) :: Date.t()
  def begins(date, days) when is_integer(days) do
    Date.add(date, -days)
  end

  def begins(date, {:workday, count, territory}) when count < 0 do
    date
    |> shift({:workday, -count - 1, territory})
    |> Date.add(1)
  end

  def begins(date, {:workday, count, territory}) do
    shift(date, {:workday, -count, territory})
  end

  def begins(date, {unit, count}) do
    shift(date, {unit, -count})
  end

  @doc false
  # A day that no day moved to a date or to one before it is after.
  @spec ends(Date.t(), away()) :: Date.t()
  def ends(date, days) when is_integer(days) do
    Date.add(date, -days)
  end

  def ends(date, {:workday, _count, _territory} = away) do
    date
    |> begins(away)
    |> Date.add(@days_off)
  end

  def ends(date, away) do
    date
    |> begins(away)
    |> Date.add(@shorter)
  end

  @doc false
  # The days that are moved to a date.
  @spec sources(Date.t(), away()) :: [Date.t()]
  def sources(date, days) when is_integer(days) do
    [Date.add(date, -days)]
  end

  def sources(date, away) do
    date
    |> begins(away)
    |> Date.range(ends(date, away))
    |> Enum.filter(&(shift(&1, away) == date))
  end
end
