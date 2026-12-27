defmodule Reckon.Tokenizer.StatedTaxTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "the tax on an amount and the amount with it" do
    assert_answers([
      {:en, "VAT 20% on £100", "£20.00"},
      {:en, "20% VAT on £100", "£120.00"},
      {:en, "£100 + VAT 20%", "£120.00"},
      {:en, "£100 plus VAT 20%", "£120.00"},
      {:de, "100 € plus 19 % MwSt", "119,00 €"}
    ])
  end

  test "a price that has it already is refused" do
    assert_answers([
      {:en, "£120 inc VAT 20%", :refused}
    ])
  end
end
