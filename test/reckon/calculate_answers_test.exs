defmodule Reckon.CalculateAnswersTest do
  @moduledoc false

  # Whole lines and what they answer with, in `test/answers`, by language. A line that is
  # refused is there as well: it says what no answer is better than.

  use ExUnit.Case, async: true

  import Reckon.Answers, only: [assert_answers: 1, lines: 1, parts: 2]

  # Each test has a part of a language's lines, so that none runs near the time limit on
  # a slow machine.
  @part 250

  for locale <- [:en, :de, :fr, :es, :it, :ja] do
    for {part, number} <- parts(locale, @part) do
      @tag language: locale
      test "the lines of #{locale}, part #{number}" do
        assert_answers(unquote(Macro.escape(part)))
      end
    end

    test "#{locale} has lines" do
      assert length(lines(unquote(locale))) > 50
    end
  end
end
