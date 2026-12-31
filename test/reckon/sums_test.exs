defmodule Reckon.SumsTest do
  use ExUnit.Case, async: true

  @moduletag timeout: 600_000

  # Every way of saying an amount beside every other, added and taken away. Each pair comes
  # to what its two parts come to by themselves, so no phrase takes in a part of its
  # neighbour: `15% of $240 + $10 a day for 5 days` is no interest, and `half of $10 plus
  # half of $20` is $15.

  @amounts %{
    en: [
      "$50",
      "20% off $50",
      "15% of $240",
      "10% on $200",
      "3 at $15",
      "8 hours at $20/hour",
      "$24/hour for 2 hours",
      "half of $80",
      "2 * $10",
      "$90 / 3",
      "3 x $12.50",
      "4 nights at $99",
      "$10 a day for 5 days"
    ],
    de: [
      "50 €",
      "20 % Rabatt auf 50 €",
      "15 % von 240 €",
      "10 % auf 200 €",
      "die Hälfte von 80 €",
      "2 * 10 €",
      "90 € / 3",
      "3 x 12,50 €",
      "4 Nächte zu 99 €",
      "20 €/Stunde für 3 Stunden",
      "10 € pro Tag für 5 Tage"
    ],
    fr: [
      "50 €",
      "20 % de remise sur 50 €",
      "15 % de 240 €",
      "8 heures à 20 €/heure",
      "la moitié de 80 €",
      "2 * 10 €",
      "90 € / 3",
      "3 x 12,50 €",
      "4 nuits à 99 €",
      "10 € par jour pendant 5 jours"
    ],
    es: [
      "50 €",
      "20 % de descuento en 50 €",
      "15 % de 240 €",
      "8 horas a 20 €/hora",
      "la mitad de 80 €",
      "2 * 10 €",
      "90 € / 3",
      "4 noches a 99 €",
      "10 € al día durante 5 días"
    ],
    it: [
      "50 €",
      "20% di sconto su 50 €",
      "15% di 240 €",
      "8 ore a 20 €/ora",
      "la metà di 80 €",
      "2 * 10 €",
      "90 € / 3",
      "4 notti a 99 €",
      "10 € al giorno per 5 giorni"
    ],
    ja: ["50円", "50円の20%引き", "240円の15%", "80円の半分", "2 * 10円", "90円 / 3", "450円を3人で割る"]
  }

  @lengths %{
    en: [
      "2 hours",
      "half of 3 hours",
      "10% of 5 hours",
      "3 x 20 minutes",
      "120 km at 60 km/h",
      "1 hour 30 minutes",
      "1h30",
      "a quarter of an hour",
      "half an hour",
      "an hour and a half",
      "2 days",
      "12 hours / 4"
    ],
    de: [
      "2 Stunden",
      "die Hälfte von 3 Stunden",
      "10 % von 5 Stunden",
      "3 x 20 Minuten",
      "120 km bei 60 km/h",
      "1 Stunde 30 Minuten",
      "eine halbe Stunde",
      "anderthalb Stunden",
      "eine Viertelstunde"
    ],
    fr: [
      "2 heures",
      "la moitié de 3 heures",
      "10 % de 5 heures",
      "3 x 20 minutes",
      "120 km à 60 km/h",
      "1 heure 30 minutes",
      "une demi-heure",
      "un quart d'heure"
    ],
    es: [
      "2 horas",
      "la mitad de 3 horas",
      "10 % de 5 horas",
      "3 x 20 minutos",
      "120 km a 60 km/h",
      "1 hora 30 minutos",
      "media hora",
      "una hora y media",
      "un cuarto de hora"
    ],
    it: [
      "2 ore",
      "la metà di 3 ore",
      "10% di 5 ore",
      "3 x 20 minuti",
      "120 km a 60 km/h",
      "1 ora e 30 minuti",
      "mezz'ora",
      "un'ora e mezza",
      "un quarto d'ora"
    ],
    ja: ["2時間", "3時間の半分", "1時間30分", "90分", "半時間", "2時間半"]
  }

  @hours %{
    en: ["9:00-12:30", "9am to 5pm"],
    de: ["9:00-12:30", "von 9:00 bis 17:00"],
    fr: ["9:00-12:30", "de 9h à 17h"],
    es: ["9:00-12:30", "de 9:00 a 17:00"],
    it: ["9:00-12:30", "dalle 9 alle 17"],
    ja: ["9:00-12:30", "9時から17時"]
  }

  # Beside a time these are answered in minutes.
  @minutes_as_well [
    "1 hour 30 minutes",
    "1h30",
    "1 Stunde 30 Minuten",
    "1 heure 30 minutes",
    "1 hora 30 minutos",
    "1 ora e 30 minuti",
    "1時間30分"
  ]

  for language <- Map.keys(@amounts) do
    test "two amounts come to what each of them does, in #{language}" do
      amounts = Map.fetch!(@amounts, unquote(language))

      assert wrong(amounts, amounts, unquote(language)) == []
    end

    test "two lengths of time come to what each of them does, in #{language}" do
      lengths = Map.fetch!(@lengths, unquote(language))

      assert wrong(lengths, lengths, unquote(language)) == []
    end

    # `2 hours + 9:00-12:30` is no span from 11:00 to 12:30. `2 horas - 9:00` is a range of
    # its own where an hour of the day is said as a length is.
    test "the hours between two times are added to a length and to others, in #{language}" do
      lengths = Map.fetch!(@lengths, unquote(language)) -- @minutes_as_well
      hours = Map.fetch!(@hours, unquote(language))

      assert wrong(lengths, hours, unquote(language), [{"+", :add}]) == []
      assert wrong(hours, hours, unquote(language)) == []
    end
  end

  defp wrong(amounts, others, language, signs \\ [{"+", :add}, {"-", :sub}]) do
    others = Enum.map(others, &{&1, tree(&1, language)})

    for one <- amounts,
        left = tree(one, language),
        {another, right} <- others,
        {sign, operation} <- signs,
        line = "#{one} #{sign} #{another}",
        expected = Reckon.evaluate({operation, left, right}, locale: language),
        got = Reckon.calculate(line, locale: language),
        got != expected do
      {line, got, expected}
    end
  end

  defp tree(line, language) do
    {:ok, tree} = Reckon.parse(line, locale: language)

    tree
  end
end
