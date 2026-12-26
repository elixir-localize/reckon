defmodule Reckon.Temporal.LetteredTimeTest do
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

  test "minutes after an h are of the clock where something says so" do
    for {locale, source, expected} <- [
          {:fr, "18h00", "18:00"},
          {:fr, "à 9h30", "09:30"},
          {:fr, "09h30", "09:30"},
          {:es, "a las 9h30", "9:30"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end

  test "and at either end of a range" do
    for {locale, source, expected} <- [
          {:fr, "9h30-17h", "7 heures et 30 minutes"},
          {:fr, "9h30 - 17h", "7 heures et 30 minutes"},
          {:fr, "9h-9h30", "30 minutes"},
          {:fr, "de 9h30 à 17h", "7 heures et 30 minutes"},
          {:fr, "demain de 9h à 17h", "8 heures"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end

  test "a length of time is no time of day" do
    for {locale, source, expected} <- [
          {:fr, "2h30", "2,5\u00A0heures"},
          {:fr, "2h30 + 1h", "3,5\u00A0heures"},
          {:fr, "2h30 - 1h", "1,5\u00A0heure"},
          {:fr, "8h30 - 7h", "1,5\u00A0heure"},
          {:fr, "9h - 8h30", "0,5\u00A0heure"},
          {:fr, "0h45", "0,75\u00A0heure"},
          {:fr, "1 h 30 + 2 h", "3,5\u00A0heures"},
          {:fr, "2h30 * 20 €/h", "50,00\u00A0€"},
          {:fr, "travail 2h30 à 20 €/h", "50,00\u00A0€"},
          {:es, "2h30 + 1h", "3,5 horas"},
          {:en, "2h30", "2.5 hours"},
          {:fr, "5h", "5\u00A0heures"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end

    for source <- ["2h75", "2h5", "1 h 30 €"] do
      assert {:error, _reason} = answer(source, :fr), source
    end
  end
end
