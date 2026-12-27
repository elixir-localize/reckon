defmodule Reckon.Temporal.Recurrence.TimesOfDayTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a time is on every day of the repeat" do
    assert_answers([
      {:en, "every Monday 3 times at 9am",
       "Dec 28, 2026, 9:00 AM; Jan 4, 2027, 9:00 AM; Jan 11, 2027, 9:00 AM"},
      {:en, "every day until tomorrow at 9", "Dec 28, 2026, 9:00 AM"},
      {:en, "first Monday of June 2027 at 9am", "Jun 7, 2027, 9:00 AM"},
      {:de, "jeden Montag dreimal um 9 Uhr",
       "28.12.2026, 09:00; 04.01.2027, 09:00; 11.01.2027, 09:00"},
      {:ja, "毎週月曜日9時3回", "2026/12/28 9:00; 2027/01/04 9:00; 2027/01/11 9:00"}
    ])
  end

  # It is noon.
  test "one that is over today is not one of them, unless the repeat begins today" do
    assert_answers([
      {:en, "every Sunday 1 time at 9am", "Jan 3, 2027, 9:00 AM"},
      {:en, "every Sunday 1 time at 6pm", "Dec 27, 2026, 6:00 PM"},
      {:en, "every Sunday 1 time from 9am to 5pm", "Dec 27, 2026, 9:00 AM – 5:00 PM"},
      {:en, "every Sunday from today 1 time at 9am", "Dec 27, 2026, 9:00 AM"}
    ])
  end

  test "two times are from one to the other" do
    assert_answers([
      {:en, "every Monday 1 time between 9 and 5pm", "Dec 28, 2026, 9:00 AM – 5:00 PM"},
      {:en, "every Monday 1 time between 2 and 5pm", "Dec 28, 2026, 2:00 PM – 5:00 PM"},
      {:en, "every Monday 1 time between 10 and 2am", "Dec 28, 2026, 10:00 PM – 2:00 AM"},
      {:en, "every Monday 1 time from 10pm to 2am", "Dec 28, 2026, 10:00 PM – 2:00 AM"},
      {:es, "cada lunes 1 vez de las 9:00 a las 17:00", "28 dic 2026, 9:00 – 17:00"},
      {:de, "jeden Montag 9 bis 17 Uhr bis 3. Januar 2027", "28.12.2026, 09:00 – 17:00"}
    ])
  end

  test "times that are no span, and one on another clock, are refused" do
    assert_answers([
      {:en, "every Monday at 9am and 5pm", :refused},
      {:en, "every Monday at 9am, 1pm and 5pm", :refused},
      {:en, "every Monday at 6pm Sydney", :refused},
      {:en, "every day until June 1, 2027 4 times", :refused}
    ])
  end
end
