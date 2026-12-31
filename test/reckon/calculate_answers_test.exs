defmodule Reckon.CalculateAnswersTest do
  @moduledoc false

  # Whole lines and what they answer with, in `test/answers`, by language. A line that is
  # refused is there as well: it says what no answer is better than.

  use ExUnit.Case, async: true

  import Reckon.Answers, only: [assert_answers: 1, lines: 1]

  for locale <- [:en, :de, :fr, :es, :it, :ja] do
    @tag timeout: 300_000
    @tag language: locale
    test "the lines of #{locale}" do
      lines = lines(unquote(locale))

      assert length(lines) > 50
      assert_answers(lines)
    end
  end
end
