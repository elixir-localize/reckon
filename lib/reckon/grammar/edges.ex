defmodule Reckon.Grammar.Edges do
  @moduledoc false

  # The edges of a period, which are days, and its stretches, which are not:
  # `end of March` and `late March`.

  @doc false
  def rules do
    named() ++ relative() ++ counted() ++ repeated()
  end

  defp named do
    [
      %{
        name: :start_of_month,
        means: "the first day of a month, said as its start",
        slots: [month: {:month, [2, 6, 12]}],
        said: %{
          en: ["[the] (start|beginning) of {month}"],
          de: ["(Anfang|Beginn) {month}"],
          fr: ["[le] début {month}"],
          it: ["[l']inizio di {month}", "inizio {month}"],
          es: ["[el] (inicio|comienzo|principio) de {month}"],
          ja: ["{month}の(初日|最初の日)"]
        },
        tree: {:date, :nearest, {:slot, :month}, 1}
      },
      %{
        name: :end_of_month,
        means: "the last day of a month, said as its end",
        slots: [month: {:month, [2, 6, 12]}],
        said: %{
          en: ["[at] [the] end of {month}"],
          de: ["[bis] Ende {month}"],
          fr: ["[la] fin {month}"],
          it: ["[la] fine di {month}", "[a] fine {month}"],
          es: ["[el] (fin|final) de {month}"],
          ja: ["{month}末", "{month}の末日"]
        },
        tree: {:nth, -1, :day, {:month, :nearest, {:slot, :month}}}
      },
      %{
        name: :end_of_stated_month,
        means: "the last day of a month in a year",
        slots: [month: {:month, [2, 6]}, year: {:year, [2028]}],
        said: %{
          en: ["[the] end of {month} {year}"],
          de: ["Ende {month} {year}"],
          fr: ["[la] fin {month} {year}"],
          it: ["[la] fine di {month} {year}", "fine {month} {year}"],
          es: ["[el] (fin|final) de {month} de {year}"],
          ja: ["{year}年{month}末"]
        },
        tree: {:nth, -1, :day, {:month, {:slot, :year}, {:slot, :month}}}
      },
      %{
        name: :edge_of_year,
        means: "the first or the last day of a year",
        slots: [position: {:choice, [1, -1]}, year: {:year, [2027]}],
        said: %{
          en: [
            {[position: 1], ["[the] (start|beginning|first day) of {year}"]},
            {[position: -1], ["[the] (end|last day) of {year}"]}
          ],
          de: [
            {[position: 1], ["(Anfang|Beginn) {year}"]},
            {[position: -1], ["Ende {year}"]}
          ],
          fr: [
            {[position: 1], ["[le] début (de |){year}"]},
            {[position: -1], ["[la] fin (de |){year}"]}
          ],
          it: [
            {[position: 1], ["[l']inizio del {year}"]},
            {[position: -1], ["[la] fine del {year}"]}
          ],
          es: [
            {[position: 1], ["[el] (inicio|comienzo) de {year}"]},
            {[position: -1], ["[el] (fin|final) de {year}"]}
          ],
          ja: [
            {[position: 1], ["{year}年初"]},
            {[position: -1], ["{year}年末"]}
          ]
        },
        tree: {:nth, {:slot, :position}, :day, {:year, {:slot, :year}}}
      },
      %{
        name: :edge_of_quarter,
        means: "the first or the last day of a quarter",
        slots: [position: {:choice, [1, -1]}],
        said: %{
          en: [
            {[position: 1], ["[the] (start|beginning|first day) of Q2 2027"]},
            {[position: -1], ["[the] (end|last day) of (Q2|the second quarter of) 2027"]}
          ],
          de: [
            {[position: 1], ["Anfang Q2 2027"]},
            {[position: -1], ["Ende Q2 2027", "Ende des zweiten Quartals 2027"]}
          ],
          fr: [
            {[position: 1], ["début (T2|Q2) 2027"]},
            {[position: -1], ["fin (T2|Q2) 2027", "fin du deuxième trimestre 2027"]}
          ],
          it: [
            {[position: 1], ["inizio del (T2|Q2) 2027"]},
            {[position: -1], ["fine del (T2|Q2) 2027", "fine del secondo trimestre del 2027"]}
          ],
          es: [
            {[position: 1], ["inicio del (T2|Q2) 2027"]},
            {[position: -1], ["fin del (T2|Q2) 2027", "fin del segundo trimestre de 2027"]}
          ],
          ja: {:not_said, "a quarter by its first and last month"}
        },
        tree: {:nth, {:slot, :position}, :day, {:quarter, 2027, 2}}
      },
      %{
        name: :stretch_of_month,
        means: "the early, the middle or the late part of a month, answered with the month",
        slots: [part: {:choice, [:early, :middle, :late]}, month: {:month, [3, 6, 11]}],
        said: %{
          en: [
            {[part: :early], ["[in] early {month}"]},
            {[part: :middle], ["mid(-| ){month}", "[in the] middle of {month}"]},
            {[part: :late], ["[in] late {month}"]}
          ],
          de: [
            {[part: :middle], ["Mitte {month}"]},
            {[part: [:early, :late]], {:not_said, "Anfang and Ende, which are the edges"}}
          ],
          fr: [
            {[part: :middle], ["[à la] mi-{month}"]},
            {[part: [:early, :late]], {:not_said, "début and fin, which are the edges"}}
          ],
          it: [
            {[part: :early], ["[(i|ai)] primi di {month}"]},
            {[part: :middle], ["[a] metà {month}", "[a] metà di {month}"]},
            {[part: :late], ["verso [la] fine [di] {month}"]}
          ],
          es: [
            {[part: :early], ["[a] (principios|comienzos) de {month}"]},
            {[part: :middle], ["[a] mediados de {month}"]},
            {[part: :late], ["[a] (finales|fines) de {month}"]}
          ],
          ja: [
            {[part: :early], ["{month}[の](上旬|初め)"]},
            {[part: :middle], ["{month}[の](中旬|半ば)"]},
            {[part: :late], ["{month}[の]下旬"]}
          ]
        },
        tree: {:stretch, {:slot, :part}, {:month, :nearest, {:slot, :month}}}
      },
      %{
        name: :stretch_of_year,
        means: "the early, the middle or the late part of a year, answered with the year",
        slots: [part: {:choice, [:early, :middle, :late]}, year: {:year, [2027]}],
        said: %{
          en: [
            {[part: :early], ["early {year}"]},
            {[part: :middle], ["mid(-| ){year}", "[the] middle of {year}"]},
            {[part: :late], ["late {year}"]}
          ],
          de: [
            {[part: :middle], ["Mitte {year}"]},
            {[part: [:early, :late]], {:not_said, "Anfang and Ende, which are the edges"}}
          ],
          fr: [
            {[part: :middle], ["mi-{year}"]},
            {[part: [:early, :late]], {:not_said, "début and fin, which are the edges"}}
          ],
          it: [
            {[part: :early], ["[(i|ai)] primi del {year}"]},
            {[part: :middle], ["[a] metà [del] {year}"]},
            {[part: :late], ["verso la fine del {year}"]}
          ],
          es: [
            {[part: :early], ["[a] principios de {year}"]},
            {[part: :middle], ["[a] mediados de {year}"]},
            {[part: :late], ["[a] finales de {year}"]}
          ],
          ja: [
            {[part: :early], ["{year}年初め"]},
            {[part: [:middle, :late]], {:not_said, "a month"}}
          ]
        },
        tree: {:stretch, {:slot, :part}, {:year, {:slot, :year}}}
      }
    ]
  end

  defp relative do
    [
      %{
        name: :edge_of_this_period,
        means: "the first or the last day of the period it is now",
        slots: [
          position: {:choice, [1, -1]},
          unit: {:choice, [:week, :month, :quarter, :year]}
        ],
        said: %{
          en: [
            {[position: 1, unit: :week], ["[the] (start|beginning) of (the|this) week"]},
            {[position: -1, unit: :week], ["[the] end of (the|this) week"]},
            {[position: 1, unit: :month], ["[the] (start|beginning) of (the|this) month"]},
            {[position: -1, unit: :month],
             ["[the] end of (the|this) month", "end of month", "month(-| )end"]},
            {[position: 1, unit: :quarter], ["[the] (start|beginning) of (the|this) quarter"]},
            {[position: -1, unit: :quarter],
             ["[the] end of (the|this) quarter", "quarter(-| )end"]},
            {[position: 1, unit: :year], ["[the] (start|beginning) of (the|this) year"]},
            {[position: -1, unit: :year], ["[the] end of (the|this) year", "year(-| )end"]}
          ],
          de: [
            {[position: 1, unit: :week], ["Anfang (der|dieser) Woche"]},
            {[position: -1, unit: :week], ["Ende (der|dieser) Woche"]},
            {[position: 1, unit: :month],
             ["Anfang (des|dieses) Monats", "Monatsanfang", "Monatsbeginn"]},
            {[position: -1, unit: :month], ["[am] Ende (des|dieses) Monats", "Monatsende"]},
            {[position: 1, unit: :quarter], ["Anfang des Quartals", "Quartalsbeginn"]},
            {[position: -1, unit: :quarter], ["Ende des Quartals", "Quartalsende"]},
            {[position: 1, unit: :year], ["Anfang (des|dieses) Jahres", "Jahresbeginn"]},
            {[position: -1, unit: :year], ["Ende (des|dieses) Jahres", "Jahresende"]}
          ],
          fr: [
            {[position: 1, unit: :week], ["[le] début de (la|cette) semaine"]},
            {[position: -1, unit: :week], ["[la] fin de (la|cette) semaine"]},
            {[position: 1, unit: :month], ["[le] début (du|de ce) mois"]},
            {[position: -1, unit: :month], ["[la] fin (du|de ce) mois", "fin de mois"]},
            {[position: 1, unit: :quarter], ["[le] début (du|de ce) trimestre"]},
            {[position: -1, unit: :quarter], ["[la] fin (du|de ce) trimestre"]},
            {[position: 1, unit: :year], ["[le] début de (l'|cette )année"]},
            {[position: -1, unit: :year], ["[la] fin de (l'|cette )année", "fin d'année"]}
          ],
          it: [
            {[position: 1, unit: :week], ["[l']inizio (della|di questa) settimana"]},
            {[position: -1, unit: :week], ["[la] fine (della|di questa) settimana"]},
            {[position: 1, unit: :month], ["[l']inizio (del|di questo) mese"]},
            {[position: -1, unit: :month], ["[la] fine (del|di questo) mese", "[a] fine mese"]},
            {[position: 1, unit: :quarter], ["[l']inizio (del|di questo) trimestre"]},
            {[position: -1, unit: :quarter], ["[la] fine (del|di questo) trimestre"]},
            {[position: 1, unit: :year], ["[l']inizio (dell'anno|di quest'anno)"]},
            {[position: -1, unit: :year],
             ["[la] fine (dell'anno|di quest'anno)", "[a] fine anno"]}
          ],
          es: [
            {[position: 1, unit: :week], ["[el] inicio de (la|esta) semana"]},
            {[position: -1, unit: :week], ["[el] (fin|final) de (la|esta) semana"]},
            {[position: 1, unit: :month], ["[el] inicio (del|de este) mes"]},
            {[position: -1, unit: :month], ["[el] fin (del|de este|de) mes"]},
            {[position: 1, unit: :quarter], ["[el] inicio (del|de este) trimestre"]},
            {[position: -1, unit: :quarter], ["[el] fin (del|de este) trimestre"]},
            {[position: 1, unit: :year], ["[el] inicio (del|de este) año"]},
            {[position: -1, unit: :year], ["[el] fin (del|de este|de) año"]}
          ],
          ja: [
            {[position: 1, unit: :week], ["今週の初日"]},
            {[position: -1, unit: :week], ["今週の最終日"]},
            {[position: 1, unit: :month], ["月初", "今月の初日"]},
            {[position: -1, unit: :month], ["[今]月末"]},
            {[position: 1, unit: :quarter], ["今四半期の初日"]},
            {[position: -1, unit: :quarter], ["今四半期の最終日"]},
            {[position: 1, unit: :year], ["年初", "今年の初日"]},
            {[position: -1, unit: :year], ["年末", "今年の最終日"]}
          ]
        },
        tree: {:nth, {:slot, :position}, :day, {:relative, {:slot, :unit}, 0}}
      },
      %{
        name: :edge_of_next_period,
        means: "the first or the last day of the period after this one",
        slots: [position: {:choice, [1, -1]}, unit: {:choice, [:week, :month, :year]}],
        said: %{
          en: [
            {[position: 1, unit: :week], ["[the] (start|beginning) of next week"]},
            {[position: -1, unit: :week], ["[the] end of next week"]},
            {[position: 1, unit: :month], ["[the] (start|beginning) of next month"]},
            {[position: -1, unit: :month], ["[the] end of next month"]},
            {[position: 1, unit: :year], ["[the] (start|beginning) of next year"]},
            {[position: -1, unit: :year], ["[the] end of next year"]}
          ],
          de: [
            {[position: 1, unit: :week], ["Anfang nächster Woche"]},
            {[position: -1, unit: :week], ["Ende (nächster|der nächsten) Woche"]},
            {[position: 1, unit: :month], ["Anfang (nächsten|des nächsten) Monats"]},
            {[position: -1, unit: :month], ["Ende (nächsten|des nächsten) Monats"]},
            {[position: 1, unit: :year], ["Anfang (nächsten|des nächsten) Jahres"]},
            {[position: -1, unit: :year], ["Ende (nächsten|des nächsten) Jahres"]}
          ],
          fr: [
            {[position: 1, unit: :week], ["[le] début de la semaine prochaine"]},
            {[position: -1, unit: :week], ["[la] fin de la semaine prochaine"]},
            {[position: 1, unit: :month], ["[le] début du mois prochain"]},
            {[position: -1, unit: :month], ["[la] fin du mois prochain"]},
            {[position: 1, unit: :year], ["[le] début de l'année prochaine"]},
            {[position: -1, unit: :year], ["[la] fin de l'année prochaine"]}
          ],
          it: [
            {[position: 1, unit: :week],
             ["[l']inizio della (prossima settimana|settimana prossima)"]},
            {[position: -1, unit: :week],
             ["[la] fine della (prossima settimana|settimana prossima)"]},
            {[position: 1, unit: :month], ["[l']inizio del (prossimo mese|mese prossimo)"]},
            {[position: -1, unit: :month], ["[la] fine del (prossimo mese|mese prossimo)"]},
            {[position: 1, unit: :year], ["[l']inizio (del prossimo anno|dell'anno prossimo)"]},
            {[position: -1, unit: :year], ["[la] fine (del prossimo anno|dell'anno prossimo)"]}
          ],
          es: [
            {[position: 1, unit: :week], ["[el] inicio de la (próxima semana|semana que viene)"]},
            {[position: -1, unit: :week], ["[el] fin de la (próxima semana|semana que viene)"]},
            {[position: 1, unit: :month], ["[el] inicio del (próximo mes|mes que viene)"]},
            {[position: -1, unit: :month], ["[el] fin del (próximo mes|mes que viene)"]},
            {[position: 1, unit: :year], ["[el] inicio del (próximo año|año que viene)"]},
            {[position: -1, unit: :year], ["[el] fin del (próximo año|año que viene)"]}
          ],
          ja: [
            {[position: 1, unit: :week], ["来週の初日"]},
            {[position: -1, unit: :week], ["来週の最終日"]},
            {[position: 1, unit: :month], ["来月の初日"]},
            {[position: -1, unit: :month], ["来月末"]},
            {[position: 1, unit: :year], ["来年の初日"]},
            {[position: -1, unit: :year], ["来年末"]}
          ]
        },
        tree: {:nth, {:slot, :position}, :day, {:relative, {:slot, :unit}, 1}}
      },
      %{
        name: :stretch_of_next_month,
        means: "a part of the month after this one, answered with the month",
        slots: [part: {:choice, [:early, :middle, :late]}],
        said: %{
          en: [
            {[part: :early], ["early next month"]},
            {[part: :middle], ["mid next month", "[the] middle of next month"]},
            {[part: :late], ["late next month"]}
          ],
          de: [
            {[part: :middle], ["Mitte (nächsten|des nächsten) Monats"]},
            {[part: [:early, :late]], {:not_said, "Anfang and Ende, which are the edges"}}
          ],
          fr: [
            {[part: :middle], ["[le] milieu du mois prochain"]},
            {[part: [:early, :late]], {:not_said, "début and fin, which are the edges"}}
          ],
          it: [
            {[part: :early], ["[ai] primi del (prossimo mese|mese prossimo)"]},
            {[part: :middle], ["[a] metà del (prossimo mese|mese prossimo)"]},
            {[part: :late], ["verso la fine del (prossimo mese|mese prossimo)"]}
          ],
          es: [
            {[part: :early], ["[a] principios del (próximo mes|mes que viene)"]},
            {[part: :middle], ["[a] mediados del (próximo mes|mes que viene)"]},
            {[part: :late], ["[a] finales del (próximo mes|mes que viene)"]}
          ],
          ja: [
            {[part: :early], ["来月[の](上旬|初め)"]},
            {[part: :middle], ["来月[の](中旬|半ば)"]},
            {[part: :late], ["来月[の]下旬"]}
          ]
        },
        tree: {:stretch, {:slot, :part}, {:relative, :month, 1}}
      }
    ]
  end

  defp counted do
    [
      %{
        name: :until_end_of_period,
        means: "how many days there are to the end of a period",
        slots: [unit: {:choice, [:month, :year]}],
        said: %{
          en: [
            {[unit: :month], ["[how many] days (until|till|to) the end of the month"]},
            {[unit: :year], ["[how many] days (until|till|to) the end of the year"]}
          ],
          de: [
            {[unit: :month], ["Tage bis (zum Monatsende|Ende des Monats)"]},
            {[unit: :year], ["Tage bis (zum Jahresende|Ende des Jahres)"]}
          ],
          fr: [
            {[unit: :month], ["[combien de] jours jusqu'à la fin du mois"]},
            {[unit: :year], ["[combien de] jours jusqu'à la fin de l'année"]}
          ],
          it: [
            {[unit: :month], ["giorni fino (alla fine del|a fine) mese"]},
            {[unit: :year], ["giorni fino (alla fine dell'anno|a fine anno)"]}
          ],
          es: [
            {[unit: :month], ["días hasta (el fin del|fin de) mes"]},
            {[unit: :year], ["días hasta (el fin del|fin de) año"]}
          ],
          ja: [
            {[unit: :month], ["月末まで何日", "月末まであと何日"]},
            {[unit: :year], ["年末まで何日", "年末まであと何日"]}
          ]
        },
        tree: {:until, "day", {:nth, -1, :day, {:relative, {:slot, :unit}, 0}}}
      },
      %{
        name: :until_end_of_month,
        means: "how many days there are to the end of a month that is named",
        slots: [month: {:month, [3]}],
        said: %{
          en: ["[how many] days (until|till) the end of {month}"],
          de: ["Tage bis Ende {month}"],
          fr: ["jours jusqu'à [la] fin {month}"],
          it: ["giorni fino (alla fine di|a fine) {month}"],
          es: ["días hasta (el fin|fin|final) de {month}"],
          ja: ["{month}末まで何日"]
        },
        tree: {:until, "day", {:nth, -1, :day, {:month, :nearest, {:slot, :month}}}}
      },
      %{
        name: :after_end_of_month,
        means: "a length of time counted from the end of a month",
        slots: [length: {:length, [{10, :day}, {2, :week}]}, month: {:month, [3]}],
        said: %{
          en: ["{length} after the end of {month}"],
          de: ["{length} nach Ende {month}"],
          fr: ["{length} après [la] fin {month}"],
          it: ["{length} dopo la fine di {month}"],
          es: ["{length} después del (fin|final) de {month}"],
          ja: ["{month}末の{length}後"]
        },
        tree: {:add, {:nth, -1, :day, {:month, :nearest, {:slot, :month}}}, {:slot, :length}}
      },
      %{
        name: :before_end_of_this_month,
        means: "a length of time counted back from the end of the month",
        slots: [length: {:length, [{3, :day}, {1, :week}]}],
        said: %{
          en: ["{length} before the end of the month"],
          de: ["{length} vor (Monatsende|Ende des Monats)"],
          fr: ["{length} avant la fin du mois"],
          it: ["{length} prima della fine del mese"],
          es: ["{length} antes (del fin del|de fin de) mes"],
          ja: ["月末の{length}前"]
        },
        tree: {:sub, {:nth, -1, :day, {:relative, :month, 0}}, {:slot, :length}}
      },
      %{
        name: :weekend_of_month,
        means: "a weekend by its place in a month, which is where it begins",
        slots: [position: {:position, [1, 2, 3, -1]}],
        said: %{
          en: ["[the] {position} weekend (of|in) June 2027"],
          de: ["[das] {position.e} Wochenende im Juni 2027"],
          fr: ["[le] {position.m} week-end de juin 2027"],
          it: ["{position.m} (fine settimana|weekend) di giugno 2027"],
          es: ["[el] {position.m} fin de semana de junio de 2027"],
          ja: [
            {[position: 1], ["2027年6月[の]最初の週末"]},
            {[position: 2], ["2027年6月[の]第2週末"]},
            {[position: 3], ["2027年6月[の]第3週末"]},
            {[position: -1], ["2027年6月[の]最後の週末"]}
          ]
        },
        tree: {:nth, {:slot, :position}, :weekend, {:month, 2027, 6}}
      },
      %{
        name: :after_period,
        means: "days after a period, which are counted from its last",
        slots: [
          length: {:length, [{10, :day}]},
          period: {:choice, [:month, :next_month, :next_year]}
        ],
        said: %{
          en: [
            {[period: :month], ["{length} after June"]},
            {[period: :next_month], ["{length} after next month"]},
            {[period: :next_year], ["{length} after next year"]}
          ],
          de: [
            {[period: :month], ["{length} nach Juni"]},
            {[period: :next_month], ["{length} nach dem nächsten Monat"]},
            {[period: :next_year], ["{length} nach dem nächsten Jahr"]}
          ],
          fr: [
            {[period: :month], ["{length} après juin"]},
            {[period: :next_month], ["{length} après le mois prochain"]},
            {[period: :next_year], ["{length} après l'année prochaine"]}
          ],
          it: [
            {[period: :month], ["{length} dopo giugno"]},
            {[period: :next_month], ["{length} dopo il prossimo mese"]},
            {[period: :next_year], ["{length} dopo il prossimo anno"]}
          ],
          es: [
            {[period: :month], ["{length} después de junio"]},
            {[period: :next_month], ["{length} después del próximo mes"]},
            {[period: :next_year], ["{length} después del próximo año"]}
          ],
          ja: {:not_said, "after the end of the period"}
        },
        tree: [
          {[period: :month], {:add, {:nth, -1, :day, {:month, :nearest, 6}}, {:slot, :length}}},
          {[period: :next_month],
           {:add, {:nth, -1, :day, {:relative, :month, 1}}, {:slot, :length}}},
          {[period: :next_year],
           {:add, {:nth, -1, :day, {:relative, :year, 1}}, {:slot, :length}}}
        ]
      },
      %{
        name: :after_weekend,
        means: "days after a weekend, which are counted from its last",
        slots: [length: {:length, [{3, :day}]}],
        said: %{
          en: ["{length} after the weekend"],
          de: ["{length} nach dem Wochenende"],
          fr: ["{length} après le week-end"],
          it: ["{length} dopo il (fine settimana|weekend)"],
          es: ["{length} después del fin de semana"],
          ja: {:not_said, "after the end of the period"}
        },
        tree: {:add, {:nth, -1, :day, {:relative, :weekend, 0}}, {:slot, :length}}
      },
      %{
        name: :before_weekend,
        means: "days before a weekend, which are counted from its first",
        slots: [length: {:length, [{3, :day}]}],
        said: %{
          en: ["{length} before the weekend"],
          de: ["{length} vor dem Wochenende"],
          fr: ["{length} avant le week-end"],
          it: ["{length} prima del (fine settimana|weekend)"],
          es: ["{length} antes del fin de semana"],
          ja: ["週末の{length}前"]
        },
        tree: {:sub, {:nth, 1, :day, {:relative, :weekend, 0}}, {:slot, :length}}
      },
      %{
        name: :before_period,
        means: "days before a period, which are counted from its first",
        slots: [length: {:length, [{10, :day}]}, period: {:choice, [:month, :next_month]}],
        said: %{
          en: [
            {[period: :month], ["{length} before June"]},
            {[period: :next_month], ["{length} before next month"]}
          ],
          de: [
            {[period: :month], ["{length} vor Juni"]},
            {[period: :next_month], ["{length} vor dem nächsten Monat"]}
          ],
          fr: [
            {[period: :month], ["{length} avant juin"]},
            {[period: :next_month], ["{length} avant le mois prochain"]}
          ],
          it: [
            {[period: :month], ["{length} prima di giugno"]},
            {[period: :next_month], ["{length} prima del prossimo mese"]}
          ],
          es: [
            {[period: :month], ["{length} antes de junio"]},
            {[period: :next_month], ["{length} antes del próximo mes"]}
          ],
          ja: [
            {[period: :month], ["6月の{length}前"]},
            {[period: :next_month], ["来月の{length}前"]}
          ]
        },
        tree: [
          {[period: :month], {:sub, {:month, :nearest, 6}, {:slot, :length}}},
          {[period: :next_month], {:sub, {:relative, :month, 1}, {:slot, :length}}}
        ]
      },
      %{
        name: :until_period,
        means: "how many days there are to the first day of a period",
        slots: [period: {:choice, [:month, :quarter, :year, :next_month, :next_year]}],
        said: %{
          en: [
            {[period: :month], ["[how many] days until June"]},
            {[period: :quarter], ["days until Q2 2027"]},
            {[period: :year], ["days until 2028"]},
            {[period: :next_month], ["days until next month"]},
            {[period: :next_year], ["days until next year"]}
          ],
          de: [
            {[period: :month], ["Tage bis Juni"]},
            {[period: :quarter], ["Tage bis Q2 2027"]},
            {[period: :year], ["Tage bis 2028"]},
            {[period: :next_month], ["Tage bis (zum nächsten|nächsten) Monat"]},
            {[period: :next_year], ["Tage bis nächstes Jahr"]}
          ],
          fr: [
            {[period: :month], ["jours jusqu'(en|à) juin"]},
            {[period: :quarter], ["jours jusqu'au T2 2027"]},
            {[period: :year], ["jours jusqu'en 2028"]},
            {[period: :next_month], ["jours jusqu'au mois prochain"]},
            {[period: :next_year], ["jours jusqu'à l'année prochaine"]}
          ],
          it: [
            {[period: :month], ["giorni fino a giugno"]},
            {[period: :quarter], ["giorni fino (al T2|a Q2) 2027"]},
            {[period: :year], ["giorni fino al 2028"]},
            {[period: :next_month], ["giorni fino al (prossimo mese|mese prossimo)"]},
            {[period: :next_year], ["giorni fino (al prossimo anno|all'anno prossimo)"]}
          ],
          es: [
            {[period: :month], ["días hasta junio"]},
            {[period: :quarter], ["días hasta (el T2|Q2) 2027"]},
            {[period: :year], ["días hasta 2028"]},
            {[period: :next_month], ["días hasta (el próximo mes|el mes que viene)"]},
            {[period: :next_year], ["días hasta (el próximo año|el año que viene)"]}
          ],
          ja: [
            {[period: :month], ["6月まで何日"]},
            {[period: :quarter], {:not_said, "a quarter by its first month"}},
            {[period: :year], ["2028年まで何日"]},
            {[period: :next_month], ["来月まで何日"]},
            {[period: :next_year], ["来年まで何日"]}
          ]
        },
        tree: [
          {[period: :month], {:until, "day", {:month, :nearest, 6}}},
          {[period: :quarter], {:until, "day", {:quarter, 2027, 2}}},
          {[period: :year], {:until, "day", {:year, 2028}}},
          {[period: :next_month], {:until, "day", {:relative, :month, 1}}},
          {[period: :next_year], {:until, "day", {:relative, :year, 1}}}
        ]
      },
      %{
        name: :since_period,
        means: "how many days it has been since the first day of a period",
        slots: [period: {:choice, [:month, :year]}],
        said: %{
          en: [
            {[period: :month], ["days since June"]},
            {[period: :year], ["days since 2020"]}
          ],
          de: [
            {[period: :month], ["Tage seit Juni"]},
            {[period: :year], ["Tage seit 2020"]}
          ],
          fr: [
            {[period: :month], ["jours depuis juin"]},
            {[period: :year], ["jours depuis 2020"]}
          ],
          it: [{[period: :month], ["giorni da giugno"]}, {[period: :year], ["giorni dal 2020"]}],
          es: [
            {[period: :month], ["días desde junio"]},
            {[period: :year], ["días desde 2020"]}
          ],
          ja: [
            {[period: :month], ["6月から何日"]},
            {[period: :year], ["2020年から何日"]}
          ]
        },
        tree: [
          {[period: :month], {:since, "day", {:month, :nearest, 6}}},
          {[period: :year], {:since, "day", {:year, 2020}}}
        ]
      },
      %{
        name: :quarter_plus_months,
        means: "a quarter moved by months, which is a month where they are no whole quarters",
        slots: [count: {:choice, [1, 3]}],
        said: %{
          en: [{[count: 1], ["Q2 2027 + 1 month"]}, {[count: 3], ["Q2 2027 + 3 months"]}],
          de: [{[count: 1], ["Q2 2027 + 1 Monat"]}, {[count: 3], ["Q2 2027 + 3 Monate"]}],
          fr: [{[count: 1], ["T2 2027 + 1 mois"]}, {[count: 3], ["T2 2027 + 3 mois"]}],
          it: [{[count: 1], ["T2 2027 + 1 mese"]}, {[count: 3], ["T2 2027 + 3 mesi"]}],
          es: [{[count: 1], ["T2 2027 + 1 mes"]}, {[count: 3], ["T2 2027 + 3 meses"]}],
          ja: [{[count: 1], ["Q2 2027 + 1か月"]}, {[count: 3], ["Q2 2027 + 3か月"]}]
        },
        tree: {:add, {:quarter, 2027, 2}, {:quantity, {:slot, :count}, "month"}}
      },
      %{
        name: :period_plus_months,
        means: "a month or a year moved by months",
        slots: [period: {:choice, [:month, :year]}],
        said: %{
          en: [
            {[period: :month], ["June 2027 + 1 month"]},
            {[period: :year], ["next year + 1 month"]}
          ],
          de: [
            {[period: :month], ["Juni 2027 + 1 Monat"]},
            {[period: :year], ["nächstes Jahr + 1 Monat"]}
          ],
          fr: [
            {[period: :month], ["juin 2027 + 1 mois"]},
            {[period: :year], ["l'année prochaine + 1 mois"]}
          ],
          it: [
            {[period: :month], ["giugno 2027 + 1 mese"]},
            {[period: :year], ["prossimo anno + 1 mese"]}
          ],
          es: [
            {[period: :month], ["junio de 2027 + 1 mes"]},
            {[period: :year], ["próximo año + 1 mes"]}
          ],
          ja: [
            {[period: :month], ["2027年6月 + 1か月"]},
            {[period: :year], ["来年 + 1か月"]}
          ]
        },
        tree: [
          {[period: :month], {:add, {:month, 2027, 6}, {:quantity, 1, "month"}}},
          {[period: :year], {:add, {:relative, :year, 1}, {:quantity, 1, "month"}}}
        ]
      }
    ]
  end

  defp repeated do
    [
      %{
        name: :edge_of_every_month,
        means: "the first or the last day of every month, said as its start or its end",
        slots: [position: {:choice, [1, -1]}],
        said: %{
          en: [
            {[position: 1], ["[the] (start|beginning) of (every|each) month"]},
            {[position: -1], ["[at] [the] end of (every|each) month", "every month end"]}
          ],
          de: [
            {[position: 1], ["[am] Anfang jedes Monats"]},
            {[position: -1], ["[am] Ende jedes Monats", "jedes Monatsende"]}
          ],
          fr: [
            {[position: 1], ["[au] début de chaque mois"]},
            {[position: -1], ["[à la] fin de chaque mois", "chaque fin de mois"]}
          ],
          it: [
            {[position: 1], ["[l']inizio di ogni mese", "all'inizio di ogni mese"]},
            {[position: -1], ["[(la|alla)] fine di ogni mese", "ogni fine mese"]}
          ],
          es: [
            {[position: 1], ["[al] inicio de cada mes"]},
            {[position: -1], ["[al] final de cada mes", "cada fin de mes"]}
          ],
          ja: [
            {[position: 1], ["毎月[の](初日|最初の日)"]},
            {[position: -1], ["毎月末[日]", "毎月[の](最終日|最後の日)"]}
          ]
        },
        tree: {:repeat, {1, "month"}, [days: [{:slot, :position}]], []}
      },
      %{
        name: :every_weekend,
        means: "Saturday and Sunday of every week",
        slots: [],
        said: %{
          en: ["(every|each) weekend"],
          de: ["jedes Wochenende"],
          fr: ["chaque week-end", "tous les week-ends"],
          it: ["ogni (fine settimana|weekend)", "tutti i (fine settimana|weekend)"],
          es: ["cada fin de semana", "todos los fines de semana"],
          ja: ["毎週末"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 6}, {nil, 7}]], []}
      },
      %{
        name: :every_other_weekend,
        means: "Saturday and Sunday of every second week",
        slots: [],
        said: %{
          en: ["every (other|second) weekend"],
          de: ["jedes zweite Wochenende"],
          fr: ["un week-end sur deux"],
          it: ["ogni due (fine settimana|weekend)"],
          es: ["cada dos fines de semana"],
          ja: ["隔週末"]
        },
        tree: {:repeat, {2, "week"}, [weekdays: [{nil, 6}, {nil, 7}]], []}
      },
      %{
        name: :weekend_of_every_month,
        means: "a weekend by its place in every month, given by its first day",
        slots: [position: {:choice, [1, -1]}],
        said: %{
          en: [
            {[position: 1], ["[the] first weekend of every month"]},
            {[position: -1], ["[the] last weekend of every month"]}
          ],
          de: [
            {[position: 1], ["jedes erste Wochenende im Monat"]},
            {[position: -1], ["jedes letzte Wochenende im Monat"]}
          ],
          fr: [
            {[position: 1], ["[le] premier week-end de chaque mois"]},
            {[position: -1], ["[le] dernier week-end de chaque mois"]}
          ],
          it: [
            {[position: 1], ["[il] primo fine settimana di ogni mese"]},
            {[position: -1], ["[l']ultimo fine settimana di ogni mese"]}
          ],
          es: [
            {[position: 1], ["[el] primer fin de semana de cada mes"]},
            {[position: -1], ["[el] último fin de semana de cada mes"]}
          ],
          ja: [
            {[position: 1], ["毎月最初の週末"]},
            {[position: -1], ["毎月最後の週末"]}
          ]
        },
        tree: {:repeat, {1, "month"}, [weekdays: [{{:slot, :position}, 6}]], []}
      },
      %{
        name: :repeat_until_end,
        means: "a day that comes round until the last day of a month",
        slots: [],
        said: %{
          en: ["every Monday until [the] end of March 2029"],
          de: ["jeden Montag bis Ende März 2029"],
          fr: ["chaque lundi jusqu'à [la] fin mars 2029"],
          it: ["ogni lunedì fino a fine marzo 2029", "ogni lunedì fino alla fine di marzo 2029"],
          es: ["cada lunes hasta (fin|finales) de marzo de 2029"],
          ja: ["2029年3月末まで毎週月曜日"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], [until: ~D[2029-03-31]]}
      },
      %{
        name: :repeat_in_quarter,
        means: "a day that comes round in a quarter",
        slots: [],
        said: %{
          en: ["every Monday in Q2 2029"],
          de: ["jeden Montag im Q2 2029"],
          fr: ["chaque lundi (du|au) T2 2029"],
          it: ["ogni lunedì (del|nel) T2 2029"],
          es: ["cada lunes (del|en el) T2 2029"],
          ja: ["Q2 2029の毎週月曜日"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, 1}]],
           [from: ~D[2029-04-01], until: ~D[2029-06-30]]}
      }
    ]
  end
end
