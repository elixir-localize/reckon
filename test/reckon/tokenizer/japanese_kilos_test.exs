defmodule Reckon.Tokenizer.JapaneseKilosTest do
  use ExUnit.Case, async: true

  # A Sunday.
  @now ~U[2026-12-27 12:00:00Z]

  defp answer(source, locale \\ :en) do
    Reckon.calculate(source,
      locale: locale,
      reference_datetime: @now,
      reference_date: DateTime.to_date(@now)
    )
  end

  test "the line says whether a kilo is a length or a weight" do
    for {locale, source, expected} <- [
          {:ja, "体重70キロ", "70 キログラム"},
          {:ja, "米5キロ", "5 キログラム"},
          {:ja, "5キロ走った", "5 キロメートル"},
          {:ja, "5キロをマイルで", "3.106856 マイル"},
          {:ja, "5キロ + 300メートル", "5.3 キロメートル"},
          {:ja, "5キロ200グラム", "5.2 キログラム"},
          {:ja, "80キロ/時", "時速 80 キロメートル"},
          {:ja, "時速80キロで2時間", "160 キロメートル"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end

  test "and is asked which where it does not" do
    for source <- ["5キロ", "5キロ + 2キロ", "2キロ×300円"] do
      assert answer(source, :ja) == {:error, {:several_units, "キロ", "km", "kg"}}, source
    end

    assert Reckon.Refusal.message({:several_units, "キロ", "km", "kg"}, locale: :ja) =~ "kg"
  end

  test "the other short names are one unit each" do
    for {locale, source, expected} <- [
          {:ja, "50センチ", "50 センチメートル"},
          {:ja, "1メートル50センチ", "1.5 メートル"},
          {:ja, "5ミリ", "5 ミリメートル"},
          {:ja, "3メガ", "3 メガバイト"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end
end
