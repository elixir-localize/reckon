defmodule Reckon.Tokenizer.MoneyPeriodsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "what is paid in a period for a length of time" do
    assert_answers([
      {:en, "$1,000 a month for a year", "$12,000.00"},
      {:en, "$60,000 a year per month", "$5,000.00/month"},
      {:de, "1.000 € im Monat für ein Jahr", "12.000,00 €"},
      {:es, "1.000 € al mes durante un año", "12.000,00 €"}
    ])
  end
end
