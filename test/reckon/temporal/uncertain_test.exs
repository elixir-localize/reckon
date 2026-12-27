defmodule Reckon.Temporal.UncertainTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "about a number is that number" do
    assert_answers([
      {:en, "around 9", "9"},
      {:en, "about 50 km", "50 kilometers"},
      {:en, "about $50", "$50.00"},
      {:de, "etwa 9", "9"},
      {:fr, "environ 9", "9"},
      {:es, "alrededor de 50", "50"},
      {:ja, "約9", "9"}
    ])
  end

  test "a year of four digits is one that is not certain" do
    assert_answers([
      {:en, "circa 1950", "A value written to the year: 1950. Approximate."},
      {:ja, "約1955年", "A value written to the year: 1955. Approximate."}
    ])
  end

  test "a year with its era may be shorter" do
    assert_answers([
      {:en, "c. 44 BC", "44 BC"}
    ])
  end
end
