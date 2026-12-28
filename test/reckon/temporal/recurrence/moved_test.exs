defmodule Reckon.Temporal.Recurrence.MovedTest do
  use ExUnit.Case, async: true

  alias Reckon.Temporal.Recurrence.Moved

  test "a day is moved by days, months, years or working days" do
    for {away, expected} <- [
          {-3, ~D[2027-03-28]},
          {{:month, -1}, ~D[2027-02-28]},
          {{:year, 1}, ~D[2028-03-31]},
          {{:workday, 3, :US}, ~D[2027-04-05]},
          {{:workday, -3, :US}, ~D[2027-03-26]},
          {{:workday, 0, :US}, ~D[2027-03-31]}
        ] do
      assert {away, Moved.shift(~D[2027-03-31], away)} == {away, expected}
    end
  end

  test "the days that are moved to a date are all of them" do
    assert Moved.sources(~D[2027-03-28], -3) == [~D[2027-03-31]]

    assert Moved.sources(~D[2027-02-28], {:month, -1}) ==
             [~D[2027-03-28], ~D[2027-03-29], ~D[2027-03-30], ~D[2027-03-31]]

    # The working day before a Saturday, a Sunday and a Monday is one Friday.
    assert Moved.sources(~D[2027-03-26], {:workday, -1, :US}) ==
             [~D[2027-03-27], ~D[2027-03-28], ~D[2027-03-29]]
  end

  test "no day before the first or after the last is moved to a date" do
    for away <- [-3, 5, {:month, -1}, {:month, 2}, {:workday, 2, :US}, {:workday, -2, :US}],
        date <- Date.range(~D[2027-01-01], ~D[2027-03-31]) do
      reached =
        date
        |> Date.add(-100)
        |> Date.range(Date.add(date, 100))
        |> Enum.filter(&(Moved.shift(&1, away) == date))

      assert {away, date, Moved.sources(date, away)} == {away, date, reached}
    end
  end
end
