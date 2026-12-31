defmodule Reckon.Temporal.Recurrence.SkyTimesTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a repeat at sunset has the sunset of each of its days" do
    assert_answers([
      {:en, "every Monday 2 times at sunset in Tokyo",
       "Dec 28, 2026, 4:35 PM; Jan 4, 2027, 4:40 PM"},
      {:en, "sunset on Mondays in Tokyo for 2 weeks",
       "Dec 28, 2026, 4:35 PM; Jan 4, 2027, 4:40 PM"},
      {:en, "golden hour every Saturday 1 time in Rome", "Jan 2, 2027, 4:05 PM – 4:50 PM"},
      {:en, "every sunset in Tokyo for 2 days", "Dec 28, 2026, 4:35 PM"}
    ])
  end

  test "the place is any that a sunset has, and its words are all of it" do
    for {source, place} <- [
          {"every Monday at sunset in New York", "America/New_York"},
          {"every Monday at sunset in Tokyo, Japan", "Asia/Tokyo"},
          {"every Monday at sunset in Tokyo until June 2027", "Asia/Tokyo"}
        ] do
      options = [locale: :en, reference_datetime: ~U[2026-12-27 12:00:00Z]]
      assert {:ok, {:repeat, {1, "week"}, _days, bounds}} = Reckon.parse(source, options)
      assert {:sky, :sunset, nil, ^place} = bounds[:at]
    end

    assert {:ok, {:repeat, _step, _days, bounds}} =
             Reckon.parse("every Monday at sunset in London, Canada", locale: :en)

    assert {:sky, :sunset, nil, {:point, _point, "America/Toronto"}} = bounds[:at]
  end

  test "a day on which the sun does not set is passed over" do
    assert_answers([
      {:en, "every day at sunset in Murmansk until January 12",
       "Jan 11, 2027, 1:13 PM; Jan 12, 2027, 1:30 PM"}
    ])
  end

  test "a line that is not at the sunset, or has no place, is refused" do
    assert_answers([
      {:en, "every Monday at sunset", :refused},
      {:en, "every Monday at sunset in Atlantis", :refused},
      {:en, "every Monday until sunset in Tokyo", :refused},
      {:en, "every Monday 1 hour before sunset in Tokyo", :refused},
      {:en, "every Monday at 9am and at sunset in Tokyo", :refused},
      {:en, "every Monday at sunrise and sunset in Tokyo", :refused}
    ])
  end
end
