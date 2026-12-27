defmodule Reckon.Tokenizer.SharesTest do
  use ExUnit.Case, async: true

  alias Reckon.Sheet

  defp answer(source, locale) do
    line =
      source
      |> Sheet.new(locale: locale)
      |> Map.fetch!(:lines)
      |> List.last()

    line.formatted || line.error
  end

  describe "a share in words" do
    test "is of what comes after it, in each language" do
      for {source, locale, expected} <- [
            {"half of 50", :en, "25"},
            {"a third of 90", :en, "30"},
            {"two thirds of 90", :en, "60"},
            {"2 thirds of 90", :en, "60"},
            {"3 quarters of 80", :en, "60"},
            {"half of the 14 hours of work", :en, "7 hours"},
            {"half of $50", :en, "$25.00"},
            {"half of 10 kg in g", :en, "5,000 grams"},
            {"a quarter of an hour", :en, "0.25 hours"},
            {"half of 2 million", :en, "1,000,000"},
            {"die Hälfte von 50", :de, "25"},
            {"zwei Drittel von 90", :de, "60"},
            {"ein Drittel der 90", :de, "30"},
            {"la moitié de 50", :fr, "25"},
            {"trois quarts de 80", :fr, "60"},
            {"la mitad de 50", :es, "25"},
            {"un décimo de 50", :es, "5"},
            {"50の半分", :ja, "25"},
            {"90の3分の2", :ja, "60"}
          ] do
        assert answer(source, locale) == expected, source
      end
    end

    test "is of a variable" do
      assert answer("rent = 90\na third of rent", :en) == "30"
      assert answer("prix = 50 €\nla moitié du prix", :fr) == "25,00\u00A0€"
      assert answer("Kosten = 50 €\ndie Hälfte der Kosten", :de) == "25,00\u00A0€"
    end

    test "is one term of a sum, and takes what a percentage does" do
      assert answer("10 + half of 50", :en) == "35"
      assert answer("2 * half of 50", :en) == "50"
      assert answer("half of 50 + 10", :en) == answer("50% of 50 + 10", :en)
    end

    test "is refused where nothing says what it is of" do
      for source <- ["half of flour", "2 thirds of the cake"] do
        assert answer(source, :en) == :no_expression, source
      end
    end
  end

  describe "a word for a share" do
    test "is a day where the calendar has one" do
      assert answer("third of June 2026", :en) == "June 3, 2026"
    end

    test "is no share after a position, or without of" do
      assert answer("first half of 2026", :en) == "Jan 1\u2009–\u2009Jun 30, 2026"
      assert answer("half past 2", :en) == "2:30\u202FAM"
    end

    test "is a name where the sheet has declared it" do
      assert answer("third = 7\n2 * third", :en) == "14"
    end
  end
end
