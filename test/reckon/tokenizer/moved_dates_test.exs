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

  test "から and より join the two as の does" do
    for {source, expected} <- [
          {"2026年6月1日から3日後", "2026年6月4日"},
          {"2026年6月1日から3日前", "2026年5月29日"},
          {"2026年6月1日から1ヶ月3日後", "2026年7月4日"},
          {"2026年6月1日より2週間後", "2026年6月15日"},
          {"9時から2時間後", "11:00"}
        ] do
      assert Reckon.calculate(source, locale: :ja) == {:ok, expected}, source
    end
  end

  test "営業日 counts working days" do
    for {source, expected} <- [
          {"2026年6月5日の1営業日後", "2026年6月8日"},
          {"2026年6月1日から3営業日後", "2026年6月4日"},
          {"2026年6月1日の3営業日前", "2026年5月27日"},
          {"2026年6月1日の三営業日後", "2026年6月4日"},
          {"2026年6月1日は営業日", "はい"},
          {"2026年6月6日は営業日", "いいえ"},
          {"2026年6月1日から2026年6月30日までの営業日", "22"}
        ] do
      assert Reckon.calculate(source, locale: :ja) == {:ok, expected}, source
    end
  end

  test "の is still of anywhere else" do
    assert Reckon.calculate("50の10%", locale: :ja) == {:ok, "5"}
    assert Reckon.calculate("100の半分", locale: :ja) == {:ok, "50"}
  end
end
