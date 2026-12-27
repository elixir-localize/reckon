defmodule Reckon.Tokenizer.SeveralPricesTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "prices that are listed are added up" do
    assert_answers([
      {:en, "coffee €4.50 and cake €6", "€10.50"},
      {:en, "3 coffees at €4.50 and 2 cakes at €6", "€25.50"},
      {:de, "Kaffee 4,50 € und Kuchen 6 €", "10,50 €"},
      {:ja, "コーヒー3杯450円とケーキ2個600円", "￥1,050"}
    ])
  end

  test "the price of several is what they cost together" do
    assert_answers([
      {:en, "3 for €10", "€10.00"},
      {:en, "every 2 weeks for €30", :refused},
      {:fr, "toutes les 2 semaines pour 30 €", :refused},
      {:en, "3 tickets for €10 each", "€30.00"},
      {:es, "3 cafés por 10 €", "10,00 €"},
      {:es, "3 por 10 €", :refused},
      {:es, "multiplica 12 por 4 €", "48,00 €"}
    ])
  end

  test "a tip is of all before it" do
    assert_answers([
      {:en, "bill was €64.20, tip 18%", "€75.76"},
      {:en, "€20, 10% tip", "€22.00"}
    ])
  end

  test "prices that are not of the same are not added" do
    assert_answers([
      {:en, "was €100, now €80", :refused},
      {:en, "salary €3000, rent €1200", :refused},
      {:en, "€5 or €10", :refused},
      {:en, "100 EUR in francs", :refused},
      {:en, "100 EUR in bananas", :refused}
    ])
  end
end
