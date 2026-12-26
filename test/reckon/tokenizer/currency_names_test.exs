defmodule Reckon.Tokenizer.CurrencyNamesTest do
  use ExUnit.Case, async: true

  alias Reckon.Sheet

  defp line(source, locale) do
    source
    |> Sheet.new(locale: locale)
    |> Map.fetch!(:lines)
    |> List.last()
  end

  defp value(source, locale) do
    line(source, locale).value
  end

  describe "a currency's name after an amount" do
    test "is money in each language" do
      for {source, locale, code} <- [
            {"2 euros", :en, :EUR},
            {"2 dollars", :en, :USD},
            {"2 New Zealand dollars", :en, :NZD},
            {"2 US dollars", :en, :USD},
            {"2 Indian rupees", :en, :INR},
            {"2 pounds sterling", :en, :GBP},
            {"2 South Korean won", :en, :KRW},
            {"2 Euro", :de, :EUR},
            {"2 Euros", :de, :EUR},
            {"2 Dollars", :de, :USD},
            {"2 US-Dollar", :de, :USD},
            {"2 US Dollar", :de, :USD},
            {"2 australische Dollar", :de, :AUD},
            {"2 Schweizer Franken", :de, :CHF},
            {"2 euros", :fr, :EUR},
            {"2 dollars américains", :fr, :USD},
            {"2 livres sterling", :fr, :GBP},
            {"2 euros", :es, :EUR},
            {"2 dolares", :es, :USD},
            {"2 pesos mexicanos", :es, :MXN},
            {"2ユーロ", :ja, :EUR},
            {"2円", :ja, :JPY},
            {"2韓国ウォン", :ja, :KRW}
          ] do
        assert value(source, locale) == Money.new(code, 2), "#{source} in #{locale}"
      end
    end

    test "is the reader's own currency where theirs has the name" do
      assert value("2 dollars", "en-AU") == Money.new(:AUD, 2)
      assert value("2 US dollars", "en-AU") == Money.new(:USD, 2)
      assert value("2 rupees", "en-PK") == Money.new(:PKR, 2)
    end

    test "is money in a sum, a percentage and a rate" do
      assert value("2 Euro + 3 Euro", :de) == Money.new(:EUR, 5)
      assert value("2 Euro + 3 €", :de) == Money.new(:EUR, 5)
      assert value("20% of 50 dollars", :en) == Money.new(:USD, "10.0")
      assert line("25 dollars/hour", :en).formatted == "$25.00/hour"
      assert line("25 dollars per hour * 8 hours", :en).formatted == "$200.00"
    end

    test "is what a conversion is from" do
      assert line("100 dollars in euros", :en).error == {:no_exchange_rate, :USD, :EUR}
      assert line("100 Euro in Dollar", :de).error == {:no_exchange_rate, :EUR, :USD}
    end

    test "leaves an amount to the symbol before it" do
      assert value("$5 dollars", :en) == Money.new(:USD, 5)
    end

    test "is one token, over the text it was written in" do
      assert {:ok, [token]} =
               Reckon.Tokenizer.tokenize("5 New Zealand dollars", locale: :en)

      assert {token.kind, token.start, token.length} == {:money, 0, 21}
    end
  end

  describe "a word that is a currency's name and something else" do
    test "is not money after an amount" do
      for {source, locale, number} <- [
            {"5 gold rings", :en, 5},
            {"3 silver spoons", :en, 3},
            {"3 won games", :en, 3},
            {"5 sterling silver rings", :en, 5},
            {"5 or 6", :fr, 5},
            {"3 plata", :es, 3},
            {"2 francs", :en, 2}
          ] do
        assert value(source, locale) == number, source
      end
    end

    test "is still what to convert to" do
      assert line("100 USD in won", :en).error == {:no_exchange_rate, :USD, :KRW}
    end
  end

  describe "a pound" do
    test "is a weight" do
      for {source, locale} <- [{"2 pounds", :en}, {"2 pounds", "en-GB"}, {"2 Pfund Mehl", :de}] do
        assert %Localize.Unit{name: "pound"} = value(source, locale)
      end

      assert line("2 pounds in kg", :en).formatted == "0.907185 kilograms"
    end

    test "is a weight where a price is multiplied by it" do
      assert line("£5/kg * 2 pounds", :en).formatted == "£4.54"
    end

    test "is money in a sum of money" do
      assert value("2 pounds + £3", :en) == Money.new(:GBP, 5)
      assert value("£3 + 2 pounds", :en) == Money.new(:GBP, 5)
    end

    test "is money where it is converted to a currency" do
      for {source, locale} <- [
            {"2 pounds in euros", :en},
            {"2 pounds + 3 pounds in euros", :en},
            {"2 Pfund in Euro", :de},
            {"2 livres en euros", :fr}
          ] do
        assert line(source, locale).error == {:no_exchange_rate, :GBP, :EUR}, source
      end
    end

    test "is never money by its abbreviation" do
      assert line("2 lb in euros", :en).error == {:cannot_convert, "pound", {:currency, :EUR}}
    end
  end
end
