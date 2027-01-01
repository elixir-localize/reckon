defmodule Reckon.HighlightTest do
  use ExUnit.Case, async: true

  alias Reckon.Highlight

  doctest Reckon.Highlight

  defp classes(source, options \\ []) do
    source
    |> Highlight.line(Keyword.put_new(options, :locale, :en))
    |> Enum.reject(fn {class, _text} -> is_nil(class) end)
  end

  describe "the line is reproduced exactly" do
    # The coloured layer sits behind a transparent textarea. A byte lost or
    # added anywhere shifts the text out from under the cursor, so this is the
    # invariant the whole feature rests on.
    @sources [
      "19 + 22",
      "  leading and trailing   ",
      "# Trip",
      "// a note",
      "Breakfast: $19 + 22 EUR // paid cash",
      "monthly rent = 1.900,50",
      "@1 + 20% of 3rd",
      "9am to 5pm New York",
      "100 km in miles",
      "1,2345 kilomètres",
      "100キロメートルをマイルで",
      "",
      "     ",
      "99,00\u00A0€ + 1\u202F234,50\u00A0€ // im\u00A0Mai",
      "Miete\u00A0Mai\u2009=\u20095\u3000km #reise",
      "3\tkm",
      "!!! ??? ///"
    ]

    test "every segment list concatenates back to its source" do
      for source <- @sources, locale <- [:en, :de, :fr, :it, :ja] do
        rebuilt =
          source
          |> Highlight.line(locale: locale)
          |> Enum.map_join("", fn {_class, text} -> text end)

        assert rebuilt == source, "#{inspect(source)} in #{locale} became #{inspect(rebuilt)}"
      end
    end

    test "a whole sheet reproduces line for line" do
      source = Enum.join(@sources, "\n")

      rebuilt =
        source
        |> Highlight.lines(locale: :en)
        |> Enum.map_join("\n", fn segments ->
          Enum.map_join(segments, "", fn {_class, text} -> text end)
        end)

      assert rebuilt == source
    end
  end

  describe "a space that is not the one on the keyboard" do
    test "leaves the words around it the colours they have" do
      for space <- ["\u00A0", "\u202F", "\u3000", "\t"] do
        source = "3 km in miles + 2"
        written = String.replace(source, " ", space)

        assert classes(written) == classes(source)
      end
    end
  end

  describe "a line in full-width characters" do
    test "is reproduced, with the colours of the plain one" do
      for {source, plain} <- [
            {"＄２＋＄３", "$2+$3"},
            {"５ｋｍ－３００ｍ", "5km-300m"},
            {"＃　食費", "# 食費"},
            {"価格＝５００", "価格=500"},
            {"2 ✖️ 3", "2 * 3"}
          ] do
        segments = Highlight.line(source, locale: :ja)
        classes = Enum.map(segments, &elem(&1, 0))

        assert Enum.map_join(segments, &elem(&1, 1)) == source
        assert classes == plain |> Highlight.line(locale: :ja) |> Enum.map(&elem(&1, 0)), source
      end
    end
  end

  describe "what cannot be coloured" do
    test "a line too long to read is one plain segment" do
      line = String.duplicate("2 + ", 200) <> "2"

      assert Highlight.line(line, locale: :en) == [{nil, line}]
    end

    test "bytes that are not text come back as the replacement character" do
      assert [{:number, "2"} | _rest] = segments = Highlight.line(<<"2 + 2 ", 0xFF>>, locale: :en)
      assert Enum.map_join(segments, fn {_class, text} -> text end) == "2 + 2 \uFFFD"

      assert [[_ | _], [_ | _]] = Highlight.lines(<<0xFF, "\n2 + 2">>, locale: :en)
    end

    test "what is not text has no segments" do
      for source <- [nil, 7, :sum] do
        assert Highlight.line(source, locale: :en) == []
        assert Highlight.lines(source, locale: :en) == []
      end
    end

    test "an option that cannot be read is given its default" do
      plain = Highlight.line("2 + 2", locale: :en)

      for options <- [
            [variables: nil],
            [variables: 7],
            [mark_authored: nil],
            [mark_authored: "yes"]
          ] do
        assert Highlight.line("2 + 2", [locale: :en] ++ options) == plain
      end

      assert Highlight.line("2 + 2", nil) == plain
      assert Highlight.lines("2 + 2", 7) == [plain]
    end
  end

  describe "what gets a colour" do
    test "token kinds come straight from the engine" do
      assert classes("19 + 22 kg") == [
               {:number, "19"},
               {:operator, "+"},
               {:number, "22"},
               {:unit, "kg"}
             ]
    end

    test "a heading and a comment are whole-line decisions" do
      assert classes("# Trip") == [{:heading, "# Trip"}]
      assert classes("// a note") == [{:comment, "// a note"}]
    end

    test "a comment's contents are never coloured as arithmetic" do
      # The engine deliberately ignored this text. Colouring `19 + 22` inside
      # it would claim otherwise.
      assert classes("hotel // 19 + 22") == [{:word, "hotel"}, {:comment, "// 19 + 22"}]
    end

    test "a label is dimmed rather than tokenized" do
      assert [{:label, "Breakfast: "} | rest] = classes("Breakfast: 19 + 22")
      assert {:number, "19"} in rest
    end
  end

  describe "variables" do
    test "a bound name is coloured and an unbound word is not" do
      assert classes("hotel * 3", variables: ["hotel"]) == [
               {:variable, "hotel"},
               {:operator, "*"},
               {:number, "3"}
             ]

      assert classes("hotel * 3") == [
               {:word, "hotel"},
               {:operator, "*"},
               {:number, "3"}
             ]
    end

    test "a phrase name is matched whole, as the parser matches it" do
      assert classes("monthly rent / 4", variables: ["monthly rent"]) == [
               {:variable, "monthly"},
               {:variable, "rent"},
               {:operator, "/"},
               {:number, "4"}
             ]

      # One word of a phrase name is not the name.
      assert classes("rent / 4", variables: ["monthly rent"]) == [
               {:word, "rent"},
               {:operator, "/"},
               {:number, "4"}
             ]
    end

    test "declare-before-use: a name colours only below its declaration" do
      [above, declaration, below] =
        Highlight.lines("hotel * 2\nhotel = 120\nhotel * 2", locale: :en)

      refute Enum.any?(above, fn {class, _text} -> class == :variable end)
      assert Enum.any?(declaration, fn {class, _text} -> class == :label end)
      assert Enum.any?(below, fn {class, _text} -> class == :variable end)
    end
  end

  describe "the colours are the engine's, not a second opinion" do
    test "`in` is coloured as whatever the engine read it as" do
      # A separate highlighter would colour all three the same. These are the
      # three different readings the parser actually takes.
      assert {:keyword, "in"} in classes("100 km in miles")
      assert {:keyword, "in"} in classes("12 ft + 3 in")
    end

    test "a locale change recolours the same characters" do
      # `1.234,5` is one number in German and a number, a stray comma and
      # another number in English. The colours say so.
      assert classes("1.234,5", locale: :de) == [{:number, "1.234,5"}]

      assert classes("1.234,5", locale: :en) == [
               {:number, "1.234"},
               {:operator, ","},
               {:number, "5"}
             ]
    end
  end

  describe "a name where it is bound" do
    # `classes/2` above works a single line; these need the sheet, because a
    # name only counts as bound from the line below its declaration.
    defp bound_classes(source) do
      source
      |> Highlight.lines(locale: :en)
      |> Enum.map(fn segments -> Enum.map(segments, &elem(&1, 0)) end)
    end

    test "the definition is marked, not dimmed like a label" do
      # It was sharing the muted `:label` class, which made the most useful
      # thing on the line the least visible one.
      [declaration, _use] = bound_classes("VAT = 10%\nVAT on $300")

      assert :definition in declaration
    end

    test "a multi-word name is covered whole" do
      assert [[:definition, :label, :number]] = bound_classes("monthly  rent = 550")
    end

    test "a label is still a label" do
      [segments] = bound_classes("Breakfast: 19 + 22")

      assert :label in segments
      refute :definition in segments
    end

    test "and a declared name colours as the variable the engine reads" do
      # The parser resolves a declared name over the unit dictionary, so the
      # colours have to say the same thing.
      [_declaration, use] = bound_classes("week = 5\nweek * 2")

      assert :variable in use
      refute :unit in use
    end

    test "while an undeclared one is still a unit" do
      [segments] = bound_classes("3 weeks")

      assert :unit in segments
    end
  end

  describe "a city that several places have" do
    test "is coloured where the reader's time zone says which is meant" do
      for {line, locale, zone, coloured} <- [
            {"puesta de sol en Valencia", "es", "Europe/Madrid", {:zone, "Valencia"}},
            {"sunset in Birmingham", "en", "Europe/London", {:zone, "Birmingham"}},
            {"18:00 Córdoba en Chicago", "es", "Europe/Madrid", {:temporal, "18:00 Córdoba"}}
          ] do
        assert coloured in Highlight.line(line, locale: locale, zone: zone)
        assert [segments] = Highlight.lines(line, locale: locale, zone: zone)
        assert coloured in segments
        refute coloured in Highlight.line(line, locale: locale)
      end
    end

    test "is plain where the zone does not say, or is none" do
      for zone <- [nil, "Etc/UTC", "Nowhere/Atlantis", "", 7, :zone] do
        assert {:word, "Valencia"} in Highlight.line("puesta de sol en Valencia",
                 locale: "es",
                 zone: zone
               )
      end
    end
  end

  describe "the city of a stop of a trip" do
    test "is coloured in every language" do
      for {line, locale, city} <- [
            {"3 nights in Kyoto", "en", "Kyoto"},
            {"3 nights in kyoto", "en", "kyoto"},
            {"5 days in New Orleans", "en", "New Orleans"},
            {"3 nights in San Jose, California", "en", "San Jose, California"},
            {"3 days in Reading", "en", "Reading"},
            {"Kyoto 3 nights", "en", "Kyoto"},
            {"3 Nächte in Frankfurt am Main", "de", "Frankfurt am Main"},
            {"3 nuits à Marseille", "fr", "Marseille"},
            {"3 noches en Sevilla", "es", "Sevilla"},
            {"5 notti a Kyoto", "it", "Kyoto"},
            {"京都に3泊", "ja", "京都"},
            {"京都 3泊", "ja", "京都"}
          ] do
        segments = Highlight.line(line, locale: locale, zone: "Europe/London")

        assert {:zone, city} in segments, line
        assert Enum.map_join(segments, &elem(&1, 1)) == line
      end
    end

    test "is plain where it is no city, or could be several" do
      for {line, zone} <- [
            {"3 days in reading", "Europe/London"},
            {"3 nights in peace", "Europe/London"},
            {"Reading 3 days", "Europe/London"},
            {"coffee 3 days", "Europe/London"},
            {"3 nights in Nice restaurant", "Europe/London"},
            {"3 nights in Birmingham", nil}
          ] do
        segments = Highlight.line(line, locale: "en", zone: zone)

        refute List.keymember?(segments, :zone, 0), line
        assert Enum.map_join(segments, &elem(&1, 1)) == line
      end
    end

    test "is a name of the sheet where the sheet declares it" do
      assert {:variable, "Kyoto"} in Highlight.line("3 nights in Kyoto",
               locale: "en",
               variables: ["Kyoto"]
             )
    end
  end
end
