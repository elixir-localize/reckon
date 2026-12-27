defmodule Reckon.Temporal.NestedWeekdayTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a weekday beside a date is a day by itself" do
    assert_answers([
      {:en, "the first Monday after June 2, 2027", "June 7, 2027"},
      {:de, "erster Montag nach dem 2. Juni 2027", "7. Juni 2027"},
      {:ja, "2027年6月2日後の最初の月曜日", "2027年6月7日"}
    ])
  end

  test "is one day in a longer phrase" do
    assert_answers([
      {:en, "workdays until the first Monday after June 2, 2027", "116"},
      {:en, "is the first Monday after June 2, 2027 a workday", "yes"},
      {:en, "the first Monday after June 2, 2027 + 1 month", "July 7, 2027"},
      {:en, "€20 per day until the first Monday after January 2", "€160.00"},
      {:de, "2 Wochen vor letzter Montag vor dem 2. Juni 2027", "17. Mai 2027"},
      {:de, "Tage bis zum ersten Montag nach dem 2. Juni 2027", "162 Tage"},
      {:fr, "premier lundi après le 2 juin 2027 + 1 mois", "7 juillet 2027"},
      {:es, "primer lunes después del 2 de junio de 2027 + 1 mes", "7 de julio de 2027"},
      {:ja, "2027年6月2日後の最初の月曜日は何曜日", "月曜日"},
      {:ja, "2027年6月2日の後の最初の月曜日の3日後", "2027年6月10日"}
    ])
  end

  test "has the time that is said with it" do
    assert_answers([
      {:en, "9am on the first Monday after June 2, 2027", "Jun 7, 2027, 9:00 AM"},
      {:en, "the first Monday after June 2, 2027 at 9am", "Jun 7, 2027, 9:00 AM"},
      {:es, "9:00 el primer lunes después del 2 de junio de 2027", "7 jun 2027, 9:00"}
    ])
  end

  test "bounds a repeat" do
    assert_answers([
      {:en, "every Monday until the first Friday after January 10, 2027",
       "Dec 28, 2026, Jan 4, 2027, Jan 11, 2027"}
    ])
  end

  test "leaves nothing out" do
    assert_answers([
      {:en, "workdays until the first Monday after June 2, 2027 + 10%", :refused},
      {:en, "workdays until June 7, 2027 + 10%", :refused}
    ])
  end
end
