defmodule Reckon.Grammar.PartsOfDay do
  @moduledoc """
  The rules for a part of one day, `Monday morning` and `tonight`, and for an hour of
  one.

  """

  @doc false
  def rules do
    List.flatten([days(), hours(), sums(), refused_parts()])
  end

  defp days do
    [
      %{
        name: :weekday_in_a_part,
        means: "a part of the next weekday of a name, which names no hour",
        slots: [day: {:weekday, [1, 5]}, part: {:choice, [:morning, :afternoon, :evening]}],
        said: %{
          en: [
            {[part: :morning], ["[on ]{day} morning", "{day} in the morning"]},
            {[part: :afternoon], ["{day} afternoon"]},
            {[part: :evening], ["{day} evening", "{day} in the evening"]}
          ],
          de: [
            {[part: :morning], ["[am ]{day}morgen", "{day} Morgen"]},
            {[part: :afternoon], ["{day}nachmittag"]},
            {[part: :evening], ["[am ]{day}abend", "{day} (Abend|abend)"]}
          ],
          fr: [
            {[part: :morning], ["{day} matin"]},
            {[part: :afternoon], ["{day} après-midi"]},
            {[part: :evening], ["{day} soir", "{day} au soir"]}
          ],
          it: [
            {[part: :morning], ["{day} mattina"]},
            {[part: :afternoon], ["{day} pomeriggio"]},
            {[part: :evening], ["{day} sera"]}
          ],
          es: [
            {[part: :morning], ["[el ]{day} por la mañana"]},
            {[part: :afternoon], ["[el ]{day} por la tarde"]},
            {[part: :evening], {:not_said, "Spanish has no evening between `tarde` and `noche`"}}
          ],
          ja: [
            {[part: :morning], ["{day}[の]朝"]},
            {[part: :afternoon], ["{day}[の]午後"]},
            {[part: :evening], ["{day}[の]夕方"]}
          ]
        },
        tree: {:day_part, {:hours, {:slot, :part}}, {:weekday, :coming, {:slot, :day}}}
      },
      %{
        name: :weekday_night,
        means: "the night of a weekday, which ends on the next day",
        slots: [],
        said: %{
          en: ["Friday night", "Friday at night"],
          de: ["Freitagnacht", "Freitag Nacht"],
          fr: ["vendredi (nuit|dans la nuit)"],
          it: ["venerdì notte"],
          es: ["[el ]viernes por la noche"],
          ja: ["金曜日[の]夜"]
        },
        tree: {:day_part, {:hours, :night}, {:weekday, :coming, 5}}
      },
      %{
        name: :near_day_in_a_part,
        means: "a part of a day named from today",
        slots: [day: {:choice, [-1, 0, 1]}, part: {:choice, [:morning, :night]}],
        said: %{
          en: [
            {[day: -1, part: :morning], ["yesterday morning"]},
            {[day: -1, part: :night], ["last night", "yesterday night"]},
            {[day: 0, part: :morning], ["this morning"]},
            {[day: 0, part: :night], ["tonight"]},
            {[day: 1, part: :morning], ["tomorrow morning", "tomorrow in the morning"]},
            {[day: 1, part: :night], ["tomorrow night"]}
          ],
          de: [
            {[day: -1, part: :morning], ["gestern (Morgen|früh)"]},
            {[day: -1, part: :night], ["letzte Nacht", "gestern Nacht"]},
            {[day: 0, part: :morning], ["heute (Morgen|früh)", "diesen Morgen"]},
            {[day: 0, part: :night], ["heute Nacht", "diese Nacht"]},
            {[day: 1, part: :morning], ["morgen früh"]},
            {[day: 1, part: :night], ["morgen Nacht"]}
          ],
          fr: [
            {[day: -1, part: :morning], ["hier matin"]},
            {[day: -1, part: :night], ["[la ]nuit dernière"]},
            {[day: 0, part: :morning], ["ce matin"]},
            {[day: 0, part: :night], ["cette nuit"]},
            {[day: 1, part: :morning], ["demain matin"]},
            {[day: 1, part: :night], ["demain dans la nuit"]}
          ],
          it: [
            {[day: -1, part: :morning], ["ieri mattina"]},
            {[day: -1, part: :night], ["ieri notte", "la notte scorsa", "la scorsa notte"]},
            {[day: 0, part: :morning], ["stamattina", "questa mattina", "oggi di mattina"]},
            {[day: 0, part: :night], ["stanotte", "questa notte"]},
            {[day: 1, part: :morning], ["domani mattina", "domattina"]},
            {[day: 1, part: :night], ["domani notte"]}
          ],
          es: [
            {[day: -1, part: :morning], ["ayer por la mañana"]},
            {[day: -1, part: :night], ["anoche", "ayer por la noche"]},
            {[day: 0, part: :morning], ["esta mañana", "hoy por la mañana"]},
            {[day: 0, part: :night], ["esta noche"]},
            {[day: 1, part: :morning], ["mañana por la mañana"]},
            {[day: 1, part: :night], ["mañana por la noche"]}
          ],
          ja: [
            {[day: -1, part: :morning], ["昨日[の]朝"]},
            {[day: -1, part: :night], ["(昨夜|昨晩)", "昨日[の]夜"]},
            {[day: 0, part: :morning], ["今朝", "今日[の]朝"]},
            {[day: 0, part: :night], ["(今夜|今晩)", "今日[の]夜"]},
            {[day: 1, part: :morning], ["(明日の朝|明朝)"]},
            {[day: 1, part: :night], ["(明日の夜|明晩)"]}
          ]
        },
        tree: {:day_part, {:hours, {:slot, :part}}, {:relative, :day, {:slot, :day}}}
      },
      %{
        name: :date_in_a_part,
        means: "a part of a date",
        slots: [part: {:choice, [:morning, :evening]}],
        said: %{
          en: [
            {[part: :morning],
             ["June 7 in the morning", "June 7 morning", "the morning of June 7"]},
            {[part: :evening], ["7 June in the evening", "the evening of June 7"]}
          ],
          de: [
            {[part: :morning], ["[am ]7. Juni morgens", "am Morgen des 7. Juni"]},
            {[part: :evening], ["[am ]7. Juni (abends|am Abend)", "am Abend des 7. Juni"]}
          ],
          fr: [
            {[part: :morning], ["[le ]7 juin au matin", "le matin du 7 juin"]},
            {[part: :evening], ["[le ]7 juin au soir", "le soir du 7 juin"]}
          ],
          it: [
            {[part: :morning], ["[il ]7 giugno (di|la) mattina", "la mattina del 7 giugno"]},
            {[part: :evening], ["[il ]7 giugno (di|la) sera", "la sera del 7 giugno"]}
          ],
          es: [
            {[part: :morning], ["[el ]7 de junio por la mañana", "la mañana del 7 de junio"]},
            {[part: :evening], {:not_said, "Spanish has no evening between `tarde` and `noche`"}}
          ],
          ja: [{[part: :morning], ["6月7日[の]朝"]}, {[part: :evening], ["6月7日[の]夕方"]}]
        },
        tree: {:day_part, {:hours, {:slot, :part}}, {:date, :nearest, 6, 7}}
      },
      %{
        name: :holiday_in_a_part,
        means: "a part of a holiday",
        slots: [],
        said: %{
          en: ["Christmas morning"],
          de: ["Weihnachten morgens"],
          fr: ["Noël au matin", "le matin de Noël"],
          it: ["la mattina di Natale", "Natale mattina"],
          es: ["Navidad por la mañana"],
          ja: ["クリスマスの朝"]
        },
        tree: {:day_part, {:hours, :morning}, {:holiday, :nearest, "Christmas Day"}}
      },
      %{
        name: :weekday_to_weekday,
        means: "from one weekday to the next of another",
        slots: [],
        said: %{
          en: ["Monday to Friday", "from Monday until Friday"],
          de: ["Montag bis Freitag"],
          fr: ["de lundi à vendredi", "de lundi jusqu'à vendredi"],
          it: ["da lunedì a venerdì", "da lunedì fino a venerdì", "dal lunedì al venerdì"],
          es: ["de lunes a viernes", "desde el lunes hasta el viernes"],
          ja: ["月曜[日]から金曜[日][まで]"]
        },
        tree: {:span, {:weekday, :coming, 1}, {:weekday, :coming, 5}}
      },
      %{
        name: :monday_of_june_in_a_part,
        means: "a part of a weekday of every June",
        slots: [],
        said: %{
          en: ["first Monday of June in the morning"],
          de: ["erster Montag im Juni morgens"],
          fr: ["premier lundi de juin au matin"],
          it: ["primo lunedì di giugno di mattina"],
          es: ["primer lunes de junio por la mañana"],
          ja: ["6月の第1月曜日の朝"]
        },
        tree:
          {:repeat, {1, "year"}, [weekdays: [{1, 1}], months: [6]], [part: {:hours, :morning}]}
      },
      %{
        name: :morning_after,
        means: "the morning of the day after another",
        slots: [],
        said: %{
          en: ["the morning after Christmas"],
          de: ["(der|am) Morgen nach Weihnachten"],
          fr: ["le matin après Noël"],
          it: ["la mattina dopo Natale"],
          es: ["la mañana después de Navidad"],
          ja: ["クリスマスの(翌朝|次の朝|翌日の朝)"]
        },
        tree:
          {:add, {:day_part, {:hours, :morning}, {:holiday, :nearest, "Christmas Day"}},
           {:quantity, 1, "day"}}
      },
      %{
        name: :night_before,
        means: "the night of the day before another",
        slots: [],
        said: %{
          en: ["the night before Christmas"],
          de: ["die Nacht vor Weihnachten"],
          fr: ["la nuit avant Noël"],
          it: ["la notte prima di Natale"],
          es: ["la noche antes de Navidad"],
          ja: ["クリスマス[の](前夜|前の晩|前日の夜|前の日の夜)"]
        },
        tree:
          {:sub, {:day_part, {:hours, :night}, {:holiday, :nearest, "Christmas Day"}},
           {:quantity, 1, "day"}}
      },
      %{
        name: :several_mornings,
        means: "a part of several weekdays of every week",
        slots: [],
        said: %{
          en: ["Saturday and Sunday mornings", "every weekend morning"],
          de: ["Samstag und Sonntag morgens"],
          fr: ["chaque samedi et dimanche matin"],
          it: ["ogni sabato e domenica mattina"],
          es: ["cada sábado y domingo por la mañana"],
          ja: ["毎週末の朝"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 6}, {nil, 7}]], [part: {:hours, :morning}]}
      },
      %{
        name: :workday_mornings,
        means: "a part of every day of work",
        slots: [],
        said: %{
          en: ["weekday mornings", "every weekday morning"],
          de: ["werktags morgens"],
          fr: ["en semaine le matin"],
          it: ["nei giorni feriali di mattina", "ogni giorno feriale di mattina"],
          es: ["entre semana por la mañana"],
          ja: ["平日の朝"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, 1}, {nil, 2}, {nil, 3}, {nil, 4}, {nil, 5}]],
           [part: {:hours, :morning}]}
      },
      %{
        name: :part_days_from_a_day,
        means: "a part of the day that is some days from another",
        slots: [],
        said: %{
          en: ["3 days before June 7 at night"],
          de: ["3 Tage vor dem 7. Juni nachts"],
          fr: ["3 jours avant le 7 juin dans la nuit"],
          it: ["3 giorni prima del 7 giugno di notte"],
          es: ["3 días antes del 7 de junio por la noche"],
          ja: ["6月7日の3日前の(晩|夜)"]
        },
        tree:
          {:sub, {:day_part, {:hours, :night}, {:date, :nearest, 6, 7}}, {:quantity, 3, "day"}}
      }
    ]
  end

  defp hours do
    [
      %{
        name: :evening_at,
        means: "an hour of the evening of a weekday, which is after noon",
        slots: [],
        said: %{
          en: [
            "Friday evening at (7|7pm|7 pm|7:00|19:00)",
            "Friday evening[,] 7pm",
            "7pm[ on] Friday evening",
            "dinner at 7 Friday evening",
            "at 7 Friday evening"
          ],
          de: ["Freitagabend um (7|19)[ Uhr]", "19 Uhr am Freitagabend"],
          fr: ["vendredi soir à (7h|19h)"],
          it: ["venerdì sera alle (7|19:00)"],
          es: ["viernes por la tarde a las (7|19:00)"],
          ja: ["金曜日[の]夜[の]7時"]
        },
        tree: {:at, {:weekday, :coming, 5}, {:time, 19, 0, 0}}
      },
      %{
        name: :evening_of_date_at,
        means: "an hour of the evening of a date",
        slots: [],
        said: %{
          en: ["June 7 in the evening at 8", "the evening of June 7 at 8"],
          de: ["7. Juni abends um 8"],
          fr: ["7 juin au soir à 8h"],
          it: ["7 giugno di sera alle 8", "la sera del 7 giugno alle 8"],
          es: ["7 de junio por la noche a las 8"],
          ja: ["6月7日の夜8時"]
        },
        tree: {:at, {:date, :nearest, 6, 7}, {:time, 20, 0, 0}}
      },
      %{
        name: :night_at_after_midnight,
        means: "an hour of a night after midnight, which is on the next day",
        slots: [],
        said: %{
          en: ["Friday night at (1|1am)"],
          de: ["Freitagnacht um 1[ Uhr]"],
          fr: ["vendredi dans la nuit à 1h"],
          it: ["venerdì notte all'1", "venerdì notte all'una"],
          es: ["viernes por la noche a la 1"],
          ja: ["金曜日の夜[の]1時"]
        },
        tree: {:at, {:weekday, :coming, 5}, {:time, 25, 0, 0}}
      },
      %{
        name: :every_night_at_after_midnight,
        means: "an hour of a night of every week after midnight, which is on the next day",
        slots: [],
        said: %{
          en: ["every Friday night at (1|1am)"],
          de: ["jeden Freitag nachts um 1[ Uhr]"],
          fr: ["chaque vendredi dans la nuit à 1h"],
          it: ["ogni venerdì notte all'1"],
          es: ["cada viernes por la noche a la 1"],
          ja: ["毎週金曜日の夜1時"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 5}]], [at: {:time, 25, 0, 0}]}
      },
      %{
        name: :midnight_at_the_end,
        means: "midnight at the end of a day, written as hour 24",
        slots: [],
        said: %{
          en: ["Friday [at ]24:00", "24:00 on Friday"],
          de: ["Freitag um (24 Uhr|24:00)"],
          fr: ["vendredi à 24h"],
          it: ["venerdì alle 24:00"],
          es: ["viernes a las 24:00"],
          ja: ["金曜日[の]24時"]
        },
        tree: {:at, {:weekday, :coming, 5}, {:time, 24, 0, 0}}
      },
      %{
        name: :hours_of_an_evening,
        means: "from one hour to another of an evening",
        slots: [],
        said: %{
          en: ["Friday evening (7 to 9|from 7 to 9|7pm to 9pm|7-9pm)"],
          de: ["Freitagabend (7 bis 9|von 7 bis 9|19 Uhr bis 21 Uhr)"],
          fr: ["vendredi soir de 19h à 21h"],
          it: ["venerdì sera dalle 19:00 alle 21:00"],
          es: ["viernes por la tarde de 19:00 a 21:00"],
          ja: ["金曜日の夜7時から9時"]
        },
        tree: {:span, {:at, {:weekday, :coming, 5}, {:time, 19, 0, 0}}, {:time, 21, 0, 0}}
      },
      %{
        name: :midnight_of_every_week,
        means: "midnight at the end of a weekday of every week",
        slots: [],
        said: %{
          en: ["every Friday at 24:00"],
          de: ["jeden Freitag um 24 Uhr"],
          fr: ["chaque vendredi à 24:00"],
          it: ["ogni venerdì alle 24:00"],
          es: ["cada viernes a las 24:00"],
          ja: ["毎週金曜日24時"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 5}]], [at: {:time, 24, 0, 0}]}
      },
      %{
        name: :from_an_evening_hour,
        means: "from an hour of the evening to another, which is in the evening too",
        slots: [],
        said: %{
          en: ["7( to |-)9 in the evening", "from 7 to 9 in the evening"],
          de: ["[von ]7 bis 9 Uhr abends"],
          fr: ["de 7h à 9h du soir"],
          it: ["dalle 7 alle 9 di sera"],
          es: ["de 7 a 9 de la noche"],
          ja: ["(夜|午後)7時から9時[まで]"]
        },
        tree: {:span, {:time, 19, 0, 0}, {:time, 21, 0, 0}}
      },
      %{
        name: :midnight_tonight,
        means: "midnight at the end of today, said beside its evening",
        slots: [],
        said: %{
          en: ["midnight tonight", "tonight at midnight"],
          de: ["Mitternacht heute Nacht", "heute (Nacht|Abend) um Mitternacht"],
          fr: ["minuit ce soir", "ce soir à minuit"],
          it: ["mezzanotte stanotte", "stanotte a mezzanotte"],
          es: ["medianoche esta noche", "esta noche a medianoche"],
          ja: ["(今夜|今晩)[の](0時|零時)"]
        },
        tree: {:at, {:relative, :day, 0}, {:time, 24, 0, 0}}
      },
      %{
        name: :hour_alone_this_afternoon,
        means: "an hour of this afternoon with nothing before it",
        slots: [],
        said: %{
          en: ["(3|three) this afternoon", "3pm this afternoon"],
          de: ["(3|drei) heute Nachmittag", "(um |)15 Uhr heute Nachmittag"],
          fr: ["(à |)3h cet après-midi", "(à |)15h cet après-midi", "trois heures cet après-midi"],
          it: ["(3|tre) questo pomeriggio", "alle 15 questo pomeriggio"],
          es: ["(3|tres) esta tarde", "(a |)las tres esta tarde"],
          ja: ["今日の午後3時"]
        },
        tree: {:at, {:relative, :day, 0}, {:time, 15, 0, 0}}
      },
      %{
        name: :hour_tonight,
        means: "an hour said before the part of today it is in",
        slots: [],
        said: %{
          en: ["7pm tonight", "dinner at 7 tonight", "7pm this evening"],
          de: ["19 Uhr heute Abend"],
          fr: ["19h ce soir"],
          it: ["19:00 stasera", "stasera alle 7"],
          es: ["19:00 esta noche"],
          ja: {:not_said, "the hour comes after the part"}
        },
        tree: {:at, {:relative, :day, 0}, {:time, 19, 0, 0}}
      }
    ]
  end

  defp sums do
    [
      %{
        name: :workdays_until_a_part,
        means: "the days of work until a weekday, of which a part may be named, with that day",
        slots: [],
        said: %{
          en: ["working days until Friday[ evening]"],
          de: ["Arbeitstage bis Freitagabend"],
          fr: ["jours ouvrés jusqu'à vendredi soir"],
          it: ["giorni lavorativi fino a venerdì[ sera]"],
          es: ["días laborables hasta el viernes por la noche"],
          ja: ["金曜日[の夜]まで何営業日", "金曜日の夜までの営業日[数]"]
        },
        tree: {:workdays_between, {:relative, :day, 0}, {:weekday, :coming, 5}}
      },
      %{
        name: :days_until_a_part,
        means: "the days until a day, of which a part was named",
        slots: [],
        said: %{
          en: ["[how many ]days until Monday morning"],
          de: ["Tage bis Montagmorgen"],
          fr: ["jours jusqu'à lundi matin"],
          it: ["[quanti ]giorni fino a lunedì mattina"],
          es: ["días hasta el lunes por la mañana"],
          ja: ["月曜日の朝まで何日"]
        },
        tree: {:until, "day", {:day_part, {:hours, :morning}, {:weekday, :coming, 1}}}
      },
      %{
        name: :days_from_a_part,
        means: "days from a part of a day, which is the same part of another",
        slots: [],
        said: %{
          en: ["Monday morning + 3 days", "3 days after Monday morning"],
          de: ["Montagmorgen + 3 Tage", "3 Tage nach Montagmorgen"],
          fr: ["lundi matin + 3 jours", "3 jours après lundi matin"],
          it: ["lunedì mattina + 3 giorni"],
          es: ["lunes por la mañana + 3 días"],
          ja: ["月曜日の朝 + 3日"]
        },
        tree:
          {:add, {:day_part, {:hours, :morning}, {:weekday, :coming, 1}}, {:quantity, 3, "day"}}
      },
      %{
        name: :from_part_to_part,
        means: "the days from a part of one day to a part of another",
        slots: [],
        said: %{
          en: [
            "Monday morning to Wednesday evening",
            "from Monday morning until Wednesday evening"
          ],
          de: ["Montagmorgen bis Mittwochabend"],
          fr: ["de lundi matin à mercredi soir"],
          it: ["da lunedì mattina a mercoledì sera"],
          es: {:not_said, "Spanish has no evening between `tarde` and `noche`"},
          ja: ["月曜日の朝から水曜日の夕方"]
        },
        tree:
          {:span, {:day_part, {:hours, :morning}, {:weekday, :coming, 1}},
           {:day_part, {:hours, :evening}, {:weekday, :coming, 3}}}
      }
    ]
  end

  defp refused_parts do
    [
      %{
        name: :month_that_repeats,
        means: "a month of every year, which does not say which of its days",
        slots: [],
        said: %{
          en: ["every June", "yearly in June", "monthly in June", "every January and July"],
          de: ["jeden Juni", "jährlich im Juni"],
          fr: ["chaque juin", "chaque année en juin"],
          it: ["ogni giugno", "ogni anno a giugno"],
          es: ["cada junio", "cada año en junio"],
          ja: ["毎年6月"]
        },
        tree: :refused
      },
      %{
        name: :period_in_a_part,
        means: "a part of a day beside a week or a month, which has many",
        slots: [],
        said: %{
          en: ["next week in the evening", "June evening"],
          de: ["nächste Woche abends"],
          fr: ["juin au matin"],
          it: ["giugno di mattina"],
          es: ["junio por la mañana"],
          ja: ["来週の夜"]
        },
        tree: :refused
      },
      %{
        name: :hour_not_in_its_part,
        means: "an hour that is not in the part of the day it is beside",
        slots: [],
        said: %{
          en: ["Friday evening at 9am", "tomorrow morning at 9pm", "every evening at 9am"],
          de: ["Montagmorgen um 21 Uhr"],
          fr: ["lundi matin à 21h", "chaque matin à 21h"],
          it: ["lunedì mattina alle 21:00"],
          es: ["lunes por la mañana a las 21:00"],
          ja: ["月曜日の朝21時"]
        },
        tree: :refused
      },
      %{
        name: :hours_until_a_part,
        means: "the hours until a part of a day, which names none",
        slots: [],
        said: %{
          en: ["hours until Monday morning"],
          de: ["Stunden bis Montagmorgen"],
          fr: ["heures jusqu'à lundi matin"],
          it: ["ore fino a lunedì mattina"],
          es: ["horas hasta el lunes por la mañana"],
          ja: ["月曜日の朝まで何時間"]
        },
        tree: :refused
      },
      %{
        name: :hours_from_a_part,
        means: "hours from a part of a day, which names none",
        slots: [],
        said: %{
          en: ["Monday morning + 2 hours"],
          de: ["Montagmorgen + 2 Stunden"],
          fr: ["lundi matin + 2 heures"],
          it: ["lunedì mattina + 2 ore"],
          es: ["lunes por la mañana + 2 horas"],
          ja: ["月曜日の朝 + 2時間"]
        },
        tree: :refused
      }
    ]
  end
end
