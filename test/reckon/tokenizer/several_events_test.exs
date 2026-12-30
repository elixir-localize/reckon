defmodule Reckon.Tokenizer.SeveralEventsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "two things to do are the two times of them" do
    assert_answers([
      {:en, "meeting at 9am and dinner at 6pm", "9:00 AM and 6:00 PM"},
      {:en, "meeting at 9am, dinner at 6pm", "9:00 AM and 6:00 PM"},
      {:en, "tea at 9am, lunch at 12pm and dinner at 6pm", "9:00 AM, 12:00 PM, and 6:00 PM"},
      {:en, "meeting at 9am in Berlin and dinner at 6pm in Tokyo", "9:00 AM and 6:00 PM"}
    ])
  end

  test "a day after the last time is that of both" do
    both = "Dec 28, 2026, 9:00 AM and Dec 28, 2026, 5:00 PM"

    assert_answers([
      {:en, "9am and 5pm tomorrow", both},
      {:en, "call at 9am and 5pm tomorrow", both},
      {:en, "9am and 5pm on Monday", both}
    ])
  end

  test "a repeat is not made two times" do
    assert_answers([
      {:en, "every Monday at 9am and dinner at 6pm", :refused}
    ])

    assert {:ok, {:repeat, {1, "day"}, [], [at: [{:time, 9, 0, 0}, {:time, 17, 0, 0}]]}} =
             Reckon.parse("daily meeting at 9am and 5pm", locale: :en)
  end

  test "what is no time is not left out" do
    assert_answers([
      {:en, "meeting at 9am and 3 people", :refused},
      {:en, "open 9am to 5pm and dinner at 6pm", :refused}
    ])
  end
end
