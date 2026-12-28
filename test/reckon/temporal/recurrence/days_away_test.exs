defmodule Reckon.Temporal.Recurrence.DaysAwayTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  alias Reckon.Temporal.Recurrence.DaysAway

  test "the days before the end of a month are counted from its last day" do
    assert_answers([
      {:en, "3 days before the end of every month 3 times",
       "Dec 28, 2026, Jan 28, 2027, Feb 25, 2027"},
      {:en, "a week before the end of every month 2 times", "Jan 24, 2027, Feb 21, 2027"},
      {:en, "2 days before the end of every quarter 2 times", "Dec 29, 2026, Mar 29, 2027"},
      {:en, "3 days before the end of March every year 2 times", "Mar 28, 2027, Mar 28, 2028"},
      {:ja, "毎月末の3日前2回", "2026/12/28, 2027/01/28"}
    ])
  end

  test "a count may pass the end of a month" do
    assert_answers([
      {:en, "3 days before the 1st of every month 3 times",
       "Dec 29, 2026, Jan 29, 2027, Feb 26, 2027"},
      {:en, "3 days after the end of every month 2 times", "Jan 3, 2027, Feb 3, 2027"},
      {:en, "3 days before every June 1 2 times", "May 29, 2027, May 29, 2028"}
    ])
  end

  test "a day that is in no fixed place is refused" do
    for line <- [
          "30 days before the end of every month",
          "3 days before the 31st of every month",
          "3 days before every March 1",
          "3 days before the last Friday of every month",
          "3 days before every Christmas",
          "2 months before the end of every year"
        ] do
      sheet = Reckon.Sheet.new(line, locale: :en)

      assert {line, nil} == {line, hd(sheet.lines).formatted}
    end
  end

  test "a rule is moved past either end of its month" do
    assert DaysAway.moved({"MONTHLY", "BYMONTHDAY=-1"}, -3, 1) ==
             {:ok, {"MONTHLY", "BYMONTHDAY=-4"}}

    assert DaysAway.moved({"MONTHLY", "BYMONTHDAY=1"}, -1, 1) ==
             {:ok, {"MONTHLY", "BYMONTHDAY=-1"}}

    assert DaysAway.moved({"MONTHLY", "BYMONTHDAY=1"}, -1, 2) == {:error, :not_a_day}
    assert DaysAway.moved({"DAILY", ""}, 1, 1) == {:error, :not_a_day}
  end
end
