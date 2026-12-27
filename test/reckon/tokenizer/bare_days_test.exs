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
      {:en, "the 2nd attempt", "2"},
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
end
