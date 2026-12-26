defmodule Reckon.Tokenizer.NamedDaysTest do
  use ExUnit.Case, async: true

  # 27 December 2026 is a Sunday.
  @now ~U[2026-12-27 12:00:00Z]

  # What the test tagged with it needs is in no earlier release.
  @localize_version to_string(Application.spec(:localize, :vsn))
  @needs_localize Version.compare(@localize_version, "1.16.4") == :lt

  defp answer(source, locale \\ :en) do
    [line] = Reckon.Sheet.new(source, locale: locale, reference_datetime: @now).lines

    if line.formatted do
      String.replace(line.formatted, ["\u00A0", "\u202F"], " ")
    else
      {:error, line.error}
    end
  end

  test "a weekday is the coming one, and today where it is today's" do
    for {locale, source, expected} <- [
          {:en, "Friday", "January 1, 2027"},
          {:en, "Sunday", "December 27, 2026"},
          {:en, "this Friday", "January 1, 2027"},
          {:en, "Friday + 3 days", "January 4, 2027"},
          {:de, "Freitag", "1. Januar 2027"},
          {:fr, "vendredi", "1 janvier 2027"},
          {:es, "viernes", "1 de enero de 2027"},
          {:ja, "金曜日", "2027年1月1日"}
        ] do
      assert answer(source, locale) == expected, source
    end
  end

  test "next and last are neither of them today" do
    for {locale, source, expected} <- [
          {:en, "next Sunday", "January 3, 2027"},
          {:en, "last Sunday", "December 20, 2026"},
          {:en, "last Friday", "December 25, 2026"},
          {:de, "letzten Freitag", "25. Dezember 2026"},
          {:fr, "vendredi prochain", "1 janvier 2027"},
          {:fr, "vendredi dernier", "25 décembre 2026"},
          {:es, "el próximo viernes", "1 de enero de 2027"},
          {:ja, "次の金曜日", "2027年1月1日"}
        ] do
      assert answer(source, locale) == expected, source
    end
  end

  test "a time is on the weekday beside it" do
    for {locale, source, expected} <- [
          {:en, "6 PM on Friday", "Jan 1, 2027, 6:00 PM"},
          {:en, "Friday at 6 PM", "Jan 1, 2027, 6:00 PM"},
          {:en, "Fri 6 PM", "Jan 1, 2027, 6:00 PM"},
          {:en, "last Friday at 6 PM", "Dec 25, 2026, 6:00 PM"},
          {:de, "18 Uhr am Freitag", "01.01.2027, 18:00"},
          {:fr, "vendredi à 18h", "1 janv. 2027, 18:00"},
          {:fr, "à 18h vendredi", "1 janv. 2027, 18:00"},
          {:es, "viernes a las 18h", "1 ene 2027, 18:00"},
          {:ja, "来週の月曜日18時", "2027/01/04 18:00"}
        ] do
      assert answer(source, locale) == expected, source
    end
  end

  # The week begins on Sunday in the United States and on Monday in Germany.
  test "a weekday of a week is the one inside it" do
    for {locale, source, expected} <- [
          {:en, "Monday of next week", "January 4, 2027"},
          {:"en-GB", "Monday of next week", "28 December 2026"},
          {:en, "Friday next week", "January 8, 2027"},
          {:de, "Montag nächster Woche", "28. Dezember 2026"},
          {:de, "Freitag letzter Woche", "18. Dezember 2026"},
          {:fr, "lundi de la semaine prochaine", "28 décembre 2026"},
          {:es, "lunes de la semana que viene", "28 de diciembre de 2026"},
          {:ja, "来週の月曜日", "2027年1月4日"}
        ] do
      assert answer(source, locale) == expected, source
    end
  end

  test "a span ends on the weekday after the one it starts on" do
    for {locale, source, expected} <- [
          {:en, "Friday to Monday", "3 days"},
          {:en, "Friday - Monday", "3 days"},
          {:en, "Mon to Fri", "4 days"},
          {:de, "Freitag bis Montag", "3 Tage"},
          {:fr, "du vendredi au lundi", "3 jours"},
          {:es, "del viernes al lunes", "3 días"}
        ] do
      assert answer(source, locale) == expected, source
    end
  end

  test "a weekday beside a date has to be that date's" do
    assert answer("Friday, June 5, 2026") == "June 5, 2026"
    assert answer("Friday June 5") == "June 5, 2026"
    assert {:error, _reason} = answer("Monday, June 5, 2026")
  end

  test "a short name alone and two days at once are no day" do
    for source <- ["Sun", "Monday, Wednesday"] do
      assert {:error, _reason} = answer(source), source
    end
  end

  test "a remark after last Friday makes it no repeat" do
    assert answer("last Friday lunch") == "December 25, 2026"
  end

  test "a day beside an amount is a remark" do
    for {locale, source, expected} <- [
          {:en, "last Friday $50", "$50.00"},
          {:en, "last Friday 5 km", "5 kilometers"},
          {:en, "meeting last Monday, 2 hours", "2 hours"},
          {:en, "Monday 3 hours", "3 hours"},
          {:en, "Monday 3 hours * $20/hour", "$60.00"},
          {:en, "Friday lunch $20", "$20.00"},
          {:en, "sun 5 km", "5 kilometers"},
          {:de, "Montag 3 Stunden", "3 Stunden"},
          {:fr, "lundi 3 heures", "3 heures"},
          {:es, "lunes 3 horas", "3 horas"},
          {:ja, "月曜日 3時間", "3 時間"}
        ] do
      assert answer(source, locale) == expected, source
    end
  end

  test "a day beside another date is no remark" do
    assert {:error, _reason} = answer("Friday next month")
  end

  test "a French hour after a day is a time" do
    assert answer("lundi 9h réunion", :fr) == "28 déc. 2026, 09:00"
    assert answer("lundi 9h", :fr) == "28 déc. 2026, 09:00"
    assert answer("demain 18h", :fr) == "28 déc. 2026, 18:00"
  end

  test "a repeat keeps its weekdays" do
    for source <- [
          "every Friday",
          "Friday the 13th",
          "last Friday of June",
          "last Friday in June",
          "last Friday of the month",
          "second Tuesday"
        ] do
      assert answer(source) =~ "5 dates", source
    end
  end

  @tag skip: @needs_localize
  test "a weekday that is not the date's refuses the line" do
    for {locale, source} <- [
          {:en, "Monday June 5"},
          {:en, "Monday June 5 at 6pm"},
          {:de, "Montag, 5. Juni"},
          {:fr, "lundi 5 juin"},
          {:es, "lunes 5 de junio"}
        ] do
      assert answer(source, locale) == {:error, {:unsupported_temporal, :day_of_week}}, source
    end

    assert answer("Friday June 5") == "June 5, 2026"
  end
end
