defmodule Reckon.Tokenizer.Unanswered.EdgesTest do
  use ExUnit.Case, async: true

  # What is said at the beginning or the end of a line and is in no part of its answer.
  @refused [
    en: "for 3 weeks sunset in Rome",
    en: "before noon 6pm",
    en: "6pm meeting 3 times",
    en: "5 the 15th of every month",
    en: "5 Monday to Friday 9 to 5",
    fr: "toutes les pleines lunes 5",
    ja: "18時で30",
    ja: "毎日17時以降5"
  ]

  # A `from`, and a word that is no time.
  @kept [
    {:en, "from the 13th at 9am to Christmas at 10pm", "the 13th at 9am to Christmas at 10pm"},
    {:en, "after lunch 3pm", "3pm"},
    {:it, "tra le 9 e le 17", "9:00 - 17:00"}
  ]

  for {language, line} <- @refused do
    test "`#{line}` is refused" do
      assert {:error, _reason} = Reckon.parse(unquote(line), locale: unquote(language))
    end
  end

  for {language, line, same} <- @kept do
    test "`#{line}` is answered" do
      assert Reckon.evaluate(unquote(line), locale: unquote(language)) ==
               Reckon.evaluate(unquote(same), locale: unquote(language))
    end
  end
end
