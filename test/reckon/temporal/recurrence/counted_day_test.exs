defmodule Reckon.Temporal.Recurrence.CountedDayTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a repeat begins so far from today" do
    assert_answers([
      {:en, "every Monday 2 times starting in 10 days", "Jan 11, 2027, Jan 18, 2027"},
      {:en, "every Monday 2 times starting ten days from now", "Jan 11, 2027, Jan 18, 2027"},
      {:en, "every Monday 2 times starting a week from today", "Jan 4, 2027, Jan 11, 2027"},
      {:de, "jeden Montag zweimal ab in 10 Tagen", "11.01.2027, 18.01.2027"},
      {:fr, "chaque lundi 2 fois à partir de dans 10 jours", "11 janv. 2027, 18 janv. 2027"},
      {:es, "cada lunes 2 veces a partir de dentro de 10 días", "11 ene 2027, 18 ene 2027"},
      {:ja, "10日後から毎週月曜日2回", "2027/01/11, 2027/01/18"},
      {:ja, "2週間後から毎週月曜日2回", "2027/01/11, 2027/01/18"}
    ])
  end

  test "or from another day" do
    assert_answers([
      {:en, "every Monday 2 times starting 10 days after June 5, 2027",
       "Jun 21, 2027, Jun 28, 2027"},
      {:en, "every Monday 2 times from 10 days after the end of March",
       "Apr 12, 2027, Apr 19, 2027"},
      {:ja, "3月末の10日後から毎週月曜日2回", "2027/04/12, 2027/04/19"}
    ])
  end

  test "and ends so far from one" do
    assert_answers([
      {:en, "every Monday until 2 weeks from now", "Dec 28, 2026, Jan 4, 2027"},
      {:ja, "10日後まで毎週月曜日", "2026/12/28, 2027/01/04"}
    ])
  end

  test "every 3 days after a date is a spacing" do
    assert_answers([
      {:en, "every 3 days after June 5, 2027 2 times", "Jun 6, 2027, Jun 9, 2027"}
    ])
  end

  test "a count too large to reach is refused" do
    sheet = Reckon.Sheet.new("every Monday starting in 99999 years", locale: :en)

    assert is_nil(hd(sheet.lines).formatted)
  end
end
