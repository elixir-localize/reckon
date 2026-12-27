defmodule Reckon.AggregateTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a list is combined by the word before it" do
    assert_answers([
      {:en, "sum of 4, 5 and 6", "15"},
      {:en, "average of 10, 20 and 60", "30"},
      {:en, "median of 10, 20 and 60", "20"},
      {:en, "max of 3 and 7", "7"},
      {:en, "min of 3 and 7", "3"},
      {:de, "Summe von 4, 5 und 6", "15"},
      {:ja, "10と20と60の平均", "30"}
    ])
  end

  test "values that go together are combined in the unit of the first" do
    assert_answers([
      {:en, "sum of 5 km and 600 m", "5.6 kilometers"},
      {:en, "sum of 1h 30m and 45m", "2.25 hours"}
    ])
  end

  test "values that do not go together are refused" do
    assert_answers([
      {:en, "sum of 5 km and 3 kg", :refused},
      {:en, "average of 5 km and 3", :refused}
    ])
  end
end
