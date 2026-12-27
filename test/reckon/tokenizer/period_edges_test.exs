defmodule Reckon.Tokenizer.PeriodEdgesTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "the first and the last day of a period" do
    assert_answers([
      {:en, "last day of next month", "January 31, 2027"},
      {:de, "letzter Tag des nächsten Monats", "31. Januar 2027"},
      {:fr, "dernier jour du mois prochain", "31 janvier 2027"},
      {:es, "último día del mes que viene", "31 de enero de 2027"},
      {:ja, "来月の最終日", "2027年1月31日"}
    ])
  end
end
