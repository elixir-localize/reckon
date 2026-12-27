defmodule Reckon.Tokenizer.ToldSumsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "what one number is beside another" do
    assert_answers([
      {:en, "3 more than 10", "13"},
      {:en, "3 less than 10", "7"},
      {:de, "3 mehr als 10", "13"},
      {:ja, "10より3多い", "13"},
      {:ja, "5000円から1000円引く", "￥4,000"}
    ])
  end
end
