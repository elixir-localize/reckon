defmodule Reckon.UnitsTest do
  use ExUnit.Case, async: true

  alias Reckon.{Sheet, Units}

  defp answer(source, locale) do
    [line] = Sheet.new(source, locale: locale).lines
    line.formatted || line.error
  end

  describe "a word spelled as an abbreviation's plural" do
    test "is prose in its own language" do
      for {source, locale, expected} <- [
            {"3 aus dem Haus", :de, "3"},
            {"5 ins Kino", :de, "5"},
            {"5 Ins Kino", :de, "5"},
            {"4 ums Haus", :de, "4"},
            {"3 + 4 aus dem Lager", "de-AT", "7"},
            {"3 Karten ins Kino * 12 €", :de, "36,00\u00A0€"},
            {"100 € aus dem Automaten", :de, "100,00\u00A0€"},
            {"um 14.30 ins Kino", :de, "14:30"},
            {"18 Uhr ins Kino", :de, "18:00"},
            {"9-17 Uhr ins Büro", :de, "8 Stunden"},
            {"3 ses amis", :fr, "3"},
            {"3 mis hijos", :es, "3"},
            {"5 has", :en, "5"}
          ] do
        assert answer(source, locale) == expected, source
      end
    end

    test "is no unit by name" do
      for {word, locale} <- [{"aus", :de}, {"ins", :de}, {"mis", :fr}, {"has", :en}] do
        refute Units.named?(word, locale), word
      end
    end

    test "is the unit where it is not a word" do
      assert answer("12 ins in cm", :en) == "30.48 centimeters"
      assert answer("5 has", :es) == "5 hectáreas"
    end
  end

  describe "a preposition that is an abbreviation" do
    test "is prose before a word" do
      assert answer("3 um den Tisch", :de) == "3"
      assert answer("3 au restaurant", :fr) == "3"
      assert answer("12 € au total", :fr) == "12,00\u00A0€"
      assert answer("9:00-17:00 au bureau", :fr) == "8\u00A0heures"
    end

    test "is a unit where the line measures" do
      assert answer("5 um", :de) == "5\u00A0Mikrometer"
      assert answer("5 um in mm", :de) == "0,005 Millimeter"
      assert answer("5 um * 3", :de) == "15\u00A0Mikrometer"
      assert answer("5 um x 3", :de) == "15\u00A0Mikrometer"
      assert answer("10 au in km", :de) == "1.495.978.707 Kilometer"
      assert answer("5 au", :fr) == "5\u00A0unités astronomiques"
    end

    test "does not answer half of a range" do
      assert answer("du 3 au 5", :fr) == {:unexpected, "5"}
    end
  end
end
