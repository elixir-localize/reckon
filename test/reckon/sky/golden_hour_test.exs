defmodule Reckon.Sky.GoldenHourTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "it is until sunset, or from sunrise in the morning" do
    assert_answers([
      {:en, "golden hour in Tokyo on June 1, 2027", "Jun 1, 2027, 6:13 PM – 6:51 PM"},
      {:en, "morning golden hour in Tokyo on June 1, 2027", "Jun 1, 2027, 4:26 AM – 5:04 AM"},
      {:de, "goldene Stunde am Morgen in Tokio am 1. Juni 2027", "01.06.2027, 04:26 – 05:04"}
    ])
  end

  # The sun of a northern winter is never six degrees high, so it is from noon.
  test "it is from noon where the sun stays low" do
    assert_answers([
      {:en, "solar noon in Reykjavik on December 21, 2027", "1:25 PM"},
      {:en, "golden hour in Reykjavik on December 21, 2027", "Dec 21, 2027, 1:25 PM – 3:28 PM"}
    ])
  end

  test "before it is before it begins, and after it is once it is over" do
    assert_answers([
      {:en, "1 hour before golden hour in Tokyo on June 1, 2027", "5:13 PM"},
      {:en, "1 hour after golden hour in Tokyo on June 1, 2027", "7:51 PM"}
    ])
  end

  test "it needs a place" do
    assert_answers([{:en, "golden hour", :refused}])
  end
end
