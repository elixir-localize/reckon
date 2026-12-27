defmodule Reckon.Temporal.WithinTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a unit in a period" do
    assert_answers([
      {:en, "how many weeks in 2027", "52.142857 weeks"},
      {:en, "how many days in 2027", "365 days"},
      {:en, "how many days in 2028", "366 days"}
    ])
  end
end
