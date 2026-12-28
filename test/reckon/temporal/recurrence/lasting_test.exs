defmodule Reckon.Temporal.Recurrence.LastingTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a repeat goes on for as long as the line says" do
    assert_answers([
      {:en, "every day for 3 days", "Dec 27, 2026, Dec 28, 2026, Dec 29, 2026"},
      {:en, "every month for 3 months", "Dec 27, 2026, Jan 27, 2027, Feb 27, 2027"},
      {:en, "every other day for a week from June 1, 2027",
       "Jun 1, 2027, Jun 3, 2027, Jun 5, 2027, Jun 7, 2027"},
      {:de, "jeden Montag 3 Wochen lang", "28.12.2026, 04.01.2027, 11.01.2027"},
      {:fr, "tous les lundis pendant 3 semaines", "28 déc. 2026, 4 janv. 2027, 11 janv. 2027"},
      {:es, "cada lunes durante 3 semanas", "28 dic 2026, 4 ene 2027, 11 ene 2027"},
      {:ja, "毎週月曜日を3週間", "2026/12/28, 2027/01/04, 2027/01/11"}
    ])
  end

  test "or comes so many times" do
    assert_answers([
      {:en, "every Monday 3 times", "Dec 28, 2026, Jan 4, 2027, Jan 11, 2027"},
      {:en, "every 2 weeks, 3 times", "Dec 27, 2026, Jan 10, 2027, Jan 24, 2027"},
      {:de, "jeden Montag dreimal", "28.12.2026, 04.01.2027, 11.01.2027"},
      {:de, "jeden Montag 3-mal", "28.12.2026, 04.01.2027, 11.01.2027"}
    ])
  end

  test "once and twice are so many times" do
    assert_answers([
      {:en, "every Monday once", "Dec 28, 2026"},
      {:en, "every Monday twice", "Dec 28, 2026, Jan 4, 2027"},
      {:en, "every other Monday twice", "Dec 28, 2026, Jan 11, 2027"},
      {:de, "jeden Montag einmal", "28.12.2026"},
      {:fr, "chaque lundi une fois", "28 déc. 2026"},
      {:es, "cada lunes una vez", "28 dic 2026"},
      {:ja, "毎週月曜日1回", "2026/12/28"}
    ])
  end

  test "how often in each is not how many" do
    assert_answers([
      {:en, "every week 3 times", :refused},
      {:en, "3 times every Monday", :refused},
      {:en, "gym twice every Monday", :refused},
      {:en, "every day twice", :refused},
      {:de, "Sport dreimal jeden Montag", :refused}
    ])
  end

  test "a length that nothing ties to the repeat is refused" do
    assert_answers([
      {:en, "every Monday 3 weeks", :refused},
      {:en, "every Monday for 9999999 years", :refused},
      {:en, "every day for 9000 years", :refused},
      {:en, "every day until June 1, 2027 4 times", :refused}
    ])
  end

  test "a length that is no number of days is a remark" do
    assert_answers([
      {:en, "gym 45 minutes every Monday for 2 weeks", "Dec 28, 2026, Jan 4, 2027"}
    ])
  end

  test "hours after a time are how long each lasts" do
    for {locale, line, written} <- [
          {:en, "every Monday at 9am for 8 hours", "every Monday from 9am to 5pm"},
          {:en, "every Monday at 9am for an hour", "every Monday from 9am to 10am"},
          {:en, "every Monday at 9am for 1.5 hours", "every Monday from 9am to 10:30am"},
          {:en, "every Monday at 10pm for 3 hours", "every Monday from 10pm to 1am"},
          {:en, "every Monday at 9am for 8 hours for 3 weeks",
           "every Monday from 9am to 5pm for 3 weeks"},
          {:de, "jeden Montag um 9 Uhr zwei Stunden lang", "jeden Montag von 9 bis 11 Uhr"},
          {:fr, "chaque lundi à 9h pendant 2 heures", "chaque lundi de 9h à 11h"},
          {:es, "cada lunes a las 9:00 durante 2 horas", "cada lunes de 9:00 a 11:00"},
          {:ja, "毎週月曜日9時から2時間", "毎週月曜日9時から11時"}
        ] do
      assert dates(line, locale) == dates(written, locale), line
    end

    assert_answers([
      {:en, "every Monday at 9am for 30 hours", :refused},
      {:en, "every Monday for 8 hours", :refused}
    ])
  end

  defp dates(line, locale) do
    options = [locale: locale, reference_datetime: ~U[2026-12-27 12:00:00Z]]
    [%{formatted: formatted}] = Reckon.Sheet.new(line, options).lines

    assert is_binary(formatted), line
    formatted
  end
end
