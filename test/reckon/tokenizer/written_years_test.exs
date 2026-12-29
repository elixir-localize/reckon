defmodule Reckon.Tokenizer.WrittenYearsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a year apart from its date" do
    assert_answers([
      {:es, "5 de junio del 2027", "5 de junio de 2027"},
      {:es, "sábado, 5 de junio de 2027", "5 de junio de 2027"}
    ])
  end

  # Each of these answered with one of its years alone, or with 3 BC (2026-12-29).
  test "a year before the common era is a year like any other" do
    assert_answers([
      {:en, "600 BC to 44 BC", "556 years"},
      {:en, "years between 600 BC and 44 BC", "556 years"},
      {:en, "600 BC + 3 years", "597 BC"},
      {:en, "3 days after 600 BC", "January 3, 599 BC"},
      {:en, "first Monday of 44 BC", "January 7, 44 BC"},
      {:en, "days until 600 BC", :refused},
      {:en, "3 temples 600 BC", :refused},
      {:de, "600 v. Chr. bis 44 v. Chr.", "556 Jahre"},
      {:fr, "3 jours après 600 av. J.-C.", "3 janvier 599 av. J.-C."},
      {:es, "3 días después de 600 a.C.", "3 de enero de 599 a. C."},
      {:ja, "紀元前600年まで何日", :refused}
    ])
  end
end
