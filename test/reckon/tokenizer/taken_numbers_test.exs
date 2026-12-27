defmodule Reckon.Tokenizer.TakenNumbersTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a number that a date took is given back to its currency or unit" do
    assert_answers([
      {:en, "June 5 at 20 dollars", :refused},
      {:en, "June 5, 30 km/h", :refused},
      {:en, "Friday at 20 people", :refused}
    ])
  end
end
