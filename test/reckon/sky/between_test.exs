defmodule Reckon.Sky.BetweenTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "the second is the first there is after the first" do
    assert_answers([
      {:en, "days between the spring equinox and the summer solstice", "93 days"},
      {:en, "days between the summer solstice and the spring equinox", "273 days"},
      {:en, "days between the next new moon and the next full moon", "15 days"}
    ])
  end

  # The seasons of the south are the other half of the year.
  test "a season is of the hemisphere of the reader" do
    assert {:ok,
            {:convert,
             {:span, {:sky, :next_september_equinox, nil, nil},
              {:sky, :next_december_solstice, nil, nil}}, {:unit, "day"}}} =
             Reckon.parse("days between the spring equinox and the summer solstice",
               locale: :"en-AU"
             )
  end
end
