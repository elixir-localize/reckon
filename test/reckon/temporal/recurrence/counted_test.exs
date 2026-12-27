defmodule Reckon.Temporal.Recurrence.CountedTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "so many of a weekday to come" do
    assert_answers([
      {:en, "next 3 Mondays", "Dec 28, 2026, Jan 4, 2027, Jan 11, 2027"}
    ])
  end
end
