defmodule Reckon.SpacesTest do
  use ExUnit.Case, async: true

  alias Reckon.{Sheet, Spaces}

  doctest Reckon.Spaces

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

  describe "plain/1" do
    test "leaves the lines of a text apart" do
      assert Spaces.plain("a\u00A0b\nc\td") == "a b\nc d"
    end

    test "leaves a text with no other space as it is" do
      assert Spaces.plain("19 + 22 é日") == "19 + 22 é日"
      assert Spaces.plain("") == ""
    end
  end
end
