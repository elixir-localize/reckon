defmodule Reckon.Tokenizer.ShortNamesTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a short name is that of its day or month, and a word is a word" do
    assert_answers([
      {:en, "every Mon at 9am",
       "5 dates · Dec 28, 2026, 9:00 AM; Jan 4, 2027, 9:00 AM; Jan 11, 2027, 9:00 AM; Jan 18, 2027, 9:00 AM …"},
      {:en, "Tue & Thu 7-8pm",
       "5 dates · Dec 29, 2026, 7:00 PM – 8:00 PM; Dec 31, 2026, 7:00 PM – 8:00 PM; Jan 5, 2027, 7:00 PM – 8:00 PM; Jan 7, 2027, 7:00 PM – 8:00 PM …"},
      {:de, "jeden Mo. um 9 Uhr",
       "5 Termine · 28.12.2026, 09:00; 04.01.2027, 09:00; 11.01.2027, 09:00; 18.01.2027, 09:00 …"},
      {:fr, "le lun. à 9h", "28 déc. 2026, 09:00"},
      {:it, "ogni lun alle 9",
       "5 date · 28 dic 2026, 09:00; 4 gen 2027, 09:00; 11 gen 2027, 09:00; 18 gen 2027, 09:00 …"},
      {:es, "cada lun a las 9",
       "5 fechas · 28 dic 2026, 9:00; 4 ene 2027, 9:00; 11 ene 2027, 9:00; 18 ene 2027, 9:00 …"},
      {:en, "5 Sept 2027", "September 5, 2027"},
      {:en, "mon budget", :refused}
    ])
  end

  test "a short day after its hour" do
    assert_answers([
      {:de, "16:30 Di", "29.12.2026, 16:30"},
      {:fr, "16h30 mar", "29 déc. 2026, 16:30"},
      {:it, "mar 16:30", "29 dic 2026, 16:30"}
    ])
  end
end
