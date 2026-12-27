defmodule Reckon.Tokenizer.EveryPeriodTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "an amount said to be every period is a rate" do
    assert_answers([
      {:en, "haircut €30 every month", "€30.00/month"},
      {:en, "5 km every day", "5 kilometers per day"},
      {:de, "jeden Monat 30 €", "30,00 €/Monat"},
      {:fr, "30 € chaque mois", "30,00 €/mois"},
      {:es, "30 € cada mes", "30,00 €/mes"},
      {:ja, "毎月30ユーロ", "€30.00/か月"}
    ])
  end

  test "for a length of time it is the whole of it" do
    assert_answers([
      {:en, "€30 every month for a year", "€360.00"}
    ])
  end
end
