defmodule Reckon.Temporal.Recurrence.SkyRepeatsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a phase of the moon comes round with the moon" do
    assert_answers([
      {:en, "every full moon 3 times", "Jan 22, 2027, Feb 20, 2027, Mar 22, 2027"},
      {:en, "every other full moon 3 times", "Jan 22, 2027, Mar 22, 2027, May 20, 2027"},
      {:en, "full moon every 2 months 3 times", "Jan 22, 2027, Mar 22, 2027, May 20, 2027"},
      {:fr, "toutes les 2 pleines lunes 2 fois", "22 janv. 2027, 22 mars 2027"}
    ])
  end

  test "a solstice comes round with the sun, and two in a year" do
    assert_answers([
      {:en, "solstices in 2027", "Jun 21, 2027, Dec 22, 2027"},
      {:en, "every winter solstice until 2030", "Dec 22, 2027, Dec 21, 2028, Dec 21, 2029"}
    ])

    assert {:ok, {:repeat, {1, "year"}, [phase: :december_solstice], []}} =
             Reckon.parse("every summer solstice", locale: :"en-AU")
  end

  test "it is on the day that it is in the place named, or where the reader is" do
    assert_answers([
      {:en, "every full moon in Tokyo 2 times", "Jan 22, 2027, Feb 21, 2027"}
    ])
  end

  test "what is said beside a holiday is read beside it" do
    assert_answers([
      {:en, "3 days before every full moon 2 times", "Jan 19, 2027, Feb 17, 2027"},
      {:en, "every full moon from March to April", "Mar 22, 2027, Apr 20, 2027"}
    ])
  end

  test "what is of no use to it is refused" do
    assert_answers([
      {:en, "full moon every 2 years", :refused},
      {:en, "full moon every week", :refused},
      {:en, "every full moon until 9999", :refused},
      {:en, "sunset every full moon", :refused},
      {:en, "every full moon except the first two", :refused},
      {:en, "full moon and Christmas", :refused},
      {:en, "full moon in February 2018", :refused}
    ])
  end

  test "it may be in some months of the year alone" do
    assert_answers([
      {:en, "every full moon 2 times in June", "Jun 19, 2027, Jun 7, 2028"},
      {:en, "every full moon in June 2027", "Jun 19, 2027"},
      {:ja, "毎年6月の満月", "5件 · 2027/06/19, 2028/06/07, 2029/06/26, 2030/06/15 …"}
    ])
  end

  test "two phases come round beside one another, and beside other days" do
    assert_answers([
      {:en, "every full moon and new moon 3 times", "Jan 7, 2027, Jan 22, 2027, Feb 6, 2027"},
      {:en, "every solstice and equinox in 2027",
       "Mar 20, 2027, Jun 21, 2027, Sep 23, 2027, Dec 22, 2027"}
    ])
  end

  test "a repeat may end at a phase" do
    assert_answers([
      {:en, "every Monday until the full moon",
       "Dec 28, 2026, Jan 4, 2027, Jan 11, 2027, Jan 18, 2027"},
      {:de, "jeden Montag bis zum nächsten Vollmond",
       "28.12.2026, 04.01.2027, 11.01.2027, 18.01.2027"}
    ])
  end

  test "a tree has only what comes round so" do
    for {step, event} <- [
          {{1, "year"}, :full_moon},
          {{1, "month"}, :june_solstice},
          {{1, "week"}, :full_moon},
          {{1, "month"}, :blue_moon}
        ] do
      assert {:error, _reason} = Reckon.evaluate({:repeat, step, [phase: event], []}, [])
    end
  end
end
