defmodule Reckon.Temporal.Recurrence.UnreadTest do
  use ExUnit.Case, async: true

  @beside [
    en: [
      "June 5 every Monday",
      "every Monday June 5",
      "tomorrow every Monday",
      "the 5th every Monday",
      "next Friday every Monday",
      "every Monday the first Friday",
      "every Monday at the end of March",
      "the first day of the week every Monday"
    ],
    de: ["5. Juni jeden Montag", "Ende März jeden Montag", "erster Tag der Woche jeden Montag"],
    fr: ["le 15 tous les lundis", "fin mars chaque lundi", "tous les lundis vendredi dernier 13"],
    es: ["el 15 cada lunes", "cada lunes 5 de junio de 44 a. C."],
    ja: [
      "3月末の10日後毎週月曜日9時から17時",
      "10日後毎週月曜日",
      "5日毎週月曜日",
      "15日に毎週月曜日",
      "月末毎週月曜日",
      "来週の金曜日毎週月曜日"
    ]
  ]

  @used [
    en: [
      "every Friday the 13th",
      "every June 5",
      "every Monday next week",
      "every Friday and Monday of next week",
      "June 5 every year",
      "the 1st every month"
    ],
    de: ["jeden Montag morgen", "jedes Jahr Ende März"],
    fr: ["chaque vendredi le 13", "tous les lundis en juin"],
    es: ["cada lunes mañana", "cada lunes de junio"],
    ja: ["毎週月曜日5日", "毎月末の月曜日", "毎月月末", "2027年毎週月曜日", "10日毎月"]
  ]

  test "a day beside a repeat that has no use for it is refused" do
    answered =
      for {locale, lines} <- @beside, line <- lines, formatted = answer(line, locale) do
        {line, formatted}
      end

    assert answered == []
  end

  test "a day that the repeat has a use for is answered" do
    refused =
      for {locale, lines} <- @used, line <- lines, is_nil(answer(line, locale)) do
        line
      end

    assert refused == []
  end

  defp answer(line, locale) do
    sheet =
      Reckon.Sheet.new(line, locale: locale, reference_datetime: ~U[2026-12-27 12:00:00Z])

    hd(sheet.lines).formatted
  end
end
