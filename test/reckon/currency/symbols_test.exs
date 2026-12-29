defmodule Reckon.Currency.SymbolsTest do
  use ExUnit.Case, async: true

  import Reckon.Tags

  alias Reckon.Currency.Symbols
  alias Reckon.Sheet

  doctest Reckon.Currency.Symbols

  @locales [:en, :"en-AU", :"en-GB", :de, :fr, :es, :it, :ja]

  # The Seychellois rupee shares its `Rs` with four others where it is nobody's
  # own, and `XXX` is no currency.
  @not_read_back [:SCR, :XXX]

  defp answer(line, locale) do
    [line] = Sheet.new(line, locale: locale).lines

    line.formatted
  end

  describe "an answer in money" do
    for locale <- @locales do
      test "is read back as the same money in #{locale}" do
        {:ok, currencies} =
          Localize.Currency.currencies_for_locale(unquote(locale), only: :current)

        for code <- Map.keys(currencies), code not in @not_read_back do
          for line <- ["#{code} 1234", "#{code} 7 - #{code} 9", "#{code} 7/day"] do
            written = answer(line, unquote(locale))

            assert is_binary(written), "#{line} has no answer"
            assert {written, answer(written, unquote(locale))} == {written, written}
          end
        end
      end
    end
  end

  describe "a symbol with letters in it" do
    test "is read with the amount on either side" do
      assert answer("22,00 $US * 2", :fr) == answer("USD 44", :fr)
      assert answer("$US 22,00 * 2", :fr) == answer("USD 44", :fr)
      assert answer("JP¥330 * 2", :"en-GB") == "JP¥660"
    end

    test "is a conversion target" do
      assert {:ok, tokens} = Reckon.Tokenizer.tokenize("100 £GB en $US", locale: tag(:fr))
      assert [:money, :keyword, :currency] = Enum.map(tokens, & &1.kind)
      assert List.last(tokens).value == :USD
    end

    test "is read in a rate" do
      assert answer("3 $US/jour * 4 jours", :fr) == answer("USD 12", :fr)
    end

    test "is one symbol where the segmenter splits it" do
      assert answer("HK$12 * 2", :ja) == "HK$24.00"
      assert answer("US$330.00", :ja) == "$330.00"
    end

    test "is highlighted as it was written" do
      line = "22,00 $US"
      [segments] = Reckon.Highlight.lines(line, locale: :fr)

      assert Enum.map_join(segments, &elem(&1, 1)) == line
    end
  end

  describe "a symbol of letters alone" do
    test "is money beside an amount" do
      assert answer("FCFA 100 * 2", :en) == answer("XAF 200", :en)
      assert answer("100 F CFA + 5 F CFA", :fr) == answer("XOF 105", :fr)
      assert answer("12元", :ja) == answer("CNY 12", :ja)
    end

    test "is a conversion target after the word for one" do
      for target <- ["FCFA", "F CFA"] do
        assert {:ok, tokens} = Reckon.Tokenizer.tokenize("100 USD in #{target}", locale: tag(:en))
        assert List.last(tokens).kind == :currency
      end
    end

    test "is a word anywhere else" do
      assert {:ok, tokens} = Reckon.Tokenizer.tokenize("元の値段 5", locale: tag(:ja))
      refute Enum.any?(tokens, &(&1.kind in [:currency, :money]))

      [_declared, doubled] = Sheet.new("FCFA = 5\nFCFA * 2", locale: :en).lines
      assert doubled.formatted == "10"
    end

    test "is not guessed at when several currencies share it" do
      assert Symbols.resolve("Rs", tag(:"en-AU")) == :error
      assert answer("Rs 100", :"en-AU") == "100"
    end
  end

  describe "a unit" do
    test "is not taken for the first letter of a symbol" do
      assert answer("12 F", :fr) == "12\u00A0degrés Fahrenheit"
      assert answer("12 F * 2 volts", :en) =~ "farad"
    end
  end

  describe "resolve/2" do
    test "reads a full-width symbol as the plain one" do
      assert Symbols.resolve("￥", tag(:ja)) == {:ok, :JPY}
      assert Symbols.resolve("＄", tag(:ja)) == {:ok, :USD}
    end

    test "reads CLDR's symbol for no language in every locale" do
      for locale <- @locales do
        assert Symbols.resolve("CN¥", tag(locale)) == {:ok, :CNY}
      end
    end

    test "answers text that is no symbol with an error" do
      for text <- ["", " ", "¤", "breakfast", <<0xFF>>, String.duplicate("$", 5000)] do
        assert Symbols.resolve(text, tag(:en)) == :error
      end
    end
  end
end
