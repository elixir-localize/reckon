defmodule Reckon.Tokenizer.DayHoursTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "two numbers beside a day are hours, whatever the day is" do
    assert_answers([
      {:en, "June 5 9 to 5", "8 hours"},
      {:en, "Christmas 9-5", "8 hours"},
      {:en, "tomorrow 9 to 17", "8 hours"},
      {:de, "5. Juni 9-17 Uhr", "8 Stunden"},
      {:fr, "de 9 à 17 le 5 juin", "8 heures"},
      {:en, "every June 5 9 to 5 2 times",
       "Jun 5, 2027, 9:00 AM – 5:00 PM; Jun 5, 2028, 9:00 AM – 5:00 PM"}
    ])
  end

  test "an hour before a day needs nothing else to say that it is one" do
    assert_answers([
      {:en, "at 9 on Monday", "Dec 28, 2026, 9:00 AM"},
      {:en, "at 3 on Monday", "Dec 28, 2026, 3:00 PM"},
      {:de, "um 3 am Montag", "28.12.2026, 03:00"},
      {:es, "a las 9 el lunes", "28 dic 2026, 9:00"},
      {:en, "at 30 on Monday", :refused}
    ])
  end

  test "numbers that are days or a count are no hours" do
    assert {:ok, {:repeat, {1, "month"}, [days: [5, 6, 7, 8, 9, 10]], []}} =
             Reckon.parse("every month from 5 to 10", locale: :en)

    assert {:error, {:unexpected, _count}} = Reckon.parse("every day 10-12 people", locale: :en)
  end

  test "Friday the 13th keeps its day" do
    assert {:ok, {:at, {:named_day, 5, {:day, :coming, 13}}, {:time, 22, 0, 0}}} =
             Reckon.parse("vendredi 13 jusqu'à 22h", locale: :fr)
  end

  test "an hour with its own part of the day keeps it" do
    assert_answers([
      {:de, "um 6 Uhr abends jeden Montag",
       "5 Termine · 28.12.2026, 18:00; 04.01.2027, 18:00; 11.01.2027, 18:00; 18.01.2027, 18:00 …"},
      {:it, "alle 6 di sera ogni lunedì",
       "5 date · 28 dic 2026, 18:00; 4 gen 2027, 18:00; 11 gen 2027, 18:00; 18 gen 2027, 18:00 …"},
      {:de, "um 9 am Montag abends", "28.12.2026, 21:00"}
    ])
  end

  test "two numbers after the days of a weekend or the week are hours" do
    for {locale, line} <- [
          en: "weekend 9-17",
          de: "Wochenende 9-17",
          fr: "week-end 9h-17h",
          es: "fines de semana 9-17",
          it: "fine settimana 9-17",
          ja: "週末9時-17時"
        ] do
      assert {^line, {:ok, {:repeat, _every, [weekdays: [nil: 6, nil: 7]], [during: _hours]}}} =
               {line, Reckon.parse(line, locale: locale)}
    end
  end

  test "a day and the hours after it are no month" do
    assert_answers([{:de, "Samstag 10-14", "4 Stunden"}])
  end
end
