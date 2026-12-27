defmodule Reckon.RunningTotalTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "the total so far is a value in a line of its own" do
    assert_answers([
      {:en, "€10\n€5\n10% of total", "€1.50"},
      {:en, "€10\n€5\ntotal / 2", "€7.50"},
      {:en, "€90\nsplit total between 3 people", "€30.00"},
      {:de, "10 €\n5 €\n10 % von Summe", "1,50 €"},
      {:de, "10 €\n5 €\nSumme / 2", "7,50 €"},
      {:fr, "10 €\n5 €\n10 % du total", "1,50 €"},
      {:es, "10 €\n5 €\n10 % del total", "1,50 €"},
      {:ja, "1000円\n500円\n合計の10%", "￥150"}
    ])
  end

  test "a declaration is no part of it" do
    assert_answers([
      {:en, "tip = 15%\n€10\n€5\ntotal / 2", "€7.50"},
      {:de, "Trinkgeld = 15 %\n10 €\n5 €\nSumme / 2", "7,50 €"}
    ])
  end

  test "a label is not a sum" do
    assert_answers([
      {:en, "total: €50", "€50.00"},
      {:en, "total €50", "€50.00"}
    ])
  end

  test "there may be nothing to total" do
    [line] = Reckon.Sheet.new("total / 2", locale: :en).lines

    assert line.error == :no_total
    assert is_nil(line.formatted)
  end

  test "the total of a bill has what is worked out on its subtotal" do
    for {locale, bill, total} <- [
          {:en, "€10\n€5\nsubtotal\n20% tip on subtotal\ntotal", "€18.00"},
          {:de, "10 €\n5 €\nZwischensumme\n20 % von Zwischensumme\nGesamt", "18,00 €"},
          {:fr, "10 €\n5 €\nsous-total\n20 % de sous-total\ntotal", "18,00 €"},
          {:es, "10 €\n5 €\nsubtotal\n20 % de propina sobre subtotal\ntotal", "18,00 €"},
          {:ja, "1000円\n500円\n小計\n小計の20%\n合計", "￥1,800"}
        ] do
      assert_answers([{locale, bill, total}])
    end
  end

  test "each subtotal is of the lines since the last, and the total is of them all" do
    assert_answers([
      {:en, "€10\nsubtotal\n€20\nsubtotal", "€20.00"},
      {:en, "€10\nsubtotal\n€20\nsubtotal\ntotal", "€30.00"}
    ])
  end
end
