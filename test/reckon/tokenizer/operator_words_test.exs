defmodule Reckon.Tokenizer.OperatorWordsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "operators in words" do
    assert_answers([
      {:en, "4 plus 5", "9"},
      {:en, "4 times 5", "20"},
      {:en, "2 to the power of 10", "1,024"},
      {:en, "10 squared", "100"},
      {:de, "2 hoch 10", "1.024"},
      {:fr, "10 au carré", "100"},
      {:es, "2 elevado a 10", "1024"},
      {:ja, "2の10乗", "1,024"}
    ])
  end

  test "a number taken from money or a length is refused, as with a minus sign" do
    assert_answers([
      {:en, "€12 – 5", :refused},
      {:en, "12 km – five", :refused},
      {:en, "12 km – 5 people", "12 kilometers"},
      {:en, "12 km – 5 km", "7 kilometers"}
    ])
  end

  test "Spanish por multiplies a number and divides anything else" do
    assert_answers([
      {:es, "12 por 5 km", "60 kilómetros"},
      {:es, "100 km por 2 horas", "50 kilómetros por hora"}
    ])
  end
end
