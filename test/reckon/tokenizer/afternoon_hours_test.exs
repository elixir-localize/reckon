defmodule Reckon.Tokenizer.AfternoonHoursTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a bare hour of a day before seven is after noon" do
    assert_answers([
      {:en, "tomorrow at 5", "Dec 28, 2026, 5:00 PM"},
      {:en, "tomorrow at five", "Dec 28, 2026, 5:00 PM"},
      {:en, "tomorrow at 5:30", "Dec 28, 2026, 5:30 PM"},
      {:en, "June 5 at 3", "Jun 5, 2027, 3:00 PM"},
      {:en, "tomorrow after 5", "Dec 28, 2026, 5:00 PM – 12:00 AM"},
      {:en, "tomorrow from 5 to 7", "2 hours"},
      {:en, "tomorrow at 7", "Dec 28, 2026, 7:00 AM"}
    ])
  end

  test "what says that it is in the morning is left alone" do
    assert_answers([
      {:en, "tomorrow at 05:30", "Dec 28, 2026, 5:30 AM"},
      {:en, "tomorrow at 5am", "Dec 28, 2026, 5:00 AM"},
      {:en, "tomorrow morning at 5", "Dec 28, 2026, 5:00 AM"},
      {:en, "June 5 at 5:00 UTC", "Jun 5, 2027, 5:00 AM"},
      {:en, "5:30 in Berlin", "5:30 AM"},
      {:es, "mañana a las 5", "28 dic 2026, 5:00"}
    ])

    assert {:ok, {:repeat, _step, _days, [at: [{:time, 5, 0, 0}, {:time, 9, 0, 0}]]}} =
             Reckon.parse("every Monday at 5 and 9am", locale: :en)
  end

  test "a number that counts what is after it is no hour" do
    assert_answers([
      {:en, "every Monday at 3 sites", :refused},
      {:en, "tomorrow at 3 sites", :refused},
      {:en, "Monday at 3 sales meeting", :refused}
    ])
  end
end
