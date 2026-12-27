defmodule Reckon.Temporal.Recurrence.LeftOutTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a day with no year is left out in every year, and one with a year in that" do
    assert_answers([
      {:en, "every Monday 2 times except January 4", "Dec 28, 2026, Jan 11, 2027"},
      {:en, "every January 4 2 times except January 4, 2028", "Jan 4, 2027, Jan 4, 2029"},
      {:en, "every June 5 2 times except 2028", "Jun 5, 2027, Jun 5, 2029"},
      {:en, "every Christmas 2 times except in 2027", "Dec 25, 2028, Dec 25, 2029"}
    ])
  end

  test "days that say their month once" do
    for {locale, source} <- [
          {:en, "every Monday 2 times except January 4 and 11"},
          {:en, "every Monday 2 times except January 4, 11"},
          {:de, "jeden Montag zweimal außer am 4. und 11. Januar"},
          {:fr, "chaque lundi 2 fois sauf les 4 et 11 janvier"},
          {:es, "cada lunes 2 veces excepto el 4 y el 11 de enero"},
          {:ja, "1月4日と11日を除く毎週月曜日2回"}
        ] do
      dates =
        for day <- ["2026-12-28", "2027-01-18"], do: day |> Date.from_iso8601!() |> medium(locale)

      assert {source, answer(source, locale)} == {source, Enum.join(dates, ", ")}
    end
  end

  test "months, holidays and weekdays beside a day" do
    assert_answers([
      {:en, "every Monday 2 times except in January", "Dec 28, 2026, Feb 1, 2027"},
      {:en, "every Friday 2 times except New Year's Day", "Jan 8, 2027, Jan 15, 2027"},
      {:en, "every day until January 4, 2027 except December 28 to 30", :refused},
      {:en, "every day until January 4, 2027 except Sunday and January 1, 2 and 3",
       "5 dates · \u2068Dec 28, 2026, Dec 29, 2026, Dec 30, 2026, Dec 31, 2026\u2069 …"}
    ])
  end

  test "an exception that is not read whole is refused" do
    assert_answers([
      {:en, "every Monday except the first", :refused},
      {:en, "every Monday except 4", :refused},
      {:en, "every Monday except June 31", :refused},
      {:en, "every Monday except June 7 to June 21", :refused}
    ])
  end

  defp medium(date, locale) do
    {:ok, written} = Localize.Date.to_string(date, locale: locale, format: :medium)

    String.replace(written, ~r/[\x{A0}\x{202F}]/u, " ")
  end
end
