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
      {:en, "every day until January 1, 2027 except December 28 to 30",
       "Dec 27, 2026, Dec 31, 2026, Jan 1, 2027"},
      {:en, "every day until January 4, 2027 except Sunday and January 1, 2 and 3",
       "5 dates · Dec 28, 2026, Dec 29, 2026, Dec 30, 2026, Dec 31, 2026 …"}
    ])
  end

  test "an exception that is not read whole is refused" do
    assert_answers([
      {:en, "every Monday except the first of June", :refused},
      {:en, "every day except the last day of the year", :refused},
      {:en, "every Monday 3 times except the last", :refused},
      {:en, "every Monday except 4", :refused},
      {:en, "every Monday except June 31", :refused}
    ])
  end

  test "a place is in each month, or in the whole of a repeat that begins or ends" do
    assert_answers([
      {:en, "every Monday until January 25, 2027 except the first",
       "Jan 4, 2027, Jan 11, 2027, Jan 18, 2027, Jan 25, 2027"},
      {:en, "every Monday until January 11, 2027 except the last", "Dec 28, 2026, Jan 4, 2027"},
      {:en, "every Monday until January 11, 2027 except the first Monday of the month",
       "Dec 28, 2026, Jan 11, 2027"}
    ])
  end

  test "a range has its first day and its last" do
    assert_answers([
      {:en, "every day until January 4, 2027 except December 28 to January 2",
       "Dec 27, 2026, Jan 3, 2027, Jan 4, 2027"},
      {:en, "every June 5 2 times except 2028 to 2030", "Jun 5, 2027, Jun 5, 2031"}
    ])
  end

  test "a count after the exception" do
    assert_answers([
      {:en, "every Monday except January 4 and 2 times", "Dec 28, 2026, Jan 11, 2027"},
      {:es, "cada lunes excepto el 4 de enero 2 veces", "28 dic 2026, 11 ene 2027"}
    ])
  end

  defp medium(date, locale) do
    {:ok, written} = Localize.Date.to_string(date, locale: locale, format: :medium)

    String.replace(written, ~r/[\x{A0}\x{202F}]/u, " ")
  end

  test "a weekday that no month has is refused" do
    for position <- ["0", "12", "12.51"] do
      assert {:error, _reason} =
               Reckon.calculate("第#{position}月曜日を除く毎週月曜日", locale: :ja)
    end
  end

  test "a day counted from another is left out" do
    assert_answers([
      {:en, "every day from March 26, 2027 until March 29, 2027 except the day before Easter",
       "Mar 26, 2027, Mar 28, 2027, Mar 29, 2027"},
      {:ja, "2026年12月30日まで毎日、1月1日の3日前を除く", "2026/12/27, 2026/12/28, 2026/12/30"}
    ])
  end

  test "the first two and the last two are left out, whichever word comes first" do
    [first, last] = [[{:weekday, 1, 1}, {:weekday, 2, 1}], [{:weekday, -1, 1}, {:weekday, -2, 1}]]

    for {locale, line, days} <- [
          {:en, "every Monday at 9am except the first two", first},
          {:en, "every Monday except the first 2 at 9am", first},
          {:de, "jeden Montag außer den ersten beiden um 9 Uhr", first},
          {:fr, "chaque lundi sauf les deux premiers à 9h", first},
          {:es, "cada lunes excepto los dos primeros a las 9:00", first},
          {:it, "ogni lunedì tranne i primi due alle 9:00", first},
          {:ja, "最初の2回を除く毎週月曜日9時", first},
          {:en, "every Monday except the last two at 9am", last},
          {:de, "jeden Montag außer den letzten zwei um 9 Uhr", last},
          {:fr, "chaque lundi sauf les 2 derniers à 9h", last},
          {:es, "cada lunes excepto los dos últimos a las 9:00", last},
          {:it, "ogni lunedì tranne gli ultimi due alle 9:00", last},
          {:ja, "最後の2回を除く毎週月曜日9時", last}
        ] do
      assert {^line, {:ok, {:repeat, _every, _which, bounds}}} =
               {line, Reckon.parse(line, locale: locale)}

      assert {line, bounds[:at], bounds[:except]} == {line, {:time, 9, 0, 0}, days}
    end
  end

  # `every Monday at 9am except the first two` was 9:00 AM.
  test "a repeat that leaves out what is not read is refused" do
    for {locale, line} <- [
          en: "every Monday except foo",
          en: "every month except the first two"
        ] do
      assert {^line, {:error, _reason}} = {line, Reckon.parse(line, locale: locale)}
    end
  end

  test "a weekend that is left out is its two days" do
    for {locale, line} <- [
          en: "every day except the weekend 5 times",
          de: "jeden Tag außer am Wochenende 5 Mal",
          fr: "chaque jour sauf le week-end 5 fois",
          es: "cada día excepto el fin de semana 5 veces",
          it: "ogni giorno tranne il fine settimana 5 volte"
        ] do
      which = [weekdays: for(weekday <- 1..5, do: {nil, weekday})]

      assert {line, Reckon.parse(line, locale: locale)} ==
               {line, {:ok, {:repeat, {1, "week"}, which, [times: 5]}}}
    end
  end
end
