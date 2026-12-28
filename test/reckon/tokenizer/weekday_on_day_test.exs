defmodule Reckon.Tokenizer.WeekdayOnDayTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a weekday on a day of the month is the next day that is both" do
    assert_answers([
      {:en, "Friday 15th", "January 15, 2027"},
      {:en, "Friday the 13th", "August 13, 2027"},
      {:en, "next Friday the 13th", "August 13, 2027"},
      {:en, "Tuesday the 31st", "August 31, 2027"},
      {:de, "Freitag, der 13.", "13. August 2027"},
      {:fr, "vendredi 13", "13 août 2027"},
      {:es, "viernes 13", "13 de agosto de 2027"},
      {:ja, "15日(金)", "2027年1月15日"}
    ])
  end

  test "with `last` it is the one before today" do
    assert_answers([
      {:en, "last Friday the 13th", "November 13, 2026"},
      {:en, "last Friday 15th", "May 15, 2026"},
      {:de, "letzten Freitag 15.", "15. Mai 2026"},
      {:fr, "vendredi 13 dernier", "13 novembre 2026"}
    ])
  end

  test "it stands wherever a day does" do
    assert_answers([
      {:en, "days until Friday the 13th", "229 days"},
      {:en, "Friday 15th + 3 days", "January 18, 2027"},
      {:en, "from Monday 11th to Friday 15th", "4 days"},
      {:en, "Friday 15th at 5pm", "Jan 15, 2027, 5:00 PM"}
    ])
  end

  test "a month beside it makes it one date, and it has to be the right weekday" do
    assert_answers([
      {:en, "Friday 15th January 2027", "January 15, 2027"},
      {:en, "Friday 15th of January 2027", "January 15, 2027"},
      {:en, "Friday January 15th", "January 15, 2027"},
      {:en, "Thursday 15th January 2027", :refused},
      {:en, "every Monday until Thursday January 15, 2027", :refused}
    ])
  end

  test "a place in a month is no day of it" do
    assert_answers([
      {:en, "3rd Friday of June 2027", "Jun 18, 2027"},
      {:en, "days until 3rd Friday", :refused}
    ])
  end

  test "`every` and a year look for all of them" do
    assert_answers([
      {:en, "Friday 13th in 2027", "Aug 13, 2027"},
      {:de, "jeden Freitag, den 13. in 2027", "13.08.2027"},
      {:fr, "vendredi 13 en 2027", "13 août 2027"},
      {:es, "cada viernes 13 en 2027", "13 ago 2027"},
      {:ja, "2027年の13日の金曜日", "2027/08/13"},
      {:en, "every other Friday the 13th", :refused}
    ])
  end

  test "its day is no hour in French" do
    assert_answers([
      {:fr, "vendredi 13 à 9h", "13 août 2027, 09:00"},
      {:fr, "chaque vendredi 13 à 18h 2 fois", "13 août 2027, 18:00; 13 oct. 2028, 18:00"},
      {:fr, "lundi de 9 à 11h", "2 heures"},
      {:fr, "vendredi 13 est férié", "13 août 2027"}
    ])
  end

  test "a remark about it is no repeat" do
    assert_answers([
      {:en, "Friday the 13th is off", :refused},
      {:en, "Friday the 13th and lunch", :refused}
    ])
  end

  test "a repeat begins and ends on it" do
    assert_answers([
      {:en, "every Monday until Friday the 15th", "Dec 28, 2026, Jan 4, 2027, Jan 11, 2027"},
      {:en, "every Monday until next Friday 15th", "Dec 28, 2026, Jan 4, 2027, Jan 11, 2027"}
    ])
  end

  test "a number that counts something is no day" do
    assert_answers([
      {:en, "Monday 6 hours", "6 hours"},
      {:en, "Friday 15 people", :refused},
      {:es, "cada lunes 15 minutos", :refused}
    ])
  end
end
