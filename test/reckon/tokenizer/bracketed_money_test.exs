defmodule Reckon.Tokenizer.BracketedMoneyTest do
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

  test "a sum in brackets takes the currency outside them" do
    for {locale, source, expected} <- [
          {:en, "(2+3) EUR", "€5.00"},
          {:en, "(2+3) dollars", "$5.00"},
          {:en, "(2+3) EUR * 2", "€10.00"},
          {:en, "$ (2+3)", "$5.00"},
          {:en, "$ (2+3) * 2", "$10.00"},
          {:de, "(2+3) Euro", "5,00 €"},
          {:ja, "(2+3)円", "￥5"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end

  test "and a word that is no currency is still one" do
    for {locale, source, expected} <- [
          {:en, "(2+3) apples", "5"},
          {:en, "(2+3) pounds", "5 pounds"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end

  test "money in the brackets is not multiplied by another currency" do
    assert {:error, _reason} = answer("(5 EUR + 3 EUR) USD")
    assert {:error, _reason} = answer("10 / $ (2+3)")
  end
end
