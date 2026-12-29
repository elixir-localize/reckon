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

  test "months and working days are counted from each" do
    assert_answers([
      {:en, "2 months before the end of every year 2 times", "Oct 31, 2027, Oct 31, 2028"},
      {:en, "a month after every January 31 2 times", "Feb 28, 2027, Feb 29, 2028"},
      {:en, "2 workdays before every Christmas 2 times", "Dec 23, 2027, Dec 21, 2028"}
    ])
  end

  test "hours before a day are a time of the one before" do
    assert_answers([
      {:en, "3 hours before every Christmas 2 times",
       "Dec 24, 2027, 9:00 PM; Dec 24, 2028, 9:00 PM"},
      {:en, "2 hours before every Monday at 9am 2 times",
       "Dec 28, 2026, 7:00 AM; Jan 4, 2027, 7:00 AM"},
      {:en, "-3 days before every Monday", :refused},
      {:en, "1.5 months before every Christmas", :refused},
      {:en, "days before every Monday", :refused},
      {:en, "half a week before every Monday", :refused}
    ])
  end

  test "half a day is 12 hours" do
    assert_answers([
      {:en, "half a day before every Monday 2 times",
       "Dec 27, 2026, 12:00 PM; Jan 3, 2027, 12:00 PM"},
      {:en, "2.5 days before every Monday 1 time", "Jan 1, 2027, 12:00 PM"}
    ])
  end

  test "a weekend is counted from either end, and so are longer periods" do
    assert_answers([
      {:en, "3 days before every weekend 2 times", "Dec 30, 2026, Jan 6, 2027"},
      {:en, "3 days after every weekend 2 times", "Dec 30, 2026, Jan 6, 2027"},
      {:en, "3 days before every month 2 times", "Dec 29, 2026, Jan 29, 2027"},
      {:en, "3 days after every June until 2029", "Jul 3, 2027, Jul 3, 2028"}
    ])
  end

  test "a count beside a repeat that is of another thing is left alone" do
    assert_answers([
      {:en, "every other day for a week from June 1, 2027",
       "Jun 1, 2027, Jun 3, 2027, Jun 5, 2027, Jun 7, 2027"},
      {:en, "every third day after June 5, 2027 2 times", "Jun 6, 2027, Jun 9, 2027"},
      {:en, "3 days before every day", :refused}
    ])
  end

  test "a rule is moved past either end of its month" do
    assert DaysAway.moved({:month, %{bymonthday: [-1]}}, -3, 1) ==
             {:ok, {:month, %{bymonthday: [-4]}}}

    assert DaysAway.moved({:month, %{bymonthday: [1]}}, -1, 1) ==
             {:ok, {:month, %{bymonthday: [-1]}}}

    assert DaysAway.moved({:month, %{bymonthday: [1]}}, -1, 2) == :moved
    assert DaysAway.moved({:day, %{}}, 1, 1) == {:error, :not_a_day}
  end
end
