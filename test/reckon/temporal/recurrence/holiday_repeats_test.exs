defmodule Reckon.Temporal.Recurrence.HolidayRepeatsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a day with a name is repeated every year on its own date" do
    assert_answers([
      {:en, "every Easter 3 times", "Mar 28, 2027, Apr 16, 2028, Apr 1, 2029"},
      {:en, "every Christmas until 2030", "Dec 25, 2027, Dec 25, 2028, Dec 25, 2029"},
      {:fr, "chaque Noël jusqu'en 2030", "25 déc. 2027, 25 déc. 2028, 25 déc. 2029"},
      {:ja, "2030年まで毎年クリスマス", "2027/12/25, 2028/12/25, 2029/12/25, 2030/12/25"}
    ])
  end

  test "a holiday bounds a repeat of something else" do
    assert_answers([
      {:en, "every Friday until January 8, 2027", "Jan 1, 2027, Jan 8, 2027"},
      {:en, "every Friday until MLK Day", "Jan 1, 2027, Jan 8, 2027, Jan 15, 2027"}
    ])
  end
end
