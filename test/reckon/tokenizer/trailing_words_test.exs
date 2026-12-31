defmodule Reckon.Tokenizer.TrailingWordsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "what nobody knows is a remark, and a place that is not known is none" do
    assert_answers([
      {:en, "sunset in Berlin in UTC, Zumba", "2:58 PM"},
      {:en, "sunset in Berlin in UTC,", "2:58 PM"},
      {:en, "9am with Tom", "9:00 AM"},
      {:fr, "20h demain au restaurant", "28 déc. 2026, 20:00"},
      {:en, "every Monday at 9am Zumba",
       "5 dates · Dec 28, 2026, 9:00 AM; Jan 4, 2027, 9:00 AM; Jan 11, 2027, 9:00 AM; Jan 18, 2027, 9:00 AM …"},
      {:en, "5pm in Gotham", :refused},
      {:"en-GB", "sunset in Birmingham, United States", "16:46"},
      {:en, "sunset in Athens, Georgia", "5:31 PM"}
    ])
  end
end
