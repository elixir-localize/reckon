defmodule Reckon.Temporal.Recurrence.KindsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  alias Reckon.Tags
  alias Reckon.Temporal.Recurrence.Kinds
  alias Reckon.Tokenizer

  test "days of the year, the month and the week each come round" do
    assert_answers([
      {:en, "every Monday and the 15th until January 16, 2027",
       "Dec 28, 2026, Jan 4, 2027, Jan 11, 2027, Jan 15, 2027"},
      {:en, "every Monday and January 6 until January 12, 2027",
       "Dec 28, 2026, Jan 4, 2027, Jan 6, 2027, Jan 11, 2027"},
      {:en, "every weekend and New Year's Day until January 4, 2027",
       "Dec 27, 2026, Jan 1, 2027, Jan 2, 2027, Jan 3, 2027"}
    ])
  end

  test "a day that is of two kinds comes once" do
    assert_answers([
      {:en, "every Friday and the 15th until January 23, 2027",
       "Jan 1, 2027, Jan 8, 2027, Jan 15, 2027, Jan 22, 2027"}
    ])
  end

  test "what the line says is of all of them" do
    assert_answers([
      {:en, "every Monday and the 15th 3 times", "Dec 28, 2026, Jan 4, 2027, Jan 11, 2027"},
      {:en, "3 days before every Monday and the 15th 3 times",
       "Jan 1, 2027, Jan 8, 2027, Jan 12, 2027"}
    ])
  end

  test "a day that may be of two kinds is refused" do
    assert_answers([
      {:en, "every June 5 and the 15th", :refused},
      {:en, "every Monday and June", :refused},
      {:en, "every Monday and the 15th for 2 weeks", :refused}
    ])
  end

  test "days of one kind are left together" do
    tag = Tags.tag(:en)
    {:ok, tokens} = Tokenizer.tokenize("every Monday and Friday", locale: tag)

    assert Kinds.split(tokens, tag) == :error
  end
end
