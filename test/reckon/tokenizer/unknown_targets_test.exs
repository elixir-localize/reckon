defmodule Reckon.Tokenizer.UnknownTargetsTest do
  use ExUnit.Case, async: true

  alias Reckon.{Refusal, Sheet}

  test "money with its code is not converted to what is no currency" do
    for {source, locale, word} <- [
          {"100 EUR in bananas", :en, "bananas"},
          {"100 EUR + 5 EUR in bananas", :en, "bananas"},
          {"100 EUR in Bananen", :de, "Bananen"},
          {"100 EUR en bananes", :fr, "bananes"},
          {"100 EUR en plátanos", :es, "plátanos"},
          {"100 EUR をバナナに", :ja, "バナナ"}
        ] do
      assert Reckon.calculate(source, locale: locale) == {:error, {:unknown_target, word, nil}},
             source
    end
  end

  test "a misspelt unit or currency is refused with the one that was meant" do
    for {source, word, near} <- [
          {"5 miles in kilometrs", "kilometrs", "kilometer"},
          {"100 EUR in dolars", "dolars", "dollars"},
          {"$100 in dolars", "dolars", "dollars"},
          {"5 miles in killometers", "killometers", "kilometer"},
          {"20 fahrenheit in celcius", "celcius", "celsius"}
        ] do
      assert Reckon.calculate(source, locale: :en) == {:error, {:unknown_target, word, near}},
             source
    end
  end

  test "a remark is still a remark" do
    for {source, locale, expected} <- [
          {"$20 in tips", :en, "$20.00"},
          {"$30 in the bank", :en, "$30.00"},
          {"100 EUR in cash", :en, "€100.00"},
          {"100 EUR in groceries", :en, "€100.00"},
          {"20 EUR in Trinkgeld", :de, "20,00\u00A0€"},
          {"Lunch: 20 EUR in Lidl", :en, "€20.00"},
          {"spent 20 EUR in food", :en, "€20.00"},
          {"5 km in rain", :en, "5 kilometers"},
          {"$20 in monthly", :en, "$20.00"},
          {"$20 in tips + $5", :en, "$25.00"},
          {"20 € in die Kasse", :de, "20,00\u00A0€"}
        ] do
      assert Reckon.calculate(source, locale: locale) == {:ok, expected}, source
    end
  end

  test "a declared name is something to convert to" do
    line =
      "rate = 5\n100 EUR in rate"
      |> Sheet.new(locale: :en)
      |> Map.fetch!(:lines)
      |> List.last()

    refute match?({:unknown_target, _word, _near}, line.error)
  end

  test "the refusal is said in each language" do
    for reason <- [{:unknown_target, "xyz", nil}, {:unknown_target, "metrs", "meter"}] do
      messages =
        for locale <- [:en, :de, :fr, :es, :it, :ja], do: Refusal.message(reason, locale: locale)

      assert length(Enum.uniq(messages)) == 6
      assert Enum.all?(messages, &(&1 =~ elem(reason, 1)))
    end
  end
end
