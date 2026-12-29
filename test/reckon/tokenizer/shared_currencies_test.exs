defmodule Reckon.Tokenizer.SharedCurrenciesTest do
  use ExUnit.Case, async: true

  alias Reckon.{Refusal, Sheet}

  test "a currency's noun that several countries have is refused by name" do
    for {source, locale, name, code} <- [
          {"100 EUR in francs", :en, "francs", :CHF},
          {"2 francs", :en, "francs", :CHF},
          {"$20 + 3 francs", :en, "francs", :CHF},
          {"3 francs/kg", :en, "francs", :CHF},
          {"$100 in kroner", :en, "kroner", :NOK},
          {"100 EUR in Kronen", :de, "Kronen", :NOK},
          {"100 EUR en francs", :fr, "francs", :CHF},
          {"100 EUR a pesos", :es, "pesos", :MXN},
          {"100 EUR をフランに", :ja, "フラン", :CHF}
        ] do
      assert Reckon.calculate(source, locale: locale) ==
               {:error, {:several_currencies, name, code}},
             source
    end
  end

  test "it is the reader's own where theirs is called that" do
    for {source, locale, expected} <- [
          {"2 francs", :"fr-CH", "2,00\u00A0CHF"},
          {"2 francs", :"en-CH", "CHF\u00A02.00"},
          {"2 pesos", :"es-MX", "2,00\u00A0MXN"},
          {"2 pesos", :"es-AR", "2,00\u00A0ARS"},
          {"2 pesos", :"en-PH", "₱2.00"},
          {"2 Franken", :de, "2,00\u00A0CHF"},
          {"2 kronor", :en, "SEK\u00A02.00"}
        ] do
      assert Reckon.calculate(source, locale: locale) == {:ok, expected}, source
    end
  end

  test "a full name, a thing with a price and a declared name are none" do
    assert Reckon.calculate("100 Swiss francs", locale: :en) == {:ok, "CHF\u00A0100.00"}
    assert Reckon.calculate("3 couronnes à 2 €", locale: :fr) == {:ok, "6,00\u00A0€"}

    assert ["5", "10"] =
             "francs = 5\n2 * francs"
             |> Sheet.new(locale: :en)
             |> Map.fetch!(:lines)
             |> Enum.map(& &1.formatted)
  end

  test "the refusal says what to write, in each language" do
    reason = {:several_currencies, "francs", :CHF}

    messages =
      for locale <- [:en, :de, :fr, :es, :it, :ja], do: Refusal.message(reason, locale: locale)

    assert Enum.all?(messages, &(&1 =~ "francs" and &1 =~ "CHF"))
    assert length(Enum.uniq(messages)) == 6
  end
end
