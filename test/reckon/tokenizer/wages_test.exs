defmodule Reckon.Tokenizer.WagesTest do
  use ExUnit.Case, async: true

  test "a wage is a rate, and is multiplied by how long it is paid for" do
    for {source, expected} <- [
          {"時給2500円", "￥2,500/時間"},
          {"時給2500円で8時間", "￥20,000"},
          {"時給2500円 * 8時間", "￥20,000"},
          {"2500円/時間で8時間", "￥20,000"},
          {"時給2500円で8時間 + 500円", "￥20,500"},
          {"日給10000円で5日", "￥50,000"},
          {"月給30万円で12ヶ月", "￥3,600,000"},
          {"時給二千五百円で八時間半", "￥21,250"}
        ] do
      assert Reckon.calculate(source, locale: :ja) == {:ok, expected}, source
    end
  end

  test "an amount that is no wage is not one" do
    assert Reckon.calculate("昼食2500円", locale: :ja) == {:ok, "￥2,500"}
    assert {:error, _reason} = Reckon.calculate("2500円で8時間", locale: :ja)
  end
end
