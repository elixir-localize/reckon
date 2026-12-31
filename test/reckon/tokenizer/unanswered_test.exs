defmodule Reckon.Tokenizer.UnansweredTest do
  use ExUnit.Case, async: true

  alias Reckon.{Language, Parallel}

  # What is added to a line about days or times has to change what it is, or the line has to
  # be refused. An answer that is the same has left the words out. None of the lines has
  # seven o'clock before noon in it.
  @added [
    en: ["at 7am", "before 7am", "for 3 weeks", "until June", "except Christmas"],
    de: ["um 7 Uhr", "vor 7 Uhr", "3 Wochen lang", "bis Juni", "außer Weihnachten"],
    fr: ["à 7h", "avant 7h", "pendant 3 semaines", "jusqu'en juin", "sauf Noël"],
    es: ["a las 7:00", "antes de las 7:00", "durante 3 semanas", "hasta junio", "excepto Navidad"],
    it: ["alle 7:00", "prima delle 7:00", "per 3 settimane", "fino a giugno", "tranne Natale"],
    ja: ["午前7時", "3週間", "6月まで"]
  ]

  @about_days ~w(repeat sky workdays at date weekday nth relative span time in_zone)a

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

  test "a day, a count or an hour that the answer has not used is refused" do
    for {locale, line} <- [
          en: "Monday 2 days ago",
          en: "5 months ago on Monday",
          de: "Montag vor 5 Monaten",
          fr: "lundi il y a 2 mois",
          es: "hace 5 meses el lunes",
          it: "5 mesi fa lunedì",
          en: "Friday in March",
          en: "the two Tuesdays of March",
          en: "20 pages a day for 300 pages",
          en: "13 pm"
        ] do
      assert {^line, {:error, _reason}} = {line, Reckon.parse(line, locale: locale)}
    end
  end

  test "a weekday so many weeks ago is counted from the coming one" do
    for {locale, line} <- [
          en: "Friday 3 weeks ago",
          en: "3 weeks ago on Friday",
          de: "Freitag vor 3 Wochen",
          fr: "vendredi il y a 3 semaines",
          es: "hace 3 semanas el viernes",
          it: "venerdì 3 settimane fa",
          ja: "3週間前の金曜日"
        ] do
      assert {line, Reckon.parse(line, locale: locale)} ==
               {line, {:ok, {:sub, {:weekday, :coming, 5}, {:quantity, 3, "week"}}}}
    end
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

  for language <- Language.codes() do
    @tag language: language
    @tag timeout: 300_000
    test "no words added to a line of #{language} are left out of its answer" do
      assert left_out(unquote(language)) == []
    end
  end

  test "a number or a day at either end is not left out for being there by chance" do
    for line <- [
          "5 last Friday of every month",
          "+ 5 every June 5",
          "every June 5 5",
          "5 Monday to Friday",
          "tomorrow first Monday of June 2027",
          "6pm Berlin in Tokyo on Monday"
        ] do
      assert {^line, {:error, _reason}} = {line, Reckon.parse(line, locale: :en)}
    end

    assert {:ok, {:repeat, {1, "week"}, _monday, []}} =
             Reckon.parse("5 people every Monday", locale: :en)
  end

  test "a phase of the moon is not left out of a question" do
    assert {:error, {:unexpected, "full"}} =
             Reckon.parse("is there a full moon on Friday", locale: :en)

    assert {:ok, {:weekday, :coming, 5}} = Reckon.parse("full moon party on Friday", locale: :en)
  end

  defp left_out(language) do
    language
    |> lines()
    |> Task.async_stream(&left_out(&1, language), timeout: :infinity)
    |> Enum.flat_map(&elem(&1, 1))
  end

  defp left_out(line, language) do
    case parse(line, language) do
      {:ok, tree} when is_tuple(tree) and elem(tree, 0) in @about_days ->
        for added <- Keyword.fetch!(@added, language),
            longer = line <> between(language) <> added,
            parse(longer, language) == {:ok, tree} do
          longer
        end

      _not_about_days ->
        []
    end
  end

  defp lines(:en) do
    for row <- Parallel.rows(), not row.refused?, do: row.english
  end

  defp lines(language) do
    for row <- Parallel.rows(), not row.refused?, ways = row.said[language], is_list(ways) do
      hd(ways)
    end
  end

  defp between(:ja) do
    ""
  end

  defp between(_language) do
    " "
  end

  defp parse(line, language) do
    Reckon.parse(line, locale: language, reference_datetime: ~U[2026-12-27 12:00:00Z])
  end
end
