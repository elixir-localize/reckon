defmodule Reckon.Temporal.Recurrence.HabitsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a repeat said by one word has several times, and may have a remark before it" do
    nine_and_five = [at: [{:time, 9, 0, 0}, {:time, 17, 0, 0}]]

    for {locale, line} <- [
          en: "Mondays at 9am and 5pm",
          en: "gym on Mondays at 9am and 5pm",
          de: "montags um 9 Uhr und um 17 Uhr",
          fr: "les lundis à 9h et 17h",
          es: "gimnasio los lunes a las 9 y a las 17"
        ] do
      assert {line, Reckon.parse(line, locale: locale)} ==
               {line, {:ok, {:repeat, {1, "week"}, [weekdays: [nil: 1]], nine_and_five}}}
    end
  end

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
