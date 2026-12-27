defmodule Reckon.Temporal.Recurrence.KeptTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "as many days come as were asked for, whatever is left out" do
    assert_answers([
      {:en, "every Monday 3 times except January 4", "Dec 28, 2026, Jan 11, 2027, Jan 18, 2027"},
      {:en, "every June 5 2 times except 2027 and 2028", "Jun 5, 2029, Jun 5, 2030"}
    ])
  end

  test "an end is an end, though fewer come before it" do
    assert_answers([
      {:en, "every Monday until January 15, 2027 except January 4", "Dec 28, 2026, Jan 11, 2027"}
    ])
  end

  test "a repeat with every day left out is refused" do
    assert_answers([{:en, "every Christmas except December 25", :refused}])
  end
end
