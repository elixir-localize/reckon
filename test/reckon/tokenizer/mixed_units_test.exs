defmodule Reckon.Tokenizer.MixedUnitsTest do
  use ExUnit.Case, async: true

  alias Reckon.{Highlight, Sheet}

  # One moment for every line, so that two answers in a minute's turn are the same.
  @now ~U[2026-12-27 12:00:00Z]

  defp answer(source, locale \\ :en) do
    line =
      source
      |> Sheet.new(
        locale: locale,
        reference_datetime: @now,
        reference_date: DateTime.to_date(@now)
      )
      |> Map.fetch!(:lines)
      |> List.last()

    line.formatted || line.error
  end

  defp check(examples) do
    for {source, locale, expected} <- examples do
      assert answer(source, locale) == expected, source
    end
  end

  test "units side by side are one quantity, in each language" do
    check([
      {"2 hours 30 minutes", :en, "2.5 hours"},
      {"2h 30m", :en, "2.5 hours"},
      {"2h30m", :en, "2.5 hours"},
      {"2 hours and 30 minutes", :en, "2.5 hours"},
      {"2 hours, 30 minutes", :en, "2.5 hours"},
      {"two hours thirty minutes", :en, "2.5 hours"},
      {"0 hours 30 minutes", :en, "0.5 hours"},
      {"-2 hours 30 minutes", :en, "-2.5 hours"},
      {"5 ft 3 in", :en, "5.25 feet"},
      {"2 lb 4 oz", :en, "2.25 pounds"},
      {"2 Stunden 30 Minuten", :de, "2,5 Stunden"},
      {"2 Std. 30 Min.", :de, "2,5 Stunden"},
      {"2 Stunden und 30 Minuten", :de, "2,5 Stunden"},
      {"2 heures 30 minutes", :fr, "2,5\u00A0heures"},
      {"2 h 30 min", :fr, "2,5\u00A0heures"},
      {"2 heures et 30 minutes", :fr, "2,5\u00A0heures"},
      {"2 horas 30 minutos", :es, "2,5 horas"},
      {"2 horas y 30 minutos", :es, "2,5 horas"},
      {"2時間30分", :ja, "2.5 時間"},
      {"三時間三十分", :ja, "3.5 時間"},
      {"1メートル50センチメートル", :ja, "1.5 メートル"}
    ])
  end

  test "it is one operand of a sum" do
    check([
      {"2 * 2 hours 30 minutes", :en, "5 hours"},
      {"5 hours - 2 hours 30 minutes", :en, "2.5 hours"},
      {"2 hours 30 minutes + 15 minutes", :en, "2.75 hours"},
      {"half of 2 hours 30 minutes", :en, "1.25 hours"},
      {"60 km / 1 hour 30 minutes", :en, "40 kilometers per hour"},
      {"2 hours 30 minutes at $20/hour", :en, "$50.00"},
      {"2 hours 30 minutes in minutes", :en, "150 minutes"},
      {"5 ft 3 in to cm", :en, "160.02 centimeters"},
      {"5 ft 3 in in cm", :en, "160.02 centimeters"},
      {"5 ft 3 in * 2", :en, "10.5 feet"},
      {"時給2500円で2時間30分", :ja, "￥6,250"}
    ])
  end

  test "it moves a date by whole units" do
    check([
      {"2 weeks 3 days after June 1, 2026", :en, "June 18, 2026"},
      {"1 year 2 months after June 1, 2026", :en, "August 1, 2027"},
      {"9am + 2 hours 30 minutes", :en, "11:30\u202FAM"}
    ])

    for {mixed, whole, locale} <- [
          {"in 2 weeks 3 days", "in 17 days", :en},
          {"2 weeks 3 days ago", "17 days ago", :en},
          {"vor 2 Wochen 3 Tagen", "vor 17 Tagen", :de},
          {"il y a 2 heures 30 minutes", "il y a 150 minutes", :fr},
          {"hace 2 semanas 3 días", "hace 17 días", :es},
          {"2週間3日後", "17日後", :ja}
        ] do
      assert is_binary(answer(mixed, locale)), mixed
      assert answer(mixed, locale) == answer(whole, locale), mixed
    end
  end

  test "months and days move a date by the one and then the other" do
    check([
      {"1 month 3 days after June 1, 2026", :en, "July 4, 2026"},
      {"1 month 3 days before June 1, 2026", :en, "April 28, 2026"},
      {"June 1, 2026 - 1 month 3 days", :en, "April 28, 2026"},
      {"1 month and 3 days after June 1, 2026", :en, "July 4, 2026"},
      {"1 year 2 months 3 days after June 1, 2026", :en, "August 4, 2027"},
      {"1 month 1 week after June 1, 2026", :en, "July 8, 2026"},
      {"1 month 3 days after January 31, 2026", :en, "March 3, 2026"},
      {"1 quarter 3 days after June 1, 2026", :en, "September 4, 2026"},
      {"1 Monat 3 Tage nach dem 1. Juni 2026", :de, "4. Juli 2026"},
      {"1 mois 3 jours après le 1 juin 2026", :fr, "4 juillet 2026"},
      {"1 mes 3 días después del 1 de junio de 2026", :es, "4 de julio de 2026"},
      {"gap = 1 month 3 days\nJune 1, 2026 + gap", :en, "July 4, 2026"}
    ])

    for {source, locale} <- [
          {"in 1 month 3 days", :en},
          {"1 month 3 days ago", :en},
          {"in 1 Monat 3 Tagen", :de},
          {"dans 1 mois 3 jours", :fr},
          {"hace 1 mes 3 días", :es},
          {"1ヶ月3日後", :ja}
        ] do
      assert is_binary(answer(source, locale)), source
    end
  end

  test "months and days are a length of time on their own" do
    check([
      {"1 month 3 days", :en, "1 month, 3 days"},
      {"-1 month 3 days", :en, "-1 month, 3 days"},
      {"1 month 3 days + 2 days", :en, "1 month, 5 days"},
      {"(1 month 3 days) * 2", :en, "2 months, 6 days"},
      {"1 Monat und 3 Tage", :de, "1 Monat, 3 Tage"}
    ])

    assert {:unexpected, _word} = answer("1 month 40 days")
    assert {:cannot_convert, :duration, "day"} = answer("1 month 3 days in days")
    refute answer("1 month 3 days working from June 1") == "yes"
  end

  test "two quantities that are not one are still refused" do
    for source <- [
          "2 kg 3 hours",
          "2 hours 3 hours",
          "30 minutes 2 hours",
          "1 hour 90 minutes",
          "2.5 hours 30 minutes",
          "6 ft 2"
        ] do
      assert {:unexpected, _word} = answer(source), source
    end
  end

  test "a name the sheet has declared is not a unit" do
    assert answer("minutes = 5\n2 hours minutes") == "10 hours"
  end

  test "the highlighter keeps the parts" do
    assert [{:number, "2"}, _, {:unit, "hours"}, _, {:number, "30"}, _, {:unit, "minutes"}] =
             Highlight.line("2 hours 30 minutes", locale: :en)
  end
end
