defmodule Reckon.Tokenizer.RephrasedTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  alias Reckon.Highlight
  alias Reckon.Tokenizer.Rephrased

  test "an article is put apart from the word that it runs into" do
    {text, _moved} = Rephrased.replaced("ultimo giorno dell'anno", Reckon.Tags.tag(:it))

    assert text =~ ~r/dell' +anno/
    assert_answers([{:it, "ultimo giorno dell’anno", "31 dicembre 2026"}])
  end

  test "a line that says nothing of its own way is left as it is" do
    assert Rephrased.replaced("l'heure d'été", Reckon.Tags.tag(:fr)) == {"l'heure d'été", []}
  end

  test "a highlight is of the line as it was written" do
    # Two of the patterns find a word of the second of these, which raised (2026-12-29).
    for source <- ["3 giorni prima dell'anno prossimo", "fino a partire dalle 9:00"] do
      assert source
             |> Highlight.line(locale: :it)
             |> Enum.map_join(&elem(&1, 1)) == source
    end
  end

  test "what stands in place of a phrase may have a part of it" do
    assert Reckon.parse("un lunes sí y otro no", locale: :es) ==
             Reckon.parse("cada 2 lunes", locale: :es)

    assert Reckon.parse("quando a Tokyo sono le 18 che ore sono a Roma", locale: :it) ==
             Reckon.parse("quando sono le 18 a Tokyo che ore sono a Roma", locale: :it)
  end
end
