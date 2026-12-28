defmodule Reckon.Tokenizer.SeveralTimesTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "two times of one day are two answers, in order of the clock" do
    assert_answers([
      {:en, "tomorrow at 9am and 5pm", "Dec 28, 2026, 9:00 AM and Dec 28, 2026, 5:00 PM"},
      {:en, "tomorrow at 5pm and 9am", "Dec 28, 2026, 9:00 AM and Dec 28, 2026, 5:00 PM"},
      {:en, "6pm and 7pm", "6:00 PM and 7:00 PM"}
    ])
  end

  test "what is asked is asked of each time" do
    assert_answers([
      {:en, "hours until 9am and 5pm", "21 hours, 5 hours"},
      {:en, "hours until 9am in Berlin and 5pm in Tokyo", "20 hours, 20 hours"}
    ])
  end

  test "times that are only listed are not two answers" do
    assert_answers([
      {:en, "5pm, 6pm", :refused},
      {:en, "20 and 7pm", :refused}
    ])
  end

  test "each of two times has a place of its own" do
    assert_answers([
      {:en, "9am in Berlin and 5pm in Tokyo", "9:00 AM and 5:00 PM"},
      {:es, "las 9 en Berlín y las 17:00 en Tokio", "9:00 y 17:00"},
      {:en, "difference between 9am in Berlin and 5pm in Tokyo", :refused}
    ])
  end

  test "the hours from a time last as long as is said" do
    assert_answers([
      {:en, "Monday at 9am for 2 hours", "Dec 28, 2026, 9:00 AM – 11:00 AM"},
      {:en, "tomorrow at 9am and 5pm for 90 minutes",
       "Dec 28, 2026, 9:00 AM – 10:30 AM and Dec 28, 2026, 5:00 PM – 6:30 PM"},
      {:en, "Monday at 9am to 5pm for 2 hours", :refused}
    ])
  end

  test "a length from a time is paid for" do
    assert_answers([
      {:en, "Monday at 9am for 8 hours at $20/hour", "$160.00"},
      {:en, "9am for 8 hours at $20/hour", "$160.00"},
      {:en, "$20/hour from Monday at 9am for 8 hours", "$160.00"},
      {:en, "$20/hour for 8 hours from Monday at 9am", "$160.00"},
      {:ja, "時給20ユーロで月曜日の9時から8時間", "€160.00"}
    ])
  end
end
