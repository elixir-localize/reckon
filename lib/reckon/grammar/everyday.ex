defmodule Reckon.Grammar.Everyday do
  @moduledoc """
  The rules for what is said rather than written: the clock read aloud, parts of
  the day, the time between two others, and sizes and speeds.

  """

  @doc false
  def rules do
    List.flatten([
      clock(),
      parts_of_day(),
      short_dates(),
      between(),
      lengths(),
      measures(),
      rates()
    ])
  end

  defp clock do
    [
      %{
        name: :half_past,
        means: "half an hour after an hour",
        slots: [],
        said: %{
          en: ["[at] half past (3|three)"],
          de: ["[um] halb (4|vier)"],
          fr: ["à (3|trois) heures et demie"],
          it: ["[al]le (3|tre) e (mezza|mezzo)"],
          es: ["[a] las (3|tres) y media"],
          ja: ["3時半"]
        },
        tree: {:time, 3, 30, 0}
      },
      %{
        name: :quarter_past,
        means: "a quarter of an hour after an hour",
        slots: [],
        said: %{
          en: ["[at] [a] quarter past (5|five)"],
          de: ["[um] Viertel nach (5|fünf)"],
          fr: ["[à] (5|cinq) heures et quart"],
          it: ["[al]le (5|cinque) e un quarto"],
          es: ["[a] las (5|cinco) y cuarto"],
          ja: ["5時15分"]
        },
        tree: {:time, 5, 15, 0}
      },
      %{
        name: :quarter_to,
        means: "a quarter of an hour before an hour",
        slots: [],
        said: %{
          en: ["[at] [a] quarter to (5|five)"],
          de: ["[um] Viertel vor (5|fünf)"],
          fr: ["[à] (5|cinq) heures moins le quart"],
          it: ["[al]le (5|cinque) meno un quarto"],
          es: ["[a] las (5|cinco) menos cuarto"],
          ja: ["5時15分前"]
        },
        tree: {:time, 4, 45, 0}
      },
      %{
        name: :minutes_past,
        means: "some minutes after an hour",
        slots: [],
        said: %{
          en: ["[at] (10|ten) [minutes] past (3|three)"],
          de: ["[um] (10|zehn) [Minuten] nach (3|drei)"],
          fr: ["à (3|trois) heures dix"],
          it: ["[al]le (3|tre) e (10|dieci)"],
          es: ["[a] las (3|tres) y (10|diez)"],
          ja: ["3時10分"]
        },
        tree: {:time, 3, 10, 0}
      },
      %{
        name: :minutes_to,
        means: "some minutes before an hour",
        slots: [],
        said: %{
          en: ["(10|ten) minutes to (5|five)"],
          de: ["[um] (10|zehn) [Minuten] vor (5|fünf)"],
          fr: ["[à] (5|cinq) heures moins dix"],
          it: ["[al]le (5|cinque) meno (10|dieci)"],
          es: ["[a] las (5|cinco) menos (10|diez)"],
          ja: ["5時10分前"]
        },
        tree: {:time, 4, 50, 0}
      },
      %{
        name: :minutes_to_half,
        means: "some minutes before the half hour",
        slots: [],
        said: %{
          en: {:not_said, "minutes are counted to and from the hour alone"},
          de: ["[um] (5|fünf) vor halb (3|drei)"],
          fr: {:not_said, "minutes are counted to and from the hour alone"},
          it: {:not_said, "minutes are counted to and from the hour alone"},
          es: {:not_said, "minutes are counted to and from the hour alone"},
          ja: {:not_said, "minutes are counted to and from the hour alone"}
        },
        tree: {:time, 2, 25, 0}
      }
    ]
  end

  defp parts_of_day do
    [
      %{
        name: :in_the_morning,
        means: "an hour of the morning",
        slots: [],
        said: %{
          en: ["9 [o'clock] in the morning", "9:00 in the morning"],
          de: ["9 Uhr (morgens|vormittags|früh)"],
          fr: ["9 (heures|h) du matin"],
          it: ["[al]le 9 (di mattina|del mattino)"],
          es: ["[a] las 9 de la mañana"],
          ja: ["朝[の]9時", "午前9時"]
        },
        tree: {:time, 9, 0, 0}
      },
      %{
        name: :in_the_afternoon,
        means: "an hour of the afternoon",
        slots: [],
        said: %{
          en: ["3 [o'clock] in the afternoon", "3:00 in the afternoon"],
          de: ["3 Uhr nachmittags"],
          fr: ["3 (heures|h) de l'après-midi"],
          it: ["[al]le 3 (del|di) pomeriggio"],
          es: ["[a] las 3 de la tarde"],
          ja: ["午後3時"]
        },
        tree: {:time, 15, 0, 0}
      },
      %{
        name: :in_the_evening,
        means: "an hour of the evening",
        slots: [],
        said: %{
          en: ["9 [o'clock] in the evening", "9 at night"],
          de: ["9 Uhr abends"],
          fr: ["9 (heures|h) du soir"],
          it: ["[al]le 9 (di|della) sera"],
          es: ["[a] las 9 de la noche"],
          ja: ["夜[の]9時", "午後9時"]
        },
        tree: {:time, 21, 0, 0}
      }
    ]
  end

  defp short_dates do
    [
      %{
        name: :short_date,
        means: "a date with its month shortened",
        slots: [],
        said: %{
          en: ["(Sep|Sept|Sept.|Sep.) 5, 2027", "5 (Sep|Sept) 2027"],
          de: ["5. (Sep|Sep.|Sept|Sept.) 2027"],
          fr: ["5 (sept|sept.|sep) 2027"],
          it: ["5 (set|sett|set.) 2027"],
          es: ["5 (sep|sept|sept.) 2027", "5 de sept. de 2027"],
          ja: {:not_said, "a month is a number"}
        },
        tree: {:date, 2027, 9, 5}
      },
      %{
        name: :short_date_of_no_year,
        means: "a date with its month shortened and no year",
        slots: [],
        said: %{
          en: ["Jun 5", "5 Jun"],
          de: ["5. Jun[.]", "[am] 5.6.", "[am] 05.06."],
          fr: {:not_said, "June is short already"},
          it: ["5 giu"],
          es: ["5 jun"],
          ja: {:not_said, "a month is a number"}
        },
        tree: {:date, :nearest, 6, 5}
      },
      %{
        name: :short_weekday_and_date,
        means: "a date with its weekday shortened",
        slots: [],
        said: %{
          en: ["Mon, Jun 7, 2027", "Mon Jun 7, 2027"],
          de: ["Mo, 7. Juni 2027", "Mo., 7. Juni 2027", "Mo 7. Juni 2027"],
          fr: ["lun. 7 juin 2027", "lun 7 juin 2027"],
          it: ["lun 7 giugno 2027", "lun, 7 giugno 2027"],
          es: ["lun 7 de junio de 2027", "lun, 7 de junio de 2027"],
          ja: ["2027年6月7日\\(月\\)"]
        },
        tree: {:named_day, 1, {:date, 2027, 6, 7}}
      },
      %{
        name: :numeric_date,
        means: "a date in figures, in the order of the place",
        slots: [],
        said: %{
          en: ["6/5/2027", "06/05/2027", "2027-06-05"],
          de: ["5.6.2027", "05.06.2027"],
          fr: ["5/6/2027", "05/06/2027"],
          it: ["5/6/2027", "05/06/2027"],
          es: ["5/6/2027", "05/06/2027"],
          ja: ["2027/6/5", "2027/06/05"]
        },
        tree: {:date, 2027, 6, 5}
      }
    ]
  end

  defp between do
    [
      %{
        name: :between_times,
        means: "the time between two times of day",
        slots: [from: {:time, [{9, 0}]}, to: {:time, [{17, 0}, {17, 30}]}],
        said: %{
          en: ["between {from.main} and {to.main}"],
          de: ["zwischen {from.main} und {to.main}"],
          fr: ["entre {from.main} et {to.main}"],
          it: ["tra {from.le} e {to.le}"],
          es: ["entre las {from.main} y las {to.main}"],
          ja: ["{from.main}(から|と){to.main}の間"]
        },
        tree: {:span, {:slot, :from}, {:slot, :to}}
      },
      %{
        name: :between_dates,
        means: "the time between two dates",
        slots: [from: {:date, [{2027, 6, 1}]}, to: {:date, [{2027, 6, 5}, {2028, 8, 12}]}],
        said: %{
          en: ["between {from.main} and {to.main}"],
          de: ["zwischen [dem] {from.main} und [dem] {to.main}"],
          fr: ["entre le {from.main} et le {to.main}"],
          it: ["tra {from.il} e {to.il}"],
          es: ["entre el {from.main} y el {to.main}"],
          ja: ["{from.main}(から|と){to.main}の間"]
        },
        tree: {:span, {:slot, :from}, {:slot, :to}}
      }
    ]
  end

  defp lengths do
    [
      %{
        name: :months_and_days,
        means: "a length of time in months and days, which no one unit holds",
        slots: [],
        said: %{
          en: ["1 month [and] 10 days"],
          de: ["1 Monat [und] 10 Tage"],
          fr: ["1 mois [et] 10 jours"],
          it: ["1 mese [e] 10 giorni"],
          es: ["1 mes [y] 10 días"],
          ja: ["1か月[と]10日"]
        },
        tree: {:length, [month: 1, day: 10]}
      },
      %{
        name: :date_plus_months_and_days,
        means: "a date with months and days added to it",
        slots: [date: {:date, [{2027, 6, 15}, {2028, 1, 31}]}],
        said: %{
          en: ["{date.main} + 1 month 10 days"],
          de: ["{date.main} + 1 Monat 10 Tage"],
          fr: ["{date.main} + 1 mois 10 jours"],
          it: ["{date.main} + 1 mese 10 giorni"],
          es: ["{date.main} + 1 mes 10 días"],
          ja: ["{date.main} + 1か月10日"]
        },
        tree: {:add, {:slot, :date}, {:length, [month: 1, day: 10]}}
      },
      %{
        name: :hours_and_minutes,
        means: "a length of time in hours and minutes, as they are shortened",
        slots: [],
        said: %{
          en: ["1h 15m", "1 hr 15 min", "1h15m"],
          de: ["1 Std. 15 Min.", "1 h 15 min"],
          fr: ["1 h 15 min"],
          it: ["1 h 15 min"],
          es: ["1 h 15 min"],
          ja: ["1時間15分"]
        },
        tree: {:quantity, 1.25, "hour"}
      }
    ]
  end

  defp measures do
    [
      %{
        name: :area,
        means: "one side of an area by the other",
        slots: [],
        said: %{
          en: ["10 m (x|×|by) 12 m"],
          de: ["10 m (x|×|mal) 12 m"],
          fr: ["10 m (x|×|sur|par) 12 m"],
          it: ["10 m (x|×|per) 12 m"],
          es: ["10 m (x|×|por) 12 m"],
          ja: ["10 m (x|×) 12 m"]
        },
        tree: {:mul, {:quantity, 10, "meter"}, {:quantity, 12, "meter"}}
      },
      %{
        name: :percent_of_measure,
        means: "a percentage of an amount of a unit",
        slots: [],
        said: %{
          en: ["15% of 80 kg"],
          de: ["15 % von 80 kg"],
          fr: ["15 % de 80 kg"],
          it: ["[il] 15% di 80 kg"],
          es: ["[el] 15 % de 80 kg"],
          ja: ["80 kgの15%"]
        },
        tree: {:of, {:percent, 15}, {:quantity, 80, "kilogram"}}
      },
      %{
        name: :measure_and_percent,
        means: "an amount of a unit with a percentage added or taken away",
        slots: [sign: {:choice, [:add, :sub]}],
        said: everywhere([{[sign: :add], ["80 kg + 10%"]}, {[sign: :sub], ["80 kg - 10%"]}]),
        tree: {{:slot, :sign}, {:quantity, 80, "kilogram"}, {:percent, 10}}
      },
      %{
        name: :measures_by_measures,
        means: "how many times one amount goes into another",
        slots: [],
        said: everywhere(["5 km / 500 m"]),
        tree: {:div, {:quantity, 5, "kilometer"}, {:quantity, 500, "meter"}}
      },
      %{
        name: :degrees_and_scale,
        means: "a temperature whose scale is said after the degrees",
        slots: [],
        said: %{
          en: ["20 degrees (Celsius|C)", "20°C"],
          de: ["20 Grad (Celsius|C)", "20 °C"],
          fr: ["20 degrés (Celsius|C)", "20 °C"],
          it: ["20 gradi (Celsius|C)", "20 °C"],
          es: ["20 grados (Celsius|C)", "20 °C"],
          ja: ["摂氏20度", "20°C"]
        },
        tree: {:quantity, 20, "celsius"}
      },
      %{
        name: :degrees_to_other_scale,
        means: "a temperature converted to the other scale",
        slots: [],
        said: %{
          en: ["20 degrees [C] (in|to) Fahrenheit", "20 degrees Celsius (in|to) Fahrenheit"],
          de: ["20 Grad [Celsius ]in Fahrenheit"],
          fr: ["20 degrés [Celsius ]en Fahrenheit"],
          it: ["20 gradi [Celsius ]in Fahrenheit"],
          es: ["20 grados [Celsius ]en Fahrenheit"],
          ja: ["[摂氏]20度を華氏[に]"]
        },
        tree: {:convert, {:quantity, 20, "celsius"}, {:unit, "fahrenheit"}}
      },
      %{
        name: :amount_and_date,
        means: "an amount with a date beside it, which is a remark",
        slots: [],
        said: %{
          en: ["hotel €200 June 5", "hotel €200 late June", "€200 end of March"],
          de: ["Hotel 200 € 5. Juni", "Hotel 200 € Ende März"],
          fr: ["hôtel 200 € 5 juin", "hôtel 200 € fin mars"],
          it: ["hotel 200 € 5 giugno", "hotel 200 € fine mese"],
          es: ["hotel 200 € 5 de junio", "hotel 200 € fin de mes"],
          ja: ["ホテル €200 6月5日"]
        },
        tree: {:money, :EUR, 200}
      },
      %{
        name: :bare_degrees,
        means: "a temperature by the letters of its scales",
        slots: [],
        said: %{
          en: ["180 (C|°C) (to|in) (F|°F)"],
          de: ["180 °C in °F"],
          fr: ["180 °C en °F"],
          it: ["180 °C in °F"],
          es: ["180 °C (en|a) °F"],
          ja: ["180 °Cを°Fで"]
        },
        tree: {:convert, {:quantity, 180, "celsius"}, {:unit, "fahrenheit"}}
      }
    ]
  end

  defp rates do
    speed = {:div, {:quantity, 60, "kilometer"}, {:unit, "hour"}}

    [
      %{
        name: :speed,
        means: "a speed in another unit",
        slots: [],
        said: %{
          en: ["60 km/h (in|to) m/s"],
          de: ["60 km/h in m/s"],
          fr: ["60 km/h en m/s"],
          it: ["60 km/h in m/s"],
          es: ["60 km/h (en|a) m/s"],
          ja: ["60 km/hをm/sで"]
        },
        tree: {:convert, speed, {:div, {:unit, "meter"}, {:unit, "second"}}}
      },
      %{
        name: :rate_in_unit,
        means: "a price for one length of time as a price for another",
        slots: [],
        said: %{
          en: ["€30/day (in|to) €/week"],
          de: ["30 €/Tag in €/Woche"],
          fr: ["30 €/jour en €/semaine"],
          it: ["30 €/giorno in €/settimana"],
          es: ["30 €/día en €/semana"],
          ja: ["€30/日を€/週で"]
        },
        tree:
          {:convert, {:div, {:money, :EUR, 30}, {:unit, "day"}},
           {:div, {:currency, :EUR}, {:unit, "week"}}}
      },
      %{
        name: :tagged,
        means: "a sum with a tag, which is no part of it",
        slots: [],
        said: %{
          en: ["€20 * 3 #food"],
          de: ["20 € * 3 #essen"],
          fr: ["20 € * 3 #repas"],
          it: ["20 € * 3 #cibo"],
          es: ["20 € * 3 #comida"],
          ja: ["€20 * 3 #食費"]
        },
        tree: {:mul, {:money, :EUR, 20}, {:number, 3}}
      },
      %{
        name: :brackets,
        means: "a sum in brackets, which is worked out first",
        slots: [],
        said: everywhere([~S"\(2 + 3\) * 4", ~S"\(2 + 3\) × 4"]),
        tree: {:mul, {:add, {:number, 2}, {:number, 3}}, {:number, 4}}
      },
      %{
        name: :negated,
        means: "a sum in brackets with its sign turned",
        slots: [],
        said: everywhere([~S"-\(2 + 3\)"]),
        tree: {:neg, {:add, {:number, 2}, {:number, 3}}}
      },
      %{
        name: :rate_by_another_unit,
        means: "what a price for one length of time comes to for another",
        slots: [],
        said: %{
          en: ["€30/day is (what|how much) per year"],
          de: ["30 €/Tag (ist|sind) wie viel pro Jahr"],
          fr: ["30 €/jour est combien par an"],
          it: ["30 €/giorno è quanto all'anno"],
          es: ["30 €/día es cuánto por año"],
          ja: ["€30/日は年にいくら"]
        },
        tree: {:per, {:div, {:money, :EUR, 30}, {:unit, "day"}}, "year"}
      },
      %{
        name: :overlap,
        means: "what two spans share",
        slots: [],
        said: %{
          en: ["9:00-17:00 (and|∩) 12:00-20:00"],
          de: ["9:00-17:00 und 12:00-20:00"],
          fr: ["9:00-17:00 et 12:00-20:00"],
          it: ["9:00-17:00 (e|∩) 12:00-20:00"],
          es: ["9:00-17:00 y 12:00-20:00"],
          ja: ["9:00-17:00と12:00-20:00"]
        },
        tree:
          {:both, {:span, {:time, 9, 0, 0}, {:time, 17, 0, 0}},
           {:span, {:time, 12, 0, 0}, {:time, 20, 0, 0}}}
      },
      %{
        name: :power,
        means: "a number to the power of another",
        slots: [],
        said: everywhere(["2^10", "2 ** 10"]),
        tree: {:pow, {:number, 2}, {:number, 10}}
      },
      %{
        name: :zone_by_letters,
        means: "a time in a zone named by its letters, in another place",
        slots: [],
        said: %{
          en: ["9am EST (in|to) Tokyo"],
          de: ["9 Uhr EST in Tokio"],
          fr: ["9 h EST à Tokyo"],
          it: ["9:00 EST a Tokyo"],
          es: ["9:00 EST en Tokio"],
          ja: {:not_said, "a time is of a place, as in the rule time_elsewhere"}
        },
        tree: {:convert, {:in_zone, {:time, 9, 0, 0}, "America/New_York"}, {:zone, "Asia/Tokyo"}}
      },
      %{
        name: :amount_and_period,
        means: "an amount with a day or a longer time beside it, which is a remark",
        slots: [],
        said: %{
          en: [
            "(today|this month|next year) €200",
            "June rent €200",
            "lunch 12:30 €200",
            "rent June 200 €"
          ],
          de: ["(heute|diesen Monat) 200 €", "Miete Juni 200 €"],
          fr: ["(aujourd'hui|cette année) 200 €", "loyer juin 200 €"],
          it: ["(oggi|quest'anno) 200 €", "affitto giugno 200 €"],
          es: ["(hoy|este año) 200 €", "alquiler junio 200 €"],
          ja: ["(今日|今月|来年)200ユーロ"]
        },
        tree: {:money, :EUR, 200}
      },
      %{
        name: :stone_and_pounds,
        means: "a weight in stone and pounds with one unit",
        slots: [],
        said: %{
          en: ["11 stone 4 in kg"],
          de: {:not_said, "not weighed so"},
          fr: {:not_said, "not weighed so"},
          it: {:not_said, "not weighed so"},
          es: {:not_said, "not weighed so"},
          ja: {:not_said, "not weighed so"}
        },
        tree: {:convert, {:quantity, 11 + 4 / 14, "stone"}, {:unit, "kilogram"}}
      },
      %{
        name: :list_item,
        means: "a line of a list, with what lists begin with",
        slots: [],
        said: %{
          en: ["(-|*|•|1.|2\\)|- \\[ \\]|- \\[x\\]) milk €4"],
          de: ["(-|*|•|2\\)) Milch 4 €"],
          fr: ["(-|*|•|1.|2\\)) lait 4 €"],
          it: ["(-|*|•|1.|2\\)) latte 4 €"],
          es: ["(-|*|•|1.|2\\)) leche 4 €"],
          ja: ["(-|*|•|・) 牛乳 4ユーロ"]
        },
        tree: {:money, :EUR, 4}
      },
      %{
        name: :label_with_a_dash,
        means: "a label and its price with a dash between them",
        slots: [],
        said: %{
          en: ["lunch(-| - | – )€4"],
          de: ["Essen(-| - | – )€4"],
          fr: ["repas(-| - | – )€4"],
          it: ["pranzo(-| - | – )4 €"],
          es: ["comida(-| - | – )€4"],
          ja: ["昼食( - | – )€4"]
        },
        tree: {:money, :EUR, 4}
      },
      %{
        name: :half_past_noon,
        means: "half an hour after noon",
        slots: [],
        said: %{
          en: ["[at] half past (noon|midday)"],
          de: {:not_said, "said as an hour of the clock, `halb eins`"},
          fr: ["[à] midi et (demi|demie)"],
          it: ["mezzogiorno e mezza"],
          es: {:not_said, "said with the figures of a clock, `las doce y media`"},
          ja: {:not_said, "said as an hour of the clock, `12時半`"}
        },
        tree: {:time, 12, 30, 0}
      },
      %{
        name: :quarter_past_midnight,
        means: "a quarter of an hour after midnight",
        slots: [],
        said: %{
          en: ["[a] quarter past midnight"],
          de: ["Viertel nach Mitternacht"],
          fr: ["minuit et quart"],
          it: {:not_said, "said with the figures of a clock"},
          es: {:not_said, "said with the figures of a clock, `las doce y media`"},
          ja: {:not_said, "said as an hour of the clock, `12時半`"}
        },
        tree: {:time, 0, 15, 0}
      },
      %{
        name: :quarter_to_noon,
        means: "a quarter of an hour before noon",
        slots: [],
        said: %{
          en: ["[a] quarter to noon"],
          de: {:not_said, "said as an hour of the clock, `halb eins`"},
          fr: ["midi moins le quart"],
          it: {:not_said, "said with the figures of a clock"},
          es: {:not_said, "said with the figures of a clock, `las doce y media`"},
          ja: {:not_said, "said as an hour of the clock, `12時半`"}
        },
        tree: {:time, 11, 45, 0}
      },
      %{
        name: :minutes_to_midnight,
        means: "some minutes before midnight",
        slots: [],
        said: %{
          en: ["(10|ten) [minutes] to midnight"],
          de: ["(10|zehn) [Minuten] vor Mitternacht"],
          fr: ["minuit moins dix"],
          it: {:not_said, "said with the figures of a clock"},
          es: {:not_said, "said with the figures of a clock, `las doce y media`"},
          ja: {:not_said, "said as an hour of the clock, `12時半`"}
        },
        tree: {:time, 23, 50, 0}
      },
      %{
        name: :minutes_past_noon,
        means: "some minutes after noon",
        slots: [],
        said: %{
          en: ["(10|ten) [minutes] past noon"],
          de: {:not_said, "said as an hour of the clock, `halb eins`"},
          fr: ["midi dix"],
          it: {:not_said, "said with the figures of a clock"},
          es: {:not_said, "said with the figures of a clock, `las doce y media`"},
          ja: {:not_said, "said as an hour of the clock, `12時半`"}
        },
        tree: {:time, 12, 10, 0}
      },
      %{
        name: :minutes_to_in_words,
        means: "a few minutes before an hour, with no word for minutes",
        slots: [],
        said: %{
          en: ["[at|it's] ten to seven"],
          de: ["[um|es ist] zehn vor sieben"],
          fr: ["[à] sept heures moins dix"],
          it: ["[al]le sette meno dieci"],
          es: ["[a] las siete menos diez"],
          ja: ["7時10分前"]
        },
        tree: {:time, 6, 50, 0}
      }
    ]
  end

  defp everywhere(phrases) do
    Map.new([:en, :de, :fr, :es, :it, :ja], &{&1, phrases})
  end
end
