defmodule Reckon.Tokenizer.ScalesTest do
  use ExUnit.Case, async: true

  import Reckon.Tags

  alias Reckon.{Highlight, Lexicon, Sheet, Tokenizer}

  defp line(source, locale) do
    source
    |> Sheet.new(locale: locale)
    |> Map.fetch!(:lines)
    |> List.last()
  end

  defp value(source, locale) do
    line(source, locale).value
  end

  describe "a scale in words" do
    test "is part of the number, in each language" do
      for {source, locale, number} <- [
            {"2 million", :en, 2_000_000},
            {"1.1 million", :en, 1_100_000},
            {"2 hundred", :en, 200},
            {"2 dozen", :en, 24},
            {"3 crore", :en, 30_000_000},
            {"-2 million", :en, -2_000_000},
            {"2 Mio.", :de, 2_000_000},
            {"3 Milliarden", :de, 3_000_000_000},
            {"2 Billionen", :de, 2_000_000_000_000},
            {"2 milliards", :fr, 2_000_000_000},
            {"2 millones", :es, 2_000_000},
            {"2 mil", :es, 2000},
            {"200万", :ja, 2_000_000},
            {"200万人", :ja, 2_000_000}
          ] do
        assert value(source, locale) == number, source
      end
    end

    test "multiplies the smaller ones before it and adds what is after" do
      for {source, locale, number} <- [
            {"5 thousand million", :en, 5_000_000_000},
            {"2 hundred thousand", :en, 200_000},
            {"2 million 500 thousand", :en, 2_500_000},
            {"3 mil millones", :es, 3_000_000_000},
            {"2万5千", :ja, 25_000},
            {"1万5000", :ja, 15_000},
            {"3千5百万", :ja, 35_000_000},
            {"1億2千万", :ja, 120_000_000}
          ] do
        assert value(source, locale) == number, source
      end
    end

    test "is read before a currency and a unit" do
      for {source, locale, money} <- [
            {"2 million dollars", :en, Money.new(:USD, 2_000_000)},
            {"$2 million", :en, Money.new(:USD, 2_000_000)},
            {"USD 2 million", :en, Money.new(:USD, 2_000_000)},
            {"2 Mio. €", :de, Money.new(:EUR, 2_000_000)},
            {"2 millions d'euros", :fr, Money.new(:EUR, 2_000_000)},
            {"2 millions de dollars", :fr, Money.new(:USD, 2_000_000)},
            {"3 mil millones de euros", :es, Money.new(:EUR, 3_000_000_000)},
            {"3千円", :ja, Money.new(:JPY, 3000)},
            {"100万ユーロ", :ja, Money.new(:EUR, 1_000_000)}
          ] do
        assert value(source, locale) == money, source
      end

      assert line("2 million km", :en).formatted == "2,000,000 kilometers"
      assert line("$1.2 billion + $300 million", :en).formatted == "$1,500,000,000.00"
    end

    test "is a word without a number" do
      assert Reckon.calculate("million", locale: :en) == {:error, :no_expression}
      assert value("million = 5\n2 * million", :en) == 10
    end

    test "is not a distance or a coin" do
      assert %Localize.Unit{name: "mile"} = value("2 miles", :es)
      assert value("5 cents", :fr) == 5
    end
  end

  describe "a letter against its number" do
    test "is a scale" do
      assert value("2k", :en) == 2000
      assert value("2k EUR", :en) == Money.new(:EUR, 2000)
      assert value("2 k€", :de) == Money.new(:EUR, 2000)
      assert value("2 M€", :fr) == Money.new(:EUR, 2_000_000)
    end

    test "is one in money alone where it is a unit" do
      assert value("$2M", :en) == Money.new(:USD, 2_000_000)
      assert value("$3bn", :en) == Money.new(:USD, 3_000_000_000)
      assert %Localize.Unit{name: "meter"} = value("2m", :en)
      assert %Localize.Unit{name: "kelvin"} = value("5K", :en)
    end

    test "is the sheet's own name where it has one" do
      assert value("k = 3\n2k", :en) == 6

      assert {:variable, "k"} in Highlight.line("2k", variables: ["k"], locale: :en)
    end
  end

  test "a scaled number is one token over what was written" do
    {:ok, [token]} = Tokenizer.tokenize("2 million 500 thousand", locale: tag(:en))
    assert {token.kind, token.start, token.length} == {:number, 0, 22}

    {:ok, tokens} = Tokenizer.tokenize("2万5千円", locale: tag(:ja))
    assert [%{kind: :money, start: 0, length: 11}] = tokens
  end

  test "each scale is CLDR's word for that power of ten" do
    for {locale, power} <- [{:en, 6}, {:en, 9}, {:de, 6}, {:de, 9}, {:de, 12}, {:fr, 9}, {:ja, 8}] do
      number = 2 * Integer.pow(10, power)

      {:ok, written} =
        Localize.Number.to_string(number, format: :decimal_long, locale: tag(locale))

      [_digits, word] = Regex.run(~r/^2\s*(\p{L}+)$/u, written)

      assert Lexicon.scale(word, tag(locale)) == {:ok, Integer.pow(10, power)}, written
    end
  end
end
