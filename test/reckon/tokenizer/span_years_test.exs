defmodule Reckon.Tokenizer.SpanYearsTest do
  use ExUnit.Case, async: true

  # Late enough in the year that a June with no year is the next one.
  @now ~U[2026-12-27 12:00:00Z]

  defp answer(source, locale \\ :en) do
    Reckon.calculate(source,
      locale: locale,
      reference_datetime: @now,
      reference_date: DateTime.to_date(@now)
    )
  end

  test "a year said once is both ends'" do
    for {locale, source, expected} <- [
          {:en, "June 1 - June 5, 2026", "4 days"},
          {:en, "June 1 to June 5, 2026", "4 days"},
          {:en, "June 1, 2026 to June 5", "4 days"},
          {:en, "days from June 1 to June 5, 2026", "4 days"},
          {:en, "days between June 1 and June 5, 2026", "4 days"},
          {:en, "workdays from June 1 to June 5, 2026", "5"},
          {:de, "1. Juni bis 5. Juni 2026", "4 Tage"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end

  test "the year of an end is not that of a day in every year" do
    for {locale, source, expected} <- [
          {:en, "every June 5 until December 30, 2028", "Jun 5, 2027, Jun 5, 2028"},
          {:en, "every Christmas until December 30, 2028", "Dec 25, 2027, Dec 25, 2028"},
          {:de, "jeden 5. Juni bis 30. Dezember 2028", "05.06.2027, 05.06.2028"}
        ] do
      line =
        source
        |> Reckon.Sheet.new(locale: locale, reference_datetime: ~U[2026-12-27 12:00:00Z])
        |> Map.fetch!(:lines)
        |> hd()

      assert line.formatted == expected, source
    end
  end

  test "a span over the new year begins the year before" do
    assert answer("December 20 to January 5, 2027") == {:ok, "16 days"}
    assert answer("December 20 - January 5, 2025") == {:ok, "16 days"}
  end

  test "a difference with the later day first is within the year" do
    assert answer("June 5 - June 1, 2026") == {:ok, "4 days"}
  end
end
