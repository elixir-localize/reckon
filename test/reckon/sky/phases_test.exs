defmodule Reckon.Sky.PhasesTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "the moon comes round in about a month" do
    assert_answers([
      {:en, "next full moon", "Jan 22, 2027, 12:17 PM"},
      {:en, "full moon in June 2027", "Jun 19, 2027, 12:44 AM"},
      {:de, "nächster Vollmond", "22.01.2027, 12:17"},
      {:fr, "prochaine pleine lune", "22 janv. 2027, 12:17"},
      {:es, "próxima luna llena", "22 ene 2027, 12:17"},
      {:ja, "次の満月", "2027/01/22 12:17"}
    ])
  end

  test "a phase with no moon is refused" do
    assert_answers([
      {:en, "full in June 2027", :refused}
    ])
  end

  # The clocks go forward at midnight in Havana, so the 14th has none.
  test "a day that begins inside a daylight-saving gap" do
    {:ok, now} = DateTime.shift_zone(~U[2027-03-10 12:00:00Z], "America/Havana")

    sheet =
      Reckon.Sheet.new("full moon after March 14, 2027",
        locale: "en",
        reference_datetime: now
      )

    assert [%{error: nil, value: %{at: at}}] = sheet.lines
    assert DateTime.to_date(at) == ~D[2027-03-22]
  end

  test "each phase of the moon is asked for" do
    assert_answers([
      {:en, "waxing crescent", "Jan 11, 2027, 11:31 PM"},
      {:en, "last quarter moon", "Dec 30, 2026, 6:59 PM"},
      {:en, "days since last quarter moon", "26 days"},
      {:fr, "jours jusqu'au dernier quartier de lune", "3 jours"},
      {:es, "días hasta el cuarto menguante", "3 días"}
    ])
  end

  test "a year, and a city with its state or with several of the name" do
    assert_answers([
      {:en, "full moon 2027", "Jan 22, 2027, 12:17 PM"},
      {:en, "full moon in Rochester, New York", "Jan 22, 2027, 7:17 AM"},
      {:en, "full moon in Springfield", :refused}
    ])
  end

  test "a time of day is no part of when it is" do
    assert_answers([
      {:en, "full moon at 9am", :refused},
      {:en, "full moon party at 9am", "9:00 AM"}
    ])
  end

  test "the last of a year or a month is before it ends" do
    assert_answers([
      {:en, "last full moon of 2027", "Dec 13, 2027, 4:08 PM"},
      {:en, "last full moon of the year", "Dec 24, 2026, 1:28 AM"},
      {:de, "letzter Vollmond des Jahres", "24.12.2026, 01:28"},
      {:es, "última luna llena del año", "24 dic 2026, 1:28"}
    ])
  end
end
