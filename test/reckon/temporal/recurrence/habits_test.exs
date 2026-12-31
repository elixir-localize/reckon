defmodule Reckon.Temporal.Recurrence.HabitsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a question about days is no repeat after a remark" do
    for {locale, line} <- [
          en: "how many Mondays in the 1990s",
          en: "how many Fridays at 9am",
          de: "wie viele Freitage um 9 Uhr",
          fr: "combien de vendredis à 9h"
        ] do
      assert {^line, {:error, _reason}} = {line, Reckon.parse(line, locale: locale)}
    end
  end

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

  test "how often a thing is done may stand before the thing" do
    assert Reckon.parse("daily meeting at 9am", locale: :en) ==
             {:ok, {:repeat, {1, "day"}, [], [at: {:time, 9, 0, 0}]}}

    for {locale, line} <- [
          en: "monthly meeting on the 5th at 9am",
          de: "monatliches Treffen am 5. um 9 Uhr",
          fr: "réunion mensuelle le 5 à 9h",
          es: "reunión mensual el día 5 a las 9",
          it: "riunione mensile il 5 alle 9"
        ] do
      assert {line, Reckon.parse(line, locale: locale)} ==
               {line, {:ok, {:repeat, {1, "month"}, [days: [5]], [at: {:time, 9, 0, 0}]}}}
    end
  end

  test "one of the weekly meetings is on its day" do
    for {locale, line} <- [
          en: "weekly meeting on June 5 at 9am",
          fr: "réunion hebdomadaire le 5 juin à 9h"
        ] do
      assert {line, Reckon.parse(line, locale: locale)} ==
               {line, {:ok, {:at, {:date, :nearest, 6, 5}, {:time, 9, 0, 0}}}}
    end
  end

  test "days that a place is closed" do
    for {locale, line} <- [en: "closed Mondays", en: "Mondays closed", fr: "fermé le lundi"] do
      assert {line, Reckon.parse(line, locale: locale)} ==
               {line, {:ok, {:repeat, {1, "week"}, [weekdays: [nil: 1]], []}}}
    end

    for line <- ["three Fridays", "I hate Mondays", "Mondays are busy"] do
      assert {^line, {:error, _reason}} = {line, Reckon.parse(line, locale: :en)}
    end
  end

  test "the time may come before the days" do
    for {locale, line} <- [
          en: "9am on Mondays",
          en: "9am Mondays",
          en: "yoga 9am on Mondays",
          de: "um 9 Uhr montags",
          es: "a las 9 los lunes"
        ] do
      assert {line, Reckon.parse(line, locale: locale)} ==
               {line, {:ok, {:repeat, {1, "week"}, [weekdays: [nil: 1]], [at: {:time, 9, 0, 0}]}}}
    end

    assert {:ok, {:repeat, {1, "week"}, _days, [at: _nine, zone: "Europe/Berlin"]}} =
             Reckon.parse("9am in Berlin on Mondays", locale: :en)

    assert {:ok, {:at, {:day, :coming, 1}, _nine}} = Reckon.parse("9am on the 1st", locale: :en)
  end
end
