defmodule Reckon.Temporal.HoursFrom do
  @moduledoc false

  # The hours from a moment on, `Monday at 9am for 2 hours`. The answer is what one day of a
  # repeat is, a `Tempo.IntervalSet` of one, so that it is written as that is and drawn in
  # the same way.

  alias Reckon.Temporal.Moment

  @doc false
  @spec evaluate(term(), pos_integer()) :: {:ok, Tempo.t()} | {:error, term()}
  def evaluate(moment, minutes) do
    with {:ok, from} <- on_a_day(moment) do
      interval =
        Tempo.Interval.new!(
          from: Tempo.from_elixir!(from),
          to: Tempo.from_elixir!(later(from, minutes)),
          metadata: %{}
        )

      Tempo.IntervalSet.new([interval])
    end
  end

  defp on_a_day(%Moment{at: at}) do
    {:ok, at}
  end

  defp on_a_day(%DateTime{} = at) do
    {:ok, at}
  end

  defp on_a_day(%Tempo{} = moment) do
    case Tempo.to_elixir(moment) do
      {:ok, %NaiveDateTime{} = from} -> {:ok, from}
      {:ok, %DateTime{} = from} -> {:ok, from}
      _no_time_on_a_day -> {:error, :not_a_span}
    end
  end

  defp on_a_day(_no_moment) do
    {:error, :not_a_span}
  end

  defp later(%NaiveDateTime{} = from, minutes) do
    NaiveDateTime.add(from, minutes, :minute)
  end

  defp later(%DateTime{} = from, minutes) do
    DateTime.add(from, minutes, :minute)
  end
end
