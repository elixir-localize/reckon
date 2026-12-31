defmodule Reckon.Tokenizer.PeriodPartsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a stretch of a period is no one day" do
    assert_answers([
      {:en, "days until mid-June", :refused},
      {:en, "early June + 3 days", :refused}
    ])
  end

  test "a repeat through one week of a month" do
    assert_answers([
      {:en, "every Monday in the second week of March 2028", "Mar 6, 2028"},
      {:de, "jeden Montag in der ersten Märzwoche 2027", "01.03.2027"},
      {:fr, "chaque lundi de la première semaine de mars 2027", "1 mars 2027"},
      {:es, "todos los lunes de la primera semana de marzo de 2027", "1 mar 2027"},
      {:ja, "2027年3月第1週の毎週月曜日", "2027/03/01"}
    ])
  end

  test "the position after every is the repeat's own" do
    assert_answers([
      {:en, "every second quarter of 2028", "Jan 1, 2028, Jul 1, 2028"},
      {:en, "every Monday in the third month of 2028", :refused}
    ])
  end

  test "a week that comes round, or a part with no days, holds no repeat" do
    assert_answers([
      {:en, "every Monday in the last week of the month", :refused},
      {:de, "jeden Montag in der letzten Woche des Monats", :refused},
      {:en, "every Monday of week 2 of the month", :refused},
      {:en, "every Monday in early November", :refused},
      {:es, "todos los lunes a finales de marzo", :refused},
      {:ja, "11月上旬の毎週月曜日", :refused}
    ])
  end

  test "a period that has been holds its own days" do
    assert_answers([
      {:en, "every day of last weekend", "Dec 19, 2026, Dec 20, 2026"},
      {:en, "every Monday in last January",
       "Jan 5, 2026, Jan 12, 2026, Jan 19, 2026, Jan 26, 2026"},
      {:ja, "来年の第2四半期", "2027/Q2"}
    ])
  end

  test "a day of a numbered week, a quarter or a half is one of its own" do
    assert_answers([
      {:en, "last day of week 10, 2027", "March 6, 2027"},
      {:en, "first day of the week of March 8, 2027", "March 7, 2027"},
      {:de, "letzter Tag der KW 10 2027", "14. März 2027"},
      {:fr, "dernier jour de la semaine 10 de 2027", "14 mars 2027"},
      {:ja, "1999年第1四半期の最終日", "1999年3月31日"},
      {:ja, "2027年上半期の末日", "2027年6月30日"},
      {:en, "second Monday of last week", :refused},
      {:en, "what day is the week of March 8, 2027", :refused},
      {:ja, "来月の上旬の最初の月曜日", :refused}
    ])
  end

  test "the last day of a period that is named by its side or with its word" do
    Reckon.Answers.assert_answers([
      {:en, "last day of next January", "January 31, 2027"},
      {:en, "last day of the year 2027", "December 31, 2027"},
      {:de, "letzter Tag nächsten Januar", "31. Januar 2027"},
      {:de, "letzter Tag im Jahr 2027", "31. Dezember 2027"},
      {:fr, "dernier jour de l'année 2027", "31 décembre 2027"},
      {:es, "último día del año 2027", "31 de diciembre de 2027"}
    ])
  end

  test "the week of a day that takes several words" do
    Reckon.Answers.assert_answers([
      {:en, "week of June 1 next year", "May 30 – Jun 5, 2027"},
      {:en, "week of the 23rd of January", "Jan 17 – 23, 2027"}
    ])
  end

  test "a quarter may be of another year" do
    assert_answers([
      {:en, "every Monday in Q2 last year",
       "13 dates · Apr 7, 2025, Apr 14, 2025, Apr 21, 2025, Apr 28, 2025 …"},
      {:en, "in the second half last year", :refused},
      {:en, "Q4 of next year", "Q4 2027"},
      {:en, "Q2 last year", "Q2 2025"}
    ])
  end
end
