defmodule Reckon.Temporal.CalendarFactTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "the number of a week is by the reader's own weeks" do
    assert_answers([
      {:en, "week number of June 5, 2027", "23"},
      {:"en-GB", "week number of 5 June 2027", "22"},
      {:en, "ISO week number of June 5, 2027", "22"},
      {:de, "welche KW ist der 5. Juni 2027", "22"},
      {:fr, "numéro de semaine du 5 juin 2027", "22"},
      {:es, "qué semana es hoy", "52"},
      {:ja, "2027年6月5日は何週目", "23"}
    ])
  end

  test "a week at the turn of the year has the number of the year it belongs to" do
    assert_answers([
      {:en, "what week is it", "1"},
      {:de, "welche KW haben wir", "52"},
      {:de, "KW am 1. Januar 2027", "53"},
      {:de, "KW am 31. Dezember 2024", "1"},
      {:en, "week number of January 1, 2027", "1"}
    ])
  end

  test "the day asked of may be worked out" do
    assert_answers([
      {:de, "welche KW ist heute", "52"},
      {:en, "what week is June 5 + 3 weeks", "26"},
      {:ja, "今週は第何週", "1"},
      {:en, "what day of the year is it", "361"},
      {:en, "what day of the year is December 31, 2028", "366"}
    ])
  end

  test "a leap year is one or is not" do
    assert_answers([
      {:en, "is 2028 a leap year?", "yes"},
      {:en, "was 1900 a leap year", "no"},
      {:de, "ist 2028 ein Schaltjahr", "ja"},
      {:fr, "2028 est-elle bissextile", "oui"},
      {:es, "es 2027 un año bisiesto", "no"},
      {:ja, "2028年はうるう年ですか", "はい"}
    ])
  end

  test "what is not one day or one year is refused" do
    assert_answers([
      {:en, "week number", :refused},
      {:en, "week number of June", :refused},
      {:en, "what week is Bob June 5", :refused},
      {:en, "is 0 a leap year", :refused},
      {:en, "leap year 2028", :refused}
    ])
  end
end
