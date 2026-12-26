defmodule Reckon.Tokenizer.LengthMarksTest do
  use ExUnit.Case, async: true

  alias Reckon.Highlight

  test "a mark straight after a number is feet or inches" do
    for {source, locale, expected} <- [
          {"5'3\"", :en, "5.25 feet"},
          {"5' 3\"", :en, "5.25 feet"},
          {"5'-3\"", :en, "5.25 feet"},
          {"5’3”", :en, "5.25 feet"},
          {"5′3″", :en, "5.25 feet"},
          {"6'2 in cm", :en, "187.96 centimeters"},
          {"6'11 in cm", :en, "210.82 centimeters"},
          {"5'3\" in cm", :en, "160.02 centimeters"},
          {"5'", :en, "5 feet"},
          {"27\"", :en, "27 inches"},
          {"1/2\"", :en, "0.5 inches"},
          {"3 1/2\" + 1\"", :en, "4.5 inches"},
          {"5'11\" + 2\"", :en, "6.083333 feet"},
          {"5' - 3\"", :en, "4.75 feet"},
          {"8' x 10'", :en, "80 square feet"},
          {"8'x10'", :en, "80 square feet"},
          {"height = 5'3\"", :en, "5.25 feet"},
          {"John's board 5' + 2'", :en, "7 feet"},
          {"5'3\"", :de, "5,25 Fuß"}
        ] do
      assert Reckon.calculate(source, locale: locale) == {:ok, expected}, source
    end
  end

  test "a quotation mark or an apostrophe is not" do
    for {source, locale, expected} <- [
          {"\"5\" + 3", :en, "8"},
          {"'5' + 3", :en, "8"},
          {"\"lunch\" $5", :en, "$5.00"},
          {"John's lunch $12", :en, "$12.00"},
          {"kids' lunch $5", :en, "$5.00"},
          {"rock 'n' roll $5", :en, "$5.00"},
          {"l'hôtel 50 €", :fr, "50,00\u00A0€"}
        ] do
      assert Reckon.calculate(source, locale: locale) == {:ok, expected}, source
    end
  end

  test "more inches than a foot has are refused" do
    assert {:error, {:unexpected, "30"}} = Reckon.calculate("1'30\"", locale: :en)
  end

  test "the highlighter colours the marks where they are" do
    segments = Highlight.line("5'3\" x 6'2 + 5’11”", locale: :en)

    assert [{:number, "5"}, {:unit, "'"}, {:number, "3"}, {:unit, "\""} | _rest] = segments
    assert Enum.map_join(segments, fn {_class, text} -> text end) == "5'3\" x 6'2 + 5’11”"
  end
end
