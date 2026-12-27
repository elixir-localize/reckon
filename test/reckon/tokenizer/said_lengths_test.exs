defmodule Reckon.Tokenizer.SaidLengthsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a length written as a clock has it" do
    assert_answers([
      {:en, "1:30 + 0:45", "2.25 hours"},
      {:de, "1:30 plus 0:45", "2,25 Stunden"},
      {:en, "1:30 x 2", "3 hours"},
      {:en, "2:30 in minutes", "150 minutes"},
      {:ja, "2:30は何分", "150 分"}
    ])
  end

  test "a pace" do
    assert_answers([
      {:en, "10 km at 5:30 per km", "55 minutes"}
    ])
  end

  test "a length that is one word" do
    assert_answers([
      {:en, "12-hour shift at €20/hour", "€240.00"},
      {:de, "12-Stunden-Schicht zu 20 €/Stunde", "240,00 €"}
    ])
  end

  test "a time of day is not multiplied by an amount" do
    assert_answers([
      {:en, "1:30 x €2", :refused},
      {:en, "1:30 * €2", :refused},
      {:en, "1:30 * 2 km", :refused}
    ])
  end
end
