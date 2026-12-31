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

  test "an amount that is taken so many times" do
    assert_answers([
      {:en, "2 pills twice a day", "4 per day"},
      {:de, "500 mg dreimal täglich", "1.500 Milligramm pro Tag"},
      {:fr, "500 mg 3 fois par jour", "1 500 milligrammes par jour"},
      {:es, "2 pastillas 3 veces al día", "6 por día"},
      {:it, "500 mg due volte al giorno", "1000 milligrammi al giorno"},
      {:ja, "500mgを1日2回", "1,000 ミリグラム/日"},
      {:es, "viernes alternos", "5 fechas · 1 ene 2027, 15 ene 2027, 29 ene 2027, 12 feb 2027 …"},
      {:en, "300 rpm * 2 min", "600"},
      {:en, "3 for 2 at $4 each", "$8.00"}
    ])
  end

  test "two numbers after a meal or a meeting are hours" do
    assert_answers([
      {:en, "meeting 9-11", "2 hours"},
      {:en, "lunch 12-1 with Sam", "1 hour"},
      {:en, "score 9-5", "4"},
      {:de, "Mittagessen 12-13", "1 Stunde"},
      {:fr, "déjeuner de 12 à 13", "1 heure"},
      {:es, "almuerzo de 12 a 13", "1 hora"},
      {:it, "pranzo 12-13", "1 ora"},
      {:fr, "table de 4 à 19h", "19:00"}
    ])
  end

  test "what is to be done in so many days is due then" do
    for {locale, line} <- [
          fr: "à rendre dans 5 jours",
          es: "a entregar en 5 días",
          it: "da pagare entro 5 giorni"
        ] do
      assert {line, Reckon.parse(line, locale: locale)} ==
               {line, {:ok, {:add, {:relative, :day, 0}, {:quantity, 5, "day"}}}}
    end
  end
end
