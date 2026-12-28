defmodule Reckon.Tokenizer.SeveralPlacesTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "one time is on the clock of each place" do
    assert_answers([
      {:en, "9am in Berlin and Tokyo", "9:00 AM and 9:00 AM"},
      {:en, "9am in Berlin, Tokyo and Sydney", "9:00 AM, 9:00 AM, and 9:00 AM"},
      {:en, "hours until 9am in Berlin and Tokyo", "20 hours, 12 hours"},
      {:ja, "明日のベルリンと東京の9時", "2026/12/28 9:00、2026/12/28 9:00"}
    ])
  end

  test "a time in one place is told in each of the others" do
    assert_answers([
      {:en, "6pm Sydney in Berlin and Tokyo", "8:00 AM and 4:00 PM"},
      {:en, "6pm in Sydney to Berlin and to Tokyo", "8:00 AM and 4:00 PM"},
      {:en, "time in Berlin and Tokyo", "1:00 PM and 9:00 PM"}
    ])
  end

  test "a time with no day is on the day of the first" do
    assert_answers([
      {:en, "Monday at 9am in Berlin and 5pm in Tokyo",
       "Dec 28, 2026, 9:00 AM and Dec 28, 2026, 5:00 PM"},
      {:ja, "明日のベルリンの9時と東京の17時", "2026/12/28 9:00、2026/12/28 17:00"}
    ])
  end

  test "a place may be written straight after its time" do
    assert_answers([
      {:en, "6pm Sydney and 7pm Tokyo", "6:00 PM and 7:00 PM"},
      {:en, "9am EST and PST", "9:00 AM and 9:00 AM"}
    ])
  end

  test "a line that says more is not split" do
    assert_answers([
      {:en, "time difference between Berlin and Tokyo", "8 hours"},
      {:en, "difference between 9am in Berlin and 5pm in Tokyo", :refused}
    ])
  end
end
