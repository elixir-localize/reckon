defmodule Reckon.Temporal.Recurrence.DayPartsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  # It is noon on a Sunday.
  test "a part of the day is said beside its day" do
    assert_answers([
      {:en, "every Monday morning 2 times", "Dec 28, 2026 (morning), Jan 4, 2027 (morning)"},
      {:en, "Monday mornings 2 times", "Dec 28, 2026 (morning), Jan 4, 2027 (morning)"},
      {:de, "montagabends 1 Mal", "28.12.2026 (Abend)"}
    ])
  end

  test "one that is over today is not one of them" do
    assert_answers([
      {:en, "every Sunday morning 1 time", "Jan 3, 2027 (morning)"},
      {:en, "every Sunday evening 1 time", "Dec 27, 2026 (evening)"}
    ])
  end

  test "an hour is in the part that is named" do
    assert_answers([
      {:en, "every Monday evening 1 time at 7", "Dec 28, 2026, 7:00 PM"},
      {:en, "every Monday morning 1 time at 7", "Dec 28, 2026, 7:00 AM"},
      {:en, "every Monday evening 1 time from 7 to 9", "Dec 28, 2026, 7:00 PM – 9:00 PM"}
    ])
  end

  test "two parts are two of the repeat" do
    assert_answers([
      {:en, "every Monday morning and evening 2 times",
       "Dec 28, 2026 (morning), Dec 28, 2026 (evening)"}
    ])
  end
end
