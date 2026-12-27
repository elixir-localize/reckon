defmodule Reckon.Tokenizer.BesideDaysTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "the day before a date and the day after it" do
    assert_answers([
      {:en, "the eve of June 1, 2027", "May 31, 2027"},
      {:en, "the day following June 1, 2027", "June 2, 2027"},
      {:de, "der Vortag des 1. Juni 2027", "31. Mai 2027"},
      {:fr, "le lendemain du 1er juin 2027", "2 juin 2027"},
      {:es, "la víspera del 1 de junio de 2027", "31 de mayo de 2027"}
    ])
  end

  test "a length of time from a date" do
    assert_answers([
      {:de, "6 Monate ab dem 1. Juni 2027", "1. Dezember 2027"},
      {:fr, "6 mois à partir du 1er juin 2027", "1 décembre 2027"}
    ])
  end
end
