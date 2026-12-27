defmodule Reckon.Tokenizer.AtRateTest do
  use ExUnit.Case, async: true

  import Reckon.Answers, only: [assert_answers: 1]

  alias Reckon.{Highlight, Sheet}

  defp answer(source, locale \\ :en) do
    line =
      source
      |> Sheet.new(locale: locale)
      |> Map.fetch!(:lines)
      |> List.last()

    line.formatted || line.error
  end

  describe "a quantity at a rate" do
    test "is multiplied by it, in each language that has a word for at" do
      for {source, locale, expected} <- [
            {"8 hours at $20/hour", :en, "$160.00"},
            {"8 hours at $20 per hour", :en, "$160.00"},
            {"8 hours at $20 an hour", :en, "$160.00"},
            {"8 hours @ $20/hour", :en, "$160.00"},
            {"8 hours at 20 dollars an hour", :en, "$160.00"},
            {"500 g at $3/kg", :en, "$1.50"},
            {"14 hours of work at $25/hour", :en, "$350.00"},
            {"8 Stunden zu 20 €/Stunde", :de, "160,00\u00A0€"},
            {"8 Stunden à 20 €/Stunde", :de, "160,00\u00A0€"},
            {"8 heures à 20 €/heure", :fr, "160,00\u00A0€"},
            {"8 heures à 20 € par heure", :fr, "160,00\u00A0€"},
            {"8 horas a 20 €/hora", :es, "160,00\u00A0€"}
          ] do
        assert answer(source, locale) == expected, source
      end
    end

    test "may be at a speed" do
      assert answer("2 hours at 60 km/h") == "120 kilometers"
      assert answer("2 hours at 60 mph") == "120 miles"
      assert answer("2 Stunden bei 60 km/h", :de) == "120 Kilometer"
    end

    test "is one term of a sum" do
      assert answer("8 hours at $20/hour + $50") == "$210.00"
      assert answer("$50 + 8 hours at $20/hour") == "$210.00"
      assert answer("8 hours at $20/hour + 2 hours at $30/hour") == "$220.00"
      assert answer("half of 8 hours at $20/hour") == "$80.00"
      assert answer("8 hours at $20/hour * 5") == "$800.00"
    end

    test "may be a shift" do
      for source <- [
            "9am to 5pm at $20/hour",
            "9am-5pm at $20/hour",
            "(9am-5pm) at $20/hour",
            "9:00 to 17:00 at $20/hour"
          ] do
        assert answer(source) == "$160.00", source
      end

      assert answer("de 9h à 17h à 20 €/heure", :fr) == "160,00\u00A0€"
    end

    test "may have either in a name" do
      assert answer("wage = $20/hour\n8 hours at wage") == "$160.00"
      assert answer("shift = 8 hours\nshift at $20/hour") == "$160.00"
      assert answer("Lohn = 20 €/Stunde\n8 Stunden zu Lohn", :de) == "160,00\u00A0€"
    end

    test "may be of days, which a trip counts as well" do
      assert answer("3 days at $100/day") == "$300.00"
      assert answer("3 jours à 200 €/jour", :fr) == "600,00\u00A0€"
      assert answer("wage = $200/day\n3 days at wage") == "$600.00"
      assert answer("wage = $200/day\n3 days at wage + $50") == "$650.00"
      assert answer("3 days at Paris") == :no_trip
    end
  end

  describe "a count of things at a price" do
    test "is multiplied by it, in each language" do
      for {source, locale, expected} <- [
            {"3 apples at $2", :en, "$6.00"},
            {"3 at $5", :en, "$15.00"},
            {"3 at $5 each", :en, "$15.00"},
            {"3 people at $20/person", :en, "$60.00"},
            {"2 dozen eggs at $3", :en, "$72.00"},
            {"3 apples at $2 + 2 pears at $3", :en, "$12.00"},
            {"10% of 3 apples at $2", :en, "$0.60"},
            {"3 Äpfel à 2 €", :de, "6,00\u00A0€"},
            {"3 Tickets zu je 12 €", :de, "36,00\u00A0€"},
            {"3 pommes à 2 €", :fr, "6,00\u00A0€"},
            {"3 billets à 12 € chacun", :fr, "36,00\u00A0€"},
            {"3 manzanas a 2 €", :es, "6,00\u00A0€"},
            {"りんご3個 @ 200円", :ja, "￥600"},
            {"3個 @200円", :ja, "￥600"}
          ] do
        assert answer(source, locale) == expected, source
      end
    end

    test "may be of nights" do
      for {source, locale, expected} <- [
            {"3 nights at $100", :en, "$300.00"},
            {"3 nights at $100/night", :en, "$300.00"},
            {"3 nights at $100 a night", :en, "$300.00"},
            {"3 nights * $100/night", :en, "$300.00"},
            {"Hotel 3 nights at $100", :en, "$300.00"},
            {"3 Nächte zu 100 €", :de, "300,00\u00A0€"},
            {"3 nuits à 100 € la nuit", :fr, "300,00\u00A0€"},
            {"3泊 @ 10000円", :ja, "￥30,000"}
          ] do
        assert answer(source, locale) == expected, source
      end

      assert answer("rate = $100/night\n3 nights at rate") == "$300.00"
    end

    test "may have the count or the price in a name" do
      assert answer("apples = 4\napples at $3") == "$12.00"
      assert answer("price = $3\n4 apples at price") == "$12.00"
      assert answer("5\n@1 at $3") == "$15.00"
    end

    test "is not one where the number says when, or is in a name" do
      for source <- [
            "dinner at 8 at $50",
            "dinner for 2 at 8 at $50",
            "room 5 at $100",
            "iPhone 15 case at $20",
            "8 hours at $20",
            "3 apples at $2/person"
          ] do
        assert {:unexpected, _word} = answer(source), source
      end
    end

    test "leaves a line reference alone at the start of a line" do
      assert answer("5\n6\n@2", :ja) == "6"
    end
  end

  describe "at" do
    test "is refused where the rate is of something else" do
      assert {:unsupported_operation, :at, _weight, _speed} = answer("5 kg at 10 km/h")
      assert %Localize.UnitConversionError{} = answer("8 hours at $20/kg")
    end

    test "divides a distance by a speed" do
      assert answer("5 km at 10 km/h") == "0.5 hours"
      assert answer("100 miles at 30 mpg") == "3.333333 gallons"
    end

    test "does not ignore a name that is no rate" do
      assert {:unsupported_operation, :at, "hour", :number} = answer("home = 5\n2 hours at home")
    end

    test "is a word where there is no rate, or nothing to multiply" do
      assert answer("2 hours at work") == "2 hours"
      assert answer("lunch at $20") == "$20.00"
      assert answer("Parking at $5/hour") == "$5.00/hour"
    end

    test "still converts in the languages where it is that word" do
      assert answer("10 km a millas", :es) == "6,213712 millas"
      assert answer("10 km zu Meilen", :de) == "6,213712 Meilen"
    end
  end

  test "at is an operator to the highlighter where it multiplies" do
    assert {:keyword, "at"} in Highlight.line("8 hours at $20/hour", locale: :en)
    assert {:keyword, "at"} in Highlight.line("8 hours at wage", locale: :en, variables: ["wage"])
    refute {:keyword, "at"} in Highlight.line("8 hours at work", locale: :en)
  end

  test "a distance at a consumption is what is used" do
    assert_answers([
      {:en, "400 km at 7 l/100 km", "28 liters"},
      {:de, "400 km bei 7 l/100 km", "28 Liter"},
      {:fr, "400 km à 7 l/100 km", "28 litres"},
      {:es, "400 km a 7 l/100 km", "28 litros"},
      {:en, "60 km/h at 2 hours", :refused}
    ])
  end
end
