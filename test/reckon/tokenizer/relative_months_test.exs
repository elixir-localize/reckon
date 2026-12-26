defmodule Reckon.Tokenizer.RelativeMonthsTest do
  use ExUnit.Case, async: true

  # A Sunday.
  @now ~U[2026-12-27 12:00:00Z]

  defp answer(source, locale \\ :en) do
    Reckon.calculate(source,
      locale: locale,
      reference_datetime: @now,
      reference_date: DateTime.to_date(@now)
    )
  end

  test "a month named from today has a year" do
    for {locale, source, expected} <- [
          {:en, "last June", "June 2026"},
          {:en, "this June", "June 2026"},
          {:en, "next June", "June 2027"},
          {:en, "last December", "December 2025"},
          {:en, "next December", "December 2027"},
          {:en, "last June 15", "June 15, 2026"},
          {:en, "next May + 2 months", "July 2027"},
          {:de, "letzter Juni", "Juni 2026"},
          {:de, "nächster Mai", "Mai 2027"},
          {:fr, "mars dernier", "mars 2026"},
          {:fr, "juin prochain", "juin 2027"},
          {:es, "junio pasado", "junio de 2026"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end

  test "and one with nothing before it is the nearest" do
    for {locale, source, expected} <- [
          {:en, "June", "June 2027"},
          {:en, "November", "November 2026"},
          {:en, "June 2026", "June 2026"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end

  test "a date in a year named from today" do
    for {locale, source, expected} <- [
          {:en, "1 June last year", "June 1, 2025"},
          {:en, "June 1st of next year", "June 1, 2027"},
          {:en, "June 1 this year", "June 1, 2026"},
          {:en, "June last year", "June 2025"},
          {:en, "Thursday June 5 last year", "June 5, 2025"},
          {:en, "June 1 last year + 3 days", "June 4, 2025"},
          {:en, "June 1 last year to June 1 this year", "1 year"},
          {:de, "1. Juni letztes Jahr", "1. Juni 2025"},
          {:de, "1. Juni des letzten Jahres", "1. Juni 2025"},
          {:de, "1. Juni nächsten Jahres", "1. Juni 2027"},
          {:fr, "1 juin l'année dernière", "1 juin 2025"},
          {:fr, "1er juin de l'année prochaine", "1 juin 2027"},
          {:es, "1 de junio del año pasado", "1 de junio de 2025"},
          {:es, "1 de junio del año que viene", "1 de junio de 2027"},
          {:ja, "去年の6月1日", "2025年6月1日"},
          {:ja, "来年6月", "2027年6月"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end

    assert {:error, _reason} = answer("Feb 29 last year")
  end
end
