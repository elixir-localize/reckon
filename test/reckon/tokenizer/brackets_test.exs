defmodule Reckon.Tokenizer.BracketsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "brackets hold a sum" do
    assert_answers([
      {:en, "(2+3)*4", "20"},
      {:en, "bmi 70 kg / (1.75 m)^2", "22.857143 kilograms per square meter"}
    ])
  end

  test "brackets hold a remark" do
    assert_answers([
      {:en, "19 + 22 (for lunch)", "41"}
    ])
  end

  test "a sum of money or of lengths in square brackets" do
    assert_answers([
      {:en, "[€2 + €3] * 4", "€20.00"},
      {:en, "{2 km + 3 km} / 5", "1 kilometer"},
      {:en, "[$5] milk", "$5.00"},
      {:en, "coffee [see page] $4", "$4.00"}
    ])
  end
end
