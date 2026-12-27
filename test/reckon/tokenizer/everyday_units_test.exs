defmodule Reckon.Tokenizer.EverydayUnitsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "units in the words people say them" do
    assert_answers([
      {:en, "11 stone 4 in kg", "71.667594 kilograms"},
      {:en, "1 lb 4 oz", "1.25 pounds"},
      {:en, "3 tbsp in ml", "44.360294 milliliters"},
      {:en, "6 feet 2 inches in cm", "187.96 centimeters"}
    ])
  end

  test "a consumption is turned into the other ways of writing it" do
    assert_answers([
      {:en, "0.07 l/km in l/100 km", "7 liters per 100 kilometers"},
      {:en, "400 km / 28 l in km/l", "14.285714 kilometers per liter"},
      {:ja, "2時間で100km", "時速 50 キロメートル"}
    ])
  end
end
