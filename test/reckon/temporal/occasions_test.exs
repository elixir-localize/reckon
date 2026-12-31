defmodule Reckon.Temporal.OccasionsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "how many of a weekday a period has" do
    assert_answers([
      {:en, "how many Mondays in June 2027", "4"},
      {:de, "wie viele Montage im Juni 2027", "4"},
      {:fr, "combien de lundis en juin 2027", "4"},
      {:es, "cuántos lunes en junio de 2027", "4"}
    ])
  end

  test "how many times the moon is full in a period" do
    assert_answers([
      {:en, "how many full moons in 2027", "12"},
      {:it, "quante lune piene nel 2028", "13"}
    ])
  end
end
