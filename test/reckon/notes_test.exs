defmodule Reckon.NotesTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a time, a day or a place beside an amount is a note on it" do
    assert_answers([
      {:en, "dinner €45 at 8pm", "€45.00"},
      {:en, "train €30 on June 5", "€30.00"},
      {:en, "taxi €15 from the station", "€15.00"},
      {:en, "5 km run at 7am", "5 kilometers"},
      {:de, "Abendessen 45 € um 20 Uhr", "45,00 €"},
      {:fr, "dîner 45 € à 20h", "45,00 €"},
      {:es, "cena 45 € a las 20:00", "45,00 €"},
      {:ja, "19時に夕食45ユーロ", "€45.00"}
    ])
  end

  test "a unit that an amount is to be in is no note" do
    assert_answers([
      {:en, "€20 to furlongs", :refused},
      {:en, "€20 day", :refused}
    ])
  end
end
