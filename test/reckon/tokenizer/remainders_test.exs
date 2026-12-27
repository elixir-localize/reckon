defmodule Reckon.Tokenizer.RemaindersTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "what is left of a division" do
    assert_answers([
      {:en, "10 mod 3", "1"},
      {:en, "17 modulo 5", "2"},
      {:en, "remainder of 10 divided by 3", "1"},
      {:de, "Rest von 10 geteilt durch 3", "1"},
      {:ja, "10÷3の余り", "1"}
    ])
  end

  test "is of numbers alone" do
    assert_answers([
      {:en, "10 km mod 3", :refused},
      {:en, "10 mod 3 km", :refused},
      {:en, "10 mod 0", :refused}
    ])
  end
end
