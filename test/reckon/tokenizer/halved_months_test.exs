defmodule Reckon.Tokenizer.HalvedMonthsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a part of a month is never the whole of it" do
    assert_answers([
      {:en, "the first half of June", :refused},
      {:en, "days until the second half of next month", :refused},
      {:en, "every Monday in the second half of June 2028", :refused},
      {:de, "erste Hälfte Juni", :refused},
      {:fr, "première quinzaine de juin", :refused},
      {:es, "primera quincena de junio", :refused},
      {:ja, "来月前半", :refused}
    ])
  end

  test "beside money it says what the money is for" do
    assert_answers([
      {:en, "€450 for the first half of June", "€450.00"},
      {:en, "€900 a month for the first half of June", :refused}
    ])
  end

  test "half of a year is a value" do
    assert_answers([{:ja, "2028年前半", "2028/01/01～2028/06/30"}])
  end
end
