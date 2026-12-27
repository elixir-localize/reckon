defmodule Reckon.UnreadTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a phrase that says the same without the last value has not read it" do
    assert_answers([
      {:en, "days until June 5", "160 days"},
      {:en, "days until June 5 40%", :refused}
    ])
  end

  test "a value that a phrase does read changes what it says" do
    assert_answers([
      {:en, "days until June 6", "161 days"},
      {:en, "working days until January 8", "10"}
    ])
  end
end
