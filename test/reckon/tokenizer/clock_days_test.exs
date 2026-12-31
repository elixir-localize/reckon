defmodule Reckon.Tokenizer.ClockDaysTest do
  use ExUnit.Case, async: true

  @moduletag timeout: 600_000

  # What opens the hours, both ends as they may be said, what joins them, and a day.
  @ranges %{
    en:
      {~w(nine 9),
       ["half past five", "half past 5", "quarter past five", "twenty to six", "five"],
       ["from % to %", "from % until %", "between % and %", "% till %"],
       {"on Friday", "Friday", "every Friday"}},
    de:
      {~w(neun 9), ["halb sechs", "halb 6", "Viertel nach fünf", "zwanzig vor sechs", "fünf"],
       ["von % bis %", "zwischen % und %"], {"am Freitag", "Freitag", "jeden Freitag"}},
    fr:
      {["neuf heures", "9h"],
       [
         "cinq heures et demie",
         "5 heures et demie",
         "cinq heures et quart",
         "six heures moins vingt",
         "dix-sept heures"
       ], ["de % à %", "entre % et %"], {"vendredi", "vendredi", "tous les vendredis"}},
    es:
      {["las nueve", "las 9"],
       [
         "las cinco y media",
         "las 5 y media",
         "las cinco y cuarto",
         "las seis menos veinte",
         "las cinco"
       ], ["de % a %", "entre % y %", "desde % hasta %"],
       {"el viernes", "el viernes", "todos los viernes"}},
    it:
      {~w(nove 9),
       ["cinque e mezza", "5 e mezza", "cinque e un quarto", "sei meno venti", "cinque"],
       ["dalle % alle %", "tra le % e le %", "dalle % fino alle %"],
       {"venerdì", "venerdì", "ogni venerdì"}}
  }

  # Two numbers, with nothing to say that they are hours.
  @numbers ["between nine and five", "between 9 and five"] ++
             ["zwischen neun und fünf", "zwischen 9 und fünf"]

  @ends [{17, 30}, {17, 30}, {17, 15}, {17, 40}, {17, 0}]

  import Reckon.Answers, only: [assert_answers: 1]

  alias Reckon.ClockDays

  # A number before a day with nothing to say that it is an hour.
  @refused %{
    en: [
      "7 tomorrow",
      "7 Saturday",
      "7 on June 5",
      "seven tomorrow",
      "seven Saturday",
      "seven on June 5"
    ],
    de: [],
    fr: [],
    es: [],
    it: [],
    ja: []
  }

  for language <- ~w(en de fr es it ja)a do
    test "an hour is on the day beside it, whichever is first, in #{language}" do
      assert ClockDays.wrong(unquote(language)) == []

      assert Enum.sort(ClockDays.refused(unquote(language))) ==
               Enum.sort(Map.fetch!(@refused, unquote(language)))
    end
  end

  test "an hour in words is that of every day after it" do
    assert_answers([
      {:en, "half past nine Monday and Wednesday",
       "Dec 28, 2026, 9:30 AM and Dec 30, 2026, 9:30 AM"},
      {:de, "um 9 Montag und Mittwoch", "28.12.2026, 09:00 und 30.12.2026, 09:00"},
      {:es, "a las 9 el lunes y el miércoles", "28 dic 2026, 9:00 y 30 dic 2026, 9:00"},
      {:en, "meet Bob at 3 on March 4", "Mar 4, 2027, 3:00 PM"},
      {:es, "a las siete y cuarto en Navidad", "25 dic 2026, 7:15"},
      {:it, "alle 9 e mezza venerdì prossimo", "1 gen 2027, 09:30"},
      {:en, "half past nine next Friday", "Jan 1, 2027, 9:30 AM"},
      {:en, "seven on Saturday", :refused}
    ])
  end

  for language <- Map.keys(@ranges) do
    @tag language: language
    test "hours with a plain end and one in words keep both, in #{language}" do
      language = unquote(language)
      {openings, ends, joined, {after_it, before, every}} = Map.fetch!(@ranges, language)

      wrong =
        for opening <- openings,
            {ending, {hour, minute}} <- Enum.zip(ends, @ends),
            frame <- joined,
            hours = between(frame, opening, ending),
            {phrase, kind} <- [
              {hours, :hours},
              {"#{hours} #{after_it}", :day},
              {"#{before} #{hours}", :day},
              {"#{every} #{hours}", :repeat}
            ],
            phrase not in @numbers,
            tree = Reckon.parse(phrase, locale: language),
            not hours?(kind, tree, {:time, 9, 0, 0}, {:time, hour, minute, 0}) do
          {phrase, tree}
        end

      assert wrong == [], "#{length(wrong)}: #{inspect(Enum.take(wrong, 20), pretty: true)}"
    end
  end

  defp between(frame, opening, ending) do
    [before, joint, _nothing] = String.split(frame, "%")

    before <> opening <> joint <> ending
  end

  defp hours?(:hours, {:ok, {:span, from, until}}, from, until) do
    true
  end

  defp hours?(:day, {:ok, {:span, {:at, {:weekday, :coming, 5}, from}, ending}}, from, until) do
    ending in [until, {:at, {:weekday, :coming, 5}, until}]
  end

  defp hours?(:repeat, {:ok, {:repeat, {1, "week"}, [weekdays: [nil: 5]], bounds}}, from, until) do
    bounds == [during: {from, until}]
  end

  defp hours?(_kind, _tree, _from, _until) do
    false
  end
end
