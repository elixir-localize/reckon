defmodule Reckon.PlainTest do
  use ExUnit.Case, async: true

  alias Reckon.{Plain, Sheet}

  doctest Reckon.Plain

  # The no-break space and the narrow one that CLDR writes, the figure, thin
  # and ideographic spaces, and the tab of a spreadsheet.
  @spaces ["\u00A0", "\u202F", "\u2007", "\u2009", "\u3000", "\t"]

  defp answers(source, locale) do
    source
    |> Sheet.new(locale: locale, reference_datetime: ~U[2026-12-26 09:00:00Z])
    |> Map.fetch!(:lines)
    |> Enum.map(&{&1.formatted, &1.error, &1.name, &1.label, &1.tags})
  end

  describe "a line answers the same whatever spaces are in it" do
    @lines [
      {"99,00 €", :de},
      {"50 € + 1 €", :de},
      {"99,00 €/Woche", :de},
      {"1 234,50 € + 1 €", :fr},
      {"20 %", :de},
      {"3 km/hour", :en},
      {"100 celsius in fahrenheit", :en},
      {"6 pm in New York", :en},
      {"3 weeks from June 10, 2026", :en},
      {"every second Monday", :en},
      {"100 US dollars", :en},
      {"3 fluid ounces", :en},
      {"100キロメートル を マイル", :ja},
      {"Monthly rent: 18 + 2 #home // paid", :en},
      {"monthly rent = 900\nmonthly rent * 2", :en},
      {"trip from March 3, 2026\n3 nights in Tokyo\n5 nights in Kyoto", :en}
    ]

    for {source, locale} <- @lines do
      test "#{inspect(source)} in #{locale}" do
        expected = answers(unquote(source), unquote(locale))

        for space <- @spaces do
          written = String.replace(unquote(source), " ", space)

          assert answers(written, unquote(locale)) == expected, inspect(written)
        end
      end
    end
  end

  describe "an answer pasted back in" do
    test "keeps its currency and its unit" do
      for {source, locale} <- [
            {"1234,5 € + 1 €", :de},
            {"1234,5 € + 1 €", :fr},
            {"1234,5 € + 1 €", :es},
            {"25 °C", :fr},
            {"5 m / 2", :fr}
          ] do
        [{answer, nil, _name, _label, _tags}] = answers(source, locale)

        assert [{^answer, nil, _name, _label, _tags}] = answers(answer, locale)
      end
    end
  end

  # What a keyboard set to full-width characters types for a plain line.
  defp full_width(source) do
    source
    |> String.to_charlist()
    |> Enum.map(&full_width_character/1)
    |> List.to_string()
  end

  defp full_width_character(?\s) do
    0x3000
  end

  defp full_width_character(character) when character in ?!..?~ do
    character + 0xFEE0
  end

  defp full_width_character(character) do
    character
  end

  describe "a line answers the same in full-width characters" do
    @lines [
      "$2+$3",
      "2+3",
      "10-3",
      "10*2",
      "10/4",
      "2^3",
      "2**3",
      "(2+3)*4",
      "20%",
      "50+20%",
      "-$5",
      "5km+300m",
      "5 km -> mi",
      "100USD+20USD",
      "9:30",
      "9:00-17:00",
      "2026-12-26",
      "price = $5\nprice * 2",
      "3\n4\n@1+@2",
      "# note",
      "// note",
      "18 // note",
      "18 #food"
    ]

    for source <- @lines, locale <- [:en, :ja, :de] do
      test "#{inspect(source)} in #{locale}" do
        written = full_width(unquote(source))

        assert answers(written, unquote(locale)) == answers(unquote(source), unquote(locale))
      end
    end

    test "with its answer the one expected" do
      assert [{"$5.00", nil, _name, _label, _tags}] = answers("＄２＋＄３", :ja)
      assert [{"￥1,600", nil, _name, _label, _tags}] = answers("（５００円＋３００円）×２", :ja)
      assert [{"￥100", nil, _name, _label, _tags}] = answers("５００円の２０％", :ja)
    end
  end

  describe "another character for an operator" do
    test "is the operator" do
      for {source, answer} <- [
            {"10 ∕ 2", "5"},
            {"1⁄2", "0.5"},
            {"10 ➗ 2", "5"},
            {"2 ∗ 3", "6"},
            {"2 ⋅ 3", "6"},
            {"2 ✕ 3", "6"},
            {"2 ✖️ 3", "6"},
            {"2 ➕ 3", "5"},
            {"5 ➖ 3", "2"},
            {"5‑3", "2"},
            {"5 ﹣ 3", "2"},
            {"10﹪", "10%"},
            {"2026‑12‑26", "December 26, 2026"}
          ] do
        assert [{^answer, nil, _name, _label, _tags}] = answers(source, :en), source
      end
    end

    test "is a middle dot between numbers and nowhere else" do
      assert [{"6", nil, _name, _label, _tags}] = answers("2 · 3", :en)
      assert [{"24", nil, _name, _label, _tags}] = answers("2·3·4", :en)
      assert [{"45", nil, _name, _label, _tags}] = answers("étudiant·e·s 45", :fr)
      assert [{"3", nil, _name, _label, _tags}] = answers("Coffee · 3", :en)
    end

    test "is not a sign that begins a line, which is a bullet" do
      assert [{"5", nil, _name, _label, _tags}] = answers("✖ 5", :en)
      assert [{"5", nil, _name, _label, _tags}] = answers("➖ Milk 5", :en)
    end
  end

  describe "the characters CLDR reads as a sign" do
    # Each locale's own set is what its number scanner takes for a sign, so one
    # that is missing here would be read as part of a number and lost.
    test "are read as one here, in every locale of the lexicon" do
      for locale <- [:en, :de, :fr, :es, :it, :ja, :und] do
        {:ok, sets} = Localize.Locale.get(locale, [:lenient_parse])

        for {set, sign} <- [
              {sets.number["+"], "+"},
              {sets.number["_"], "-"},
              {sets.general["%"], "%"}
            ],
            [character] <- Regex.scan(~r/[^\s\\\[\]]/u, set),
            character != "–" do
          assert Plain.plain("2 #{character} 3") == "2 #{sign} 3", "#{character} in #{locale}"
        end
      end
    end
  end

  describe "a unit in one character" do
    test "is the unit" do
      for {source, answer} <- [
            {"100 ㎞", "100 kilometers"},
            {"5 ㎡", "5 square meters"},
            {"5 m²", "5 square meters"},
            {"9.8 m/s²", "9.8 meters per second squared"},
            {"25℃", "25 degrees Celsius"},
            {"3 ℓ", "3 liters"}
          ] do
        assert [{^answer, nil, _name, _label, _tags}] = answers(source, :en), source
      end

      assert answers("5 ﾒｰﾄﾙ", :ja) == answers("5 メートル", :ja)
      assert [{"摂氏 25 度", nil, _name, _label, _tags}] = answers("25°C", :ja)
      assert [{"華氏 212 度", nil, _name, _label, _tags}] = answers("100℃を℉で", :ja)
    end

    test "and a raised digit is a power" do
      assert [{"9", nil, _name, _label, _tags}] = answers("3²", :en)
      assert [{"0.001", nil, _name, _label, _tags}] = answers("10⁻³", :en)
      assert [_declared, {"9", nil, _name, _label, _tags}] = answers("x = 3\nx²", :en)
    end
  end

  describe "punctuation and prose" do
    test "keep the characters they were written with" do
      for text <- ["昼食，12", "昼食：12", "合計！500円", "何？", "９～１７", "Ｔシャツ", "Ｂ定食"] do
        assert Plain.plain(text) =~ ~r/[，：！？～ＴＢ]/u, text
      end

      assert [{"￥3,000", nil, _name, _label, _tags}] = answers("Ｔシャツ 3000円", :ja)
    end

    test "end a label with a full-width colon, whatever is in it" do
      assert [{"￥500", nil, _name, "第3回", _tags}] = answers("第3回：500円", :ja)
      assert [{"5:30\u202FPM", nil, _name, "Start", _tags}] = answers("Start：１７：３０", :en)
      assert [{"9:30 AM", nil, _name, nil, _tags}] = answers("９：３０", :en)
    end

    test "end a time without being part of it" do
      for written <- ["5pm？", "5pm！", "5pm。", "「5pm」", "5pm， call Bob"] do
        assert [{"5:00\u202FPM", nil, _name, _label, _tags}] = answers(written, :en), written
      end
    end

    test "are plain between two digits" do
      assert Plain.plain("２０２６．１２．２６") == "2026.12.26"
      assert Plain.plain("１，２３４") == "1,234"
      assert Plain.plain("Ｊｕｎｅ　１５，　２０２６") == "June 15, 2026"
    end

    test "do not take the letters of a unit after its number" do
      assert Plain.plain("１００ｋｍ以上") == "100km以上"
    end
  end

  describe "replaced/1" do
    test "accounts for every byte that plain/1 takes away" do
      for text <- [
            "＄２＋＄３",
            "５ｋｍ",
            "2 ✖️ 3",
            "99,00\u00A0€",
            "19 + 22",
            "９：３０　ＧＭＴ",
            "5 ㎡",
            "10⁻³",
            "㍑",
            "ﾋﾞｰﾙ"
          ] do
        lost =
          text
          |> Plain.replaced()
          |> Enum.map(fn {_start, written, plain} -> written - plain end)
          |> Enum.sum()

        assert byte_size(Plain.plain(text)) + lost == byte_size(text), text
      end
    end
  end

  describe "plain/1" do
    test "leaves the lines of a text apart" do
      assert Plain.plain("a\u00A0b\nc\td") == "a b\nc d"
    end

    test "leaves a text with no other space as it is" do
      assert Plain.plain("19 + 22 é日") == "19 + 22 é日"
      assert Plain.plain("") == ""
    end
  end

  describe "an arrow to the right" do
    test "converts as -> does, on every sheet" do
      for {source, locale, expected} <- [
            {"5 km → miles", :en, "3.106856 miles"},
            {"5km→miles", :en, "3.106856 miles"},
            {"5 km ⇒ miles", :en, "3.106856 miles"},
            {"5 km ➡️ miles", :en, "3.106856 miles"},
            {"9am → 5pm", :en, "8 hours"},
            {"100 km → Meilen", :de, "62,137119 Meilen"},
            {"5 km → millas", :es, "3,106856 millas"},
            {"5 km → マイル", :ja, "3.106856 マイル"},
            {"→ $5", :en, "$5.00"},
            {"lunch → $20", :en, "$20.00"}
          ] do
        assert Reckon.calculate(source, locale: locale) == {:ok, expected}, source
      end

      assert Reckon.calculate("100 EUR → USD", locale: :en) ==
               Reckon.calculate("100 EUR -> USD", locale: :en)

      assert {:error, {:unknown_target, "foo", nil}} =
               Reckon.calculate("100 EUR → foo", locale: :en)
    end

    test "is highlighted as it is written" do
      assert {:keyword, "→"} in Reckon.Highlight.line("5 km → miles", locale: :en)
    end
  end
end
