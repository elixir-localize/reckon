defmodule Reckon.Temporal.CountdownTest do
  use ExUnit.Case, async: true

  @now ~U[2026-12-27 12:00:00Z]

  defp answer(source, locale \\ :en) do
    [line] = Reckon.Sheet.new(source, locale: locale, reference_datetime: @now).lines

    if line.formatted do
      String.replace(line.formatted, ["\u00A0", "\u202F"], " ")
    else
      {:error, line.error}
    end
  end

  test "how far off a day is" do
    for {locale, source, expected} <- [
          {:en, "days until June 1", "156 days"},
          {:en, "how many days until Friday?", "5 days"},
          {:en, "days until tomorrow", "1 day"},
          {:en, "hours until 6 PM", "6 hours"},
          {:en, "hours until 6 AM", "18 hours"},
          {:en, "hours until tomorrow at 9am", "21 hours"},
          {:de, "wie viele Tage bis Freitag", "5 Tage"},
          {:de, "Tage bis zum 1. Juni", "156 Tage"},
          {:fr, "combien de jours jusqu'à vendredi", "5 jours"},
          {:es, "días hasta el viernes", "5 días"}
        ] do
      assert answer(source, locale) == expected, source
    end
  end

  test "how long ago one was" do
    assert answer("days since June 1") == "209 days"
    assert answer("days since Friday") == "2 days"
    assert answer("jours depuis le 1 juin", :fr) == "209 jours"
  end

  test "how far it is from one day to another" do
    for {locale, source} <- [
          {:en, "days from June 1 to June 5"},
          {:en, "days between June 1 and June 5"},
          {:de, "Tage zwischen 1. Juni und 5. Juni"},
          {:fr, "jours entre le 1 juin et le 5 juin"},
          {:es, "días entre el 1 de junio y el 5 de junio"}
        ] do
      assert "4 " <> _days = answer(source, locale), source
    end
  end

  test "in months and years, with what is left over in days" do
    for {locale, source, expected} <- [
          {:en, "months until June 1", "5 months, 5 days"},
          {:en, "months until June", "5 months, 5 days"},
          {:en, "months until June 27", "6 months"},
          {:en, "months until June 27, 2030", "42 months"},
          {:en, "months since June 1", "6 months, 26 days"},
          {:en, "years until June 1, 2030", "3 years, 5 months, 5 days"},
          {:de, "Monate bis 1. Juni", "5 Monate, 5 Tage"},
          {:fr, "mois jusqu'au 1 juin", "5 mois et 5 jours"},
          {:es, "años desde 1 de junio de 2020", "6 años, 6 meses y 26 días"}
        ] do
      assert answer(source, locale) == expected, source
    end
  end

  test "a span is converted to one unit" do
    assert answer("today to June 1 in days") == "156 days"
    assert answer("now to 6pm in hours") == "6 hours"
    assert answer("June 5 - June 1 in days") == "4 days"
    assert answer("June 1 - June 5 in hours") == "96 hours"
  end

  test "a day that has gone is not counted to" do
    assert answer("days until June 1, 2025") == {:error, {:interval, :order}}
  end

  test "a period is counted to its first day, and from it" do
    assert answer("days until June") == "156 days"
    assert answer("days since June") == "209 days"
    assert answer("days until Q2 2027") == "95 days"
    assert answer("days until 2028") == "370 days"
    assert answer("how long until 2028") == "1 year, 5 days"
  end

  test "one unit before a date is still a date" do
    assert answer("month before June 1") == "May 1, 2027"
    assert answer("day before June 1") == "May 31, 2027"
    assert answer("3 days before June 1") == "May 29, 2027"
  end
end
