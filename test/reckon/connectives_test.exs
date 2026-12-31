# A module for each language, so that they are run at the same time.
for locale <- Reckon.Connectives.locales() do
  name = locale |> Atom.to_string() |> String.capitalize()

  defmodule Module.concat(["Reckon.Connectives#{name}Test"]) do
    use ExUnit.Case, async: true

    # Every kind of value beside every connective beside every kind of value. The
    # phrases a language is said in are in the grammar, and what no phrase says is
    # here: `€20 from €100` is no sum.

    alias Reckon.Connectives

    # Every phrase of a language is read, which takes a while where cores are few.
    @moduletag timeout: 1_800_000

    @locale locale
    @moduletag language: locale, laws: locale

    test "each pair in #{locale} is joined as its connective says, or is refused" do
      assert Connectives.wrong(@locale) == []
    end
  end
end
