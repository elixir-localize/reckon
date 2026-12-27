defmodule Reckon.Sky.BesideTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  # The sheet is read at 12:00 UTC on December 27, 2026, when it is 13:00 in Berlin.
  test "a length before or after the sun is on its clock" do
    assert_answers([
      {:en, "sunset in Berlin", "3:58 PM"},
      {:en, "1 hour before sunset in Berlin", "2:58 PM"},
      {:en, "an hour after sunset in Berlin", "4:58 PM"},
      {:en, "a quarter of an hour before sunset in Berlin", "3:43 PM"},
      {:en, "sunset in Berlin + 1 hour - 10 minutes", "4:48 PM"},
      {:de, "eine Viertelstunde vor Sonnenuntergang in Berlin", "15:43"}
    ])
  end

  test "how long it is until the sun is on the day that is named" do
    assert_answers([
      {:en, "how long until sunset in Berlin tomorrow", "1 day, 2 hours, 59 minutes"},
      {:en, "minutes until sunset in Berlin", "178 minutes"},
      {:en, "how long until 6pm in Berlin", "5 hours"}
    ])
  end

  test "the next and the last are on their side of the moment it is asked" do
    for {line, hour, day} <- [
          {"next sunset in Berlin", 2, 27},
          {"next sunset in Berlin", 20, 28},
          {"last sunset in Berlin", 2, 26},
          {"last sunset in Berlin", 20, 27},
          {"the next sunset in Berlin", 20, 28}
        ] do
      moment = DateTime.new!(~D[2026-12-27], Time.new!(hour, 0, 0))

      assert {:ok, answer} = Reckon.calculate(line, locale: :en, reference_datetime: moment)
      assert answer =~ "Dec #{day}, 2026", "#{line} at #{hour}: #{answer}"
    end
  end

  test "days from a time of day, and a length from no time, are refused" do
    assert_answers([
      {:en, "2 days before sunset in Berlin", :refused},
      {:en, "30 hours before sunset in Berlin", :refused},
      {:en, "1 hour before moon phase", :refused},
      {:en, "day length in Berlin + 1 hour", :refused}
    ])
  end

  test "a place that is not known is refused by its name" do
    for line <- ["1 hour before sunset in Nowhere", "how long until sunset in Nowhere"] do
      assert {:error, {:unknown_place, "Nowhere"}} = Reckon.calculate(line, locale: :en)
    end
  end
end
