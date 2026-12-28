defmodule Reckon.Tokenizer.SeveralDaysTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "each day is answered, with the next there is" do
    assert_answers([
      {:en, "Christmas and Easter", "December 25, 2027 and March 28, 2027"},
      {:en, "June 5 and December 26", "June 5, 2027 and December 26, 2027"},
      {:en, "Monday and Friday", "December 28, 2026 and January 1, 2027"},
      {:en, "June 5, 10 and 15", "June 5, 2027, June 10, 2027, and June 15, 2027"}
    ])
  end

  test "a count is from each of them" do
    assert_answers([
      {:en, "3 days before Christmas and Easter", "December 22, 2027 and March 25, 2027"},
      {:en, "3 days before Christmas or Easter", "December 22, 2027 and March 25, 2027"},
      {:en, "2 workdays before Christmas and Easter", "December 23, 2027 and March 25, 2027"},
      {:ja, "月曜日と金曜日の3日後", "2026年12月31日、2027年1月4日"}
    ])
  end

  test "what is said once is of all of them" do
    assert_answers([
      {:en, "June 5th and 10th", "June 5, 2027 and June 10, 2027"},
      {:en, "June 5th, 10th", "June 5, 2027 and June 10, 2027"},
      {:en, "the 4th and 11 June", "June 4, 2027 and June 11, 2027"},
      {:de, "am 4. und 11. Januar", "4. Januar 2027 und 11. Januar 2027"},
      {:fr, "le 13 et le 25 juin", "13 juin 2027 et 25 juin 2027"},
      {:en, "the 13th and June 5", "January 13, 2027 and June 5, 2027"},
      {:en, "June 5 and July 10, 2028", "June 5, 2028 and July 10, 2028"},
      {:en, "Monday and Friday next week", "January 4, 2027 and January 8, 2027"},
      {:en, "last Monday and Friday", "December 21, 2026 and December 25, 2026"},
      {:en, "next Monday and this Friday", "December 28, 2026 and January 1, 2027"}
    ])
  end

  test "a time and a question are of each of them" do
    assert_answers([
      {:en, "Monday and Friday at 9am", "Dec 28, 2026, 9:00 AM and Jan 1, 2027, 9:00 AM"},
      {:en, "days until Christmas and Easter", "363 days, 91 days"},
      {:en, "3 days before last Wednesday and Monday", "December 20, 2026 and December 18, 2026"}
    ])
  end

  test "a side said after a weekday is of that one alone" do
    assert_answers([
      {:fr, "vendredi prochain et lundi", "1 janvier 2027 et 28 décembre 2026"},
      {:ja, "来週の月曜日と水曜日", "2027年1月4日、2027年1月6日"},
      {:ja, "月曜日と来週の木曜日", "2026年12月28日、2027年1月7日"}
    ])
  end

  test "a weekday on a day of the month stands beside any other day" do
    assert_answers([
      {:en, "Friday the 13th and Monday", "August 13, 2027 and December 28, 2026"},
      {:en, "June 5 and Friday the 13th", "June 5, 2027 and August 13, 2027"},
      {:en, "last Friday the 13th and Christmas", "November 13, 2026 and December 25, 2027"},
      {:en, "Friday the 13th, Christmas and Easter",
       "August 13, 2027, December 25, 2027, and March 28, 2027"},
      {:de, "Tage bis Freitag, den 13. und Weihnachten", "229 Tage, 363 Tage"},
      {:fr, "vendredi 13 et Noël à 18h", "13 août 2027, 18:00 et 25 déc. 2027, 18:00"}
    ])
  end

  test "a day said without `the` is of the weekday before it" do
    assert_answers([
      {:en, "Friday the 13th and 20th", "August 13, 2027 and August 20, 2027"},
      {:en, "last Friday the 13th and 20th", "November 13, 2026 and November 20, 2026"},
      {:en, "Friday the 13th and the 20th", "August 13, 2027 and January 20, 2027"},
      {:fr, "vendredi 13 et le 20", "13 août 2027 et 20 janvier 2027"}
    ])
  end

  test "a line that is about more than its days is refused" do
    assert_answers([
      {:en, "June 5 at 9am and July 10", :refused},
      {:en, "June 5 and July", :refused}
    ])
  end
end
