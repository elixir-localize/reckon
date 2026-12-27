defmodule Reckon.Tokenizer.BookingsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a number that counts guests or names a thing leaves the time" do
    assert_answers([
      {:en, "table for 5 at 6pm", "6:00 PM"},
      {:en, "room 5 at 6pm", "6:00 PM"},
      {:de, "Tisch für 5 um 18 Uhr", "18:00"},
      {:fr, "table pour 5 à 18h", "18:00"},
      {:es, "mesa para 5 a las 18:00", "18:00"}
    ])
  end

  test "and leaves the price" do
    assert_answers([
      {:en, "item #3 €20", "€20.00"},
      {:fr, "article n° 3 20 €", "20,00 €"}
    ])
  end
end
