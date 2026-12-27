defmodule Reckon.Tokenizer.ShortDatesTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a shortened month" do
    assert_answers([
      {:en, "5 Sept 2027", "September 5, 2027"},
      {:de, "5. Jun 2027", "5. Juni 2027"},
      {:fr, "5 sept 2027", "5 septembre 2027"},
      {:es, "5 jun 2027", "5 de junio de 2027"}
    ])
  end

  test "a German day with its month in figures" do
    assert_answers([
      {:de, "26.12.", "26. Dezember 2026"},
      {:de, "5.6.-10.6.", "5 Tage"}
    ])
  end
end
