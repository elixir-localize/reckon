defmodule Reckon.Temporal.Recurrence.Moved do
  @moduledoc false

  # The days of a repeat, each so many days later or, below nought, before: `3 days
  # before every Christmas`. The rule and its end are those of the days it is moved
  # to, so that is where both are looked for, and the days are counted from there.

  alias Reckon.Temporal.Recurrence

  @type t :: {:moved, String.t() | tuple(), integer()}

  @doc false
  @spec days(t(), Date.t()) :: {:ok, Tempo.t()} | {:error, term()}
  def days({:moved, rule, days}, from) do
    with {:ok, set} <- Recurrence.occurrences(ending(rule, -days), Date.add(from, -days)) do
      set
      |> Tempo.IntervalSet.members()
      |> Enum.map(&whole_day(Date.add(date(&1), days)))
      |> Tempo.IntervalSet.new()
    end
  end

  @doc false
  # The rule that is moved, and by how many days.
  @spec apart(t() | String.t() | tuple()) :: {String.t() | tuple(), integer()}
  def apart({:moved, rule, days}) do
    {rule, days}
  end

  def apart(rule) do
    {rule, 0}
  end

  defp ending({:holiday, holiday, interval, {:until, last}}, days) do
    {:holiday, holiday, interval, {:until, Date.add(last, days)}}
  end

  defp ending(rule, days) when is_binary(rule) do
    Regex.replace(~r/UNTIL=([\d-]+)/, rule, fn _all, last ->
      "UNTIL=#{last |> Date.from_iso8601!() |> Date.add(days)}"
    end)
  end

  defp ending(rule, _days) do
    rule
  end

  defp date(interval) do
    interval
    |> Tempo.Interval.from()
    |> Tempo.to_date!()
  end

  defp whole_day(date) do
    date
    |> Tempo.from_elixir!()
    |> Tempo.to_interval!()
  end
end
