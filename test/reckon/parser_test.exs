defmodule Reckon.ParserTest do
  use ExUnit.Case, async: true

  import Reckon.Tags

  alias Reckon.{Parser, Tokenizer}

  # The words for a share of something, for one left out and for one put on it.
  @shares %{
    en: [{"10% of 200", 20}, {"10% off 200", 180}, {"10% on 200", 220}, {"half of 200", 100}],
    de: [
      {"10 % von 200", 20},
      {"10 % Rabatt auf 200", 180},
      {"10 % auf 200", 220},
      {"die Hälfte von 200", 100}
    ],
    fr: [{"10 % de 200", 20}, {"10 % de remise sur 200", 180}, {"la moitié de 200", 100}],
    es: [{"10 % de 200", 20}, {"10 % de descuento en 200", 180}, {"la mitad de 200", 100}],
    it: [{"10% di 200", 20}, {"10% di sconto su 200", 180}, {"la metà di 200", 100}],
    ja: [{"200の10%", 20}, {"200の10%引き", 180}, {"200の半分", 100}]
  }

  doctest Reckon.Parser

  defp parse(input, options \\ []) do
    locale = tag(Keyword.get(options, :locale, :en))
    {:ok, tokens} = Tokenizer.tokenize(input, locale: locale)

    Parser.parse(tokens, variables: Keyword.get(options, :variables, []), locale: locale)
  end

  describe "precedence" do
    test "multiplication binds tighter than addition" do
      assert parse("2 + 3 * 4") ==
               {:ok, {:add, {:number, 2}, {:mul, {:number, 3}, {:number, 4}}}}
    end

    test "parentheses override precedence" do
      assert parse("(2 + 3) * 4") ==
               {:ok, {:mul, {:add, {:number, 2}, {:number, 3}}, {:number, 4}}}
    end

    test "exponentiation is right associative" do
      assert parse("2 ^ 3 ^ 2") ==
               {:ok, {:pow, {:number, 2}, {:pow, {:number, 3}, {:number, 2}}}}
    end

    test "juxtaposition binds tighter than explicit division, as in GNU units" do
      assert parse("kg m / s") ==
               {:ok, {:div, {:mul, {:unit, "kilogram"}, {:unit, "meter"}}, {:unit, "second"}}}
    end

    test "conversion binds loosest, so the whole expression converts" do
      assert parse("2 + 3 m to ft") ==
               {:ok, {:convert, {:add, {:number, 2}, {:quantity, 3, "meter"}}, {:unit, "foot"}}}
    end
  end

  describe "operands" do
    # Inside an expression, where it is the operand of a conversion or a
    # multiplication. `{:unit, name}` means one of that unit, which is what
    # makes `metres to feet` answer the factor rather than refusing for want
    # of a quantity.
    test "a unit is an ordinary operand meaning one of that unit" do
      assert parse("metres to feet") == {:ok, {:convert, {:unit, "meter"}, {:unit, "foot"}}}
      assert parse("m/s") == {:ok, {:div, {:unit, "meter"}, {:unit, "second"}}}
    end

    # But not as a whole line. The implicit one answered for any word that
    # happens to name a unit, so `week` answered "1 week" and `next week`
    # "1 week" — the word in front being prose the parser steps over. Nobody
    # asks a calculator what one week is, so it refuses as prose does.
    test "but a unit alone is no expression" do
      assert parse("meter") == {:error, :no_expression}
      assert parse("week") == {:error, :no_expression}
    end

    test "a quantity is a number of a unit" do
      assert parse("3 meters") == {:ok, {:quantity, 3, "meter"}}
    end

    test "unary minus" do
      assert parse("-5") == {:ok, {:number, -5}}
      assert parse("-(2 + 3)") == {:ok, {:neg, {:add, {:number, 2}, {:number, 3}}}}
    end

    test "a compound unit target parses as division" do
      assert parse("60 mph to km/h") ==
               {:ok,
                {:convert, {:quantity, 60, "mile-per-hour"},
                 {:div, {:unit, "kilometer"}, {:unit, "hour"}}}}
    end
  end

  describe "the two readings of 'in'" do
    test "reads as conversion when a target follows" do
      assert parse("3 m in ft") ==
               {:ok, {:convert, {:quantity, 3, "meter"}, {:unit, "foot"}}}
    end

    test "reads as inches when nothing follows" do
      assert parse("3 in") == {:ok, {:quantity, 3, "inch"}}
    end

    test "reads as inches mid-expression when no operand follows it" do
      assert parse("12 ft + 3 in") ==
               {:ok, {:add, {:quantity, 12, "foot"}, {:quantity, 3, "inch"}}}
    end
  end

  describe "`in` between two units" do
    defp answer_in(source, locale) do
      [_ | _] = lines = Reckon.Sheet.new(source, locale: locale).lines
      line = List.last(lines)

      line.formatted || line.error
    end

    test "converts on every sheet, as the units are English on every sheet" do
      for locale <- [:en, :de, :fr, :es, :it, :ja] do
        assert {locale, answer_in("5 km in m", locale)} == {locale, answer_in("5000 m", locale)}

        assert {locale, answer_in("25 celsius in fahrenheit", locale)} ==
                 {locale, answer_in("77 fahrenheit", locale)}
      end
    end

    test "is an inch right after a number" do
      for locale <- [:en, :de, :fr, :es, :it, :ja] do
        inches = answer_in("5 inch", locale)

        assert {locale, answer_in("5 in", locale)} == {locale, inches}
        assert {locale, answer_in("3 in + 2 in", locale)} == {locale, inches}
        assert {locale, answer_in("x = 5\nx in", locale)} == {locale, inches}
      end

      assert answer_in("5 in in cm", :en) == "12.7 centimeters"
      assert answer_in("5 in to cm", :en) == "12.7 centimeters"
      assert answer_in("5 cm in in", :en) == "1.968504 inches"
    end

    test "is never an inch of something else" do
      assert answer_in("3 hours in total", :en) == "3 hours"
      assert answer_in("25 celsius in the shade", :en) == "25 degrees Celsius"
      assert answer_in("2 nights in Kyoto", :fr) == "2 nuits"
    end
  end

  describe "what follows a conversion" do
    defp converted(source, locale \\ :en) do
      line =
        source
        |> Reckon.Sheet.new(locale: locale)
        |> Map.fetch!(:lines)
        |> List.last()

      if is_binary(line.formatted) do
        String.replace(line.formatted, ["\u202F", "\u00A0"], " ")
      else
        line.error
      end
    end

    test "is done to what was converted" do
      for {source, expected} <- [
            {"10 inches in cm + 3 cm", "28.4 centimeters"},
            {"10 inches in cm - 3 cm", "22.4 centimeters"},
            {"10 inches in cm + 1 inch", "27.94 centimeters"},
            {"10 inches in cm * 2", "50.8 centimeters"},
            {"10 inches in cm / 2", "12.7 centimeters"},
            {"10 inches in cm x 2 + 1 cm", "51.8 centimeters"},
            {"10 inches in cm - 50%", "12.7 centimeters"},
            {"10 inches in cm + (3 cm + 2 cm)", "30.4 centimeters"},
            {"10 inches in cm for the desk + 3 cm", "28.4 centimeters"},
            {"5 ft in in + 3 in", "63 inches"},
            {"5 km to m + 3 m", "5,003 meters"},
            {"5 km in m + 3 m in km", "5.003 kilometers"},
            {"100 km in m / 4 hours", "25,000 meters per hour"},
            {"$10 in USD + $3", "$13.00"},
            {"$25/hour in USD/day + $3/day", "$603.00/day"}
          ] do
        assert converted(source) == expected, source
      end
    end

    test "in each language" do
      assert converted("10 Zoll in cm + 3 cm", :de) == "28,4 Zentimeter"
      assert converted("10 pouces en cm + 3 cm", :fr) == "28,4 centimètres"
      assert converted("10インチをcmで + 3cm", :ja) == "28.4 センチメートル"
    end

    test "is done where the unit is that of a variable or a line" do
      assert converted("x = 1 cm\n10 inches in x + 3 cm") == "28.4 centimeters"
      assert converted("1 cm\n10 inches in @1 * 2") == "50.8 centimeters"
    end

    test "is part of the unit where it is one" do
      assert converted("60 mph in km/h") == "96.56064 kilometers per hour"
      assert converted("60 mph in km per hour + 1 km/h") == "97.56064 kilometers per hour"
      assert converted("60 mph in km/h * 3 hours") == "289.68192 kilometers"
      assert converted("10 N in kg*m/s^2") == "10 kilogram-meters per square second"
      assert converted("$25/hour in USD/day") == "$600.00/day"
    end

    test "is part of the far end of a span" do
      assert converted("9am to 5pm + 30 minutes") == "8 hours, 30 minutes"
      assert converted("1 May 2026 to 5 May 2026 + 2 days") == "6 days"
    end

    test "is not a second unit to convert to" do
      assert converted("178 cm in ft + in") == {:unexpected, "+"}
      assert converted("178 cm in ft - in") == {:unexpected, "-"}
    end

    test "is read once, however deep the brackets are" do
      line = String.duplicate("9 m to cm + (", 30) <> "1 cm" <> String.duplicate(")", 30)

      assert converted(line) == "27,001 centimeters"
    end

    test "follows an `in` that converts nothing too" do
      assert converted("$5 in cash + $3") == "$8.00"
      assert converted("3 hours in total + 2 hours") == "5 hours"
    end
  end

  describe "an x for a times sign" do
    defp answer(source) do
      [_ | _] = lines = Reckon.Sheet.new(source, locale: :en).lines

      List.last(lines).formatted
    end

    test "multiplies the value before it by the one after" do
      assert answer("2 x 3") == "6"
      assert answer("2x3") == "6"
      assert answer("1 + 2 X 3") == "7"
      assert answer("2 x (3 + 4)") == "14"
      assert answer("2 x -3") == "-6"
      assert answer("5 m x 3 m") == "15 square meters"
      assert answer("3 nights x $120") == "$360.00"
      assert answer("2x$4") == "$8.00"
    end

    test "is prose with no value on either side" do
      assert answer("Lunch x 3") == "3"
      assert answer("iPhone X $999") == "$999.00"
      assert answer("2 x") == "2"
    end

    test "is a name on a sheet that declares it" do
      assert answer("x = 5\n2 * x") == "10"
      assert answer("size x = 5\nsize x * 2") == "10"
    end
  end

  describe "prose tolerance" do
    test "words carrying no arithmetic meaning are discarded" do
      # The `$` is not noise — it makes each amount money. Everything between
      # the amounts is.
      assert {:ok, {:add, {:money, :USD, 19}, {:money, :USD, 22}}} =
               parse("$19 for breakfast + $22 for the uber")
    end

    test "the same line without currency markers is plain arithmetic" do
      assert parse("19 for breakfast + 22 for the uber") ==
               {:ok, {:add, {:number, 19}, {:number, 22}}}
    end

    test "a sentence containing an operator word is still just a sentence" do
      # "a" is a surface form of the :per role, as in "$24 a day". It must not
      # turn an ordinary sentence into a malformed expression.
      assert parse("just a thought") == {:error, :no_expression}
    end

    test "an empty line has no expression" do
      assert parse("") == {:error, :no_expression}
    end

    test "prose with no numbers at all has no expression" do
      assert parse("thinking about the weekend") == {:error, :no_expression}
    end
  end

  describe "variables" do
    test "a bound single-word name is a reference" do
      assert parse("cost * 2", variables: ["cost"]) ==
               {:ok, {:mul, {:variable, "cost"}, {:number, 2}}}
    end

    test "a bound phrase name is a reference" do
      assert parse("monthly rent / 4", variables: ["monthly rent"]) ==
               {:ok, {:div, {:variable, "monthly rent"}, {:number, 4}}}
    end

    test "the longest bound name wins" do
      assert parse("monthly rent / 4", variables: ["rent", "monthly rent"]) ==
               {:ok, {:div, {:variable, "monthly rent"}, {:number, 4}}}
    end

    test "an unbound name is discarded as prose, which can leave the rest malformed" do
      # Nothing distinguishes an undeclared variable from an ordinary word, so
      # "cost" is dropped like any other, leaving `* 2` — not an expression.
      # Either way the line shows no answer; the difference is only in the
      # error recorded against it.
      assert {:error, {:unexpected, "*"}} = parse("cost * 2")
    end
  end

  describe "malformed input" do
    test "an operator with nothing to its right is an error, not a crash" do
      assert {:error, _reason} = parse("2 +")
    end

    test "an unclosed parenthesis is reported" do
      assert parse("(2 + 3") == {:error, :unclosed_parenthesis}
    end
  end

  describe "prose does not join what it separates" do
    defp reads(source) do
      [line] = Reckon.Sheet.new(source, locale: :en).lines

      line.formatted || line.error
    end

    test "a number inside trailing prose is part of the prose" do
      # `19 + 22 for 2 coffees` was 82 — the trailing `2` juxtaposed onto the
      # sum. Implicit multiplication means two operands written next to each
      # other, and the words in between are the evidence that they were not.
      assert reads("19 + 22 for 2 coffees") == "41"
      assert reads("19 + 22 for breakfast") == "41"
    end

    test "two bare numbers are not a product" do
      # `2 3` is not how anyone writes six, and reading it as one cost real
      # answers: `5 000` was `0` and `19 22` was `418`. Both are far likelier
      # to be a number whose thousands are grouped with a space, which is how
      # French and a dozen other locales write them.
      #
      # Refusing is right meanwhile: the scanner cannot yet read the space
      # as a group separator, so the line has no reading rather than a wrong
      # one.
      assert reads("5 000") == {:unexpected, "0"}
      assert reads("19 22") == {:unexpected, "22"}
    end

    test "but adjacent operands still multiply" do
      assert reads("3 meters") == "3 meters"
      assert reads("100 kg * 9.8 m/s^2") == "980 kilogram-meters per square second"
      assert reads("12 ft + 3 in") == "12.25 feet"
      assert reads("1 hour + 45 minutes") == "1.75 hours"
    end

    test "a trailing operator is meaning, not commentary" do
      # `2 people 3 + 1` is a remark until the sum in it. The tail is one the
      # reader plainly meant, and answering `2` by discarding it was worse than
      # refusing the line.
      [line] = Reckon.Sheet.new("2 people 3 + 1", locale: :en).lines

      assert line.error == {:unexpected, "3"}
      assert is_nil(line.formatted)
    end

    test "a trailing quantity is meaning, not commentary" do
      # The line asked for something the sheet cannot give. Dropping `km` to
      # answer `19` would look like agreement.
      assert reads("19 + 22 for 2 km") == {:unexpected, "km"}
    end

    test "leftovers that never began as prose are still an error" do
      assert reads("2 km (1 + 1)") == {:unexpected, "("}
    end
  end

  describe "the two readings of `in`" do
    test "prose after it means it is a preposition, not an inch" do
      # `12 items in the basket` answered `12 inches`.
      assert reads("12 items in the basket") == "12"
      assert reads("19 + 22 in cash") == "41"
    end

    test "it is still an inch where nothing follows" do
      assert reads("3 in") == "3 inches"
    end

    test "and a sum of inches is a sum, not a conversion" do
      # `3 in + 2 in` was refused: the `+` counted as an operand following the
      # first `in`, so the line read as converting three of nothing into two
      # inches. Nothing is ever converted *to* a signed number.
      assert reads("3 in + 2 in") == "5 inches"
    end

    test "a real conversion is untouched" do
      assert reads("100 celsius in fahrenheit") == "212 degrees Fahrenheit"
      assert reads("3 meters to feet") == "9.84252 feet"
    end
  end

  describe "the hyphen is two characters in one" do
    test "between letters it belongs to the word" do
      # `well-being 5` answered `-5`: the word was split into `well` minus
      # `being`, and the arithmetic proceeded from the wreckage. Any hyphenated
      # word did this.
      assert reads("well-being 5") == "5"
      assert reads("well-being + 5") == {:unexpected, "+"}
      assert reads("19 + 22 for my mother-in-law") == "41"
    end

    test "which is what lets hyphenated vocabulary be read at all" do
      [line] = Reckon.Sheet.new("après-demain", locale: "fr").lines

      assert line.formatted ==
               Localize.Date.to_string!(Date.add(Date.utc_today(), 2),
                 locale: tag("fr"),
                 format: :long
               )
    end

    test "everywhere else it is still a minus" do
      assert reads("19 - 22") == "-3"
      assert reads("-5 + 3") == "-2"
      assert reads("3 - 2 - 1") == "0"
    end

    test "including between digits, however it is spaced" do
      # The number scanner reads a hyphen between digits as a sign, so these
      # arrive as two numbers with the second negative. Adding a negative is
      # the subtraction that was written.
      assert reads("19-22") == "-3"
      assert reads("19 -22") == "-3"
      assert reads("19- 22") == "-3"
    end

    test "and so is the minus sign of typeset text" do
      assert reads("10 − 3") == "7"
      assert reads("$10 − $3") == "$7.00"
      assert reads("−$2") == "-$2.00"
      assert reads("6pm UTC−4") == reads("6pm UTC-4")
      assert reads("9:00−17:00") == reads("9:00-17:00")
    end

    test "after a label, with a space on both sides, it is punctuation" do
      for {line, answer} <- [
            {"Lunch - $12", "$12.00"},
            {"Lunch - 12", "12"},
            {"Train to work - 5 km", "5 kilometers"},
            {"Rent - $500 + $20", "$520.00"}
          ] do
        assert reads(line) == answer
        assert reads(String.replace(line, " - ", " – ")) == answer
      end
    end

    test "but a sign written against the amount is a sign" do
      assert reads("Refund -$20") == "-$20.00"
      assert reads("Refund: -$20") == "-$20.00"
      assert reads("- $20") == "-$20.00"
    end

    test "and after a variable it is a minus" do
      lines = Reckon.Sheet.new("lunch = $20\nlunch - $12", locale: :en).lines

      assert List.last(lines).formatted == "$8.00"
    end

    test "before a unit with no number it is part of a word" do
      for word <- ["light-year", "en-AU", "square-meter"] do
        [line] = Reckon.Sheet.new(word, locale: :ja).lines

        assert is_nil(line.formatted)
      end
    end

    test "and a date is still a date" do
      assert reads("2026-07-03") == "July 3, 2026"
    end

    test "but two positive numbers are still not a product" do
      assert reads("19 22") == {:unexpected, "22"}
    end
  end

  describe "a quantity of something" do
    defp calculated(source, locale) do
      case Reckon.calculate(source, locale: locale) do
        {:ok, answer} -> answer
        {:error, reason} -> reason
      end
    end

    test "is the quantity, in each language" do
      for {source, locale, expected} <- [
            {"14 hours of work", :en, "14 hours"},
            {"$25/hour * 14 hours of work", :en, "$350.00"},
            {"$100 of food + $20 of wine", :en, "$120.00"},
            {"100 euros of food", :en, "€100.00"},
            {"3 bottles of wine * $12", :en, "$36.00"},
            {"(2 kg of flour) * 3", :en, "6 kilograms"},
            {"30 minutes of a film in seconds", :en, "1,800 seconds"},
            {"2 pounds of flour in kg", :en, "0.907185 kilograms"},
            {"10 m of cable per day", :en, "10 meters per day"},
            {"14 Stunden von Arbeit", :de, "14 Stunden"},
            {"25 €/heure * 14 heures de travail", :fr, "350,00\u00A0€"},
            {"100 € de comida + 20 € de vino", :es, "120,00\u00A0€"},
            {"1000円の食事 + 200円のコーヒー", :ja, "￥1,200"},
            {"2 kgの小麦粉をグラムで", :ja, "2,000 グラム"}
          ] do
        assert calculated(source, locale) == expected, source
      end
    end

    test "is what a percentage is of" do
      assert calculated("50% of 14 hours of work", :en) == "7 hours"
      assert calculated("20% of $100 of food", :en) == "$20.00"
      assert calculated("1000円の10%", :ja) == "￥100"
    end

    test "is refused where of has a value after it" do
      assert {:unsupported_phrase, :of, _left, _right} = calculated("5 kg of 3", :en)
    end

    test "is a share where both are of a kind" do
      assert calculated("3 of 5", :en) == "60%"
      assert calculated("$5 of $20", :en) == "25%"
      assert calculated("30 minutes of 2 hours", :en) == "25%"
    end

    test "is refused where a share is of something unknown" do
      for source <- ["10% of the price", "10% of flour", "1/2 of the price"] do
        assert calculated(source, :en) == :no_expression, source
      end
    end

    test "is refused where the something has a value of its own" do
      [_flour, line] = Reckon.Sheet.new("flour = 5\n2 kg of flour", locale: :en).lines

      assert line.error == {:unsupported_phrase, :of, "kilogram", :number}
    end
  end

  describe "the tree of any line" do
    # Two phrases cut and joined at a word are mostly nonsense. What the parser makes of
    # them has to be a tree or a refusal, and never a tree that nothing can run.
    @tag timeout: 600_000
    test "is a valid one, or the line is refused" do
      :rand.seed(:exsss, 20_261_229)

      lines =
        for language <- Reckon.Grammar.languages(), source <- nonsense(language, 400) do
          {language, source}
        end

      invalid =
        lines
        |> Task.async_stream(&invalid/1, timeout: :infinity)
        |> Enum.flat_map(fn {:ok, invalid} -> invalid end)

      assert invalid == []
    end
  end

  defp invalid({language, source}) do
    for {:ok, tree} <- [Reckon.parse(source, locale: language)],
        not Reckon.Tree.valid?(tree) do
      {language, source, tree}
    end
  end

  defp nonsense(language, count) do
    phrases =
      for rule <- Reckon.Grammar.rules(),
          slots <- Enum.take(Reckon.Grammar.cells(rule), 2),
          phrases = Reckon.Grammar.phrases(rule, slots, language),
          is_list(phrases),
          phrase <- Enum.take(phrases, 1),
          is_binary(phrase) do
        phrase
      end

    for _line <- 1..count do
      first = String.split(Enum.random(phrases), " ")
      second = String.split(Enum.random(phrases), " ")

      Enum.join(
        Enum.take(first, :rand.uniform(length(first))) ++
          Enum.drop(second, :rand.uniform(length(second)) - 1),
        " "
      )
    end
  end

  describe "a percentage or a share inside a sum" do
    for language <- Map.keys(@shares) do
      test "is worked out before what is added to it or taken from it, in #{language}" do
        wrong =
          for {share, value} <- Map.fetch!(@shares, unquote(language)),
              {other, more} <- Map.fetch!(@shares, unquote(language)),
              {line, expected} <- [
                {"#{share} + 30", value + 30},
                {"#{share} - 5", value - 5},
                {"30 + #{share}", 30 + value},
                {"500 - #{share}", 500 - value},
                {"#{share} + #{other}", value + more},
                {"#{share} - #{other}", value - more},
                {"(#{share}) * 2 + 1", value * 2 + 1}
              ],
              got = Reckon.calculate(line, locale: unquote(language)),
              got != {:ok, "#{expected}"} do
            {line, got, expected}
          end

        assert Enum.uniq(wrong) == []
      end
    end
  end
end
