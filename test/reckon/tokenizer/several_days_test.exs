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
      {:en, "June 5 and July 10, 2028", "June 5, 2028 and July 10, 2028"},
      {:en, "Monday and Friday next week", "January 4, 2027 and January 8, 2027"},
      {:en, "last Monday and Friday", "December 21, 2026 and December 25, 2026"},
      {:en, "next Monday and this Friday", "December 28, 2026 and January 1, 2027"}
    ])
  end

  test "a line that is about more than its days is refused" do
    assert_answers([
      {:en, "days until Christmas and Easter", :refused},
      {:en, "June 5 and July", :refused}
    ])
  end
end
