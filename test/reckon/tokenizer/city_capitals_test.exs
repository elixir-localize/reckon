defmodule Reckon.Tokenizer.CityCapitalsTest do
  use ExUnit.Case, async: true

  import Reckon.Tags

  alias Reckon.Tokenizer.CityCapitals

  @now ~U[2026-12-27 12:00:00Z]

  # Each is read with a capital and without one, in every way to write an hour.
  @lines %{
    "en-GB" =>
      {["Birmingham", "Berlin", "New York"],
       ["6pm X in tokyo", "6pm X to tokyo", "6pm X", "6pm in X", "tomorrow 6pm X", "X time"] ++
         ["6 o'clock X in tokyo", "6pm X time in tokyo", "time difference between X and tokyo"] ++
         ["every monday at 9am in X", "when it's 6pm in X what time is it in tokyo"] ++
         ["sunset in X", "sunset X", "X sunset"]},
    "es-ES" =>
      {["Valencia", "Berlín", "Nueva York"],
       [
         "18:00 X en tokio",
         "a las 18 en X",
         "a las 18 X en tokio",
         "las 6 en X",
         "18h X en tokio",
         "18 h X"
       ] ++
         ["mañana a las 18:00 en X", "diferencia horaria entre X y tokio"] ++
         ["cuando son las 18:00 en X qué hora es en tokio"]},
    "de" =>
      {["München", "Berlin", "New York"],
       [
         "18 uhr X in tokio",
         "18:00 X in tokio",
         "um 18 uhr in X",
         "morgen 18 uhr X",
         "mittag in X"
       ] ++
         ["zeitunterschied zwischen X und tokio"]},
    "fr" =>
      {["Lyon", "Lille", "Berlin", "New York"],
       ["18h X à tokyo", "18h X", "demain 18h à X", "18h heure de X", "6h et demie à X"] ++
         ["9 heures X à tokyo", "décalage horaire entre X et tokyo"]},
    "it-IT" =>
      {["Palermo", "Berlino", "New York"],
       ["18:00 X a tokyo", "ore 18 X a tokyo", "ore 18 X", "alle 18 X", "alle 18 a X"] ++
         ["da adesso alle 18 a X", "ora di X", "quando a X sono le 18 che ore sono a tokyo"]}
  }

  for {locale, _lines} <- @lines do
    test "a city in small letters is the one with a capital in #{locale}" do
      {cities, lines} = Map.fetch!(@lines, unquote(locale))

      for line <- lines, city <- cities do
        small = String.replace(line, "X", String.downcase(city))

        assert {:ok, tree} = parse(String.replace(line, "X", city), unquote(locale))
        assert {small, parse(small, unquote(locale))} == {small, {:ok, tree}}
      end
    end
  end

  test "a word that is a city as well stays a word" do
    for {word, locale, there} <- [
          {"6pm reading in Tokyo", "en-GB", "6pm in Tokyo"},
          {"6pm nice in Tokyo", "en-GB", "6pm in Tokyo"},
          {"6pm dinner in Tokyo", "en-GB", "6pm in Tokyo"},
          {"18 uhr essen in Tokio", "de", "18 Uhr in Tokio"},
          {"18:00 cena en Tokio", "es-ES", "18:00 en Tokio"},
          {"18:00 cena a Tokyo", "it-IT", "18:00 a Tokyo"}
        ] do
      assert {word, parse(word, locale)} == {word, parse(there, locale)}
    end

    assert parse("5 hours split", "en-GB") == {:ok, {:quantity, 5, "hour"}}
  end

  test "only a name after a number or a preposition has its capital back" do
    for {written, plain} <- [
          {"6 leeds", "6 Leeds"},
          {"6 pm in new york", "6 pm in New York"},
          {"leeds at 6", "leeds at 6"},
          {"in leeds", "in leeds"},
          {"6 in reading", "6 in reading"},
          {"6 in LEEDS", "6 in LEEDS"},
          {"", ""}
        ] do
      assert CityCapitals.put(written, tag("en"), []) == plain
    end
  end

  test "a name that a sheet has declared is its own" do
    assert CityCapitals.put("3 in leeds", tag("en"), ["Leeds"]) == "3 in leeds"
  end

  defp parse(line, locale) do
    Reckon.parse(line, locale: locale, reference_datetime: @now)
  end
end
