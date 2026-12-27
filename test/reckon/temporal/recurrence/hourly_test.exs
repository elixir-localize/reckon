defmodule Reckon.Temporal.Recurrence.HourlyTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  # It is noon.
  test "the first is now, or the next from the time that is stated" do
    assert_answers([
      {:en, "every 2 hours 2 times", "Dec 27, 2026, 12:00 PM; Dec 27, 2026, 2:00 PM"},
      {:en, "every 5 hours from 9am 2 times", "Dec 27, 2026, 2:00 PM; Dec 27, 2026, 7:00 PM"},
      {:en, "every 90 minutes 2 times", "Dec 27, 2026, 12:00 PM; Dec 27, 2026, 1:30 PM"}
    ])
  end

  test "an end may be one of them, and the end of a length is not" do
    assert_answers([
      {:en, "every hour until 2pm",
       "Dec 27, 2026, 12:00 PM; Dec 27, 2026, 1:00 PM; Dec 27, 2026, 2:00 PM"},
      {:en, "every hour for 2 hours", "Dec 27, 2026, 12:00 PM; Dec 27, 2026, 1:00 PM"},
      {:en, "every hour until 9am", :refused}
    ])
  end

  test "hours of each day" do
    assert_answers([
      {:en, "every 4 hours from 9am to 5pm for 1 day",
       "Dec 27, 2026, 1:00 PM; Dec 27, 2026, 5:00 PM; Dec 28, 2026, 9:00 AM"}
    ])
  end

  test "the hours of a place are on its clock, with a time in them or not" do
    assert_answers([
      {:en, "every 4 hours from 9am to 5pm in Tokyo for 1 day",
       "Dec 28, 2026, 9:00 AM; Dec 28, 2026, 1:00 PM; Dec 28, 2026, 5:00 PM"},
      {:en, "every hour in Tokyo for 2 hours", "Dec 27, 2026, 9:00 PM; Dec 27, 2026, 10:00 PM"},
      {:en, "every hour until 10pm in Tokyo", "Dec 27, 2026, 9:00 PM; Dec 27, 2026, 10:00 PM"},
      {:en, "every hour from 9am in Berlin to 5pm in Paris", :refused}
    ])
  end

  test "what is no repeat, or says more than was read" do
    assert_answers([
      {:en, "every second counts", :refused},
      {:en, "every hour on Monday", :refused},
      {:en, "every hour 3 times", :refused},
      {:en, "every 2 hours except Sunday", :refused},
      {:en, "every 2 hours for €30", :refused},
      {:en, "every minute for 30 days", :refused}
    ])
  end
end
