defmodule Reckon.Temporal.PointedTimeTest do
  use ExUnit.Case, async: true

  alias Reckon.{Sheet, Tokenizer}
  alias Reckon.Temporal.PointedTime

  @moment ~U[2026-12-26 09:00:00Z]

  defp answer(source, locale) do
    [line] = Sheet.new(source, locale: locale, reference_datetime: @moment).lines

    if is_binary(line.formatted) do
      String.replace(line.formatted, ["\u202F", "\u00A0"], " ")
    else
      line.error
    end
  end

  describe "a point before the minutes" do
    test "is read with the word that makes it a time" do
      for {source, locale, expected} <- [
            {"14.30 Uhr", :de, "14:30"},
            {"14.30Uhr", :de, "14:30"},
            {"um 9.05 Uhr", :de, "09:05"},
            {"14.30 Uhr", "de-AT", "14:30"},
            {"14.30 Uhr + 2 Stunden", :de, "16:30"},
            {"2.30 pm", "en-GB", "14:30"},
            {"2.30pm", "en-GB", "14:30"},
            {"at 2.30 p.m.", "en-GB", "14:30"},
            {"2.30 am", :en, "2:30 AM"},
            {"(2.30pm)", :en, "2:30 PM"},
            {"2.30 pm", :fr, "14:30"},
            {"2.30 p. m.", :es, "14:30"},
            {"14.30時", :ja, "14:30"}
          ] do
        assert answer(source, locale) == expected, source
      end
    end

    test "is read on a day" do
      for {source, locale, expected} <- [
            {"morgen um 14.30 Uhr", :de, "27.12.2026, 14:30"},
            {"15.06.2026 14.30 Uhr", :de, "15.06.2026, 14:30"},
            {"26.12. 14.30 Uhr", :de, "26.12.2026, 14:30"},
            {"tomorrow at 2.30pm", :en, "Dec 27, 2026, 2:30 PM"},
            {"15 June 2026 at 2.30 pm", "en-GB", "15 Jun 2026, 14:30"}
          ] do
        assert answer(source, locale) == expected, source
      end
    end

    test "is read in a range where either end says it is one" do
      for {source, locale, expected} <- [
            {"9.00-17.00 Uhr", :de, "8 Stunden"},
            {"9.00 – 17.00 Uhr", :de, "8 Stunden"},
            {"9.00 bis 17.00 Uhr", :de, "8 Stunden"},
            {"9-17.30 Uhr", :de, "8 Stunden, 30 Minuten"},
            {"9.30-17 Uhr", :de, "7 Stunden, 30 Minuten"},
            {"9 Uhr - 17.30", :de, "8 Stunden, 30 Minuten"},
            {"9.30am - 5.30pm", "en-GB", "8 hours"},
            {"2.30-5pm", "en-GB", "2 hours, 30 minutes"},
            {"from 9.30 to 5pm", :en, "7 hours, 30 minutes"},
            {"11.30 am bis 11.45 am", :de, "15 Minuten"}
          ] do
        assert answer(source, locale) == expected, source
      end
    end

    test "is read after the German um" do
      for {source, locale, expected} <- [
            {"um 14.30", :de, "14:30"},
            {"Um 9.05", :de, "09:05"},
            {"um 14.30", "de-AT", "14:30"},
            {"um 14.30", "de-CH", "14:30"},
            {"(um 14.30)", :de, "14:30"},
            {"Treffen um 14.30, danach Kino", :de, "14:30"},
            {"Tisch für 5 um 14.30", :de, "14:30"},
            {"um 14.30 mit 5 Personen", :de, "14:30"},
            {"um 14.30 am Bahnhof", :de, "14:30"},
            {"um 2.30 nachmittags", :de, "14:30"},
            {"um 14.30 MEZ", :de, "14:30"},
            {"um 14.30 + 2 Stunden", :de, "16:30"},
            {"um 14.30 - 30 Minuten", :de, "14:00"},
            {"um 14.30 bis 16.00", :de, "1 Stunde, 30 Minuten"},
            {"um 14.30-16.00", :de, "1 Stunde, 30 Minuten"},
            {"um 14.30 bis 16", :de, "1 Stunde, 30 Minuten"},
            {"um 9-10.30", :de, "1 Stunde, 30 Minuten"}
          ] do
        assert answer(source, locale) == expected, source
      end
    end

    test "is a decimal point after um, where what follows makes it an amount" do
      for source <- [
            "um 2.50 €",
            "um € 2.50",
            "um 2.50 EUR",
            "um 2.50 US-Dollar teurer",
            "um 2.50 australische Dollar",
            "um 2.50 Franken",
            "um 2.50%",
            "um 2.50 Prozent",
            "um 2.50 km",
            "um 2.50 kg/m",
            "um 2.50 Stunden länger",
            "um 2.50 erhöht",
            "um 2.50 mehr",
            "um 2.50 pro Tag",
            "um 2.50 * 3",
            "um 2.50 bis 3.00 €",
            "um 2.50-3.00 km",
            "um 2.50 bis 3 kg",
            "um 14.30: 5 + 3",
            "um 14.75",
            "um 25.30",
            "um 24.00",
            "Datum 14.30"
          ] do
        assert PointedTime.with_colons(source, :de) == source, source
      end
    end

    test "is a decimal point after what says when in another language" do
      for {source, locale} <- [
            {"at 2.30", :en},
            {"um 2.30", :en},
            {"à 14.30", :fr},
            {"a las 14.30", :es}
          ] do
        assert PointedTime.with_colons(source, locale) == source, source
      end
    end

    test "is a decimal point without one" do
      assert answer("14.30", :de) == "14,3"
      assert answer("2.30", :en) == "2.3"
      assert answer("9.00-17.00", :de) == "-8"
      assert answer("14.30 + 2", :en) == "16.3"
      assert answer("1.5 amps", :en) == "1.5"
    end

    test "is no time in a price, a longer number or an impossible one" do
      for {source, locale} <- [
            {"£2.30 pm", :en},
            {"€ 2.30 pm", :en},
            {"1.2.30 pm", :en},
            {"12.30.15 pm", :en},
            {"1.234 Uhr", :de},
            {"14.75 Uhr", :de},
            {"25.30 Uhr", :de},
            {"14.3 Uhr", :de},
            {"5pm - 2.30 hours", :en},
            {"12.50 am Montag", :de}
          ] do
        assert PointedTime.with_colons(source, locale) == source, source
      end
    end

    test "is still what the line has" do
      {:ok, [token | _rest]} = Tokenizer.tokenize("14.30 Uhr", locale: :de)

      # Localize reads the `Uhr` after minutes from 1.16.4, so it may be in the token.
      assert %{kind: :temporal, source: "14.30" <> _word, start: 0} = token
      assert token.length == String.length(token.source)
    end
  end

  describe "fields/1" do
    test "are the hour and minute" do
      assert PointedTime.fields("14.30") == {:ok, %{hour: 14, minute: 30}}
      assert PointedTime.fields("9.05") == {:ok, %{hour: 9, minute: 5}}
    end

    test "are not found in what is no time" do
      for source <- ["", "14", "14.3", "14.75", "24.00", "1.234", "14.30.15", "x14.30"] do
        assert PointedTime.fields(source) == :error, source
      end
    end
  end
end
