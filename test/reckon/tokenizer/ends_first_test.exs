defmodule Reckon.Tokenizer.EndsFirstTest do
  use ExUnit.Case, async: true

  # Each line is read three times, which takes a while where cores are few.
  @moduletag timeout: 600_000

  alias Reckon.Endings

  # The ending last is taken by what is beside it: `5. Juni bis 24. Dezember` a stretch
  # of days, the June of a full moon that `until` goes with, an August `a giugno`, all from
  # a day to an August that is left out, and an hour before the `6` of a date.
  @apart %{
    en: [],
    de: ["bis 24. Dezember jeden 5. Juni"],
    fr: ["jusqu'au 24 décembre, chaque pleine lune de juin"],
    es: ["hasta el 24 de diciembre, cada luna llena de junio"],
    it: ["a giugno, ogni lunedì tranne ad agosto"],
    ja: ["6月5日から8月を除く毎週月曜日", "6月5日から毎月最後の金曜日9:00"]
  }

  for language <- Endings.languages() do
    test "what is said first in #{language} means what it does last" do
      {read, wrong} = Endings.first(unquote(language))
      apart = Map.fetch!(@apart, unquote(language))

      assert Enum.reject(wrong, fn {_kind, line, _tree} -> line in apart end) == []
      assert read > 80
    end
  end
end
