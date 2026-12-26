defmodule Reckon.Tokenizer.WrittenFractionsTest do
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

  test "a fraction before a unit or a currency is that much of one" do
    for {locale, source, expected} <- [
          {:en, "1/2 kg", "0.5 kilograms"},
          {:en, "3/4 cup", "0.75 cups"},
          {:en, "1/2 mile in km", "0.804672 kilometers"},
          {:en, "1/2 EUR", "€0.50"},
          {:en, "1/2 EUR + 1 EUR", "€1.50"},
          {:en, "1/2 dollar", "$0.50"},
          {:en, "1/2 million EUR", "€500,000.00"},
          {:en, "1/2% of 200", "1"},
          {:de, "1/2 kg", "0,5 Kilogramm"},
          {:fr, "1/2 heure", "0,5 heure"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end

  test "and after a whole number it is added to it" do
    for {locale, source, expected} <- [
          {:en, "1 1/2 cups", "1.5 cups"},
          {:en, "2 1/2 * 3", "7.5"},
          {:en, "5 3/4", "5.75"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end

  test "a rate, a division and a date are what they were" do
    for {locale, source, expected} <- [
          {:en, "60/2 hours", "30 per hour"},
          {:en, "1/2 * 4", "2"},
          {:en, "1/2/2026", "January 2, 2026"},
          {:en, "8/100 km", "0.08 per kilometer"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end
end
