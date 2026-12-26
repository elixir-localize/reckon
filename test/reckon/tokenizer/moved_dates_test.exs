defmodule Reckon.Tokenizer.MovedDatesTest do
  use ExUnit.Case, async: true

  test "a Japanese date is moved by what follows it" do
    for {source, expected} <- [
          {"2026年6月1日の3日後", "2026年6月4日"},
          {"2026年6月1日の3日前", "2026年5月29日"},
          {"2026年6月1日の1ヶ月後", "2026年7月1日"},
          {"2026年6月1日の2週間後", "2026年6月15日"},
          {"2026年6月1日の1ヶ月3日後", "2026年7月4日"},
          {"2026年6月1日の1年前", "2025年6月1日"},
          {"9時の2時間後", "11:00"}
        ] do
      assert Reckon.calculate(source, locale: :ja) == {:ok, expected}, source
    end

    assert Reckon.calculate("今日の3日後", locale: :ja) == Reckon.calculate("3日後", locale: :ja)
  end

  test "の is still of anywhere else" do
    assert Reckon.calculate("50の10%", locale: :ja) == {:ok, "5"}
    assert Reckon.calculate("100の半分", locale: :ja) == {:ok, "50"}
  end
end
