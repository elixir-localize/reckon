defmodule Reckon.Tokenizer.OutOfTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "so many of so many is a share" do
    assert_answers([
      {:en, "15 out of 20", "75%"},
      {:de, "15 von 20", "75 %"},
      {:fr, "15 sur 20", "75 %"},
      {:es, "15 de 20", "75 %"},
      {:en, "€5 of €20", "25%"}
    ])
  end

  test "is no share of another kind" do
    assert_answers([
      {:en, "5 kg of 3", :refused},
      {:en, "€5 of 20 km", :refused}
    ])
  end
end
