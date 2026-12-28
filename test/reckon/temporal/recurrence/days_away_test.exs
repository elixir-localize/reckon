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

  test "the days before one that is in no fixed place are counted from each" do
    assert_answers([
      {:en, "3 days before every Christmas 2 times", "Dec 22, 2027, Dec 22, 2028"},
      {:en, "3 days after every Easter 2 times", "Mar 31, 2027, Apr 19, 2028"},
      {:en, "3 days before every other Christmas 2 times", "Dec 22, 2027, Dec 22, 2029"},
      {:en, "3 days before the last Friday of every month 2 times", "Jan 26, 2027, Feb 23, 2027"},
      {:en, "3 days before every March 1 2 times", "Feb 26, 2027, Feb 27, 2028"},
      {:en, "3 days before every other Monday 2 times", "Jan 1, 2027, Jan 15, 2027"}
    ])
  end

  test "the end of a repeat is one of the days it is moved to" do
    assert_answers([
      {:en, "3 days before every Christmas until 2030",
       "Dec 22, 2027, Dec 22, 2028, Dec 22, 2029"},
      {:en, "3 days before every New Year's Day until December 30, 2027",
       "Dec 29, 2026, Dec 29, 2027"},
      {:en, "30 days before the end of every month until January 30, 2027",
       "Jan 1, 2027, Jan 29, 2027"}
    ])
  end

  test "what is left out is a day that is counted from" do
    assert_answers([
      {:en, "3 days before every New Year's Day 2 times except 2028",
       "Dec 29, 2026, Dec 29, 2028"},
      {:en, "3 days before every Monday 2 times except January 4", "Jan 8, 2027, Jan 15, 2027"}
    ])
  end

  test "a count that is of no one day is refused" do
    for line <- [
          "3 days before every weekend",
          "3 days before every workday",
          "3 days before every day",
          "3 hours before every Christmas",
          "every Monday except 3 days before Christmas",
          "every Monday except 2 days after the 15th",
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

    assert DaysAway.moved({"MONTHLY", "BYMONTHDAY=1"}, -1, 2) == :moved
    assert DaysAway.moved({"DAILY", ""}, 1, 1) == {:error, :not_a_day}
  end
end
