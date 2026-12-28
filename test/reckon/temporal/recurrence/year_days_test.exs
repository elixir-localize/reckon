defmodule Reckon.Temporal.Recurrence.YearDaysTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "several days of a year are each in every year" do
    assert_answers([
      {:en, "every June 5 and July 10 until 2028", "Jun 5, 2027, Jul 10, 2027"},
      {:en, "June 5 and July 10 every year until 2028", "Jun 5, 2027, Jul 10, 2027"},
      {:en, "every June 5, 10 and 15 until 2028", "Jun 5, 2027, Jun 10, 2027, Jun 15, 2027"},
      {:en, "every June and July 5 until 2028", "Jun 5, 2027, Jul 5, 2027"},
      {:en, "3 days before every June 5 and July 10 until 2028", "Jun 2, 2027, Jul 7, 2027"},
      {:en, "every June 5th and 10th until 2028", "Jun 5, 2027, Jun 10, 2027"},
      {:en, "every June 5th, 10th and 15th until 2028", "Jun 5, 2027, Jun 10, 2027, Jun 15, 2027"}
    ])
  end

  test "one day may be of several months" do
    assert_answers([
      {:en, "every 5 June and July until 2028", "Jun 5, 2027, Jul 5, 2027"},
      {:fr, "chaque 5 juin et juillet et août jusqu'en 2028",
       "5 juin 2027, 5 juil. 2027, 5 août 2027"},
      {:ja, "2027年12月までの毎年6月と7月の5日", "2027/06/05, 2027/07/05"}
    ])
  end

  test "a stretch is every day from one to the other" do
    assert_answers([
      {:en, "every June 5 to July 10 until 2029", "Jun 5 – Jul 10, 2027, Jun 5 – Jul 10, 2028"},
      {:en, "every December 20 to January 5 until 2028",
       "Dec 20, 2026 – Jan 5, 2027, Dec 20, 2027 – Jan 5, 2028"},
      {:en, "every June 5 to July 10 at 9am", :refused},
      {:en, "3 days before every June 5 to July 10", :refused}
    ])
  end

  test "a day of one year ends a repeat and no stretch" do
    assert_answers([
      {:en, "every June 5 to December 30, 2028", "Jun 5, 2027, Jun 5, 2028"},
      {:en, "every June 5 until 30 December 2028", "Jun 5, 2027, Jun 5, 2028"}
    ])
  end
end
