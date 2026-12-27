defmodule Reckon.Sky.DayTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  alias Reckon.Sky.Day

  # The sheet is read on December 27, 2026, so each day is worked out as a date too.
  test "a day that is counted is the day it comes to" do
    for {counted, dated} <- [
          {"in 5 weeks", "on January 31, 2027"},
          {"5 weeks from now", "on January 31, 2027"},
          {"2 days ago", "on December 25, 2026"},
          {"a week from tomorrow", "on January 4, 2027"},
          {"2 days after June 1, 2027", "on June 3, 2027"},
          {"3 months before June 1, 2027", "on March 1, 2027"}
        ],
        question <- ["sunset in Munich", "sunrise in Tokyo", "day length in Oslo"] do
      assert answer(question <> " " <> counted) == answer(question <> " " <> dated)
    end
  end

  test "a day of a month that is shorter is its last" do
    assert Day.shift(~D[2027-01-31], {:counted, :add, {:deictic, :today}, 1, "month"}) ==
             ~D[2027-02-28]
  end

  test "a length that is no number of days, or too long, is refused" do
    assert_answers([
      {:en, "sunset in Berlin in 5 hours", :refused},
      {:en, "sunset in Berlin in 1.3 weeks", :refused},
      {:en, "sunset in Berlin in 900000000 years", :refused}
    ])
  end

  test "a place that is not known is still refused by its name" do
    assert {:error, {:unknown_place, "Nowhere"}} =
             Reckon.calculate("sunset in Nowhere in 5 days", locale: :en)
  end

  defp answer(line) do
    [line] =
      Reckon.Sheet.new(line, locale: "en", reference_datetime: ~U[2026-12-27 12:00:00Z]).lines

    assert is_binary(line.formatted)
    line.formatted
  end
end
