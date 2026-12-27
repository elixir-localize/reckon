defmodule Reckon.Tokenizer.AskedUnitsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a value and the unit it is asked in" do
    assert_answers([
      {:en, "350F in C", "176.666667 degrees Celsius"},
      {:en, "180 cm in feet and inches", "5 feet and 10.866142 inches"},
      {:de, "90 Minuten in Stunden und Minuten", "1 Stunde und 30 Minuten"},
      {:ja, "90分を時間と分で", "1 時間、30 分"}
    ])
  end
end
