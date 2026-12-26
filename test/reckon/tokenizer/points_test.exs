defmodule Reckon.Tokenizer.PointsTest do
  use ExUnit.Case, async: true

  defp answer(source, locale) do
    [_ | _] = lines = Reckon.Sheet.new(source, locale: locale).lines
    line = List.last(lines)

    line.formatted || line.error
  end

  describe "a decimal point where the locale writes a comma" do
    test "is one all the same" do
      for {locale, half} <- [de: "1,5", fr: "1,5", es: "1,5", en: "1.5"] do
        assert answer("1.5", locale) == half
      end

      assert answer("2 + 1.5", :de) == "3,5"
      assert answer("5-1.5", :de) == "3,5"
      assert answer(".5", :de) == "0,5"
      assert answer("1.5 km", :de) == "1,5 Kilometer"
      assert answer("1.50 €", :de) == answer("1,50 €", :de)
      assert answer("0.125", :de) == "0,125"
      assert answer("1234.567", :es) == answer("1234,567", :es)
    end

    test "leaves a group of thousands and a date what they are" do
      assert answer("1.234", :de) == "1.234"
      assert answer("1.234,5", :de) == "1.234,5"
      assert answer("26.12.2026", :de) == "26. Dezember 2026"
    end
  end

  describe "digits and points that are no number" do
    test "are refused and not read in part" do
      for locale <- [:en, :de, :fr, :es], source <- ["1.2.3", "5 + 1.2.3", "1.2.3 km"] do
        assert answer(source, locale) == {:unexpected, "1.2.3"}, "#{source} in #{locale}"
      end

      assert answer("192.168.1.1", :en) == {:unexpected, "192.168.1.1"}
    end

    test "are refused where they could be two numbers" do
      assert answer("1.234", :fr) == {:unexpected, "1.234"}
      assert answer("1,234.56", :de) == {:unexpected, "1,234.56"}
      assert answer("26.12.", :de) == {:unexpected, "26.12"}
    end

    test "are coloured as the number they were meant for" do
      assert [{:number, "1.2.3"}] = Reckon.Highlight.line("1.2.3", locale: :en)
    end
  end
end
