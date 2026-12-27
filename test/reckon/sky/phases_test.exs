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
end
