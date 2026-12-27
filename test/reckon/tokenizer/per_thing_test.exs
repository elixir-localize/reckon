defmodule Reckon.Tokenizer.PerThingTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a price for each thing times the things" do
    assert_answers([
      {:en, "€10/ticket for 3 tickets", "€30.00"},
      {:en, "€10 per ticket × 3", "€30.00"},
      {:en, "5 kg per box × 4", "20 kilograms"},
      {:de, "10 € pro Karte × 3", "30,00 €"},
      {:fr, "10 € par billet × 3", "30,00 €"},
      {:es, "10 € por entrada × 3", "30,00 €"}
    ])
  end

  test "a count of something else is not multiplied" do
    assert_answers([
      {:en, "€10 for a taxi and 3 coffees", :refused}
    ])
  end
end
