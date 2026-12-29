defmodule Reckon.Grammar.Counting do
  @moduledoc """
  The rules for how far apart days are, and for working days.

  """

  @from {2027, 6, 1}

  @doc false
  def rules do
    List.flatten([apart(), workdays(), questions()])
  end

  defp apart do
    [
      %{
        name: :date_span,
        means: "the time between two dates",
        slots: [from: {:date, [@from]}, to: {:date, [{2027, 6, 5}, {2027, 9, 12}, {2028, 6, 1}]}],
        said: %{
          en: ["[from] {from} to {to.main}", "{from}[ ]–[ ]{to.main}"],
          de: ["[vom] {from} bis [zum] {to.main}", "{from}[ ]–[ ]{to.main}"],
          fr: ["du {from} au {to.main}", "{from}[ ]–[ ]{to.main}"],
          it: ["{from.dal} {to.al}", "{from}[ ]–[ ]{to.main}"],
          es: ["del {from} al {to.main}", "{from}[ ]–[ ]{to.main}"],
          ja: ["{from}から{to.main}[まで]", "{from}(〜|–){to.main}"]
        },
        tree: {:span, {:slot, :from}, {:slot, :to}}
      },
      %{
        name: :date_difference,
        means: "how far apart two dates are, whichever is first",
        slots: [
          from: {:date, [@from, {2028, 6, 1}]},
          to: {:date, [{2027, 6, 5}, {2027, 9, 12}]}
        ],
        said:
          Map.new([:en, :de, :fr, :es, :it, :ja], fn locale ->
            {locale, ["{from} - {to.main}"]}
          end),
        tree: {:sub, {:slot, :from}, {:slot, :to}}
      },
      %{
        name: :units_between,
        means: "how many days, weeks, months or years are between two dates",
        slots: [
          unit: {:unit, [:day, :week, :month, :year]},
          from: {:date, [@from]},
          to: {:date, [{2027, 6, 15}, {2029, 6, 1}]}
        ],
        said: %{
          en: ["[how many] {unit.many} (from {from.main} to|between {from.main} and) {to.main}"],
          de: [
            "[wie viele] {unit.many} (vom {from.main} bis zum|zwischen {from.main} und) {to.main}"
          ],
          fr: [
            "[combien de] {unit.many} (du {from.main} au|entre le {from.main} et le) {to.main}"
          ],
          it: ["[quanti] {unit.many} ({from.dal} {to.al}|tra {from.il} e {to.il})"],
          es: [
            "[cuántos] {unit.many} (del {from.main} al|entre el {from.main} y el) {to.main}"
          ],
          ja: [
            {[unit: :day], ["{from.main}から{to.main}まで何日", "{from.main}から{to.main}までの日数"]},
            {[unit: :week], ["{from.main}から{to.main}まで何週間"]},
            {[unit: :month], ["{from.main}から{to.main}まで何か月"]},
            {[unit: :year], ["{from.main}から{to.main}まで何年"]}
          ]
        },
        tree: {:convert, {:span, {:slot, :from}, {:slot, :to}}, {:unit, {:slot, :unit}}}
      },
      %{
        name: :until_date,
        means: "how many days, weeks or months there are until a date",
        slots: [
          unit: {:unit, [:day, :week, :month]},
          date: {:date, [{2029, 6, 1}, {:nearest, 12, 31}]}
        ],
        said: %{
          en: ["[how many] {unit.many} (until|till|to) {date.main}"],
          de: ["[wie viele] {unit.many} bis [zum] {date.main}"],
          fr: [
            "[combien de] {unit.many} jusqu'au {date.main}",
            "{unit.many} avant le {date.main}"
          ],
          it: ["[quanti] {unit.many} fino {date.al}", "quanti {unit.many} mancano {date.al}"],
          es: ["[cuántos] {unit.many} hasta el {date.main}", "{unit.many} para el {date.main}"],
          ja: [
            {[unit: :day], ["{date.main}まで(何日|あと何日)", "{date.main}までの日数"]},
            {[unit: :week], ["{date.main}まで何週間"]},
            {[unit: :month], ["{date.main}まで何か月"]}
          ]
        },
        tree: {:until, {:slot, :unit}, {:slot, :date}}
      },
      %{
        name: :until_weekday,
        means: "how many days there are until a weekday",
        slots: [day: {:weekday, 1..7}],
        said: %{
          en: ["[how many] days until {day}"],
          de: ["[wie viele] Tage bis {day}"],
          fr: ["[combien de] jours jusqu'à {day}"],
          it: ["[quanti] giorni fino a {day}"],
          es: ["[cuántos] días hasta el {day}"],
          ja: ["{day}まで何日"]
        },
        tree: {:until, "day", {:weekday, :coming, {:slot, :day}}}
      },
      %{
        name: :since_date,
        means: "how many days, weeks or years there are since a date",
        slots: [unit: {:unit, [:day, :week, :year]}, date: {:date, [{2020, 6, 1}, {1984, 1, 24}]}],
        said: %{
          en: ["[how many] {unit.many} since {date.main}"],
          de: ["[wie viele] {unit.many} seit [dem] {date.main}"],
          fr: ["[combien de] {unit.many} depuis le {date.main}"],
          it: ["[quanti] {unit.many} {date.dal}"],
          es: ["[cuántos] {unit.many} desde el {date.main}"],
          ja: [
            {[unit: :day], ["{date.main}から何日"]},
            {[unit: :week], ["{date.main}から何週間"]},
            {[unit: :year], ["{date.main}から何年"]}
          ]
        },
        tree: {:since, {:slot, :unit}, {:slot, :date}}
      }
    ]
  end

  defp workdays do
    [
      %{
        name: :workdays_after,
        means: "the day so many working days after a date, or before it",
        slots: [
          count: {:number, [1, 3, 10]},
          sign: {:choice, [1, -1]},
          date: {:date, [{2027, 6, 4}, {2027, 3, 1}]}
        ],
        said: %{
          en: [
            {[sign: 1, count: 1],
             ["{count.digits} (workday|working day|business day) after {date.main}"]},
            {[sign: -1, count: 1],
             ["{count.digits} (workday|working day|business day) before {date.main}"]},
            {[sign: 1, count: [3, 10]],
             [
               "{count} (workdays|working days|business days) (after|from) {date.main}",
               "{date.main} + {count.digits} workdays"
             ]},
            {[sign: -1, count: [3, 10]],
             [
               "{count} (workdays|working days|business days) before {date.main}",
               "{date.main} - {count.digits} workdays"
             ]}
          ],
          de: [
            {[sign: 1, count: 1], ["{count.digits} (Werktag|Arbeitstag) nach dem {date.main}"]},
            {[sign: -1, count: 1], ["{count.digits} (Werktag|Arbeitstag) vor dem {date.main}"]},
            {[sign: 1, count: [3, 10]], ["{count} (Werktage|Arbeitstage) nach dem {date.main}"]},
            {[sign: -1, count: [3, 10]], ["{count} (Werktage|Arbeitstage) vor dem {date.main}"]}
          ],
          fr: [
            {[sign: 1, count: 1], ["{count.digits} jour (ouvrable|ouvré) après le {date.main}"]},
            {[sign: -1, count: 1], ["{count.digits} jour (ouvrable|ouvré) avant le {date.main}"]},
            {[sign: 1, count: [3, 10]],
             ["{count} jours (ouvrables|ouvrés) après le {date.main}"]},
            {[sign: -1, count: [3, 10]],
             ["{count} jours (ouvrables|ouvrés) avant le {date.main}"]}
          ],
          it: [
            {[sign: 1, count: 1], ["{count.digits} giorno (lavorativo|feriale) dopo {date.il}"]},
            {[sign: -1, count: 1],
             ["{count.digits} giorno (lavorativo|feriale) prima {date.del}"]},
            {[sign: 1, count: [3, 10]], ["{count} giorni (lavorativi|feriali) dopo {date.il}"]},
            {[sign: -1, count: [3, 10]], ["{count} giorni (lavorativi|feriali) prima {date.del}"]}
          ],
          es: [
            {[sign: 1, count: 1],
             ["{count.digits} día (laborable|hábil) después del {date.main}"]},
            {[sign: -1, count: 1],
             ["{count.digits} día (laborable|hábil) antes del {date.main}"]},
            {[sign: 1, count: [3, 10]],
             ["{count} días (laborables|hábiles) después del {date.main}"]},
            {[sign: -1, count: [3, 10]],
             ["{count} días (laborables|hábiles) antes del {date.main}"]}
          ],
          ja: [
            {[sign: 1], ["{date.main}の{count}営業日後"]},
            {[sign: -1], ["{date.main}の{count}営業日前"]}
          ]
        },
        tree: [
          {[sign: 1, count: 1], {:workdays, 1, {:slot, :date}}},
          {[sign: 1, count: 3], {:workdays, 3, {:slot, :date}}},
          {[sign: 1, count: 10], {:workdays, 10, {:slot, :date}}},
          {[sign: -1, count: 1], {:workdays, -1, {:slot, :date}}},
          {[sign: -1, count: 3], {:workdays, -3, {:slot, :date}}},
          {[sign: -1, count: 10], {:workdays, -10, {:slot, :date}}}
        ]
      },
      %{
        name: :workdays_from_now,
        means: "the day so many working days from today",
        slots: [count: {:choice, [5, -5]}],
        said: %{
          en: [
            {[count: 5],
             ["in (5|five) (workdays|working days|business days)", "5 workdays from (today|now)"]},
            {[count: -5], ["(5|five) (workdays|working days|business days) ago"]}
          ],
          de: [
            {[count: 5], ["in (5|fünf) (Werktagen|Arbeitstagen)"]},
            {[count: -5], ["vor (5|fünf) (Werktagen|Arbeitstagen)"]}
          ],
          fr: [
            {[count: 5], ["dans (5|cinq) jours (ouvrables|ouvrés)"]},
            {[count: -5], ["il y a (5|cinq) jours (ouvrables|ouvrés)"]}
          ],
          it: [
            {[count: 5], ["(tra|fra) (5|cinque) giorni (lavorativi|feriali)"]},
            {[count: -5], ["(5|cinque) giorni (lavorativi|feriali) fa"]}
          ],
          es: [
            {[count: 5], ["(en|dentro de) (5|cinco) días (laborables|hábiles)"]},
            {[count: -5], ["hace (5|cinco) días (laborables|hábiles)"]}
          ],
          ja: [{[count: 5], ["(5|五)営業日後"]}, {[count: -5], ["(5|五)営業日前"]}]
        },
        tree: {:workdays, {:slot, :count}, {:relative, :day, 0}}
      },
      %{
        name: :workdays_between,
        means: "how many working days there are between two dates",
        slots: [from: {:date, [@from]}, to: {:date, [{2027, 6, 5}, {2027, 7, 1}]}],
        said: %{
          en: [
            "[how many] (workdays|working days|business days) (from {from.main} to|between {from.main} and) {to.main}"
          ],
          de: [
            "[wie viele] (Werktage|Arbeitstage) (vom {from.main} bis [zum]|zwischen {from.main} und) {to.main}"
          ],
          fr: [
            "[combien de] jours (ouvrables|ouvrés) (du {from.main} au|entre le {from.main} et le) {to.main}"
          ],
          it: [
            "[quanti] giorni (lavorativi|feriali) ({from.dal} {to.al}|tra {from.il} e {to.il})"
          ],
          es: [
            "[cuántos] días (laborables|hábiles) (del {from.main} al|entre el {from.main} y el) {to.main}"
          ],
          ja: ["{from.main}から{to.main}までの営業日[数]"]
        },
        tree: {:workdays_between, {:slot, :from}, {:slot, :to}}
      },
      %{
        name: :workdays_in_month,
        means: "how many working days a month has",
        slots: [month: {:month, [2, 6]}, year: {:year, [2027]}],
        said: %{
          en: ["[how many] (workdays|working days|business days) in {month} {year}"],
          de: ["[wie viele] (Werktage|Arbeitstage) im {month} {year}"],
          fr: ["[combien de] jours (ouvrables|ouvrés) en {month} {year}"],
          it: ["[quanti] giorni (lavorativi|feriali) (a|in) {month} {year}"],
          es: ["[cuántos] días (laborables|hábiles) en {month} de {year}"],
          ja: ["{year}年{month}の営業日[数]"]
        },
        tree:
          {:workdays_between, {:month, {:slot, :year}, {:slot, :month}},
           {:month, {:slot, :year}, {:slot, :month}}}
      }
    ]
  end

  defp questions do
    [
      %{
        name: :is_workday,
        means: "whether a day is a working day",
        slots: [date: {:date, [{2027, 7, 3}, {2027, 7, 5}]}],
        said: %{
          en: ["is {date.main} a (workday|working day|business day)[?]"],
          de: ["ist der {date.main} ein (Werktag|Arbeitstag)[?]"],
          fr: ["le {date.main} est-il un jour (ouvrable|ouvré)[?]"],
          it: ["{date.il} è un giorno (lavorativo|feriale)[?]"],
          es: ["es el {date.main} un día (laborable|hábil)[?]"],
          ja: ["{date.main}は(平日|営業日)[?]"]
        },
        tree: {:workday?, {:slot, :date}}
      },
      %{
        name: :weekday_of_date,
        means: "which weekday a date is",
        slots: [date: {:date, [{1984, 1, 24}, {2027, 7, 4}]}],
        said: %{
          en: ["[what] day of the week (is|on|was) {date.main}[?]"],
          de: ["(welcher Wochentag ist|Wochentag am) [der] {date.main}[?]"],
          fr: ["(quel jour de la semaine est|jour de la semaine) le {date.main}[?]"],
          it: ["(che giorno della settimana è|giorno della settimana) {date.il}[?]"],
          es: ["(qué día de la semana es|día de la semana) el {date.main}[?]"],
          ja: ["{date.main}は何曜日[?]"]
        },
        tree: {:weekday_of, {:slot, :date}}
      },
      %{
        name: :days_of_one_month,
        means: "the time between two days whose month is said once",
        slots: [],
        said: %{
          en: [
            "June 1( to |-|–| - )5, 2027",
            "(|the )1st to (|the )5th of June 2027",
            "1( to |-|–)5 June 2027",
            "between June 1 and 5, 2027"
          ],
          de: [
            "[vom ]1. bis [zum ]5. Juni 2027",
            "1.(-|–)5. Juni 2027",
            "zwischen [dem ]1. und [dem ]5. Juni 2027"
          ],
          fr: ["du 1er au 5 juin 2027", "1(-|–)5 juin 2027", "entre le 1er et le 5 juin 2027"],
          it: ["dal 1 al 5 giugno 2027", "1(-|–)5 giugno 2027", "tra il 1 e il 5 giugno 2027"],
          es: [
            "del 1 al 5 de junio de 2027",
            "1(-|–)5 de junio de 2027",
            "entre el 1 y el 5 de junio de 2027"
          ],
          ja: ["2027年6月1日から5日まで", "2027年6月1日(〜|–)5日"]
        },
        tree: {:span, {:date, 2027, 6, 1}, {:date, 2027, 6, 5}}
      },
      %{
        name: :nights_between,
        means: "how many nights there are between two days",
        slots: [],
        said: %{
          en: [
            "[how many ]nights from June 1 to June 5, 2027",
            "nights between June 1 and June 5, 2027"
          ],
          de: [
            "wie viele Nächte vom 1. bis 5. Juni 2027",
            "Nächte zwischen [dem ]1. Juni und [dem ]5. Juni 2027"
          ],
          fr: [
            "combien de nuits du 1er au 5 juin 2027",
            "nuits entre le 1er juin et le 5 juin 2027"
          ],
          it: ["quante notti dal 1 al 5 giugno 2027", "notti tra il 1 giugno e il 5 giugno 2027"],
          es: [
            "cuántas noches del 1 al 5 de junio de 2027",
            "noches entre el 1 de junio y el 5 de junio de 2027"
          ],
          ja: ["2027年6月1日から6月5日まで何泊"]
        },
        tree: {:convert, {:span, {:date, 2027, 6, 1}, {:date, 2027, 6, 5}}, {:unit, "day"}}
      },
      %{
        name: :weeks_before_today,
        means: "a day so many weeks before this one, with this one first",
        slots: [],
        said: %{
          en: ["3 weeks ago today"],
          de: ["heute vor (3|drei) Wochen"],
          fr: ["il y a 3 semaines"],
          it: ["3 settimane fa"],
          es: ["hace 3 semanas"],
          ja: ["3週間前の今日"]
        },
        tree: {:sub, {:relative, :day, 0}, {:quantity, 3, "week"}}
      }
    ]
  end
end
