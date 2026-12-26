defmodule Reckon.Tokenizer.PercentagesTest do
  use ExUnit.Case, async: true

  test "a percentage in words is what one with a sign is, in each language" do
    for {words, sign, locale} <- [
          {"10 percent of 50", "10% of 50", :en},
          {"10 per cent of 50", "10% of 50", :en},
          {"10 pct of 50", "10% of 50", :en},
          {"ten percent of 50", "10% of 50", :en},
          {"$50 - 10 per cent", "$50 - 10%", :en},
          {"10 Prozent von 50", "10 % von 50", :de},
          {"50 € + 10 Prozent", "50 € + 10 %", :de},
          {"10 pour cent de 50", "10 % de 50", :fr},
          {"10 pourcent de 50", "10 % de 50", :fr},
          {"50 € + 10 pour cent", "50 € + 10 %", :fr},
          {"10 por ciento de 50", "10 % de 50", :es},
          {"10 por cien de 50", "10 % de 50", :es},
          {"50 € + 10 por ciento", "50 € + 10 %", :es},
          {"50の10パーセント", "50の10%", :ja},
          {"五十の十パーセント", "50の10%", :ja}
        ] do
      assert {:ok, answer} = Reckon.calculate(words, locale: locale)
      assert Reckon.calculate(sign, locale: locale) == {:ok, answer}, words
    end
  end

  test "a word that divides still divides" do
    assert Reckon.calculate("10 per 100", locale: :en) == {:ok, "0.1"}
    assert Reckon.calculate("20 € por hora", locale: :es) == {:ok, "20,00\u00A0€/hora"}
  end
end
