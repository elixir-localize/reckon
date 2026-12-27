defmodule Reckon.Tokenizer.BesideBracketsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a number beside a bracket is a product" do
    assert_answers([
      {:en, "2(3+4)", "14"},
      {:en, "2 (1 + 1)", "4"},
      {:en, "(1+2)(3+4)", "21"}
    ])
  end

  test "is refused where it may be under the line" do
    assert_answers([
      {:en, "6/2(1+2)", :refused},
      {:en, "2^3(4+5)", :refused}
    ])
  end
end
