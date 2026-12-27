defmodule Reckon.Tokenizer.TimesEachTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "so much of a unit for each of several things" do
    assert_answers([
      {:en, "100 pages at 2 min per page", "200 minutes"},
      {:en, "5 boxes at 3 kg each", "15 kilograms"},
      {:de, "5 Kisten zu 3 kg pro Kiste", "15 Kilogramm"},
      {:ja, "1ページ2分で100ページ", "200 分"}
    ])
  end

  test "a number is at no speed" do
    assert_answers([
      {:en, "20 at 30 km/h", :refused},
      {:de, "20 bei 30 km/h", :refused}
    ])
  end

  test "a distance and a temperature in Japanese" do
    assert_answers([
      {:ja, "60kmを時速80kmで", "0.75 時間"},
      {:ja, "25度は華氏何度", "華氏 77 度"}
    ])
  end
end
