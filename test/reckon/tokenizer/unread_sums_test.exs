defmodule Reckon.Tokenizer.UnreadSumsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "something is to be done to the number" do
    assert_answers([
      {:en, "round 3.7", :refused},
      {:en, "31 in hex", :refused},
      {:en, "10 over 2", :refused},
      {:en, "$100 plus tax", :refused},
      {:es, "90 hasta 5", :refused},
      {:en, "how long to double at 7%", :refused}
    ])
  end

  test "the same words in a remark" do
    assert_answers([
      {:en, "first half $500", "$500.00"}
    ])
  end

  test "a price without its tax needs the rate" do
    assert_answers([
      {:ja, "1100円の税抜き", :refused},
      {:ja, "1000円 税込", "￥1,000"}
    ])
  end
end
