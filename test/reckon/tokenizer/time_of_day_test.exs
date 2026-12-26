defmodule Reckon.Tokenizer.TimeOfDayTest do
  use ExUnit.Case, async: true

  alias Reckon.{Sheet, Tokenizer}

  @saturday ~U[2026-12-26 09:00:00Z]

  # What the tests tagged with it need is in no earlier release.
  @localize_version to_string(Application.spec(:localize, :vsn))
  @needs_localize Version.compare(@localize_version, "1.16.4") == :lt

  defp answer(source, locale) do
    [line] = Sheet.new(source, locale: locale, reference_datetime: @saturday).lines

    # CLDR puts a no-break space between some numbers and their units.
    String.replace(line.formatted, "\u00A0", " ")
  end

  defp kinds(source, locale) do
    {:ok, tokens} = Tokenizer.tokenize(source, locale: locale)
    Enum.map(tokens, & &1.kind)
  end

  describe "German's um" do
    test "says when, before a time" do
      for source <- ["um 18 Uhr", "Um 18 Uhr", "um 18:00", "um 18:00 Uhr", "Treffen um 18 Uhr"] do
        assert answer(source, :de) == "18:00", source
      end

      assert answer("um 18 Uhr + 2 Stunden", :de) == "20:00"
      assert answer("um 18 Uhr bis 20 Uhr", :de) == "2 Stunden"
    end

    test "says by how much, before a quantity" do
      assert answer("Preis um 20 % senken", :de) == "20 %"
      assert answer("um 2 km", :de) == "2 Kilometer"
    end

    test "is still a micrometre where one is measured or asked for" do
      assert answer("5 um", :de) == "5 Mikrometer"
      assert answer("5 um in mm", :de) == "0,005 Millimeter"
      assert answer("10 mm in um", :de) == "10.000 Mikrometer"
      assert answer("5 um + 3 um", :de) == "8 Mikrometer"
      assert answer("5 um in mm", :en) == "0.005 millimeters"
    end

    test "is not one after a number, when a time follows" do
      refute :unit in kinds("Tisch für 5 um 18 Uhr", :de)
    end
  end

  describe "a day and the time on it" do
    test "are one where the minutes follow a point" do
      assert answer("tomorrow at 14.30", :en) == "Dec 27, 2026, 2:30\u202FPM"
      assert answer("June 15, 2026 at 14.30", :en) == "Jun 15, 2026, 2:30\u202FPM"
      assert answer("morgen um 14.30 + 2 Stunden", :de) == "27.12.2026, 16:30"
      assert answer("demain à 14.30", :fr) == "27 déc. 2026, 14:30"
      assert answer("mañana a las 14.30", :es) == "27 dic 2026, 14:30"
    end

    test "are not one before a quantity, or with no day" do
      assert :number in kinds("tomorrow at 2.50 km", :en)
      assert :money in kinds("tomorrow at 2.50 €", :en)
      assert :percentage in kinds("tomorrow at 2.50%", :en)
      assert kinds("lunch at 2.50", :en) == [:word, :word, :number]
    end

    test "are one, in each language's own words" do
      for {source, locale, expected} <- [
            {"tomorrow at 6 PM", :en, "Dec 27, 2026, 6:00\u202FPM"},
            {"tomorrow 6 PM", :en, "Dec 27, 2026, 6:00\u202FPM"},
            {"last day of the month at 6 PM", :en, "Dec 31, 2026, 6:00\u202FPM"},
            {"morgen um 18 Uhr", :de, "27.12.2026, 18:00"},
            {"15. Juni 2026 um 18 Uhr", :de, "15.06.2026, 18:00"},
            {"letzter Tag des Monats um 18 Uhr", :de, "31.12.2026, 18:00"},
            {"demain à 18:00", :fr, "27 déc. 2026, 18:00"},
            {"mañana a las 18:00", :es, "27 dic 2026, 18:00"},
            {"15 de junio de 2026 a las 18:00", :es, "15 jun 2026, 18:00"},
            {"明日の18時", :ja, "2026/12/27 18:00"},
            {"明日18時に", :ja, "2026/12/27 18:00"}
          ] do
        assert answer(source, locale) == expected, source
      end
    end

    test "can be counted on from" do
      assert answer("tomorrow at 6 PM + 8 hours", :en) == "Dec 28, 2026, 2:00\u202FAM"
    end

    test "are left apart when there is no day, or no time" do
      for source <- ["now at 6 PM", "this month at 6 PM", "tomorrow at 5 kg", "tomorrow at"] do
        {:ok, [first | _rest]} = Tokenizer.tokenize(source, locale: :en)

        refute match?({:at, _day, _time}, first.value), source
      end
    end

    test "keep their place in the line" do
      source = "Treffen morgen um 18 Uhr"
      {:ok, tokens} = Tokenizer.tokenize(source, locale: :de)

      assert for(token <- tokens, do: binary_part(source, token.start, token.length)) ==
               ["Treffen", "morgen um 18 Uhr"]
    end
  end

  describe "a time before its day" do
    test "is on that day" do
      for {source, locale, expected} <- [
            {"6 PM tomorrow", :en, "Dec 27, 2026, 6:00 PM"},
            {"6 PM on June 15, 2026", :en, "Jun 15, 2026, 6:00 PM"},
            {"6 PM June 15, 2026", :en, "Jun 15, 2026, 6:00 PM"},
            {"18 Uhr morgen", :de, "27.12.2026, 18:00"},
            {"18 Uhr am 15. Juni 2026", :de, "15.06.2026, 18:00"},
            {"18h30 demain", :fr, "27 déc. 2026, 18:30"}
          ] do
        assert answer(source, locale) == expected, source
      end

      assert answer("6 PM June 15, 2026 to 7 PM June 16, 2026", :en) == "1 day, 1 hour"
    end
  end

  describe "a range of time after its day" do
    test "may begin with a word" do
      for {source, locale, expected} <- [
            {"tomorrow from 9:00 to 17:00", :en, "8 hours"},
            {"June 15 from 9am to 5pm", :en, "8 hours"},
            {"9am to 5pm tomorrow", :en, "8 hours"},
            {"10pm to 6am tomorrow", :en, "8 hours"},
            {"tomorrow at 14.30-16.00", :en, "1 hour, 30 minutes"},
            {"morgen von 9 bis 17 Uhr", :de, "8 Stunden"},
            {"demain de 9h à 17h", :fr, "8 heures"}
          ] do
        assert answer(source, locale) == expected, source
      end
    end
  end

  describe "an hour set apart from its h" do
    test "is a time where the same written together is one" do
      for {source, locale, expected} <- [
            {"demain à 18 h", :fr, "27 déc. 2026, 18:00"},
            {"demain à 18 h 30", :fr, "27 déc. 2026, 18:30"},
            {"mañana a las 18 h", :es, "27 dic 2026, 18:00"},
            {"18 h 30", :fr, "18:30"},
            {"9 h 00", :fr, "09:00"},
            {"18 h 30 + 1 h", :fr, "19:30"}
          ] do
        assert answer(source, locale) == expected, source
      end
    end

    test "is a length otherwise" do
      for {source, expected} <- [
            {"18 h", "18 heures"},
            {"2 h 30", "2,5 heures"},
            {"1 h 30 + 2 h", "3,5 heures"},
            {"8 h 30 - 1 h", "7,5 heures"},
            {"2 h 30 à 20 €/h", "50,00 €"}
          ] do
        assert answer(source, :fr) == expected, source
      end
    end

    test "is the end of a range" do
      for source <- ["9 h 30 - 17 h", "de 9 h 30 à 17 h", "9 h 30 - 17h00"] do
        assert answer(source, :fr) == "7 heures et 30 minutes", source
      end

      assert answer("9 h - 17 h 30", :fr) == "8 heures et 30 minutes"
    end
  end

  describe "the word for an hour" do
    @tag skip: @needs_localize
    test "is read in any case" do
      for {source, expected} <- [
            {"18 uhr", "18:00"},
            {"18 UHR", "18:00"},
            {"morgen 18 uhr", "27.12.2026, 18:00"},
            {"9-17 uhr", "8 Stunden"},
            {"9 uhr - 17 uhr", "8 Stunden"}
          ] do
        assert answer(source, :de) == expected, source
      end
    end

    @tag skip: @needs_localize
    test "may have minutes after it" do
      for {source, locale, expected} <- [
            {"18 Uhr 30", :de, "18:30"},
            {"morgen um 18 Uhr 30", :de, "27.12.2026, 18:30"},
            {"18 Uhr 30 bis 20 Uhr", :de, "1 Stunde, 30 Minuten"},
            {"18時30分", :ja, "18:30"},
            {"18時半", :ja, "18:30"},
            {"午後6時半", :ja, "18:30"},
            {"明日18時半", :ja, "2026/12/27 18:30"},
            {"9時半から17時", :ja, "7 時間 30 分"}
          ] do
        assert answer(source, locale) == expected, source
      end
    end
  end
end
