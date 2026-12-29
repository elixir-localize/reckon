defmodule Reckon.CurrencyTest do
  use ExUnit.Case, async: true

  import Reckon.Tags

  alias Reckon.{Currency, Sheet}

  defp line(source, locale) do
    source
    |> Sheet.new(locale: locale)
    |> Map.fetch!(:lines)
    |> List.last()
  end

  defp answer(source, locale) do
    line(source, locale).formatted
  end

  describe "a second dollar" do
    test "is not written as the sheet's own" do
      for locale <- ["en-CA", "en-u-cu-aud", "en-US-u-cu-cad"] do
        written = answer("10 USD", locale)

        assert written == "US$10.00"
        assert answer(written, locale) == written
        assert answer("$10", locale) != written
      end
    end

    test "is written the same way in a rate" do
      assert answer("10 USD/day", "en-CA") == "US$10.00/day"
    end

    test "keeps its plain sign where nothing else is a dollar" do
      assert answer("10 USD", :en) == "$10.00"
      assert answer("10 USD", :ja) == "$10.00"
      assert answer("10 USD", "de-AT") == answer("$10", "de-AT")
    end
  end

  describe "a code that is also a unit" do
    test "is money before its amount" do
      for locale <- [:en, :de, :fr, :es, :it, :ja], code <- ["KGS", "CUP"] do
        assert {:ok, [token]} = Reckon.Tokenizer.tokenize("#{code} 12", locale: tag(locale))
        assert token.kind == :money
      end
    end

    test "is the peso after its amount, and the kilogram" do
      for locale <- [:en, :de, :fr, :es, :it, :ja] do
        assert %Money{currency: :CUP} = line("12 CUP", locale).value
        assert %Localize.Unit{name: "kilogram"} = line("12 KGS", locale).value
        assert %Localize.Unit{name: "kilogram"} = line("12 kgs", locale).value
      end
    end

    test "is the unit in small letters" do
      assert %Localize.Unit{name: "cup"} = line("12 cup", :de).value
      assert %Localize.Unit{name: "milliliter"} = line("2 cup to mL", :en).value
    end

    test "is money where it is converted to or from money" do
      assert line("12 KGS in EUR", :en).error == {:no_exchange_rate, :KGS, :EUR}
      assert line("12 KGS in euros", :en).error == {:no_exchange_rate, :KGS, :EUR}
      assert line("100 EUR en KGS", :fr).error == {:no_exchange_rate, :EUR, :KGS}
      assert line("100 EUR in CUP", :de).error == {:no_exchange_rate, :EUR, :CUP}
    end

    test "is the unit where it is converted to or from one" do
      assert answer("10 KGS in g", :en) == answer("10 kg in g", :en)
      assert answer("5 lb in KGS", :de) == answer("5 lb in kg", :de)
      assert answer("500 mL in CUP", :de) == answer("500 mL in cup", :de)
    end

    test "after a number does not take the number that follows" do
      assert is_nil(answer("12 KGS 3", :en))
    end
  end

  describe "write/2" do
    test "writes the som before its amount, in the locale's own digits" do
      assert {:ok, written} = Currency.write(Money.new(:KGS, "1234.5"), tag(:de))
      assert written =~ ~r/^KGS\s1\.234,50$/u
    end
  end
end
