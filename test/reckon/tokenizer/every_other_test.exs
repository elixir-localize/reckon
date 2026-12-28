defmodule Reckon.Tokenizer.EveryOtherTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "every other is read where it is said after the day" do
    assert_answers([
      {:fr, "un lundi sur deux 2 fois", "28 déc. 2026, 11 janv. 2027"},
      {:fr, "chaque lundi sur deux 2 fois", "28 déc. 2026, 11 janv. 2027"},
      {:es, "un lunes de cada dos 2 veces", "28 dic 2026, 11 ene 2027"},
      {:fr, "un mercredi sur deux et lundi jusqu'au 12 janvier 2027",
       "28 déc. 2026, 30 déc. 2026, 11 janv. 2027"}
    ])
  end

  test "a count is taken from each of its days" do
    assert_answers([
      {:fr, "3 jours avant un mercredi sur deux 2 fois", "27 déc. 2026, 10 janv. 2027"}
    ])
  end

  test "a time after the count leaves it one of so many weeks" do
    assert_answers([
      {:fr, "un mercredi sur deux à 9h 2 fois", "30 déc. 2026, 09:00; 13 janv. 2027, 09:00"},
      {:fr, "un lundi sur 3 à 9h 2 fois", "28 déc. 2026, 09:00; 18 janv. 2027, 09:00"},
      {:fr, "3 heures avant un mercredi sur deux à 6h du soir 2 fois",
       "30 déc. 2026, 15:00; 13 janv. 2027, 15:00"}
    ])
  end
end
