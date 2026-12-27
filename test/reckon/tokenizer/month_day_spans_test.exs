defmodule Reckon.Tokenizer.MonthDaySpansTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  @days [{:repeat, {1, "month"}, [days: [1, 2, 3, 4, 5]], []}]

  test "each day between two of every month" do
    for {locale, source} <- [
          {:en, "every month from the 1st to the 5th"},
          {:de, "jeden Monat vom 1. bis 5."},
          {:fr, "tous les mois du 1er au 5"},
          {:es, "cada mes del 1 al 5"},
          {:ja, "毎月1日から5日まで"}
        ] do
      assert Enum.map(Reckon.Sheet.new(source, locale: locale).lines, & &1.tree) == @days, source
    end
  end

  test "is refused where the last is before the first" do
    assert_answers([
      {:en, "every month from the 5th to the 1st", :refused}
    ])
  end
end
