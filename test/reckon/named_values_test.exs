defmodule Reckon.NamedValuesTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a name for an amount is read by the phrases that take an amount" do
    assert_answers([
      {:en, "rent = €1,200\nrent split 3 ways", "€400.00"},
      {:en, "rent = €1,200\n10% off rent", "€1,080.00"},
      {:de, "Miete = 1.200 €\nMiete durch 3 Personen", "400,00 €"},
      {:fr, "loyer = 1200 €\npartager loyer entre 3 personnes", "400,00 €"},
      {:es, "renta = 1200 €\ndividir renta entre 3 personas", "400,00 €"}
    ])
  end

  test "a name for a date is read by the phrases that take a date" do
    assert_answers([
      {:en, "launch = June 5, 2027\ndays until launch", "160 days"},
      {:en, "launch = June 5, 2027\n2 weeks before launch", "May 22, 2027"}
    ])
  end
end
