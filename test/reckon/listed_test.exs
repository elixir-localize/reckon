defmodule Reckon.ListedTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a list needs two values at the least" do
    assert_answers([
      {:en, "average of 10 and 20", "15"},
      {:fr, "moyenne de 10 et 20", "15"},
      {:es, "promedio de 10 y 20", "15"}
    ])
  end

  test "the words of a list beside one value are no list" do
    assert_answers([
      {:en, "rent sum $500", "$500.00"}
    ])
  end
end
