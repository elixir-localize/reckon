defmodule Reckon.Tokenizer.UnansweredTest do
  use ExUnit.Case, async: true

  test "a question about how many is not answered by a moment" do
    for {locale, line} <- [
          en: "how many meetings at 9am",
          en: "how many meetings tomorrow",
          en: "how many meetings every Monday",
          de: "wie viele Termine um 9 Uhr",
          fr: "combien de réunions à 9h",
          es: "cuántas reuniones a las 9:00",
          it: "quante riunioni alle 9"
        ] do
      assert {^line, {:error, {:unexpected, _word}}} =
               {line, Reckon.parse(line, locale: locale)}
    end
  end

  test "a question about how many that has a number is answered" do
    assert {:ok, {:convert, {:month, :nearest, 6}, {:unit, "day"}}} =
             Reckon.parse("how many days in June", locale: :en)

    assert {:ok, {:span, {:weekday, :coming, 1}, {:weekday, :coming, 5}}} =
             Reckon.parse("de lundi à vendredi", locale: :fr)
  end

  test "a number that another goes to is no hour" do
    assert {:ok, {:repeat, _every, _which, [except: [{:through, {:year, 2028}, {:year, 2030}}]]}} =
             Reckon.parse("chaque 5 juin sauf de 2028 à 2030", locale: :fr)
  end

  test "a repeat with an hour that is not read is refused" do
    for line <- ["every day at 9 45", "every day at 1400", "every day at fourteen hundred"] do
      assert {^line, {:error, {:unexpected, _number}}} = {line, Reckon.parse(line, locale: :en)}
    end
  end
end
