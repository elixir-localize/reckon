defmodule Reckon.Tokenizer.PlacedWeekdaysTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a weekday at a position in a period" do
    assert_answers([
      {:en, "first Monday of next month", "Jan 4, 2027"},
      {:de, "erster Montag im nächsten Monat", "04.01.2027"},
      {:fr, "premier lundi du mois prochain", "4 janv. 2027"},
      {:es, "primer lunes del próximo mes", "4 ene 2027"},
      {:ja, "来月の第1月曜日", "2027/01/04"}
    ])
  end
end
