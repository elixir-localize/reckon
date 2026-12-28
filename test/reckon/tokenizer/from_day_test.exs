defmodule Reckon.Tokenizer.FromDayTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a length of time after a weekday" do
    assert_answers([
      {:en, "2 weeks from Friday", "January 15, 2027"},
      {:en, "Friday in 2 weeks", "January 15, 2027"},
      {:en, "a week on Friday", "January 8, 2027"},
      {:de, "Freitag in 2 Wochen", "15. Januar 2027"},
      {:fr, "vendredi en huit", "8 janvier 2027"},
      {:es, "el viernes dentro de 2 semanas", "15 de enero de 2027"}
    ])
  end

  test "half a day from now is counted in hours, and a day in days" do
    assert_answers([
      {:en, "half a day from now", "Dec 28, 2026, 12:00 AM"},
      {:en, "2.5 days from now", "Dec 30, 2026, 12:00 AM"},
      {:en, "2 days from now", "December 29, 2026"}
    ])
  end

  test "a length of a repeat is no such day" do
    assert_answers([
      {:en, "every other day for a week from June 1, 2027",
       "Jun 1, 2027, Jun 3, 2027, Jun 5, 2027, Jun 7, 2027"}
    ])
  end
end
