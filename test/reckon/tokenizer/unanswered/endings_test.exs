defmodule Reckon.Tokenizer.Unanswered.EndingsTest do
  use ExUnit.Case, async: true

  # Each line is read twice, which takes a while where cores are few.
  @moduletag timeout: 600_000

  alias Reckon.Endings

  # The ending is the far end of a stretch: from every June 5 to December 24, and from
  # August to June.
  @stretches %{
    en: [],
    de: ["jeden 5. Juni bis 24. Dezember"],
    fr: [],
    es: [],
    it: ["ogni lunedì tranne ad agosto a giugno"],
    ja: []
  }

  for language <- Endings.languages() do
    test "what a line ends with in #{language} is in its tree or it is refused" do
      {read, wrong} = Endings.last(unquote(language))
      stretches = Map.fetch!(@stretches, unquote(language))

      assert Enum.reject(wrong, fn {_kind, line, _tree} -> line in stretches end) == []
      assert read > 100
    end
  end
end
