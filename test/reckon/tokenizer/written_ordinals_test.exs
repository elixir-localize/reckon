defmodule Reckon.Tokenizer.WrittenOrdinalsTest do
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

  test "an ordinal in digits is a position in each language" do
    for {locale, source, expected} <- [
          {:de, "2. Montag im Juni 2027", "14.06.2027"},
          {:de, "5. Tag des Monats", "5. Dezember 2026"},
          {:fr, "2e lundi de juin 2027", "14 juin 2027"},
          {:fr, "2ème lundi de juin 2027", "14 juin 2027"},
          {:fr, "1er jour d'octobre 2027", "1 octobre 2027"},
          {:fr, "21e jour de l'année", "21 janvier 2026"},
          {:es, "2.º lunes de junio de 2027", "14 jun 2027"},
          {:es, "1.er lunes de junio de 2027", "7 jun 2027"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end

  test "and a day of the month or every other week in a repeat" do
    for {locale, source, dates} <- [
          {:de, "jede 2. Woche am Montag", "28.12.2026, 11.01.2027"},
          {:de, "jeden 2. Montag", "28.12.2026, 11.01.2027"},
          {:de, "jeden Freitag den 13.", "13.08.2027, 13.10.2028"},
          {:de, "am 15. jedes Monats", "15.01.2027, 15.02.2027"},
          {:de, "1. und 3. Montag im Monat", "04.01.2027, 18.01.2027"},
          {:fr, "chaque 2e lundi", "28 déc. 2026, 11 janv. 2027"},
          {:fr, "1er et 3e lundi du mois", "4 janv. 2027, 18 janv. 2027"}
        ] do
      assert {:ok, text} = answer(source, locale)
      assert text =~ dates, source
    end
  end

  test "two Spanish words are one ordinal" do
    for {locale, source, expected} <- [
          {:es, "vigésimo primero de junio de 2027", "21 de junio de 2027"},
          {:es, "vigésimo primer día de junio de 2027", "21 de junio de 2027"},
          {:es, "trigésimo primero de julio de 2027", "31 de julio de 2027"},
          {:es, "vigésimo segundo de junio de 2027", "22 de junio de 2027"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end

  test "a point that ends a sentence and a date in full are what they were" do
    for {locale, source, expected} <- [
          {:de, "3. Juni 2027", "3. Juni 2027"},
          {:de, "Ich habe 2. Dann 3", "2"},
          {:de, "2.5 + 1", "3,5"},
          {:en, "10 st", "10 stones"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end

  test "a quarter by its number is not two of them" do
    for {locale, source, reason} <- [
          {:de, "2. Quartal", :no_expression},
          {:en, "2nd quarter", :no_expression}
        ] do
      assert answer(source, locale) == {:error, reason}, source
    end
  end
end
