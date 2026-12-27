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

  test "neither of the two answers for it in a longer phrase" do
    assert_answers([
      {:en, "workdays until the first Monday after June 2, 2027", :refused},
      {:en, "is the first Monday after June 2, 2027 a workday", :refused},
      {:en, "the first Monday after June 2, 2027 + 1 month", :refused},
      {:de, "2 Wochen vor letzter Montag vor dem 2. Juni 2027", :refused},
      {:fr, "premier lundi après le 2 juin 2027 + 1 mois", :refused},
      {:es, "primer lunes después del 2 de junio de 2027 + 1 mes", :refused},
      {:ja, "2027年6月2日後の最初の月曜日は何曜日", :refused}
    ])
  end
end
