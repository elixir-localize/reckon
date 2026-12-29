defmodule Reckon.Language.ItalianTest do
  use ExUnit.Case, async: true

  @moduletag language: :it

  import Reckon.Answers

  test "a number is one word however long it is" do
    assert_answers([
      {:it, "duecentocinquanta euro", "250,00 €"},
      {:it, "duecentottanta", "280"},
      {:it, "milleduecento", "1200"},
      {:it, "centomila", "100.000"},
      {:de, "zweihunderttausend", "200.000"},
      {:de, "tausendzweihundert", "1.200"}
    ])
  end

  test "an hour has an article, a point for its minutes, or the word for hours" do
    assert_answers([
      {:it, "domani alle 9", "28 dic 2026, 09:00"},
      {:it, "domani ore 18", "28 dic 2026, 18:00"},
      {:it, "dalle 9.30 alle 17.30", "8 ore"},
      {:it, "2 ore 30 minuti", "2,5 ore"},
      {:it, "9.30", "9,3"}
    ])
  end

  test "the article of a weekday says whether it is one or all of them" do
    assert_answers([{:it, "il lunedì", "28 dicembre 2026"}])
    assert Reckon.Answers.answer("i lunedì", :it) =~ "4 gen 2027"
    assert Reckon.Answers.answer("i lunedì e i giovedì", :it) =~ "31 dic 2026, 4 gen 2027"
    assert Reckon.Answers.answer("los lunes y los jueves", :es) =~ "31 dic 2026, 4 ene 2027"
  end

  test "so much for each is multiplied or divided as it is said" do
    assert_answers([
      {:it, "120 € a testa per 4", "480,00 €"},
      {:it, "80 € a notte per 5 notti", "400,00 €"},
      {:it, "20% in più di 30 €", "36,00 €"}
    ])
  end

  test "more than so much is no number of things" do
    assert_answers([
      {:it, "20 più di 30 km/h", :refused},
      {:es, "20 más de 30 km", :refused},
      {:es, "3 cajas de 30 km", "90 kilómetros"}
    ])
  end
end
