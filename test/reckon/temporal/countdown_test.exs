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

  test "a day that has gone is not counted to, and a month is no day" do
    assert answer("days until June 1, 2025") == {:error, {:interval, :order}}
    assert answer("days until June") == {:error, :not_a_day}
  end

  test "one unit before a date is still a date" do
    assert answer("day before June 1") == "May 31, 2027"
    assert answer("3 days before June 1") == "May 29, 2027"
  end
end
