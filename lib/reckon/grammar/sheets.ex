defmodule Reckon.Grammar.Sheets do
  @moduledoc """
  The rules for lines that need other lines, or something outside the sheet.

  A phrase of several lines is a sheet, and its tree is that of the last line.

  """

  @every_locale [:en, :de, :fr, :es, :it, :ja]

  @doc false
  def rules do
    List.flatten([names(), sky(), other_dates()])
  end

  defp everywhere(templates) do
    Map.new(@every_locale, &{&1, templates})
  end

  defp names do
    [
      %{
        name: :line_answer,
        means: "the answer of another line",
        slots: [],
        said: everywhere(["12\n5\n@1 * 3"]),
        tree: {:mul, {:line, 1}, {:number, 3}}
      },
      %{
        name: :declared_name,
        means: "a name that a line has declared",
        slots: [name: {:name, [:price]}],
        said: everywhere(["{name} = 12\n{name} * 3"]),
        tree: {:mul, {:variable, {:slot, {:name, :price}}}, {:number, 3}}
      },
      %{
        name: :tax,
        means: "a sales tax on an amount, once a line has given its rate",
        slots: [money: {:money, [{:EUR, 300}]}],
        said: %{
          en: ["VAT = 20%\nVAT on {money.main}"],
          de: ["MwSt = 20 %\nMwSt auf {money.main}"],
          fr: ["TVA = 20 %\nTVA sur {money.main}"],
          it: ["IVA = 20%\nIVA su {money.main}"],
          es: ["IVA = 20 %\nIVA sobre {money.main}"],
          ja: ["消費税 = 20%\n{money.main}の消費税"]
        },
        tree: {:on, {:tax, {:slot, {:name, :tax}}, nil}, {:slot, :money}}
      },
      %{
        name: :total,
        means: "the lines above taken together",
        slots: [kind: {:choice, [:sum, :average, :median, :count, :minimum, :maximum]}],
        said: %{
          en: [
            {[kind: :sum], ["10\n20\n60\n(total|sum|subtotal)"]},
            {[kind: :average], ["10\n20\n60\n(average|mean)"]},
            {[kind: :median], ["10\n20\n60\nmedian"]},
            {[kind: :count], ["10\n20\n60\ncount"]},
            {[kind: :minimum], ["10\n20\n60\n(minimum|min|lowest|smallest)"]},
            {[kind: :maximum], ["10\n20\n60\n(maximum|max|highest|largest)"]}
          ],
          de: [
            {[kind: :sum], ["10\n20\n60\n(Summe|Gesamt|Zwischensumme|Gesamtsumme)"]},
            {[kind: :average], ["10\n20\n60\n(Durchschnitt|Mittelwert)"]},
            {[kind: :median], ["10\n20\n60\n(Median|Zentralwert)"]},
            {[kind: :count], ["10\n20\n60\nAnzahl"]},
            {[kind: :minimum], ["10\n20\n60\n(Minimum|kleinster Wert)"]},
            {[kind: :maximum], ["10\n20\n60\n(Maximum|größter Wert)"]}
          ],
          fr: [
            {[kind: :sum], ["10\n20\n60\n(total|somme|sous-total)"]},
            {[kind: :average], ["10\n20\n60\nmoyenne"]},
            {[kind: :median], ["10\n20\n60\nmédiane"]},
            {[kind: :count], ["10\n20\n60\nnombre"]},
            {[kind: :minimum], ["10\n20\n60\nminimum"]},
            {[kind: :maximum], ["10\n20\n60\nmaximum"]}
          ],
          it: [
            {[kind: :sum], ["10\n20\n60\n(totale|somma|subtotale)"]},
            {[kind: :average], ["10\n20\n60\nmedia"]},
            {[kind: :median], ["10\n20\n60\nmediana"]},
            {[kind: :count], ["10\n20\n60\nconteggio"]},
            {[kind: :minimum], ["10\n20\n60\nminimo"]},
            {[kind: :maximum], ["10\n20\n60\nmassimo"]}
          ],
          es: [
            {[kind: :sum], ["10\n20\n60\n(total|suma|subtotal)"]},
            {[kind: :average], ["10\n20\n60\n(promedio|media)"]},
            {[kind: :median], ["10\n20\n60\nmediana"]},
            {[kind: :count], ["10\n20\n60\nrecuento"]},
            {[kind: :minimum], ["10\n20\n60\nmínimo"]},
            {[kind: :maximum], ["10\n20\n60\nmáximo"]}
          ],
          ja: [
            {[kind: :sum], ["10\n20\n60\n(合計|小計)"]},
            {[kind: :average], ["10\n20\n60\n平均"]},
            {[kind: :median], ["10\n20\n60\n中央値"]},
            {[kind: :count], ["10\n20\n60\n(件数|個数)"]},
            {[kind: :minimum], ["10\n20\n60\n(最小|最小値)"]},
            {[kind: :maximum], ["10\n20\n60\n(最大|最大値)"]}
          ]
        },
        tree: nil
      }
    ]
  end

  defp sky do
    [
      %{
        name: :sun,
        means: "when the sun or the moon rises or sets in a place, and when the sun is highest",
        slots: [
          event: {:choice, [:sunrise, :sunset, :moonrise, :moonset, :solar_noon]},
          date: {:date, [{2027, 6, 21}]}
        ],
        said: %{
          en: [
            {[event: :sunrise], ["(sunrise|sunup|dawn) in Tokyo on {date.main}"]},
            {[event: :sunset], ["(sunset|sundown) in Tokyo on {date.main}"]},
            {[event: :moonrise], ["moonrise in Tokyo on {date.main}"]},
            {[event: :moonset], ["moonset in Tokyo on {date.main}"]},
            {[event: :solar_noon], ["solar noon in Tokyo on {date.main}"]}
          ],
          de: [
            {[event: :sunrise], ["Sonnenaufgang in Tokio am {date.main}"]},
            {[event: :sunset], ["Sonnenuntergang in Tokio am {date.main}"]},
            {[event: :moonrise], ["Mondaufgang in Tokio am {date.main}"]},
            {[event: :moonset], ["Monduntergang in Tokio am {date.main}"]},
            {[event: :solar_noon], ["(Sonnenhöchststand|wahrer Mittag) in Tokio am {date.main}"]}
          ],
          fr: [
            {[event: :sunrise], ["lever (du|de) soleil à Tokyo le {date.main}"]},
            {[event: :sunset], ["coucher (du|de) soleil à Tokyo le {date.main}"]},
            {[event: :moonrise], ["lever de [la] lune à Tokyo le {date.main}"]},
            {[event: :moonset], ["coucher de [la] lune à Tokyo le {date.main}"]},
            {[event: :solar_noon],
             ["(midi solaire|midi vrai|culmination du soleil) à Tokyo le {date.main}"]}
          ],
          it: [
            {[event: :sunrise], ["(alba|sorgere del sole) a Tokyo {date.il}"]},
            {[event: :sunset], ["(tramonto|tramonto del sole) a Tokyo {date.il}"]},
            {[event: :moonrise], ["(sorgere|levata) della luna a Tokyo {date.il}"]},
            {[event: :moonset], ["tramonto della luna a Tokyo {date.il}"]},
            {[event: :solar_noon],
             ["(mezzogiorno solare|culminazione del sole) a Tokyo {date.il}"]}
          ],
          es: [
            {[event: :sunrise], ["(amanecer|salida del sol) en Tokio el {date.main}"]},
            {[event: :sunset], ["(atardecer|puesta del sol) en Tokio el {date.main}"]},
            {[event: :moonrise], ["salida de la luna en Tokio el {date.main}"]},
            {[event: :moonset], ["puesta de la luna en Tokio el {date.main}"]},
            {[event: :solar_noon],
             ["(mediodía solar|culminación del sol) en Tokio el {date.main}"]}
          ],
          ja: [
            {[event: :sunrise], ["{date.main} 東京[の]日の出"]},
            {[event: :sunset], ["{date.main} 東京[の](日の入り|日没)"]},
            {[event: :moonrise], ["{date.main} 東京[の]月の出"]},
            {[event: :moonset], ["{date.main} 東京[の]月の入り"]},
            {[event: :solar_noon], ["{date.main} 東京[の]南中"]}
          ]
        },
        tree: {:sky, {:slot, :event}, {:slot, :date}, "Asia/Tokyo"}
      },
      %{
        name: :moon_phase,
        means: "what the moon looks like on a date",
        slots: [date: {:date, [{2026, 12, 24}]}],
        said: %{
          en: ["(moon phase|phase of the moon) on {date.main}"],
          de: ["Mondphase am {date.main}"],
          fr: ["phase (de la lune|lunaire) le {date.main}"],
          it: ["fase (lunare|della luna) {date.il}"],
          es: ["fase (lunar|de la luna) el {date.main}"],
          ja: ["{date.main}の月相"]
        },
        tree: {:sky, :moon_phase, {:slot, :date}, nil}
      }
    ]
  end

  defp other_dates do
    [
      %{
        name: :other_calendar,
        means: "a date in another calendar",
        slots: [calendar: {:choice, [Calendrical.Hebrew]}, date: {:date, [{2027, 6, 21}]}],
        said: %{
          en: ["{date.main} in Hebrew"],
          de: ["{date.main} (→|in) hebräisch"],
          fr: ["{date.main} en hébreu"],
          it: ["{date.main} nel calendario ebraico"],
          es: ["{date.main} en hebreo"],
          ja: ["{date.main}をユダヤ暦で"]
        },
        tree: {:convert, {:slot, :date}, {:calendar, {:slot, :calendar}}}
      },
      %{
        name: :about_year,
        means: "a year that is not exact",
        slots: [year: {:year, [1955]}],
        said: %{
          en: ["(circa|around|about) {year}"],
          de: ["(circa|ca.|etwa|um) {year}"],
          fr: ["(circa|vers|environ) {year}"],
          it: ["(circa|verso il|intorno al) {year}"],
          es: ["(circa|hacia|alrededor de) {year}"],
          ja: ["{year}年(頃|ごろ)", "約{year}年"]
        },
        tree: {:approximate, {:year, 1955}}
      },
      %{
        name: :part_of_total,
        means: "a part of the lines above",
        slots: [],
        said: %{
          en: ["€50\n€30\n10% of (total|the total)", "€50\n€30\nwhat is 10% of the total"],
          de: ["50 €\n30 €\n10 % (von|der|von der) Summe"],
          fr: ["50 €\n30 €\n10 % (de|du) total"],
          it: ["50 €\n30 €\n10% (di|del) totale"],
          es: ["50 €\n30 €\n10 % (de|del) total"],
          ja: ["€50\n€30\n合計の10%"]
        },
        tree: {:of, {:percent, 10}, {:variable, {:slot, {:name, :total}}}}
      },
      %{
        name: :total_and_more,
        means: "the lines above and a percentage more",
        slots: [],
        said: %{
          en: ["€50\n€30\ntotal (+|plus) 10%"],
          de: ["50 €\n30 €\nSumme (+|plus) 10 %"],
          fr: ["50 €\n30 €\ntotal (+|plus) 10 %"],
          it: ["50 €\n30 €\ntotale (+|più) 10%"],
          es: ["50 €\n30 €\ntotal (+|más) 10 %"],
          ja: ["€50\n€30\n合計+10%"]
        },
        tree: {:add, {:variable, {:slot, {:name, :total}}}, {:percent, 10}}
      },
      %{
        name: :total_divided,
        means: "the lines above divided",
        slots: [],
        said: %{
          en: ["€50\n€30\ntotal (/|divided by) 4"],
          de: ["50 €\n30 €\nSumme (/|geteilt durch) 4"],
          fr: ["50 €\n30 €\ntotal (/|divisé par) 4"],
          it: ["50 €\n30 €\ntotale (/|diviso|diviso per) 4"],
          es: ["50 €\n30 €\ntotal (/|dividido entre|entre) 4"],
          ja: ["€50\n€30\n合計/4", "€50\n€30\n合計を4人で割る"]
        },
        tree: {:div, {:variable, {:slot, {:name, :total}}}, {:number, 4}}
      },
      %{
        name: :amount_by_name,
        means: "an amount that a line has named, in a phrase for amounts",
        slots: [],
        said: %{
          en: [
            "budget = €80\nbudget split 4 ways",
            "budget = €80\nsplit budget (between|among) 4 people",
            "budget = €80\nbudget shared by 4 people"
          ],
          de: [
            "Budget = 80 €\nBudget auf 4 Personen aufteilen",
            "Budget = 80 €\nBudget geteilt durch 4"
          ],
          fr: [
            "budget = 80 €\n(partager|diviser) budget entre 4 personnes",
            "budget = 80 €\nbudget partagé entre 4 personnes"
          ],
          it: ["budget = 80 €\ndividere budget tra 4 persone", "budget = 80 €\nbudget diviso 4"],
          es: [
            "presupuesto = 80 €\nrepartir presupuesto entre 4 personas",
            "presupuesto = 80 €\npresupuesto dividido entre 4"
          ],
          ja: ["予算 = €80\n予算を4人で割る"]
        },
        tree: {:div, {:variable, {:slot, {:name, :budget}}}, {:number, 4}}
      },
      %{
        name: :date_by_name,
        means: "a date that a line has named, in a phrase for dates",
        slots: [],
        said: %{
          en: ["launch = June 5, 2027\n(days until|how many days until) launch"],
          de: ["Start = 5. Juni 2027\n(Tage bis|wie viele Tage bis) Start"],
          fr: ["départ = 5 juin 2027\n(jours jusqu'à|combien de jours avant) départ"],
          it: ["partenza = 5 giugno 2027\n(giorni fino a|quanti giorni fino a) partenza"],
          es: ["salida = 5 de junio de 2027\n(días hasta|cuántos días hasta) salida"],
          ja: ["開始 = 2027年6月5日\n開始まで何日", "開始 = 2027年6月5日\n開始まであと何日"]
        },
        tree: {:until, "day", {:variable, {:slot, {:name, :launch}}}}
      },
      %{
        name: :time_by_name_there,
        means: "a time that a line has named, in a place, which is on the clock there",
        slots: [],
        said: %{
          en: ["meeting = 6pm\nmeeting (in |)Tokyo"],
          de: ["Treffen = 18 Uhr\nTreffen (in |)Tokio"],
          fr: ["réunion = 18:00\nréunion (à |)Tokyo"],
          it: ["riunione = 18:00\nriunione (a |)Tokyo"],
          es: ["reunión = 18:00\nreunión (en |)Tokio"],
          ja: ["会議 = 18時\n東京の会議"]
        },
        tree: {:in_zone, {:variable, {:slot, {:name, :meeting}}}, "Asia/Tokyo"}
      },
      %{
        name: :time_by_name_to_a_place,
        means: "a time that a line has named and that is in no place, converted to one",
        slots: [],
        said: %{
          en: ["meeting = 6pm\nmeeting to Tokyo", "meeting = tomorrow at 6pm\nmeeting to Tokyo"],
          de: [{:not_said, "`nach Tokio` is said of a journey"}],
          fr: [{:not_said, "the same word says where a time is"}],
          it: {:not_said, "`a Tokyo` is where the time is"},
          es: [{:not_said, "`a Tokio` is said of a journey"}],
          ja: ["会議 = 18時\n会議を東京で"]
        },
        tree: :refused
      },
      %{
        name: :moment_by_name_there,
        means: "the moment it is, by a name that a line has given it, on the clock of a place",
        slots: [],
        said: %{
          en: ["arrival = now\narrival (in|to) Tokyo"],
          de: ["Ankunft = jetzt\nAnkunft in Tokio"],
          fr: ["arrivée = maintenant\narrivée à Tokyo"],
          it: ["arrivo = adesso\narrivo a Tokyo"],
          es: ["llegada = ahora\nllegada en Tokio"],
          ja: ["到着 = 今\n到着を東京で"]
        },
        tree: {:convert, {:variable, {:slot, {:name, :arrival}}}, {:zone, "Asia/Tokyo"}}
      },
      %{
        name: :name_of_a_unit,
        means: "a name that is a unit as well, after a number",
        slots: [],
        said: %{
          en: ["hours = 6.5\n3 hours"],
          de: ["Stunden = 6,5\n3 Stunden"],
          fr: ["heures = 6,5\n3 heures"],
          it: ["ore = 6,5\n3 ore"],
          es: ["horas = 6,5\n3 horas"],
          ja: {:not_said, "writes its units without a space, and a name needs one"}
        },
        tree: {:quantity, 3, "hour"}
      },
      %{
        name: :nothing_to_add_to,
        means: "a name that no line has declared, with something added",
        slots: [],
        said: %{
          en: ["budget + 5", "prev + 1"],
          de: ["Budget + 5"],
          fr: ["budget + 5"],
          it: ["budget + 5"],
          es: ["presupuesto + 5"],
          ja: ["予算 + 5"]
        },
        tree: :refused
      }
    ]
  end
end
