defmodule Reckon.Tokenizer.PlacesTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "the time in a place" do
    assert_answers([
      {:en, "time in Tokyo", "9:00 PM"},
      {:en, "Tokyo time", "9:00 PM"},
      {:de, "Uhrzeit in Tokio", "21:00"},
      {:fr, "heure à Tokyo", "21:00"},
      {:es, "hora en Tokio", "21:00"},
      {:ja, "東京の時刻", "21:00"},
      {:ja, "東京は今何時ですか", "21:00"}
    ])
  end

  test "a time of one place in another" do
    assert_answers([
      {:en, "9 am in New York to Tokyo", "11:00 PM"},
      {:ja, "ニューヨークの9時を東京で", "23:00"}
    ])
  end

  test "a place with several clocks is refused" do
    assert_answers([
      {:en, "time in Texas", :refused}
    ])
  end
end
