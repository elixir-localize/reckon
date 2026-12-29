defmodule Reckon.ConnectivesTest do
  use ExUnit.Case, async: true

  # Every phrase of a language is read, which takes a while where cores are few.
  @moduletag timeout: 600_000

  # Every kind of value beside every connective beside every kind of value. The
  # phrases a language is said in are in the grammar, and what no phrase says is
  # here: `€20 from €100` is no sum.

  alias Reckon.Connectives

  for locale <- Connectives.locales() do
    @tag language: locale
    test "each pair in #{locale} is joined as its connective says, or is refused" do
      assert Connectives.wrong(unquote(locale)) == []
    end
  end
end
