defmodule Reckon.HowManyTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "how many of one unit there are in another" do
    assert_answers([
      {:en, "how many hours in a week", "168 hours"},
      {:en, "seconds in a day", "86,400 seconds"},
      {:en, "inches in a foot", "12 inches"},
      {:de, "wie viele Meter sind ein Kilometer", "1.000 Meter"},
      {:fr, "combien de mètres dans un kilomètre", "1 000 mètres"},
      {:es, "cuántos metros tiene un kilómetro", "1000 metros"},
      {:ja, "1週間は何時間", "168 時間"}
    ])
  end

  test "how many days there are in a month" do
    assert_answers([
      {:en, "days in February 2028", "29 days"},
      {:en, "days in June", "30 days"},
      {:ja, "2028年2月の日数", "29 日"}
    ])
  end

  test "a quantity in a unit is a conversion still" do
    assert_answers([
      {:en, "5 km in miles", "3.106856 miles"},
      {:en, "250 minutes in hours", "4.166667 hours"}
    ])
  end

  test "a year is no number of days" do
    assert_answers([
      {:en, "days in a year", :refused},
      {:en, "minutes in a year", :refused}
    ])
  end
end
