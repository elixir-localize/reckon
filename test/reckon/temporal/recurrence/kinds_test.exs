defmodule Reckon.Temporal.Recurrence.KindsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  alias Reckon.Tags
  alias Reckon.Temporal.Recurrence.Kinds
  alias Reckon.Tokenizer

  test "days of the year, the month and the week each come round" do
    assert_answers([
      {:en, "every Monday and the 15th until January 16, 2027",
       "Dec 28, 2026, Jan 4, 2027, Jan 11, 2027, Jan 15, 2027"},
      {:en, "every Monday and January 6 until January 12, 2027",
       "Dec 28, 2026, Jan 4, 2027, Jan 6, 2027, Jan 11, 2027"},
      {:en, "every other Monday, the 1st and the 15th of every month until January 16, 2027",
       "Dec 28, 2026, Jan 1, 2027, Jan 11, 2027, Jan 15, 2027"},
      {:en, "every weekend and New Year's Day until January 4, 2027",
       "Dec 27, 2026, Jan 1, 2027, Jan 2, 2027, Jan 3, 2027"}
    ])
  end

  test "a day that is of two kinds comes once" do
    assert_answers([
      {:en, "every Friday and the 15th until January 23, 2027",
       "Jan 1, 2027, Jan 8, 2027, Jan 15, 2027, Jan 22, 2027"}
    ])
  end

  test "what the line says is of all of them" do
    assert_answers([
      {:en, "every Monday and the 15th 3 times", "Dec 28, 2026, Jan 4, 2027, Jan 11, 2027"},
      {:en, "every Monday and the 15th for 2 weeks", "Dec 28, 2026, Jan 4, 2027"},
      {:en, "every weekday and Monday 3 times", "Dec 28, 2026, Dec 29, 2026, Dec 30, 2026"},
      {:de, "jeden Montag und am 15. bis 16. Januar 2027",
       "28.12.2026, 04.01.2027, 11.01.2027, 15.01.2027"},
      {:en, "3 days before every Monday and the 15th 3 times",
       "Jan 1, 2027, Jan 8, 2027, Jan 12, 2027"}
    ])
  end

  test "a comma after a weekday is that of a list where more days come" do
    assert_answers([
      {:fr, "chaque lundi, le 1er et le 15 jusqu'au 12 janvier 2027",
       "28 déc. 2026, 1 janv. 2027, 4 janv. 2027, 11 janv. 2027"},
      {:es, "cada dos lunes, el 1 y el 15 hasta el 16 de enero de 2027",
       "28 dic 2026, 1 ene 2027, 11 ene 2027, 15 ene 2027"},
      {:en, "every Friday, the 13th 2 times", "Aug 13, 2027, Oct 13, 2028"}
    ])
  end

  test "every other is of the day beside it and of those that say no every" do
    assert_answers([
      {:en, "every other Monday and Christmas 3 times",
       "Dec 28, 2026, Jan 11, 2027, Jan 25, 2027"},
      {:en, "every other Monday and Friday 3 times", "Dec 28, 2026, Jan 1, 2027, Jan 11, 2027"},
      {:en, "every other Monday and every Friday 3 times",
       "Dec 28, 2026, Jan 1, 2027, Jan 8, 2027"},
      {:ja, "毎週火曜日と金曜日と毎月15日を3回", "2026/12/29, 2027/01/01, 2027/01/05"}
    ])
  end

  test "a weekday on a day of the month is a kind of its own" do
    assert_answers([
      {:en, "every Friday the 13th and Christmas 3 times",
       "Aug 13, 2027, Dec 25, 2027, Oct 13, 2028"},
      {:en, "every Friday, the 13th and Christmas 3 times",
       "Jan 1, 2027, Jan 8, 2027, Jan 13, 2027"},
      {:en, "every Friday the 13th and 20th 3 times", "Aug 13, 2027, Aug 20, 2027, Oct 13, 2028"},
      {:en, "every Friday the 13th and the 20th 2 times", "Jan 20, 2027, Feb 20, 2027"},
      {:de, "jeden Freitag, den 13. und Weihnachten 3 Mal", "13.08.2027, 25.12.2027, 13.10.2028"},
      {:fr, "chaque vendredi 13 et chaque 15 à 18h 2 fois",
       "15 janv. 2027, 18:00; 15 févr. 2027, 18:00"}
    ])
  end

  test "a day that may be of two kinds is refused" do
    assert_answers([
      {:en, "every June 5 and the 15th", :refused},
      {:en, "every Monday and June", :refused}
    ])
  end

  test "days of one kind are left together" do
    tag = Tags.tag(:en)
    {:ok, tokens} = Tokenizer.tokenize("every Monday and Friday", locale: tag)

    assert Kinds.split(tokens, tag) == :error
  end
end
