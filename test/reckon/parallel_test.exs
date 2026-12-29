defmodule Reckon.ParallelTest do
  # A line that means the same as an English one has the same tree, whatever the language.
  use ExUnit.Case, async: true

  alias Reckon.{Language, Parallel}

  for language <- Language.codes(), language != :en do
    @tag language: language
    test "every line of #{language} is read as its English" do
      assert Parallel.wrong(unquote(language)) == []
    end

    @tag language: language
    test "#{language} says every meaning, or why it does not" do
      assert Parallel.missing(unquote(language)) == []
    end
  end

  test "each English line is there once" do
    lines = Enum.map(Parallel.rows(), & &1.english)

    assert lines -- Enum.uniq(lines) == []
  end
end
