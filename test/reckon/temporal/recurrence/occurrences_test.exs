defmodule Reckon.Temporal.Recurrence.OccurrencesTest do
  use ExUnit.Case, async: true

  import Reckon.RuleText, only: [rule: 1]

  alias Reckon.Temporal.Recurrence.Occurrences

  @from ~D[2027-01-01]

  test "each day of a moved rule is so many days later" do
    assert days({:moved, rule("FREQ=MONTHLY;BYDAY=-1FR;COUNT=2"), -3}) ==
             [~D[2027-01-26], ~D[2027-02-23]]

    assert days({:moved, {:holiday, {"Easter Sunday", :US}, 1, {:count, 1}}, 3}) ==
             [~D[2027-03-31]]
  end

  test "a moved rule ends with the last day it is moved to" do
    assert days({:moved, rule("FREQ=MONTHLY;BYMONTHDAY=1;UNTIL=2027-02-26"), -3}) ==
             [~D[2027-01-29], ~D[2027-02-26]]
  end

  test "days that are moved to one day are that day once" do
    assert days({:moved, rule("FREQ=WEEKLY;BYDAY=SA,SU;COUNT=2"), {:workday, -1, :US}}) ==
             [~D[2027-01-01], ~D[2027-01-08]]
  end

  test "a day may last, and one that has begun is not over" do
    lasting =
      {:stretch, rule("FREQ=YEARLY;BYMONTH=12;BYMONTHDAY=30;COUNT=2"), {:for, {3, "day"}, false}}

    assert {:ok, [{_, ~D[2026-12-30], ~D[2027-01-01]}, {_, ~D[2027-12-30], ~D[2028-01-01]}]} =
             Occurrences.list(lasting, @from)

    assert Occurrences.shorter?({3, "day"}, rule("FREQ=WEEKLY;BYDAY=MO;COUNT=5"))
    refute Occurrences.shorter?({1, "week"}, rule("FREQ=WEEKLY;BYDAY=MO;COUNT=5"))
  end

  test "several rules are the days of all of them, in order" do
    assert days({:several, [yearly(7, 10, "COUNT=3"), yearly(6, 5, "COUNT=3")]}) ==
             [~D[2027-06-05], ~D[2027-07-10], ~D[2028-06-05]]
  end

  test "a stretch goes from a day to the next that is the last" do
    assert Occurrences.list({:stretch, yearly(12, 30, "COUNT=2"), {1, 2}}, @from) ==
             {:ok,
              [
                {~D[2026-12-30], ~D[2026-12-30], ~D[2027-01-02]},
                {~D[2027-12-30], ~D[2027-12-30], ~D[2028-01-02]}
              ]}
  end

  test "a leap day that ends a stretch is the last of February in other years" do
    assert {:ok, [{_base, ~D[2027-02-01], ~D[2027-02-28]}, {_next, _first, ~D[2028-02-29]}]} =
             Occurrences.list({:stretch, yearly(2, 1, "COUNT=2"), {2, 29}}, @from)
  end

  test "a rule that has no days has none when moved" do
    assert Occurrences.set({:moved, rule("FREQ=MONTHLY;BYMONTHDAY=1;UNTIL=2026-01-01"), 1}, @from) ==
             {:error, :no_dates}
  end

  test "the limit is that of the rules inside" do
    rule = {:moved, {:several, [yearly(6, 5, "COUNT=5"), yearly(7, 10, "COUNT=5")]}, -3}

    assert Occurrences.limit(rule) == {:count, 5}

    assert rule |> Occurrences.with_limit({:until, ~D[2030-01-01]}) |> Occurrences.limit() ==
             {:until, ~D[2030-01-01]}
  end

  test "a year of five digits is a limit too" do
    last = Date.new!(17_451, 12, 31)

    assert Occurrences.limit(%{freq: :day, until: last}) == {:until, last}
  end

  test "a rule is spaced where it leaves out some of the weeks" do
    assert Occurrences.spaced?({:moved, rule("FREQ=WEEKLY;INTERVAL=2;BYDAY=MO;COUNT=5"), 1})
    refute Occurrences.spaced?({:moved, rule("FREQ=WEEKLY;BYDAY=MO;COUNT=5"), 1})
  end

  defp yearly(month, day, limit) do
    rule("FREQ=YEARLY;BYMONTH=#{month};BYMONTHDAY=#{day};#{limit}")
  end

  defp days(rule) do
    {:ok, found} = Occurrences.list(rule, @from)

    Enum.map(found, fn {_base, first, _last} -> first end)
  end
end
