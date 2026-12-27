defmodule Reckon.Temporal.Recurrence.PeriodEndsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "the last day of every month" do
    assert_answers([
      {:en, "last day of every month for 3 months", "Dec 31, 2026, Jan 31, 2027, Feb 28, 2027"}
    ])
  end

  test "a stretch of a month is no day" do
    assert_answers([
      {:en, "every Monday until mid-June", :refused}
    ])
  end
end
