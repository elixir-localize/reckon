defmodule Reckon.Tokenizer.FactorialsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "the product of a number and all before it" do
    assert_answers([
      {:en, "5!", "120"},
      {:en, "5 factorial", "120"},
      {:en, "5! / 3!", "20"},
      {:en, "0!", "1"}
    ])
  end

  test "is of a whole number that has an answer" do
    assert_answers([
      {:en, "2.5!", :refused},
      {:en, "-5 factorial", "-120"},
      {:en, "100!", :refused}
    ])
  end

  test "is no mark of a line that says something" do
    assert_answers([
      {:en, "€5!", "€5.00"}
    ])
  end
end
