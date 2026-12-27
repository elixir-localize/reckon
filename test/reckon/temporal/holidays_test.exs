defmodule Reckon.Temporal.HolidaysTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a day known everywhere is read in every language and territory" do
    assert_answers([
      {:en, "Christmas 2027", "December 25, 2027"},
      {:"en-GB", "Boxing Day 2027", "26 December 2027"},
      {:de, "Ostern 2027", "28. März 2027"},
      {:fr, "lundi de Pâques 2027", "29 mars 2027"},
      {:es, "Viernes Santo 2027", "26 de marzo de 2027"},
      {:ja, "2027年の元日", "2027年1月1日"}
    ])
  end

  test "a day of a territory is on that territory's date" do
    assert_answers([
      {:en, "Mother's Day 2027", "May 9, 2027"},
      {:"en-GB", "Mother's Day 2027", "7 March 2027"},
      {:fr, "fête des mères 2027", "30 mai 2027"},
      {:es, "Día de la Madre 2027", "2 de mayo de 2027"},
      {:ja, "2027年の母の日", "2027年5月9日"},
      {:en, "Thanksgiving 2027", "November 25, 2027"},
      {:"en-AU", "Anzac Day", "25 April 2027"},
      {:ja, "成人の日", "2027年1月11日"},
      {:de, "Vatertag 2027", "6. Mai 2027"},
      {:es, "Día del Padre", "19 de marzo de 2027"},
      {:fr, "fête des pères 2027", "20 juin 2027"}
    ])
  end

  test "a day the territory does not have is refused" do
    assert_answers([
      {:"en-GB", "Thanksgiving 2027", :refused},
      {:"en-GB", "days until Thanksgiving", :refused},
      {:de, "Tage bis Thanksgiving", :refused}
    ])
  end

  test "a day with no year is the nearest, the last or the next" do
    assert_answers([
      {:en, "Christmas", "December 25, 2026"},
      {:en, "last Christmas", "December 25, 2026"},
      {:en, "next Christmas", "December 25, 2027"},
      {:en, "last Good Friday", "April 3, 2026"},
      {:en, "Easter next year", "March 28, 2027"}
    ])
  end

  test "it is counted to, from and beside as any day is" do
    assert_answers([
      {:en, "days until Christmas", "363 days"},
      {:en, "Christmas - today", "2 days"},
      {:en, "first Monday after Easter Monday", "April 5, 2027"},
      {:en, "Good Friday to Easter Monday", "3 days"},
      {:en, "is Good Friday 2027 a workday", "yes"},
      {:en, "what day is Christmas 2027", "Saturday"},
      {:de, "Heiligabend um 18 Uhr", "24.12.2026, 18:00"},
      {:ja, "海の日まであと何日", "204 日"}
    ])
  end
end
