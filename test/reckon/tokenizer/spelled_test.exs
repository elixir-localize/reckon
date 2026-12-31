defmodule Reckon.Tokenizer.SpelledTest do
  use ExUnit.Case, async: true

  import Reckon.Answers, only: [assert_answers: 1]

  import Reckon.Tags

  alias Reckon.{Highlight, Sheet, Tokenizer}

  defp answer(source, locale \\ :en) do
    line =
      source
      |> Sheet.new(locale: locale)
      |> Map.fetch!(:lines)
      |> List.last()

    line.formatted || line.error
  end

  defp check(examples) do
    for {source, locale, expected} <- examples do
      assert answer(source, locale) == expected, source
    end
  end

  describe "a number in words" do
    test "is read where it is the whole of an operand" do
      check([
        {"twenty-five", :en, "25"},
        {"twenty five", :en, "25"},
        {"two + three", :en, "5"},
        {"(two + three) * 4", :en, "20"},
        {"one hundred and five", :en, "105"},
        {"two thousand and six", :en, "2,006"},
        {"a hundred", :en, "100"},
        {"one third + 1", :en, "1.333333"},
        {"zweihundertfünfundzwanzig", :de, "225"},
        {"quatre-vingt-dix-neuf", :fr, "99"},
        {"vingt et un", :fr, "21"},
        {"treinta y cinco", :es, "35"},
        {"ciento cinco", :es, "105"}
      ])
    end

    test "is read before a unit, a currency and a scale" do
      check([
        {"two hours", :en, "2 hours"},
        {"three hundred and sixty five days", :en, "365 days"},
        {"ten dollars", :en, "$10.00"},
        {"ten percent of 50", :en, "5"},
        {"one million", :en, "1,000,000"},
        {"a million dollars", :en, "$1,000,000.00"},
        {"two million five hundred thousand", :en, "2,500,000"},
        {"eine Stunde", :de, "1 Stunde"},
        {"zweitausendfünfhundert Euro", :de, "2.500,00\u00A0€"},
        {"eine Milliarde", :de, "1.000.000.000"},
        {"eineinhalb Millionen", :de, "1.500.000"},
        {"mille euros", :fr, "1\u202F000,00\u00A0€"},
        {"deux cent cinquante euros", :fr, "250,00\u00A0€"},
        {"deux millions d'euros", :fr, "2\u202F000\u202F000,00\u00A0€"},
        {"dos mil quinientos euros", :es, "2500,00\u00A0€"},
        {"tres mil millones", :es, "3.000.000.000"}
      ])
    end

    test "counts what has a price" do
      check([
        {"five apples at $2", :en, "$10.00"},
        {"five people at $20 each", :en, "$100.00"},
        {"five apples", :en, :no_expression}
      ])
    end

    test "is how far a date is moved" do
      assert Reckon.calculate("two weeks after June 1, 2026", locale: :en) ==
               Reckon.calculate("2 weeks after June 1, 2026", locale: :en)

      assert Reckon.calculate("two weeks from today", locale: :en) ==
               Reckon.calculate("2 weeks from today", locale: :en)
    end
  end

  describe "a half in words" do
    test "comes before what it is of" do
      check([
        {"half an hour", :en, "0.5 hours"},
        {"half a million", :en, "500,000"},
        {"half a dozen", :en, "6"},
        {"eine halbe Stunde", :de, "0,5 Stunden"},
        {"une demi-heure", :fr, "0,5\u00A0heure"},
        {"media hora", :es, "0,5 horas"},
        {"半日", :ja, "0.5 日"}
      ])
    end

    test "is added to a whole number, or after its unit" do
      check([
        {"2 and a half hours", :en, "2.5 hours"},
        {"two and a quarter hours", :en, "2.25 hours"},
        {"2 and a half", :en, "2.5"},
        {"an hour and a half", :en, "1.5 hours"},
        {"eineinhalb Stunden", :de, "1,5 Stunden"},
        {"anderthalb Stunden", :de, "1,5 Stunden"},
        {"deux heures et demie", :fr, "2,5\u00A0heures"},
        {"dos horas y media", :es, "2,5 horas"},
        {"2時間半", :ja, "2.5 時間"}
      ])
    end
  end

  describe "a word for a number" do
    test "is prose where it counts nothing that is measured" do
      check([
        {"one apple $5", :en, "$5.00"},
        {"Table for two $50", :en, "$50.00"},
        {"one-way ticket $40", :en, "$40.00"},
        {"two-bedroom flat $400", :en, "$400.00"},
        {"a dozen eggs $5", :en, "$5.00"},
        {"ein Kaffee 3 €", :de, "3,00\u00A0€"},
        {"un café 3 €", :fr, "3,00\u00A0€"}
      ])
    end

    test "is not the end of one that is not read whole" do
      assert answer("nineteen eighty four dollars") == :no_expression
    end

    test "is a name where the sheet has declared it" do
      check([
        {"one = 5\none + 1", :en, "6"},
        {"twenty = 3\ntwenty * 2", :en, "6"}
      ])
    end

    test "does not hide a refusal" do
      assert %Localize.UnitConversionError{} = answer("two hours * $5/kg")
    end

    test "is an article inside a question" do
      assert answer("le 3 juillet 2026 est-il un jour ouvrable", :fr) == "oui"
    end

    test "is left to a line that repeats" do
      assert answer("every two weeks from June 1, 2026") =~ "dates"
    end
  end

  describe "a Japanese number" do
    test "is read in characters" do
      check([
        {"二万五千円", :ja, "￥25,000"},
        {"三千五百万円", :ja, "￥35,000,000"},
        {"三時間", :ja, "3 時間"},
        {"二十五", :ja, "25"},
        {"千円", :ja, "￥1,000"},
        {"二〇二六年一月三日", :ja, "2026年1月3日"}
      ])
    end

    test "is not read in a name" do
      check([
        {"三菱 500円", :ja, "￥500"},
        {"四国 500円", :ja, "￥500"},
        {"一番 500円", :ja, "￥500"}
      ])
    end
  end

  test "the tokens are where the words were" do
    {:ok, [number, unit]} = Tokenizer.tokenize("two hundred hours", locale: tag(:en))
    assert {number.value, number.start, number.length} == {200, 0, 11}
    assert {unit.start, unit.length} == {12, 5}

    assert [{:number, "twenty-five"}, {nil, " "}, {:unit, "min"}] =
             Highlight.line("twenty-five min", locale: :en)

    assert "2 hours and a half + 1" ==
             "2 hours and a half + 1"
             |> Highlight.line(locale: :en)
             |> Enum.map_join(fn {_class, text} -> text end)
  end

  test "a number in words is the whole of it" do
    assert_answers([
      {:en, "two bn / four", "500,000,000"},
      {:en, "one thousand, two hundred", "1,200"},
      {:en, "eleven to one", :refused},
      {:en, "seven tonight", "Dec 27, 2026, 7:00 PM"},
      {:en, "every two weeks",
       "5 dates · Dec 27, 2026, Jan 10, 2027, Jan 24, 2027, Feb 7, 2027 …"}
    ])
  end
end
