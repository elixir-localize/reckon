defmodule Reckon.Tokenizer.UncountedLengthsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a length with no count moves no date" do
    assert_answers([
      {:en, "a few days after June 5, 2027", :refused},
      {:en, "days until June 2027 + 1 month", :refused},
      {:de, "ein paar Tage nach dem 5. Juni 2027", :refused},
      {:fr, "jours après le 5 juin 2027", :refused},
      {:es, "días después del 5 de junio de 2027", :refused}
    ])
  end

  test "one of it does, and so does a count" do
    assert_answers([
      {:en, "the day after June 5, 2027", "June 6, 2027"},
      {:en, "3 days after June 5, 2027", "June 8, 2027"},
      {:en, "n = 3\nn days after June 5, 2027", "June 8, 2027"},
      {:fr, "le mois après juin 2027", "juillet 2027"}
    ])
  end

  test "a question is still counted" do
    assert_answers([
      {:en, "how many days until June 5, 2027", "160 days"},
      {:en, "how many days are there until June 5, 2027", "160 days"}
    ])
  end

  test "several of a weekday are no day, where one is written the same" do
    assert_answers([
      {:es, "tres viernes", :refused},
      {:it, "tra tre venerdì", :refused},
      {:it, "venerdì", "1 gennaio 2027"}
    ])
  end

  test "working days alone are no length" do
    assert_answers([
      {:fr, "3 jours ouvrables", :refused},
      {:it, "3 giorni lavorativi", :refused},
      {:it, "3 giorni", "3 giorni"}
    ])
  end
end
