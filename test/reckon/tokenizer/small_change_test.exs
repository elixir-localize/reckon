defmodule Reckon.Tokenizer.SmallChangeTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "the coins after an amount" do
    assert_answers([
      {:en, "5 dollars and 50 cents", "$5.50"},
      {:en, "£5 50p", "£5.50"},
      {:de, "5 Euro 50 Cent", "5,50 €"}
    ])
  end
end
