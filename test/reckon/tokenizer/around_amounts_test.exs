defmodule Reckon.Tokenizer.AroundAmountsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "the words around an amount are no part of it" do
    assert_answers([
      {:en, "about $50", "$50.00"},
      {:en, "20% tip on $64", "$12.80"},
      {:de, "etwa 50 €", "50,00 €"},
      {:fr, "environ 50 €", "50,00 €"}
    ])
  end

  test "an amount is split in a number said in words" do
    assert_answers([
      {:en, "split €90 in two", "€45.00"},
      {:en, "€90 between two", "€45.00"},
      {:en, "cut €90 in two", "€45.00"},
      {:de, "90 € auf zwei aufteilen", "45,00 €"},
      {:de, "90 € durch 2 teilen", "45,00 €"},
      {:fr, "90 € entre deux", "45,00 €"}
    ])
  end
end
