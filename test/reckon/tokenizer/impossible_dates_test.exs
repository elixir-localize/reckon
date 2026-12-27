defmodule Reckon.Tokenizer.ImpossibleDatesTest do
  use ExUnit.Case, async: true

  # A Sunday.
  @now ~U[2026-12-27 12:00:00Z]

  defp answer(source, locale) do
    Reckon.calculate(source,
      locale: locale,
      reference_datetime: @now,
      reference_date: DateTime.to_date(@now)
    )
  end

  test "a day that its month does not have is refused by its number" do
    for {locale, source, reason} <- [
          {:en, "February 30, 2026", {:no_such_day, 30}},
          {:en, "June 31", {:no_such_day, 31}},
          {:en, "31 June 2026", {:no_such_day, 31}},
          {:en, "31st of June", {:no_such_day, 31}},
          {:en, "31st day of February", {:no_such_day, 31}},
          {:en, "Feb 29, 2027", {:no_such_day, 29}},
          {:en, "29 February 2027", {:no_such_day, 29}},
          {:en, "February 29 2027", {:no_such_day, 29}},
          {:de, "29. Februar 2027", {:no_such_day, 29}},
          {:fr, "29 février 2027", {:no_such_day, 29}},
          {:es, "29 de febrero de 2027", {:no_such_day, 29}},
          {:en, "2026-02-30", {:no_such_day, 30}},
          {:de, "31. Juni", {:no_such_day, 31}},
          {:fr, "31 juin", {:no_such_day, 31}},
          {:es, "31 de junio", {:no_such_day, 31}},
          {:ja, "6月31日", {:no_such_day, 31}},
          {:en, "2026-13-01", {:unexpected, "2026-13-01"}}
        ] do
      assert answer(source, locale) == {:error, reason}, source
    end
  end

  test "a date there is and a subtraction are what they were" do
    for {locale, source, expected} <- [
          {:en, "February 29, 2028", "February 29, 2028"},
          {:en, "2000-50-25", "1,925"},
          {:en, "call 555-31-29", "495"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end
end
