defmodule Reckon.Temporal.DayQuestionTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "the day a number of days leads to" do
    assert_answers([
      {:en, "what day is it in 100 days", "April 6, 2027"},
      {:de, "welcher Tag ist in 100 Tagen", "6. April 2027"},
      {:ja, "100日後は何日", "2027年4月6日"}
    ])
  end

  test "the weekday it is" do
    assert_answers([
      {:en, "what day of the week is it in 100 days", "Tuesday"},
      {:en, "day of the week 100 days from now", "Tuesday"},
      {:de, "welcher Wochentag ist in 100 Tagen", "Dienstag"},
      {:fr, "quel jour de la semaine dans 100 jours", "mardi"},
      {:es, "qué día de la semana será dentro de 100 días", "martes"},
      {:ja, "100日後は何曜日", "火曜日"}
    ])
  end
end
