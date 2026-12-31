defmodule Reckon.Tokenizer.Unanswered.BesideTest do
  use ExUnit.Case, async: true

  # Every kind of day before `and every …` of every other. The two are each of their own, so
  # the tree has both or the line is refused.
  @languages [
    en: {
      " and every ",
      ["Monday", "Mondays", "June 5", "the 15th", "Christmas", "tomorrow", "the last Friday"] ++
        ["June", "the last day of the month", "weekdays", "weekends", "Friday the 13th"] ++
        ["9am", "full moon", "daily"],
      ["Monday", "June 5", "15th", "Christmas", "last Friday", "last day of the month"] ++
        ["weekday", "weekend", "other Monday", "2 weeks", "month", "full moon"]
    },
    de: {
      " und jeden ",
      ["Montag", "montags", "5. Juni", "den 15.", "Weihnachten", "morgen", "den letzten Freitag"] ++
        ["Juni", "werktags", "Freitag den 13.", "täglich"],
      ["Montag", "5. Juni", "15.", "letzten Freitag", "letzten Tag des Monats", "Werktag"] ++
        ["zweiten Montag", "Monat", "Vollmond"]
    },
    fr: {
      " et chaque ",
      ["lundi", "les lundis", "le 5 juin", "le 15", "Noël", "demain", "le dernier vendredi"] ++
        ["juin", "vendredi 13"],
      ["lundi", "5 juin", "15", "Noël", "dernier vendredi du mois", "dernier jour du mois"] ++
        ["jour ouvrable", "mois", "pleine lune"]
    },
    es: {
      " y cada ",
      ["lunes", "los lunes", "el 5 de junio", "el 15", "Navidad", "mañana", "junio", "martes 13"],
      ["lunes", "5 de junio", "15", "Navidad", "último viernes del mes", "último día del mes"] ++
        ["día laborable", "mes", "luna llena", "dos lunes"]
    },
    it: {
      " e ogni ",
      ["lunedì", "i lunedì", "il 5 giugno", "il 15", "Natale", "domani", "giugno", "venerdì 13"],
      ["lunedì", "5 giugno", "15", "Natale", "ultimo venerdì del mese", "ultimo giorno del mese"] ++
        ["giorno feriale", "mese", "luna piena"]
    },
    ja: {
      "と毎",
      ["月曜日", "6月5日", "15日", "クリスマス", "明日", "6月"],
      ["週月曜日", "年6月5日", "月15日", "年クリスマス", "月最終日", "週末", "月"]
    }
  ]

  for {language, _lines} <- @languages do
    @tag language: language
    test "a day of #{language} beside a repeat is not made a part of it" do
      {joined, days, repeated} = Keyword.fetch!(@languages, unquote(language))

      merged =
        for day <- days,
            repeat <- repeated,
            line = day <> joined <> repeat,
            {:ok, tree} <- [parse(line, unquote(language))],
            not both?(tree) do
          {line, tree}
        end

      assert merged == []
    end
  end

  test "a day with a comma after it is one as well" do
    for line <-
          ["Monday, every 15th", "June 5, every 15th", "June 5 every 15th"] ++
            ["starting Monday, every 15th", "every Monday and daily", "every day and night"] ++
            ["in June every Friday the 13th", "weekends and every 15th"] do
      assert {^line, {:error, {:unexpected, _word}}} = {line, parse(line, :en)}
    end
  end

  test "what says how often the day comes round is of it" do
    assert parse("Monday, every 2 weeks", :en) ==
             {:ok, {:repeat, {2, "week"}, [weekdays: [nil: 1]], []}}

    assert parse("June 5, every year", :en) ==
             {:ok, {:repeat, {1, "year"}, [days: [5], months: [6]], []}}

    assert parse("until June 5, every Monday", :en) ==
             {:ok, {:repeat, {1, "week"}, [weekdays: [nil: 1]], [until: ~D[2027-06-05]]}}

    assert parse("every Monday and every Tuesday", :en) ==
             {:ok, {:repeat, {1, "week"}, [weekdays: [nil: 1, nil: 2]], []}}
  end

  test "a remark before a repeat is left out of it" do
    fifteenth = {:ok, {:repeat, {1, "month"}, [days: [15]], []}}

    assert parse("pay rent every 15th", :en) == fifteenth
    assert parse("Miete jeden 15.", :de) == fifteenth
    assert parse("loyer chaque 15", :fr) == fifteenth
    assert parse("alquiler cada 15", :es) == fifteenth
    assert parse("affitto ogni 15", :it) == fifteenth
    assert {:error, {:unexpected, "$5"}} = parse("$5 every 15th", :en)
  end

  # `los lunes` says `every` too.
  defp both?({:repeat, _every, which, _bounds}) do
    Keyword.has_key?(which, :any) or match?([weekdays: [_, _ | _]], which)
  end

  defp both?(_tree) do
    false
  end

  defp parse(line, language) do
    Reckon.parse(line, locale: language, reference_datetime: ~U[2026-12-27 12:00:00Z])
  end
end
