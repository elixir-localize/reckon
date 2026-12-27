defmodule Reckon.Tokenizer.HolidayNamesTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a name before a noun or an amount is a remark" do
    assert_answers([
      {:en, "Christmas gifts 4 * $20", "$80.00"},
      {:en, "Labor Day sale $50 - 20%", "$40.00"},
      {:en, "Black Friday deal 3 * $20", "$60.00"},
      {:en, "Mother's Day flowers $50 + $20", "$70.00"},
      {:en, "New Year's Eve party $300", "$300.00"},
      {:en, "$50 Mother's Day flowers", "$50.00"},
      {:de, "1. Weihnachtstag Essen 4 * 20 €", "80,00 €"},
      {:fr, "jour de l'an repas 4 * 20 €", "80,00 €"},
      {:es, "cena de Nochevieja 4 * 20 €", "80,00 €"},
      {:ja, "母の日の花 3000円 + 500円", "￥3,500"},
      {:ja, "クリスマスケーキ 3000円 + 500円", "￥3,500"}
    ])
  end

  test "the ways a name is written are one name" do
    assert_answers([
      {:en, "mothers day 2027", "May 9, 2027"},
      {:en, "Mother’s Day 2027", "May 9, 2027"},
      {:en, "NEW YEARS DAY 2028", "January 1, 2028"},
      {:fr, "noel 2027", "25 décembre 2027"}
    ])
  end

  test "a name that a sheet declares is the sheet's" do
    assert_answers([
      {:en, "Christmas = €500\nChristmas / 2", "€250.00"},
      {:en, "Christmas budget = €500\nChristmas budget / 2", "€250.00"}
    ])
  end
end
