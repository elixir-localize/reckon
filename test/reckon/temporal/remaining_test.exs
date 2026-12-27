defmodule Reckon.Temporal.RemainingTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "what is left of a period" do
    assert_answers([
      {:en, "days left in the year", "4 days"},
      {:de, "wie viele Tage noch im Jahr", "4 Tage"}
    ])
  end

  test "so many days left is no question" do
    assert_answers([
      {:en, "5 days left until June", :refused},
      {:fr, "il reste 5 jours avant juin", :refused}
    ])
  end
end
