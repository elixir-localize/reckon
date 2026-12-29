defmodule Reckon.Tokenizer.AskedMoneyTest do
  use ExUnit.Case, async: true

  # The same currency on both sides needs no rate, so what is asked shows in the tree.
  test "how many of one currency an amount of another is asks for a conversion" do
    for {line, locale} <- [
          {"how many euros is €100", :en},
          {"wie viele Euro sind 100 €", :de},
          {"combien d'euros font 100 €", :fr},
          {"cuántos euros son 100 €", :es},
          {"quanti euro sono 100 €", :it},
          {"100ユーロは何ユーロ", :ja}
        ] do
      assert {line, Reckon.parse(line, locale: locale)} ==
               {line, {:ok, {:convert, {:money, :EUR, 100}, {:currency, :EUR}}}}
    end
  end

  test "a word that names no currency is not converted to" do
    refute match?(
             {:ok, {:convert, _money, _currency}},
             Reckon.parse("how many bananas is €100", locale: :en)
           )
  end
end
