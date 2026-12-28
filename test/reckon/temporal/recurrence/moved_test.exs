defmodule Reckon.Temporal.Recurrence.MovedTest do
  use ExUnit.Case, async: true

  alias Reckon.Temporal.Recurrence.Moved

  @from ~D[2027-01-01]

  test "each day of a rule is so many days later" do
    assert dates({:moved, "FREQ=MONTHLY;BYDAY=-1FR;COUNT=2", -3}) ==
             [~D[2027-01-26], ~D[2027-02-23]]

    assert dates({:moved, {:holiday, {"Easter Sunday", :US}, 1, {:count, 1}}, 3}) ==
             [~D[2027-03-31]]
  end

  test "a rule ends with the last day it is moved to" do
    assert dates({:moved, "FREQ=MONTHLY;BYMONTHDAY=1;UNTIL=2027-02-26", -3}) ==
             [~D[2027-01-29], ~D[2027-02-26]]
  end

  test "a rule that has no days has none when moved" do
    assert Moved.days({:moved, "FREQ=MONTHLY;BYMONTHDAY=1;UNTIL=2026-01-01", 1}, @from) ==
             {:error, :no_dates}
  end

  test "a rule is taken apart from the days it is moved by" do
    assert Moved.apart({:moved, "FREQ=DAILY", 2}) == {"FREQ=DAILY", 2}
    assert Moved.apart("FREQ=DAILY") == {"FREQ=DAILY", 0}
  end

  defp dates(rule) do
    {:ok, set} = Moved.days(rule, @from)

    set
    |> Tempo.IntervalSet.members()
    |> Enum.map(&Tempo.to_date!(Tempo.Interval.from(&1)))
  end
end
