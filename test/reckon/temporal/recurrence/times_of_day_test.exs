defmodule Reckon.Temporal.Recurrence.TimesOfDayTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a time is on every day of the repeat" do
    assert_answers([
      {:en, "every Monday 3 times at 9am",
       "Dec 28, 2026, 9:00 AM; Jan 4, 2027, 9:00 AM; Jan 11, 2027, 9:00 AM"},
      {:en, "every day until tomorrow at 9", "Dec 28, 2026, 9:00 AM"},
      {:en, "first Monday of June 2027 at 9am", "Jun 7, 2027, 9:00 AM"},
      {:en, "Mondays 2 times at 9am", "Dec 28, 2026, 9:00 AM; Jan 4, 2027, 9:00 AM"},
      {:es, "los lunes 2 veces", "28 dic 2026, 4 ene 2027"},
      {:de, "jeden Montag um 17 Uhr 1 Mal", "28.12.2026, 17:00"},
      {:de, "jeden Montag dreimal um 9 Uhr",
       "28.12.2026, 09:00; 04.01.2027, 09:00; 11.01.2027, 09:00"},
      {:ja, "毎週月曜日9時3回", "2026/12/28 9:00; 2027/01/04 9:00; 2027/01/11 9:00"}
    ])
  end

  # It is noon.
  test "one that is over today is not one of them, unless the repeat begins today" do
    assert_answers([
      {:en, "every Sunday 1 time at 9am", "Jan 3, 2027, 9:00 AM"},
      {:en, "every Sunday 1 time at 6pm", "Dec 27, 2026, 6:00 PM"},
      {:en, "every Sunday 1 time from 9am to 5pm", "Dec 27, 2026, 9:00 AM – 5:00 PM"},
      {:en, "every Sunday from today 1 time at 9am", "Dec 27, 2026, 9:00 AM"}
    ])
  end

  test "two times are from one to the other" do
    assert_answers([
      {:en, "every Monday 1 time between 9 and 5pm", "Dec 28, 2026, 9:00 AM – 5:00 PM"},
      {:en, "every Monday 1 time between 2 and 5pm", "Dec 28, 2026, 2:00 PM – 5:00 PM"},
      {:en, "every Monday 1 time between 10 and 2am", "Dec 28, 2026, 10:00 PM – 2:00 AM"},
      {:en, "every Monday 1 time from 10pm to 2am", "Dec 28, 2026, 10:00 PM – 2:00 AM"},
      {:es, "cada lunes 1 vez de las 9:00 a las 17:00", "28 dic 2026, 9:00 – 17:00"},
      {:de, "jeden Montag 9 bis 17 Uhr bis 3. Januar 2027", "28.12.2026, 09:00 – 17:00"}
    ])
  end

  test "each of several times is one of the repeat" do
    assert_answers([
      {:en, "every Monday 3 times at 9am and 5pm",
       "Dec 28, 2026, 9:00 AM; Dec 28, 2026, 5:00 PM; Jan 4, 2027, 9:00 AM"},
      {:en, "every Monday 2 times at 9 and 5", "Dec 28, 2026, 9:00 AM; Dec 28, 2026, 5:00 PM"},
      {:en, "every Monday 1 time at 5pm and 9am", "Dec 28, 2026, 9:00 AM"},
      {:de, "jeden Montag 9 bis 12 und von 14 bis 17 Uhr 1 Mal", "28.12.2026, 09:00 – 12:00"}
    ])
  end

  # Noon in London is 11 PM in Sydney, and 2 AM in Honolulu.
  test "a time on another clock has its days there" do
    assert_answers([
      {:en, "every Sunday 1 time at 6pm Sydney", "Jan 3, 2027, 6:00 PM"},
      {:en, "every Sunday 1 time at 6pm Honolulu", "Dec 27, 2026, 6:00 PM"}
    ])
  end

  test "the place of a repeat may follow `in`, before its time or after it" do
    assert_answers([
      {:en, "every Sunday 1 time at 6pm in Honolulu", "Dec 27, 2026, 6:00 PM"},
      {:en, "every Sunday 1 time in Sydney at 6pm", "Jan 3, 2027, 6:00 PM"},
      {:en, "every Sunday 1 time at 6pm in Sapporo", "Jan 3, 2027, 6:00 PM"},
      {:de, "jeden Sonntag 1 Mal um 18 Uhr in Honolulu", "27.12.2026, 18:00"}
    ])
  end

  test "one side of a time is as far as the day goes" do
    assert_answers([
      {:en, "every Monday before noon until January 1", "Dec 28, 2026, 12:00 AM – 12:00 PM"},
      {:en, "every Monday after 5pm 1 time", "Dec 28, 2026, 5:00 PM – 12:00 AM"},
      {:it, "ogni lunedì prima di mezzogiorno 1 volta", "28 dic 2026, 00:00 – 12:00"},
      {:en, "every Monday shortly before noon", :refused},
      {:en, "every Monday before midnight 1 time", "Dec 28, 2026, 12:00 AM – 12:00 AM"},
      {:en, "every Monday 1 time until 6pm", "Dec 28, 2026, 12:00 AM – 6:00 PM"},
      {:en, "every Monday 1 time from 9am", "Dec 28, 2026, 9:00 AM – 12:00 AM"},
      {:en, "every evening after 7 for 1 day", "Dec 27, 2026, 7:00 PM – 9:00 PM"},
      {:de, "jeden Morgen vor 9 Uhr für 2 Tage", "28.12.2026, 05:00 – 09:00"},
      {:en, "every Monday after midnight", :refused},
      {:en, "every morning after 5pm", :refused},
      {:en, "every month until 6", :refused}
    ])
  end

  test "two sides are the hours between them, or the two ends of the day" do
    assert_answers([
      {:en, "every Monday 1 time after 9am and before 5pm", "Dec 28, 2026, 9:00 AM – 5:00 PM"},
      {:en, "every Monday before 9am and after 5pm for 2 weeks",
       "Dec 28, 2026, 12:00 AM – 9:00 AM; Dec 28, 2026, 5:00 PM – 12:00 AM; " <>
         "Jan 4, 2027, 12:00 AM – 9:00 AM; Jan 4, 2027, 5:00 PM – 12:00 AM"}
    ])
  end

  test "a part of the day makes hours of two numbers" do
    assert_answers([
      {:en, "every Monday evening 7 to 9 for 1 week", "Dec 28, 2026, 7:00 PM – 9:00 PM"},
      {:en, "every Monday evening 7-9 for 1 week", "Dec 28, 2026, 7:00 PM – 9:00 PM"},
      {:de, "jeden Montagabend 19-21 für 1 Woche", "28.12.2026, 19:00 – 21:00"},
      {:en, "every Monday evening 7 to 9 people", :refused}
    ])
  end

  test "a number that is added to the hours is not left out" do
    assert_answers([
      {:en, "every Monday from 9am to 5pm plus 5", :refused},
      {:en, "every Monday 9am-5pm - 5", :refused},
      {:es, "cada lunes de 22:00 a 2:00 * 2", :refused}
    ])
  end

  test "a bare five is after noon where hours have AM and PM" do
    assert_answers([
      {:en, "every Monday 1 time after 5", "Dec 28, 2026, 5:00 PM – 12:00 AM"},
      {:en, "every Monday 2 times at 9 and 5", "Dec 28, 2026, 9:00 AM; Dec 28, 2026, 5:00 PM"},
      {:en, "every morning at 5 for 2 days", "Dec 28, 2026, 5:00 AM"},
      {:fr, "chaque lundi 1 fois à 5h", "28 déc. 2026, 05:00"}
    ])
  end

  test "times that are no span are refused, and so is one on two clocks" do
    assert_answers([
      {:en, "every Monday at 9am Sydney in Berlin", :refused},
      {:en, "every Monday at 9am and from 1pm to 5pm", :refused},
      {:en, "every Monday from 9am to 9am", :refused},
      {:en, "every day until June 1, 2027 4 times", :refused}
    ])
  end

  # A day from midnight until midnight has no end before a length is found, and was refused.
  test "a repeat may begin at midnight" do
    for {source, locale} <- [
          {"every Monday from midnight for 2 hours", :en},
          {"every Monday from 12am for 2 hours", :en},
          {"jeden Montag ab Mitternacht für 2 Stunden", :de},
          {"chaque lundi à partir de minuit pendant 2 heures", :fr},
          {"cada lunes desde medianoche durante 2 horas", :es},
          {"ogni lunedì da mezzanotte per 2 ore", :it},
          {"毎週月曜日の午前0時から2時間", :ja}
        ] do
      assert {source, Reckon.parse(source, locale: locale)} ==
               {source,
                {:ok,
                 {:repeat, {1, "week"}, [weekdays: [nil: 1]],
                  [during: {{:time, 0, 0, 0}, {:time, 2, 0, 0}}]}}}
    end
  end
end
