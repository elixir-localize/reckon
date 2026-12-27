defmodule Reckon.Temporal.Recurrence.HabitsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "an adverb and the day it falls on" do
    assert_answers([
      {:en, "weekly on Monday for 2 weeks", "Dec 28, 2026, Jan 4, 2027"},
      {:en, "monthly on the 15th for 2 months", "Jan 15, 2027, Feb 15, 2027"},
      {:de, "monatlich am 15. für 2 Monate", "15.01.2027, 15.02.2027"}
    ])
  end

  test "a weekday in the plural" do
    assert_answers([
      {:en, "Mondays for 2 weeks", "Dec 28, 2026, Jan 4, 2027"},
      {:de, "montags für 2 Wochen", "28.12.2026, 04.01.2027"}
    ])
  end
end
