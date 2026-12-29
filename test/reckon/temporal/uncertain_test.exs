defmodule Reckon.Temporal.UncertainTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "about a number is that number" do
    assert_answers([
      {:en, "around 9", "9"},
      {:en, "about 50 km", "50 kilometers"},
      {:en, "about $50", "$50.00"},
      {:de, "etwa 9", "9"},
      {:fr, "environ 9", "9"},
      {:es, "alrededor de 50", "50"},
      {:ja, "約9", "9"}
    ])
  end

  test "a year of four digits is one that is not certain" do
    assert_answers([
      {:en, "circa 1950", "about \u20681950\u2069"},
      {:ja, "約1955年", "\u20681955年\u2069頃"}
    ])
  end

  test "a year with its era may be shorter" do
    assert_answers([
      {:en, "c. 44 BC", "about \u206844 BC\u2069"},
      {:en, "44 BC", "44 BC"}
    ])
  end

  # These were answered with an English description in every language (2026-12-29).
  test "is written in the reader's language" do
    assert_answers([
      {:en, "circa 600 BCE", "about \u2068600 BC\u2069"},
      {:de, "um 1955", "etwa \u20681955\u2069"},
      {:fr, "vers 1955", "vers \u20681955\u2069"},
      {:es, "hacia 1955", "hacia \u20681955\u2069"},
      {:de, "die 1990er Jahre", "1990–1999"},
      {:ja, "1990年代", "1990年～1999年"}
    ])
  end

  test "is not the answer to a line that says more" do
    assert_answers([
      {:en, "years since the 1990s", :refused},
      {:en, "3 years after the 1990s", :refused},
      {:en, "every Monday in the 1990s", :refused},
      {:en, "$5 in the 1990s", "$5.00"},
      {:en, "days in 1990s", :refused},
      {:en, "1800s in minutes", "30 minutes"},
      {:es, "en la década de los 1990", "1990–1999"},
      {:en, "years since circa 1955", :refused},
      {:en, "days in circa 1955", :refused},
      {:en, "circa 600 BC to 44 BC", :refused},
      {:en, "about 1500 + 200", "1,700"},
      {:en, "born in circa 1955", "about \u20681955\u2069"},
      {:de, "Tage im circa 1955", :refused},
      {:fr, "combien de lundis en circa 1955", :refused},
      {:ja, "約1955年の3日後", :refused},
      {:en, "music of the 1990s", "1990 – 1999"},
      {:de, "in den 1990er Jahren", "1990–1999"},
      {:fr, "dans les années 1990", "1990–1999"},
      {:ja, "1990年代の音楽", "1990年～1999年"},
      {:ja, "1990年代の3年後", :refused},
      {:ja, "1990年代の最初の月曜日", :refused}
    ])
  end
end
