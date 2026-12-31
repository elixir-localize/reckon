defmodule Reckon.Tokenizer.BareDaysTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a day of the month with no month is the next one" do
    assert_answers([
      {:en, "rent due on the 1st", "January 1, 2027"},
      {:en, "days until the 5th", "9 days"},
      {:de, "am 15.", "15. Januar 2027"},
      {:fr, "le 15", "15 janvier 2027"},
      {:es, "el día 15", "15 de enero de 2027"}
    ])
  end

  test "an ordinal of anything else is no day" do
    assert_answers([
      {:en, "the 2nd attempt", :refused},
      {:en, "Henry the 8th", :refused}
    ])
  end

  test "a day of the month is asked about as a workday" do
    Reckon.Answers.assert_answers([
      {:en, "is the 15th a workday", "yes"},
      {:en, "is June 15 a workday", "yes"},
      {:de, "ist der 15. ein Arbeitstag", "ja"},
      {:fr, "le 15 est-il un jour ouvrable", "oui"},
      {:es, "es el 15 un día laborable", "sí"},
      {:ja, "15日は営業日ですか", "はい"}
    ])
  end

  test "a day of the month stands in a longer phrase" do
    assert_answers([
      {:en, "9am on the 15th", "Jan 15, 2027, 9:00 AM"},
      {:en, "week of the 15th", "Jan 10 – 16, 2027"},
      {:es, "días hasta el día 15", "19 días"},
      {:ja, "15日は何曜日", "金曜日"},
      {:ja, "15日の3日後", "2027年1月18日"},
      {:ja, "15日まで何日", "19 日"}
    ])
  end

  test "a Japanese number of days is a length where a length is asked for" do
    assert_answers([{:ja, "1日は何時間", "24 時間"}])
  end

  test "the next one and the last one are said beside it" do
    assert_answers([
      {:en, "the next 13th", "January 13, 2027"},
      {:en, "days until the next 13th", "17 days"},
      {:en, "last 13th", "December 13, 2026"},
      {:de, "am letzten 13.", "13. Dezember 2026"},
      {:fr, "le 13 dernier", "13 décembre 2026"},
      {:fr, "le prochain 13", "13 janvier 2027"},
      {:es, "el pasado 13", "13 de diciembre de 2026"},
      {:en, "every Monday until the next 13th", "Dec 28, 2026, Jan 4, 2027, Jan 11, 2027"},
      {:fr, "chaque lundi jusqu'au 13 prochain", "28 déc. 2026, 4 janv. 2027, 11 janv. 2027"},
      {:en, "every Monday until the big 13th", :refused},
      {:en, "every Monday last 13th", :refused},
      {:en, "the last 13th and 15th", "December 13, 2026 and December 15, 2026"},
      {:en, "the last 13th and the 15th", "December 13, 2026 and January 15, 2027"},
      {:en, "next 3rd attempt", :refused}
    ])
  end

  test "a day beside another day is no length in Japanese" do
    assert_answers([
      {:ja, "13日と金曜日", "2027年1月13日、2027年1月1日"},
      {:ja, "13日の金曜日と土曜日", "2027年8月13日、2027年1月2日"},
      {:ja, "13日とクリスマス", "2027年1月13日、2027年12月25日"},
      {:ja, "月曜日と13日", "2026年12月28日、2027年1月13日"},
      {:ja, "13日と15日", "2027年1月13日、2027年1月15日"},
      {:ja, "6月5日と13日", "2027年6月5日、2027年6月13日"},
      {:ja, "13日と3時間", "13.125 日"}
    ])
  end

  test "a day with the time that something goes on until" do
    assert_answers([
      {:en, "the 13th until 9am", "Jan 13, 2027, 9:00 AM"},
      {:fr, "le 13 jusqu'à 9h", "13 janv. 2027, 09:00"},
      {:es, "el 13 hasta las 9:00", "13 ene 2027, 9:00"}
    ])
  end

  test "a day with the hours on one side of a time" do
    assert_answers([
      {:en, "the 13th after 9am", "Jan 13, 2027, 9:00 AM – 12:00 AM"},
      {:de, "am 13. nach 9 Uhr", "13.01.2027, 09:00 – 00:00"},
      {:en, "the 13th before noon", "Jan 13, 2027, 12:00 AM – 12:00 PM"}
    ])
  end
end
