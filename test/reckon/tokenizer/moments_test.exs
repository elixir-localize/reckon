defmodule Reckon.Tokenizer.MomentsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a day and its time are one, whichever is first" do
    assert_answers([
      {:de, "um halb 10 an Weihnachten", "25.12.2026, 09:30"},
      {:es, "10 de julio de 2030 al mediodía", "10 jul 2030, 12:00"},
      {:es, "a las 9 del lunes", "28 dic 2026, 9:00"}
    ])
  end

  test "tomorrow after an hour in German is a day" do
    assert_answers([
      {:de, "um 9 Uhr morgen", "28.12.2026, 09:00"},
      {:de, "um 12 Uhr mittags morgen", "28.12.2026, 12:00"}
    ])
  end

  test "a span runs from one moment to another, and in the month of the first" do
    assert_answers([
      {:en, "June 5 at 9am to the 13th at 10am", "8 days, 1 hour"},
      {:fr, "Noël de 9h jusqu'à 14:45", "5 heures et 45 minutes"}
    ])
  end

  test "a length from now is not joined to a time after it" do
    assert_answers([{:en, "3 days from now at 3pm", "Dec 30, 2026, 3:00 PM"}])
  end

  test "a rate from one time to another keeps both" do
    assert_answers([{:de, "20 €/Stunde von 9 bis 17 Uhr", "160,00 €"}])
  end

  test "a day until a time is the time on it" do
    assert_answers([
      {:en, "tomorrow until 5pm", "Dec 28, 2026, 5:00 PM"},
      {:en, "last Wednesday until 5pm", "Dec 23, 2026, 5:00 PM"},
      {:de, "morgen bis 17 Uhr", "28.12.2026, 17:00"}
    ])
  end
end
