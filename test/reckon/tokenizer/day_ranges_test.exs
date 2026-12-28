defmodule Reckon.Tokenizer.DayRangesTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "the month is that of both days" do
    assert_answers([
      {:en, "June 1-5", "4 days"},
      {:en, "June 1 to 5", "4 days"},
      {:en, "1st to 5th of June 2027", "4 days"},
      {:en, "between June 1 and 5", "4 days"},
      {:de, "vom 1. bis 5. Juni", "4 Tage"},
      {:de, "1.–5. Juni 2027", "4 Tage"},
      {:fr, "du 1er au 5 juin", "4 jours"},
      {:es, "del 1 al 5 de junio", "4 días"},
      {:ja, "6月1日から5日まで", "4 日"}
    ])
  end

  test "the year is that of both days" do
    assert_answers([
      {:en, "June 1 to 5, 2024", "4 days"},
      {:de, "zwischen dem 1. und dem 5. Juni 2024", "4 Tage"},
      {:ja, "2024年6月1日から5日まで", "4 日"}
    ])
  end

  test "the second number is a day of the month only where nothing else is said of it" do
    assert_answers([
      {:en, "June 5 - 3 days", "June 2, 2027"},
      {:en, "June 5 to 9 pm", :refused},
      {:ja, "6月1日から5日間", "2027年6月6日"}
    ])
  end

  test "the first day comes before the second" do
    assert_answers([
      {:en, "June 5-1", :refused}
    ])
  end

  test "an hour in the evening is no second day" do
    assert_answers([
      {:en, "June 5 until 6 in the evening", "Jun 5, 2027, 6:00 PM"}
    ])
  end
end
