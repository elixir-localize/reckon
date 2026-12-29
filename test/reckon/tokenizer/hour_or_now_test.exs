defmodule Reckon.Tokenizer.HourOrNowTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "the word is now where a moment can be, and an hour after a price" do
    assert_answers([
      {:it, "ora + 2 ore", "27 dic 2026, 14:00"},
      {:it, "20 € all'ora per 3 ore", "60,00 €"},
      {:it, "20 €/ora * 3", "60,00 €/ora"}
    ])
  end
end
