defmodule Reckon.Tokenizer.SentenceTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "the marks of a sentence are no part of it" do
    assert_answers([
      {:en, "Dinner 20 kg.", "20 kilograms"},
      {:en, "12 plus five?", "17"},
      {:de, "3 mehr als 10.", "13"},
      {:ja, "10より3多い。", "13"}
    ])
  end

  test "the point of an abbreviation or an ordinal stays" do
    assert_answers([
      {:en, "9 p.m.", "9:00 PM"},
      {:de, "2 Std.", "2 Stunden"}
    ])
  end
end
