defmodule Reckon.Tokenizer.NegatedTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a time that is not meant is no answer" do
    assert_answers([
      {:en, "not at 9am", :refused},
      {:en, "call not on Monday", :refused},
      {:de, "nicht um 9 Uhr", :refused},
      {:de, "um 9 Uhr nicht", :refused},
      {:fr, "pas à 9h", :refused},
      {:es, "no a las 9", :refused},
      {:it, "non alle 9", :refused},
      {:ja, "9時ではない", :refused}
    ])
  end

  test "a repeat may leave out days" do
    assert {:ok, {:repeat, {1, "week"}, [weekdays: weekdays], []}} =
             Reckon.parse("every day not on Monday", locale: :en)

    assert Keyword.values(weekdays) == [2, 3, 4, 5, 6, 7]
  end

  test "a word that is not beside the time is a remark" do
    assert_answers([
      {:en, "do not forget the call at 9am", "9:00 AM"}
    ])
  end
end
