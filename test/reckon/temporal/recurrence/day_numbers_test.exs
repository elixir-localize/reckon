defmodule Reckon.Temporal.Recurrence.DayNumbersTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a bare number after every is a day of each month in French and Spanish" do
    assert_answers([
      {:fr, "chaque 15 3 fois", "15 janv. 2027, 15 févr. 2027, 15 mars 2027"},
      {:fr, "tous les 3 jusqu'en mars", "3 janv. 2027, 3 févr. 2027"},
      {:es, "cada 15 hasta marzo", "15 ene 2027, 15 feb 2027"},
      {:es, "todos los 15 del mes hasta marzo", "15 ene 2027, 15 feb 2027"}
    ])
  end

  test "a number that counts something is no day" do
    assert_answers([
      {:fr, "chaque 15 jours 2 fois", "27 déc. 2026, 11 janv. 2027"},
      {:es, "cada 15 de junio hasta 2028", "15 jun 2027"}
    ])
  end

  test "a number that is no day, or that the language marks, is refused" do
    assert_answers([
      {:fr, "chaque 40", :refused},
      {:en, "every 15", :refused},
      {:de, "alle 15", :refused},
      {:ja, "毎15", :refused}
    ])
  end
end
