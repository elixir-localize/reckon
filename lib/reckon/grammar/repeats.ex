defmodule Reckon.Grammar.Repeats do
  @moduledoc """
  The rules for days that come round again.

  """

  @doc false
  def rules do
    List.flatten([weekly(), monthly(), others(), bounded(), away(), timed(), left_out()])
  end

  defp weekly do
    [
      %{
        name: :every_weekday,
        means: "a weekday of every week",
        slots: [day: {:weekday, 1..7}],
        said: %{
          en: ["(every|each) {day}"],
          de: ["jeden {day}"],
          fr: ["chaque {day}", "tous les {day.many}"],
          it: ["ogni {day}", "{day.many}"],
          es: ["cada {day}", "todos los {day.many}"],
          ja: ["毎週{day}"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, {:slot, :day}}]], []}
      },
      %{
        name: :every_two_weekdays,
        means: "two weekdays of every week",
        slots: [first: {:weekday, [1, 2]}, second: {:weekday, [3, 5]}],
        said: %{
          en: ["every {first} and {second}"],
          de: ["jeden {first} und {second}"],
          fr: ["chaque {first} et {second}", "tous les {first.many} et {second.many}"],
          it: ["ogni {first} e {second}"],
          es: ["cada {first} y {second}", "todos los {first.many} y {second.many}"],
          ja: ["毎週{first}と{second}"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, {:slot, :first}}, {nil, {:slot, :second}}]],
           []}
      },
      %{
        name: :every_weekday_range,
        means: "every day from one weekday to another",
        slots: [first: {:weekday, [1]}, second: {:weekday, [5]}],
        said: %{
          en: ["every {first} to {second}"],
          de: ["jeden {first} bis {second}"],
          fr: ["chaque {first} à {second}"],
          it: ["ogni {first} a {second}"],
          es: ["cada {first} a {second}"],
          ja: ["毎週{first}から{second}[まで]"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, 1}, {nil, 2}, {nil, 3}, {nil, 4}, {nil, 5}]],
           []}
      },
      %{
        name: :every_workday,
        means: "every working day",
        slots: [],
        said: %{
          en: ["every (workday|weekday|working day|business day)", "on weekdays"],
          de: ["jeden (Werktag|Arbeitstag)"],
          fr: ["chaque jour (ouvrable|ouvré)", "tous les jours (ouvrables|ouvrés)"],
          it: [
            "ogni giorno (lavorativo|feriale)",
            "tutti i giorni (lavorativi|feriali)",
            "nei giorni feriali"
          ],
          es: ["cada día (laborable|hábil)", "todos los días (laborables|hábiles)"],
          ja: ["毎営業日", "平日毎日"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, 1}, {nil, 2}, {nil, 3}, {nil, 4}, {nil, 5}]],
           []}
      },
      %{
        name: :other_weekday,
        means: "a weekday of every second week",
        slots: [day: {:weekday, [1, 5]}],
        said: %{
          en: ["every (other|second|2nd) {day}", "every (two|2) weeks on {day}"],
          de: ["jeden (zweiten|2.) {day}", "alle (zwei|2) Wochen am {day}"],
          fr: ["toutes les (deux|2) semaines le {day}", "un {day} sur deux"],
          it: ["ogni (due|2) settimane [il] {day}"],
          es: ["cada (dos|2) semanas el {day}"],
          ja: ["隔週{day}"]
        },
        tree: {:repeat, {2, "week"}, [weekdays: [{nil, {:slot, :day}}]], []}
      }
    ]
  end

  defp monthly do
    [
      %{
        name: :weekday_of_every_month,
        means: "a weekday by its place in every month",
        slots: [position: {:position, [1, 2, -1]}, day: {:weekday, [1, 5]}],
        said: %{
          en: [
            "[the] {position} {day} of (every|each|the) month",
            "every {position} {day} of the month"
          ],
          de: ["{position.er} {day} im Monat", "jeden {position.en} {day} im Monat"],
          fr: ["[le] {position.m} {day} (du|de chaque) mois"],
          it: ["{position.m} {day} (del|di ogni) mese"],
          es: ["[el] {position.m} {day} (del|de cada) mes"],
          ja: ["毎月{position}{day}"]
        },
        tree: {:repeat, {1, "month"}, [weekdays: [{{:slot, :position}, {:slot, :day}}]], []}
      },
      %{
        name: :two_weekdays_of_every_month,
        means: "two weekdays by their places in every month",
        slots: [day: {:weekday, [1, 2]}],
        said: %{
          en: ["[every] (first|1st) and (third|3rd) {day} of the month"],
          de: ["(erster|1.) und (dritter|3.) {day} im Monat"],
          fr: ["(premier|1er) et (troisième|3e) {day} du mois"],
          it: ["(primo|1º) e (terzo|3º) {day} del mese"],
          es: ["(primer|1.er) y (tercer|3.er) {day} del mes"],
          ja: ["毎月第1[(・|と)]第3{day}"]
        },
        tree: {:repeat, {1, "month"}, [weekdays: [{1, {:slot, :day}}, {3, {:slot, :day}}]], []}
      },
      %{
        name: :day_of_every_month,
        means: "a day of every month",
        slots: [day: {:choice, [1, 15]}],
        said: %{
          en: [
            {[day: 1], ["[on] the 1st of (every|each) month", "every month on the 1st"]},
            {[day: 15], ["[on] the 15th of (every|each) month", "every month on the 15th"]}
          ],
          de: [
            {[day: 1], ["am 1. jedes Monats", "jeden Monat am 1."]},
            {[day: 15], ["am 15. jedes Monats", "jeden Monat am 15."]}
          ],
          fr: [
            {[day: 1], ["le 1er de chaque mois", "chaque mois le 1er"]},
            {[day: 15], ["le 15 de chaque mois", "chaque mois le 15"]}
          ],
          it: [
            {[day: 1], ["il (1|1º|primo) di ogni mese", "ogni mese il 1"]},
            {[day: 15], ["il 15 di ogni mese", "ogni mese il 15"]}
          ],
          es: [
            {[day: 1], ["el 1 de cada mes", "cada mes el 1"]},
            {[day: 15], ["el 15 de cada mes", "cada mes el 15"]}
          ],
          ja: [{[day: 1], ["毎月1日"]}, {[day: 15], ["毎月15日"]}]
        },
        tree: {:repeat, {1, "month"}, [days: [{:slot, :day}]], []}
      },
      %{
        name: :last_day_of_every_month,
        means: "the last day of every month",
        slots: [],
        said: %{
          en: [
            "[the] last day of (every|each) month",
            "every month on the last day",
            "[the] end of the month every month",
            "every month at the end"
          ],
          de: [
            "letzter Tag jedes Monats",
            "am letzten Tag jedes Monats",
            "am Ende des Monats jeden Monat",
            "jeden Monat am Ende"
          ],
          fr: [
            "[le] dernier jour de chaque mois",
            "fin du mois tous les mois",
            "chaque mois à la fin"
          ],
          it: ["[l']ultimo giorno di ogni mese", "a fine mese ogni mese", "ogni mese alla fine"],
          es: ["[el] último día de cada mes", "a final de mes cada mes", "cada mes al final"],
          ja: ["毎月(末|最終日)"]
        },
        tree: {:repeat, {1, "month"}, [days: [-1]], []}
      }
    ]
  end

  defp others do
    [
      %{
        name: :weekdays_in_the_plural,
        means: "every one of a weekday, or of weekends, by its plural",
        slots: [days: {:choice, [:one, :two, :weekends]}],
        said: %{
          en: [
            {[days: :one], ["[on] Mondays"]},
            {[days: :two], ["[on] Mondays and Thursdays"]},
            {[days: :weekends], ["[on] weekends"]}
          ],
          de: [
            {[days: :one], ["montags"]},
            {[days: :two], ["montags und donnerstags"]},
            {[days: :weekends], ["[an] Wochenenden", "wochenends"]}
          ],
          fr: [
            {[days: :one], ["les lundis"]},
            {[days: :two], ["les lundis et jeudis", "les lundis et les jeudis"]},
            {[days: :weekends], ["les week-ends"]}
          ],
          it: [
            {[days: :one], ["i lunedì"]},
            {[days: :two], ["i lunedì e giovedì", "i lunedì e i giovedì"]},
            {[days: :weekends], ["nei (fine settimana|weekend)"]}
          ],
          es: [
            {[days: :one], ["los lunes"]},
            {[days: :two], ["los lunes y jueves", "los lunes y los jueves"]},
            {[days: :weekends], ["los fines de semana"]}
          ],
          ja: {:not_said, "with 毎週, as in the rule every_weekday"}
        },
        tree: [
          {[days: :one], {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], []}},
          {[days: :two], {:repeat, {1, "week"}, [weekdays: [{nil, 1}, {nil, 4}]], []}},
          {[days: :weekends], {:repeat, {1, "week"}, [weekdays: [{nil, 6}, {nil, 7}]], []}}
        ]
      },
      %{
        name: :weekday_in_the_plural_bounded,
        means: "every one of a weekday in a month, by its plural",
        slots: [],
        said: %{
          en: ["[on] Mondays in June 2028"],
          de: ["montags im Juni 2028"],
          fr: ["les lundis de juin 2028", "les lundis en juin 2028"],
          it: ["tutti i lunedì di giugno 2028", "ogni lunedì di giugno 2028"],
          es: ["los lunes de junio de 2028", "los lunes en junio de 2028"],
          ja: {:not_said, "with 毎週, as in the rule every_weekday_in_month"}
        },
        tree:
          {:repeat, {1, "year"}, [weekdays: [{nil, 1}], months: [6]],
           [from: ~D[2028-01-01], until: ~D[2028-12-31]]}
      },
      %{
        name: :every_day,
        means: "every day",
        slots: [],
        said: %{
          en: ["every day", "each day"],
          de: ["jeden Tag"],
          fr: ["chaque jour", "tous les jours"],
          it: ["ogni giorno", "tutti i giorni"],
          es: ["cada día", "todos los días"],
          ja: ["毎日"]
        },
        tree: {:repeat, {1, "day"}, [], []}
      },
      %{
        name: :every_few,
        means: "every so many days or weeks, counted from today",
        slots: [length: {:length, [{2, :day}, {3, :day}, {2, :week}, {3, :month}]}],
        said: %{
          en: ["every {length}"],
          de: ["alle {length}"],
          fr: [
            {[length: {2, :week}], ["toutes les {length}"]},
            {[length: [{2, :day}, {3, :day}, {3, :month}]], ["tous les {length}"]}
          ],
          it: ["ogni {length}"],
          es: ["cada {length}"],
          ja: ["{length}ごと[に]"]
        },
        tree: [
          {[length: {2, :day}], {:repeat, {2, "day"}, [], []}},
          {[length: {3, :day}], {:repeat, {3, "day"}, [], []}},
          {[length: {2, :week}], {:repeat, {2, "week"}, [], []}},
          {[length: {3, :month}], {:repeat, {3, "month"}, [], []}}
        ]
      },
      %{
        name: :every_few_apart,
        means: "a day with so many between it and the next, counted from today",
        slots: [length: {:length, [{1, :day}, {2, :day}]}],
        said: %{
          en: {:not_said, "said as every so many days, in the rule every_few"},
          de: {:not_said, "said as every so many days, in the rule every_few"},
          fr: {:not_said, "said as every so many days, in the rule every_few"},
          it: {:not_said, "said as every so many days, in the rule every_few"},
          es: {:not_said, "said as every so many days, in the rule every_few"},
          ja: ["{length}おき[に]"]
        },
        tree: [
          {[length: {1, :day}], {:repeat, {2, "day"}, [], []}},
          {[length: {2, :day}], {:repeat, {3, "day"}, [], []}}
        ]
      },
      %{
        name: :every_year,
        means: "a date of every year",
        slots: [date: {:date, [{:nearest, 12, 25}, {:nearest, 6, 1}]}],
        said: %{
          en: ["every {date.main}", "every year on {date.main}"],
          de: ["jedes Jahr am {date.main}", "jeden {date.main}"],
          fr: ["chaque {date.main}", "chaque année le {date.main}", "tous les ans le {date.main}"],
          it: ["ogni {date.main}", "ogni anno {date.il}"],
          es: ["cada {date.main}", "cada año el {date.main}"],
          ja: ["毎年{date.main}"]
        },
        tree: [
          {[date: {:nearest, 12, 25}], {:repeat, {1, "year"}, [days: [25], months: [12]], []}},
          {[date: {:nearest, 6, 1}], {:repeat, {1, "year"}, [days: [1], months: [6]], []}}
        ]
      },
      %{
        name: :every_day_but,
        means: "every day but one weekday",
        slots: [day: {:weekday, [7, 6]}],
        said: %{
          en: ["every day (except|but|except for|excluding) {day}"],
          de: ["jeden Tag (außer|ausgenommen) {day}"],
          fr: ["tous les jours (sauf|excepté) le {day}"],
          it: ["(ogni giorno|tutti i giorni) (tranne|eccetto|salvo|escluso) [il ]{day}"],
          es: ["todos los días (excepto|salvo|menos) el {day}"],
          ja: ["{day}以外の毎日", "毎日\\({day}を除く\\)"]
        },
        tree: [
          {[day: 7],
           {:repeat, {1, "week"},
            [weekdays: [{nil, 1}, {nil, 2}, {nil, 3}, {nil, 4}, {nil, 5}, {nil, 6}]], []}},
          {[day: 6],
           {:repeat, {1, "week"},
            [weekdays: [{nil, 1}, {nil, 2}, {nil, 3}, {nil, 4}, {nil, 5}, {nil, 7}]], []}}
        ]
      }
    ]
  end

  defp bounded do
    [
      %{
        name: :every_weekday_until,
        means: "a weekday of every week, until a date, which is one of the days",
        slots: [date: {:date, [{2028, 12, 15}]}],
        said: %{
          en: ["every Monday (until|till) {date.main}"],
          de: ["jeden Montag bis [zum] {date.main}"],
          fr: ["chaque lundi jusqu'au {date.main}"],
          it: ["ogni lunedì fino {date.al}"],
          es: ["cada lunes hasta el {date.main}"],
          ja: ["{date.main}まで毎週月曜日", "毎週月曜日 {date.main}まで"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], [until: ~D[2028-12-15]]}
      },
      %{
        name: :every_weekday_in_month,
        means: "a weekday of every week of one month",
        slots: [month: {:month, [6, 9]}, year: {:year, [2028]}],
        said: %{
          en: ["every Monday in {month} {year}"],
          de: ["jeden Montag im {month} {year}"],
          fr: ["chaque lundi en {month} {year}"],
          it: ["ogni lunedì (a|di) {month} {year}"],
          es: ["cada lunes en {month} de {year}"],
          ja: ["{year}年{month}の毎週月曜日"]
        },
        tree:
          {:repeat, {1, "year"}, [weekdays: [{nil, 1}], months: [{:slot, :month}]],
           [from: ~D[2028-01-01], until: ~D[2028-12-31]]}
      },
      %{
        name: :every_weekday_from,
        means: "a weekday of every week, from a date on",
        slots: [date: {:date, [{2028, 12, 15}]}],
        said: %{
          en: ["every Monday (from|starting) {date.main}"],
          de: ["jeden Montag ab [dem] {date.main}"],
          fr: ["chaque lundi à partir du {date.main}"],
          it: ["ogni lunedì ({date.dal}|a partire {date.dal})"],
          es: ["cada lunes (desde el|a partir del) {date.main}"],
          ja: ["{date.main}から毎週月曜日"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], [from: ~D[2028-12-15]]}
      },
      %{
        name: :every_weekday_from_counted,
        means: "a weekday of every week, from a number of days, weeks or months on",
        slots: [length: {:length, [{10, :day}, {2, :week}, {3, :month}]}],
        said: %{
          en: [
            "every Monday (starting|beginning) in {length}",
            "every Monday from {length} from (now|today)"
          ],
          de: ["jeden Montag ab in {length.dative}"],
          fr: ["chaque lundi à partir de dans {length}"],
          it: ["ogni lunedì a partire da tra {length}"],
          es: ["cada lunes a partir de dentro de {length}"],
          ja: ["{length}後から毎週月曜日"]
        },
        tree: [
          {[length: {10, :day}],
           {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], [from: ~D[2027-01-06]]}},
          {[length: {2, :week}],
           {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], [from: ~D[2027-01-10]]}},
          {[length: {3, :month}],
           {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], [from: ~D[2027-03-27]]}}
        ]
      },
      %{
        name: :every_weekday_from_days_after,
        means: "a weekday of every week, from so many days after a date on",
        slots: [],
        said: %{
          en: ["every Monday (starting|from) 10 days after March 31, 2027"],
          de: ["jeden Montag ab 10 Tage nach dem 31. März 2027"],
          fr: ["chaque lundi à partir de 10 jours après le 31 mars 2027"],
          it: ["ogni lunedì da 10 giorni dopo il 31 marzo 2027"],
          es: ["cada lunes desde 10 días después del 31 de marzo de 2027"],
          ja: ["2027年3月31日の10日後から毎週月曜日", "2027年3月末の10日後から毎週月曜日"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], [from: ~D[2027-04-10]]}
      },
      %{
        name: :every_day_until_days_before,
        means: "every day until so many days before a date",
        slots: [],
        said: %{
          en: ["every day until 3 days before June 5, 2029"],
          de: ["jeden Tag bis 3 Tage vor dem 5. Juni 2029"],
          fr: ["chaque jour jusqu'à 3 jours avant le 5 juin 2029"],
          it: ["ogni giorno fino a 3 giorni prima del 5 giugno 2029"],
          es: ["cada día hasta 3 días antes del 5 de junio de 2029"],
          ja: ["2029年6月5日の3日前まで毎日"]
        },
        tree: {:repeat, {1, "day"}, [], [until: ~D[2029-06-02]]}
      },
      %{
        name: :end_of_a_month_every_year,
        means: "the last day of a month, every year",
        slots: [],
        said: %{
          en: [
            "every year at the end of March",
            "[the] end of March every year",
            "every end of March"
          ],
          de: ["jedes Jahr Ende März", "Ende März jedes Jahr"],
          fr: ["chaque année fin mars", "chaque année à la fin de mars"],
          it: ["ogni anno a fine marzo", "ogni anno alla fine di marzo"],
          es: ["cada año a fin de marzo", "cada año al final de marzo"],
          ja: ["毎年3月末", "3月末毎年"]
        },
        tree: {:repeat, {1, "year"}, [days: [-1], months: [3]], []}
      },
      %{
        name: :days_before_the_end_of_every_month,
        means: "so many days before the last day of every month",
        slots: [],
        said: %{
          en: [
            "(3|three) days before [the] end of every month",
            "3 days before the last day of every month",
            "every month 3 days before the end"
          ],
          de: [
            "3 Tage vor dem Ende jedes Monats",
            "3 Tage vor jedem Monatsende",
            "jeden Monat 3 Tage vor Monatsende"
          ],
          fr: [
            "3 jours avant la fin de chaque mois",
            "3 jours avant le dernier jour de chaque mois"
          ],
          it: [
            "3 giorni prima della fine di ogni mese",
            "3 giorni prima dell'ultimo giorno di ogni mese"
          ],
          es: [
            "3 días antes del (fin|final) de cada mes",
            "3 días antes del último día de cada mes"
          ],
          ja: ["毎月末の3日前", "毎月末日の3日前"]
        },
        tree: {:repeat, {1, "month"}, [days: [-4]], []}
      },
      %{
        name: :days_after_a_day_of_every_month,
        means: "so many days after a day of every month",
        slots: [],
        said: %{
          en: ["2 days after the 15th of every month"],
          de: ["2 Tage nach dem 15. jedes Monats"],
          fr: ["2 jours après le 15 de chaque mois"],
          it: ["2 giorni dopo il 15 di ogni mese"],
          es: ["2 días después del 15 de cada mes"],
          ja: ["毎月15日の2日後"]
        },
        tree: {:repeat, {1, "month"}, [days: [17]], []}
      },
      %{
        name: :days_before_the_first_of_every_month,
        means:
          "so many days before the first of every month, counted from the end of the one before",
        slots: [],
        said: %{
          en: ["3 days before the 1st of every month"],
          de: ["3 Tage vor dem 1. jedes Monats"],
          fr: ["3 jours avant le 1er de chaque mois"],
          it: ["3 giorni prima del 1 di ogni mese"],
          es: ["3 días antes del 1 de cada mes"],
          ja: ["毎月1日の3日前"]
        },
        tree: {:repeat, {1, "month"}, [days: [-3]], []}
      },
      %{
        name: :days_before_a_date_every_year,
        means: "so many days before a date of every year",
        slots: [],
        said: %{
          en: ["3 days before June 5 every year", "3 days before every June 5"],
          de: ["jedes Jahr 3 Tage vor dem 5. Juni"],
          fr: ["chaque année 3 jours avant le 5 juin"],
          it: ["ogni anno 3 giorni prima del 5 giugno"],
          es: ["cada año 3 días antes del 5 de junio"],
          ja: ["毎年6月5日の3日前"]
        },
        tree: {:repeat, {1, "year"}, [days: [2], months: [6]], []}
      },
      %{
        name: :days_before_every_weekday,
        means: "so many days before a weekday of every week, which is another weekday",
        slots: [],
        said: %{
          en: ["3 days before every Monday"],
          de: ["3 Tage vor jedem Montag"],
          fr: ["3 jours avant chaque lundi"],
          it: ["3 giorni prima di ogni lunedì"],
          es: ["3 días antes de cada lunes"],
          ja: ["毎週月曜日の3日前"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 5}]], []}
      },
      %{
        name: :days_before_the_last_weekday,
        means: "so many days before a weekday that is in no fixed place in its month",
        slots: [],
        said: %{
          en: ["3 days before the last Friday of every month"],
          de: ["3 Tage vor dem letzten Freitag jedes Monats"],
          fr: ["3 jours avant le dernier vendredi de chaque mois"],
          it: ["3 giorni prima dell'ultimo venerdì di ogni mese"],
          es: ["3 días antes del último viernes de cada mes"],
          ja: ["毎月最後の金曜日の3日前"]
        },
        tree: {:repeat, {1, "month"}, [weekdays: [{-1, 5}], away: -3], []}
      },
      %{
        name: :days_before_every_holiday,
        means: "so many days before a day with a name, in every year",
        slots: [],
        said: %{
          en: [
            "(3|three) days before every Christmas",
            "3 days before Christmas every year",
            "every year 3 days before Christmas"
          ],
          de: ["3 Tage vor jedem Weihnachten", "jedes Jahr 3 Tage vor Weihnachten"],
          fr: ["3 jours avant chaque Noël", "chaque année 3 jours avant Noël"],
          it: ["3 giorni prima di ogni Natale", "ogni anno 3 giorni prima di Natale"],
          es: ["3 días antes de cada Navidad", "cada año 3 días antes de Navidad"],
          ja: ["毎年[の]クリスマスの3日前"]
        },
        tree: {:repeat, {1, "year"}, [holiday: "Christmas Day", away: -3], []}
      },
      %{
        name: :days_after_every_holiday,
        means: "so many days after a day with a name that moves from year to year",
        slots: [],
        said: %{
          en: ["3 days after every Easter"],
          de: ["3 Tage nach jedem Ostern"],
          fr: ["chaque année 3 jours après Pâques"],
          it: ["ogni anno 3 giorni dopo Pasqua", "3 giorni dopo ogni Pasqua"],
          es: ["cada año 3 días después de Pascua"],
          ja: ["毎年復活祭の3日後"]
        },
        tree: {:repeat, {1, "year"}, [holiday: "Easter Sunday", away: 3], []}
      },
      %{
        name: :many_days_before_the_end_of_every_month,
        means: "so many days before the last day of every month that it is in another in some",
        slots: [],
        said: %{
          en: ["30 days before the end of every month"],
          de: ["30 Tage vor dem Ende jedes Monats"],
          fr: ["30 jours avant la fin de chaque mois"],
          it: ["30 giorni prima della fine di ogni mese"],
          es: ["30 días antes del fin de cada mes"],
          ja: ["毎月末の30日前"]
        },
        tree: {:repeat, {1, "month"}, [days: [-1], away: -30], []}
      },
      %{
        name: :end_of_every_other_month,
        means: "the last day of every second month",
        slots: [],
        said: %{
          en: ["[the] end of every (other|second) month", "[the] end of every 2 months"],
          de: ["Ende jedes zweiten Monats", "am Ende alle zwei Monate"],
          fr: ["la fin de tous les (deux|2) mois"],
          it: ["la fine di ogni (due|2) mesi"],
          es: ["el (fin|final) de cada (dos|2) meses"],
          ja: ["隔月末", "隔月の末日", "2ヶ月(ごと|毎)の(末日|月末)"]
        },
        tree: {:repeat, {2, "month"}, [days: [-1]], []}
      },
      %{
        name: :days_before_the_end_of_every_other_month,
        means: "so many days before the last day of every second month",
        slots: [],
        said: %{
          en: ["3 days before the end of every other month"],
          de: ["3 Tage vor dem Ende jedes zweiten Monats"],
          fr: ["3 jours avant la fin de tous les deux mois"],
          it: ["3 giorni prima della fine di ogni due mesi"],
          es: ["3 días antes del fin de cada dos meses"],
          ja: ["隔月末の3日前"]
        },
        tree: {:repeat, {2, "month"}, [days: [-4]], []}
      },
      %{
        name: :day_beside_a_repeat,
        means: "a day beside a repeat that no word joins to it",
        slots: [],
        said: %{
          en: [
            "June 5 every Monday",
            "every Monday June 5",
            "the 5th every Monday",
            "tomorrow every Monday"
          ],
          de: ["5. Juni jeden Montag", "jeden Montag 5. Juni", "Ende März jeden Montag"],
          fr: ["5 juin chaque lundi", "chaque lundi 5 juin", "fin mars chaque lundi"],
          it: ["5 giugno ogni lunedì", "ogni lunedì 5 giugno", "fine marzo ogni lunedì"],
          es: ["5 de junio cada lunes", "cada lunes 5 de junio", "fin de marzo cada lunes"],
          ja: ["3月末の10日後毎週月曜日9時から17時", "10日後毎週月曜日", "5日毎週月曜日", "3月末毎週月曜日", "来週の金曜日毎週月曜日"]
        },
        tree: :refused
      },
      %{
        name: :weekday_after_date,
        means: "the first weekday after a date, or the last before it",
        slots: [side: {:choice, [:after, :before]}, date: {:date, [{2027, 6, 2}]}],
        said: %{
          en: [
            {[side: :after], ["[the] first Monday after {date.main}"]},
            {[side: :before], ["[the] last Monday before {date.main}"]}
          ],
          de: [
            {[side: :after], ["erster Montag nach dem {date.main}"]},
            {[side: :before], ["letzter Montag vor dem {date.main}"]}
          ],
          fr: [
            {[side: :after], ["[le] premier lundi après le {date.main}"]},
            {[side: :before], ["[le] dernier lundi avant le {date.main}"]}
          ],
          it: [
            {[side: :after], ["[il] primo lunedì dopo {date.il}"]},
            {[side: :before], ["[l']ultimo lunedì prima {date.del}"]}
          ],
          es: [
            {[side: :after], ["[el] primer lunes después del {date.main}"]},
            {[side: :before], ["[el] último lunes antes del {date.main}"]}
          ],
          ja: [
            {[side: :after], ["{date.main}[の]後の最初の月曜日"]},
            {[side: :before], ["{date.main}[の]前の最後の月曜日"]}
          ]
        },
        tree: [
          {[side: :after], {:date, 2027, 6, 7}},
          {[side: :before], {:date, 2027, 5, 31}}
        ]
      },
      %{
        name: :quarterly,
        means: "something that comes round each quarter, by its adverb",
        slots: [],
        said: %{
          en: ["quarterly from June 1, 2027"],
          de: ["vierteljährlich ab 1. Juni 2027"],
          fr: ["trimestriellement à partir du 1er juin 2027"],
          it: ["trimestralmente dal 1 giugno 2027"],
          es: ["trimestralmente desde el 1 de junio de 2027"],
          ja: {:not_said, "said with `ごと`, `6月1日から3か月ごと`"}
        },
        tree: {:repeat, {3, "month"}, [], [from: ~D[2027-06-01]]}
      },
      %{
        name: :monthly_on,
        means: "a day of every month, by an adverb",
        slots: [],
        said: %{
          en: ["monthly on the 15th"],
          de: ["monatlich am 15."],
          fr: ["mensuellement le 15"],
          it: ["mensilmente il 15"],
          es: ["mensualmente el 15"],
          ja: {:not_said, "said with `毎月`, `毎月15日`"}
        },
        tree: {:repeat, {1, "month"}, [days: [15]], []}
      },
      %{
        name: :weekly_on,
        means: "a weekday of every week, by an adverb",
        slots: [],
        said: %{
          en: ["weekly on Monday"],
          de: ["wöchentlich am Montag"],
          fr: ["hebdomadairement le lundi"],
          it: ["settimanalmente il lunedì"],
          es: ["semanalmente el lunes"],
          ja: {:not_said, "said with `毎週`, `毎週月曜日`"}
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], []}
      },
      %{
        name: :yearly_on,
        means: "a day of every year, by an adverb",
        slots: [],
        said: %{
          en: ["(annually|yearly) on June 1"],
          de: ["jährlich am 1. Juni"],
          fr: ["annuellement le 1er juin"],
          it: ["annualmente il 1 giugno"],
          es: ["anualmente el 1 de junio"],
          ja: {:not_said, "said with `毎年`, `毎年6月1日`"}
        },
        tree: {:repeat, {1, "year"}, [days: [1], months: [6]], []}
      },
      %{
        name: :days_apart_from,
        means: "every few days from a day",
        slots: [],
        said: %{
          en: ["every 3 days from June 1, 2027"],
          de: ["alle 3 Tage ab 1. Juni 2027"],
          fr: ["tous les 3 jours à partir du 1er juin 2027"],
          it: ["ogni 3 giorni dal 1 giugno 2027"],
          es: ["cada 3 días desde el 1 de junio de 2027"],
          ja: ["2027年6月1日から3日ごと"]
        },
        tree: {:repeat, {3, "day"}, [], [from: ~D[2027-06-01]]}
      },
      %{
        name: :weekday_for_length,
        means: "a weekday that comes round for a length of time",
        slots: [],
        said: %{
          en: [
            "every Monday for (3|three) weeks",
            "for 3 weeks every Monday",
            "Mondays for 3 weeks",
            "every Monday over the next 3 weeks"
          ],
          de: [
            "jeden Montag für (3|drei) Wochen",
            "jeden Montag (3|drei) Wochen lang",
            "montags für 3 Wochen"
          ],
          fr: ["tous les lundis pendant (3|trois) semaines", "chaque lundi pendant 3 semaines"],
          it: ["(ogni lunedì|tutti i lunedì) per (3|tre) settimane"],
          es: ["(cada lunes|todos los lunes) durante (3|tres) semanas"],
          ja: ["(3|三)週間毎週月曜日", "毎週月曜日を3週間"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], [for: {3, "week"}]}
      },
      %{
        name: :days_for_length_from,
        means: "every day of a length of time that begins on a day",
        slots: [],
        said: %{
          en: ["every day for 3 days from June 1, 2027", "every day from June 1, 2027 for 3 days"],
          de: ["jeden Tag für 3 Tage ab 1. Juni 2027", "jeden Tag ab 1. Juni 2027 für 3 Tage"],
          fr: ["tous les jours pendant 3 jours à partir du 1er juin 2027"],
          it: ["ogni giorno per 3 giorni dal 1 giugno 2027"],
          es: ["cada día durante 3 días desde el 1 de junio de 2027"],
          ja: ["2027年6月1日から3日間毎日"]
        },
        tree: {:repeat, {1, "day"}, [], [from: ~D[2027-06-01], for: {3, "day"}]}
      },
      %{
        name: :month_long,
        means: "a weekday that comes round for one month",
        slots: [],
        said: %{
          en: ["every Monday for (a|one|1) month"],
          de: ["jeden Montag für einen Monat", "jeden Montag einen Monat lang"],
          fr: ["tous les lundis pendant un mois"],
          it: ["ogni lunedì per un mese"],
          es: ["cada lunes durante un mes"],
          ja: ["毎週月曜日を1か月間"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], [for: {1, "month"}]}
      },
      %{
        name: :weekday_so_many_times,
        means: "a weekday that comes round so many times",
        slots: [],
        said: %{
          en: ["every Monday[,] 4 times", "every Monday for 4 times"],
          de: ["jeden Montag 4 Mal", "jeden Montag viermal"],
          fr: ["tous les lundis[,] 4 fois"],
          it: ["ogni lunedì[,] 4 volte"],
          es: ["cada lunes[,] 4 veces"],
          ja: ["毎週月曜日(4|四)回"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], [times: 4]}
      },
      %{
        name: :weekday_once,
        means: "a weekday that comes once",
        slots: [],
        said: %{
          en: ["every Monday (once|1 time)"],
          de: ["jeden Montag (einmal|1 Mal)"],
          fr: ["chaque lundi (une|1) fois"],
          it: ["ogni lunedì (una|1) volta"],
          es: ["cada lunes (una|1) vez"],
          ja: ["毎週月曜日(1|一)回"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], [times: 1]}
      },
      %{
        name: :weekday_twice,
        means: "a weekday that comes twice",
        slots: [],
        said: %{
          en: ["every Monday twice"],
          de: ["jeden Montag zweimal"],
          fr: ["chaque lundi deux fois"],
          it: ["ogni lunedì due volte"],
          es: ["cada lunes dos veces"],
          ja: ["毎週月曜日(2|二)回"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], [times: 2]}
      },
      %{
        name: :once_each_weekday,
        means: "once on each of a weekday, which is every one",
        slots: [],
        said: %{
          en: ["once every Monday"],
          de: ["einmal jeden Montag"],
          fr: ["une fois chaque lundi"],
          it: ["una volta ogni lunedì"],
          es: ["una vez cada lunes"],
          ja: {:not_said, "as every Monday, `毎週月曜日`"}
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], []}
      },
      %{
        name: :next_weekdays,
        means: "so many of a weekday that are coming",
        slots: [],
        said: %{
          en: ["[the ]next (3|three) Mondays"],
          de: ["[die ]nächsten (3|drei) Montage"],
          fr: ["[les ](3|trois) prochains lundis"],
          it: ["[i ]prossimi (3|tre) lunedì"],
          es: ["[los ]próximos (3|tres) lunes"],
          ja: ["次の3回の月曜日"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], [times: 3]}
      },
      %{
        name: :next_weekdays_from,
        means: "so many of a weekday from a day",
        slots: [],
        said: %{
          en: ["next 3 Mondays from June 1, 2027"],
          de: ["die nächsten 3 Montage ab 1. Juni 2027"],
          fr: ["les 3 prochains lundis à partir du 1er juin 2027"],
          it: ["i prossimi 3 lunedì dal 1 giugno 2027"],
          es: ["los próximos 3 lunes desde el 1 de junio de 2027"],
          ja: {:not_said, "said with 毎週, `2027年6月1日から毎週月曜日3回`"}
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], [from: ~D[2027-06-01], times: 3]}
      },
      %{
        name: :on_working_days,
        means: "the days of work at a time",
        slots: [],
        said: %{
          en: ["weekdays at (8|8am)"],
          de: ["werktags um 8[ Uhr]", "wochentags um 8[ Uhr]"],
          fr: ["en semaine à 8h", "les jours ouvrés à 8h"],
          it: ["nei giorni feriali alle 8", "giorni feriali alle 8"],
          es: ["entre semana a las 8"],
          ja: ["平日8時"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, 1}, {nil, 2}, {nil, 3}, {nil, 4}, {nil, 5}]],
           [at: {:time, 8, 0, 0}]}
      },
      %{
        name: :fourteen_days,
        means: "a weekday every so many days that are whole weeks",
        slots: [],
        said: %{
          en: ["every 14 days on Monday"],
          de: ["alle 14 Tage (montags|am Montag)"],
          fr: ["tous les (14|15) jours le lundi"],
          it: ["ogni (14|15) giorni il lunedì"],
          es: ["cada (14|15) días los lunes"],
          ja: {:not_said, "said in weeks, `2週間ごとに月曜日`"}
        },
        tree: {:repeat, {2, "week"}, [weekdays: [{nil, 1}]], []}
      },
      %{
        name: :next_to_last,
        means: "the last weekday but one of a month",
        slots: [],
        said: %{
          en: ["(second to last|next to last|penultimate) Friday of June 2027"],
          de: ["vorletzter Freitag im Juni 2027"],
          fr: ["avant-dernier vendredi de juin 2027"],
          it: ["penultimo venerdì di giugno 2027"],
          es: ["penúltimo viernes de junio de 2027"],
          ja: {:not_said, "counted from the start, `第3金曜日`"}
        },
        tree:
          {:repeat, {1, "year"}, [weekdays: [{-2, 5}], months: [6]],
           [from: ~D[2027-01-01], until: ~D[2027-12-31]]}
      },
      %{
        name: :numbered_day_of_months,
        means: "a day of every month with the word for a day",
        slots: [],
        said: %{
          en: ["the 15th day of every month"],
          de: ["am 15. Tag jeden Monats"],
          fr: ["le 15e jour de chaque mois"],
          it: ["il giorno 15 di ogni mese"],
          es: ["el día 15 de cada mes"],
          ja: ["毎月15日"]
        },
        tree: {:repeat, {1, "month"}, [days: [15]], []}
      },
      %{
        name: :weekday_in_a_half,
        means: "a weekday through half of a year",
        slots: [],
        said: %{
          en: ["every Monday in (the first half of|H1) 2028"],
          de: ["jeden Montag im (ersten|1.) Halbjahr 2028"],
          fr: ["tous les lundis (du|au) premier semestre 2028"],
          it: ["tutti i lunedì (del|nel) primo semestre del 2028"],
          es: ["todos los lunes (del|en el) primer semestre de 2028"],
          ja: ["2028年上半期の毎週月曜日"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, 1}]],
           [from: ~D[2028-01-01], until: ~D[2028-06-30]]}
      },
      %{
        name: :weekday_in_a_quarter,
        means: "a weekday through a quarter of a year",
        slots: [],
        said: %{
          en: ["every Monday in (the second quarter of|Q2) 2028"],
          de: ["jeden Montag im (zweiten|2.) Quartal 2028"],
          fr: ["tous les lundis du deuxième trimestre 2028"],
          it: ["tutti i lunedì del secondo trimestre del 2028"],
          es: ["todos los lunes del segundo trimestre de 2028"],
          ja: {:not_said, "with the quarter in digits, which is `Q2 2028の毎週月曜日`"}
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, 1}]],
           [from: ~D[2028-04-01], until: ~D[2028-06-30]]}
      },
      %{
        name: :weekday_until_a_half,
        means: "a weekday that stops where half of a year begins",
        slots: [],
        said: %{
          en: ["every Monday until (the second half of|H2) 2028"],
          de: ["jeden Montag bis zum zweiten Halbjahr 2028"],
          fr: ["tous les lundis jusqu'au deuxième semestre 2028"],
          it: ["tutti i lunedì fino al secondo semestre del 2028"],
          es: ["todos los lunes hasta el segundo semestre de 2028"],
          ja: {:not_said, "まで has all of what it names"}
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], [until: ~D[2028-06-30]]}
      },
      %{
        name: :every_second_quarter,
        means: "every second quarter of a year",
        slots: [],
        said: %{
          en: ["every (second|other) quarter of 2028"],
          de: ["jedes zweite Quartal 2028"],
          fr: ["un trimestre sur deux en 2028"],
          it: ["un trimestre su due nel 2028"],
          es: ["un trimestre de cada dos en 2028"],
          ja: {:not_said, "written as months, `6か月ごと`"}
        },
        tree: {:repeat, {6, "month"}, [], [from: ~D[2028-01-01], until: ~D[2028-12-31]]}
      },
      %{
        name: :days_until_weekday_after_date,
        means: "how long it is until the first weekday after a date",
        slots: [],
        said: %{
          en: ["days until the first Monday after June 2, 2027"],
          de: ["Tage bis zum ersten Montag nach dem 2. Juni 2027"],
          fr: ["jours jusqu'au premier lundi après le 2 juin 2027"],
          it: ["giorni fino al primo lunedì dopo il 2 giugno 2027"],
          es: ["días hasta el primer lunes después del 2 de junio de 2027"],
          ja: ["2027年6月2日の後の最初の月曜日まで何日"]
        },
        tree: {:until, "day", {:date, 2027, 6, 7}}
      },
      %{
        name: :workdays_until_weekday_after_date,
        means: "how many working days there are until the first weekday after a date",
        slots: [],
        said: %{
          en: ["workdays until the first Monday after June 2, 2027"],
          de: ["Arbeitstage bis zum ersten Montag nach dem 2. Juni 2027"],
          fr: ["jours ouvrables jusqu'au premier lundi après le 2 juin 2027"],
          it: ["giorni lavorativi fino al primo lunedì dopo il 2 giugno 2027"],
          es: ["días laborables hasta el primer lunes después del 2 de junio de 2027"],
          ja: ["2027年6月2日の後の最初の月曜日までの営業日数"]
        },
        tree: {:workdays_between, {:relative, :day, 0}, {:date, 2027, 6, 7}}
      },
      %{
        name: :after_weekday_after_date,
        means: "so many days after the first weekday after a date",
        slots: [],
        said: %{
          en: ["3 days after the first Monday after June 2, 2027"],
          de: ["3 Tage nach dem ersten Montag nach dem 2. Juni 2027"],
          fr: ["3 jours après le premier lundi après le 2 juin 2027"],
          it: ["3 giorni dopo il primo lunedì dopo il 2 giugno 2027"],
          es: ["3 días después del primer lunes después del 2 de junio de 2027"],
          ja: ["2027年6月2日の後の最初の月曜日の3日後"]
        },
        tree: {:add, {:date, 2027, 6, 7}, {:quantity, 3, "day"}}
      },
      %{
        name: :time_on_weekday_after_date,
        means: "a time on the first weekday after a date",
        slots: [],
        said: %{
          en: [
            "9am on the first Monday after June 2, 2027",
            "the first Monday after June 2, 2027 at 9am"
          ],
          de: ["9 Uhr am ersten Montag nach dem 2. Juni 2027"],
          fr: ["le premier lundi après le 2 juin 2027 à 9 h"],
          it: [
            "9:00 il primo lunedì dopo il 2 giugno 2027",
            "il primo lunedì dopo il 2 giugno 2027 alle 9:00"
          ],
          es: [
            "9:00 el primer lunes después del 2 de junio de 2027",
            "el primer lunes después del 2 de junio de 2027 a las 9:00"
          ],
          ja: ["2027年6月2日の後の最初の月曜日の午前9時"]
        },
        tree: {:at, {:date, 2027, 6, 7}, {:time, 9, 0, 0}}
      },
      %{
        name: :days_of_every_month,
        means: "several days of every month, said by the first and the last",
        slots: [],
        said: %{
          en: ["every month from the 1st to the 5th"],
          de: ["jeden Monat vom 1. bis [zum] 5."],
          fr: ["(tous les mois|chaque mois) du 1er au 5"],
          it: ["(ogni mese|tutti i mesi) dal 1 al 5"],
          es: ["(cada mes|todos los meses) del 1 al 5"],
          ja: ["毎月1日から5日まで"]
        },
        tree: {:repeat, {1, "month"}, [days: [1, 2, 3, 4, 5]], []}
      },
      %{
        name: :every_weekday_on_day,
        means: "every day that is both a weekday and a day of the month",
        slots: [],
        said: %{
          en: ["every Friday [the] 13th"],
          de: ["jeden Freitag, den 13.", "jeder Freitag, der 13."],
          fr: ["chaque vendredi 13", "tous les vendredis 13"],
          it: ["ogni venerdì 13", "tutti i venerdì 13"],
          es: ["cada viernes 13", "todos los viernes 13"],
          ja: ["毎月13日の金曜日"]
        },
        tree: {:repeat, {1, "month"}, [weekdays: [{nil, 5}], days: [13]], []}
      },
      %{
        name: :weekdays_on_day_in_year,
        means: "the days of a year that are both",
        slots: [],
        said: %{
          en: ["[every] Friday the 13th in 2027"],
          de: ["jeden Freitag, den 13. in 2027"],
          fr: ["chaque vendredi 13 en 2027"],
          it: ["ogni venerdì 13 nel 2027"],
          es: ["cada viernes 13 en 2027"],
          ja: ["2027年の13日の金曜日"]
        },
        tree:
          {:repeat, {1, "month"}, [weekdays: [{nil, 5}], days: [13]],
           [from: ~D[2027-01-01], until: ~D[2027-12-31]]}
      },
      %{
        name: :every_other_date,
        means: "a date, every second year",
        slots: [],
        said: %{
          en: ["every (other|second) June 5"],
          de: ["jeden zweiten 5. Juni"],
          fr: ["un 5 juin sur deux"],
          it: ["ogni due anni il 5 giugno"],
          es: ["cada dos años el 5 de junio"],
          ja: ["隔年6月5日"]
        },
        tree: {:repeat, {2, "year"}, [days: [5], months: [6]], []}
      },
      %{
        name: :every_date_until_year,
        means: "a date, every year before another year",
        slots: [],
        said: %{
          en: ["every June 5 until 2030"],
          de: ["jeden 5. Juni bis 2030"],
          fr: ["chaque 5 juin jusqu'en 2030"],
          it: ["ogni 5 giugno fino al 2030"],
          es: ["cada 5 de junio hasta 2030"],
          ja: {:not_said, "`2030年まで` takes in the year itself"}
        },
        tree: {:repeat, {1, "year"}, [days: [5], months: [6]], [until: ~D[2029-12-31]]}
      },
      %{
        name: :every_weekday_between_dates,
        means: "a weekday, from one date to another",
        slots: [],
        said: %{
          en: [
            "every Monday from June 1 (to|until) December 25, 2027",
            "every Monday between June 1 and December 25, 2027"
          ],
          de: [
            "jeden Montag vom 1. Juni bis 25. Dezember 2027",
            "jeden Montag zwischen 1. Juni und 25. Dezember 2027"
          ],
          fr: [
            "chaque lundi du 1er juin au 25 décembre 2027",
            "chaque lundi entre le 1er juin et le 25 décembre 2027"
          ],
          it: [
            "ogni lunedì dal 1 giugno al 25 dicembre 2027",
            "ogni lunedì tra il 1 giugno e il 25 dicembre 2027"
          ],
          es: [
            "cada lunes del 1 de junio al 25 de diciembre de 2027",
            "cada lunes entre el 1 de junio y el 25 de diciembre de 2027"
          ],
          ja: ["2027年6月1日から12月25日まで毎週月曜日"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, 1}]],
           [from: ~D[2027-06-01], until: ~D[2027-12-25]]}
      },
      %{
        name: :every_other_holiday,
        means: "a day with a name, every second year",
        slots: [],
        said: %{
          en: ["every (other|second) Christmas"],
          de: ["jedes zweite Weihnachten"],
          fr: ["un Noël sur deux"],
          it: ["ogni due anni a Natale"],
          es: ["cada dos años en Navidad"],
          ja: ["隔年クリスマス"]
        },
        tree: {:repeat, {2, "year"}, [holiday: "Christmas Day"], []}
      },
      %{
        name: :every_holiday_until_year,
        means: "a day with a name, every year before another year",
        slots: [],
        said: %{
          en: ["every Easter until 2030"],
          de: ["jedes Ostern bis 2030"],
          fr: ["chaque Pâques jusqu'en 2030"],
          it: ["ogni Pasqua fino al 2030"],
          es: ["cada Pascua hasta 2030"],
          ja: {:not_said, "`2030年まで` takes in the year itself"}
        },
        tree: {:repeat, {1, "year"}, [holiday: "Easter Sunday"], [until: ~D[2029-12-31]]}
      }
    ]
  end

  # Days counted from those that come round, several days of a year and stretches of them.
  defp away do
    [
      %{
        name: :end_of_every_week,
        means:
          "the last day of every week, which is the day before the week of the reader begins",
        slots: [],
        said: %{
          en: ["[the] (end|last day) of every week"],
          de: ["Ende jeder Woche", "der letzte Tag jeder Woche"],
          fr: ["la fin de chaque semaine", "le dernier jour de chaque semaine"],
          it: ["la fine di ogni settimana", "l'ultimo giorno di ogni settimana"],
          es: ["el final de cada semana", "el último día de cada semana"],
          ja: ["毎週の(最終日|終わり)"]
        },
        tree: [
          {[language: [:en, :ja]], {:repeat, {1, "week"}, [weekdays: [{nil, 6}]], []}},
          {[language: [:de, :fr, :es, :it]], {:repeat, {1, "week"}, [weekdays: [{nil, 7}]], []}}
        ]
      },
      %{
        name: :start_of_every_week,
        means: "the first day of every week, which is that of the week of the reader",
        slots: [],
        said: %{
          en: ["[the] (start|beginning|first day) of every week"],
          de: ["Anfang jeder Woche", "der erste Tag jeder Woche"],
          fr: ["le début de chaque semaine", "le premier jour de chaque semaine"],
          it: ["l'inizio di ogni settimana", "il primo giorno di ogni settimana"],
          es: ["el inicio de cada semana", "el primer día de cada semana"],
          ja: ["毎週の初日"]
        },
        tree: [
          {[language: [:en, :ja]], {:repeat, {1, "week"}, [weekdays: [{nil, 7}]], []}},
          {[language: [:de, :fr, :es, :it]], {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], []}}
        ]
      },
      %{
        name: :hours_before_every_holiday,
        means:
          "so many hours before a day that comes round, which is a time of the day before it",
        slots: [],
        said: %{
          en: ["(3|three) hours before every Christmas", "3 hours before Christmas every year"],
          de: ["3 Stunden vor jedem Weihnachten"],
          fr: ["3 heures avant chaque Noël"],
          it: ["3 ore prima di ogni Natale"],
          es: ["3 horas antes de cada Navidad"],
          ja: ["毎年クリスマスの3時間前"]
        },
        tree:
          {:repeat, {1, "year"}, [holiday: "Christmas Day", away: -1], [at: {:time, 21, 0, 0}]}
      },
      %{
        name: :half_a_day_before_every_weekday,
        means: "half a day before a weekday of every week, which is noon of the one before it",
        slots: [],
        said: %{
          en: ["(half a day|a half day) before every Monday"],
          de: ["(einen halben Tag|ein halber Tag) vor jedem Montag"],
          fr: ["une demi-journée avant chaque lundi"],
          it: ["mezza giornata prima di ogni lunedì"],
          es: ["medio día antes de cada lunes"],
          ja: ["毎週月曜日の半日前"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 7}]], [at: {:time, 12, 0, 0}]}
      },
      %{
        name: :days_and_a_half_before_every_weekday,
        means: "so many days and a half before a weekday of every week",
        slots: [],
        said: %{
          en: ["(2.5 days|two and a half days) before every Monday"],
          de: ["(2,5|zweieinhalb) Tage vor jedem Montag"],
          fr: ["2,5 jours avant chaque lundi"],
          it: ["2,5 giorni prima di ogni lunedì"],
          es: ["2,5 días antes de cada lunes"],
          ja: ["毎週月曜日の2.5日前"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 5}]], [at: {:time, 12, 0, 0}]}
      },
      %{
        name: :hours_and_a_half_before_every_weekday,
        means: "an hour and a half before a weekday of every week",
        slots: [],
        said: %{
          en: ["(1.5 hours|one and a half hours|an hour and a half) before every Monday"],
          de: ["(1,5|anderthalb|eineinhalb) Stunden vor jedem Montag"],
          fr: ["(1,5 heure|une heure et demie) avant chaque lundi"],
          it: ["(1,5 ore|un'ora e mezza) prima di ogni lunedì"],
          es: ["(1,5 horas|una hora y media) antes de cada lunes"],
          ja: ["毎週月曜日の(1時間半|1.5時間)前"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 7}]], [at: {:time, 22, 30, 0}]}
      },
      %{
        name: :every_date_and_weekday,
        means: "a day of every year and a weekday of every week, each of which comes round",
        slots: [],
        said: %{
          en: ["every June 5 and Monday", "every June 5 and every Monday"],
          de: ["jeden 5. Juni und Montag"],
          fr: ["chaque 5 juin et lundi"],
          it: ["ogni 5 giugno e lunedì"],
          es: ["cada 5 de junio y lunes"],
          ja: ["毎年6月5日と毎週月曜日"]
        },
        tree:
          {:repeat, :several,
           [
             any: [
               {{1, "year"}, [days: [5], months: [6]]},
               {{1, "week"}, [weekdays: [{nil, 1}]]}
             ]
           ], []}
      },
      %{
        name: :every_weekday_and_day_of_month,
        means: "a weekday of every week and a day of every month, and not those that are both",
        slots: [],
        said: %{
          en: ["every Monday and the 15th"],
          de: ["jeden Montag und (jeden|am) 15."],
          fr: ["chaque lundi et le 15"],
          it: ["ogni lunedì e il 15"],
          es: ["cada lunes y el 15"],
          ja: ["毎週月曜日と毎月15日"]
        },
        tree:
          {:repeat, :several,
           [
             any: [
               {{1, "week"}, [weekdays: [{nil, 1}]]},
               {{1, "month"}, [days: [15]]}
             ]
           ], []}
      },
      %{
        name: :every_weekday_and_holiday,
        means: "a weekday of every week and a day with a name in every year",
        slots: [],
        said: %{
          en: ["every Monday and Christmas"],
          de: ["jeden Montag und Weihnachten"],
          fr: ["chaque lundi et Noël"],
          it: ["ogni lunedì e Natale"],
          es: ["cada lunes y Navidad"],
          ja: ["毎週月曜日とクリスマス"]
        },
        tree:
          {:repeat, :several,
           [
             any: [
               {{1, "week"}, [weekdays: [{nil, 1}]]},
               {{1, "year"}, [holiday: "Christmas Day"]}
             ]
           ], []}
      },
      %{
        name: :every_named_day_and_holiday,
        means:
          "a weekday wherever it is on a day of the month, and a day with a name in every year",
        slots: [],
        said: %{
          en: ["every Friday the 13th and Christmas"],
          de: ["jeden Freitag, den 13. und Weihnachten"],
          fr: ["chaque vendredi 13 et Noël"],
          it: ["ogni venerdì 13 e Natale"],
          es: ["cada viernes 13 y Navidad"],
          ja: ["毎月13日の金曜日とクリスマス"]
        },
        tree:
          {:repeat, :several,
           [
             any: [
               {{1, "month"}, [weekdays: [{nil, 5}], days: [13]]},
               {{1, "year"}, [holiday: "Christmas Day"]}
             ]
           ], []}
      },
      %{
        name: :every_weekday_and_named_day,
        means: "a weekday of every week, and another wherever it is on a day of the month",
        slots: [],
        said: %{
          en: ["every Monday and Friday the 13th", "every Monday and every Friday the 13th"],
          de: ["jeden Montag und Freitag, den 13."],
          fr: ["chaque lundi et chaque vendredi 13"],
          it: ["ogni lunedì e ogni venerdì 13"],
          es: ["cada lunes y cada viernes 13"],
          ja: ["毎週月曜日と毎月13日の金曜日"]
        },
        tree:
          {:repeat, :several,
           [
             any: [
               {{1, "week"}, [weekdays: [{nil, 1}]]},
               {{1, "month"}, [weekdays: [{nil, 5}], days: [13]]}
             ]
           ], []}
      },
      %{
        name: :every_named_day_of_two,
        means: "a weekday wherever it is on either of two days of the month",
        slots: [],
        said: %{
          en: ["every Friday the 13th and 20th"],
          de: ["jeden Freitag, den 13. und 20."],
          fr: ["chaque vendredi 13 et 20"],
          it: ["ogni venerdì 13 e 20"],
          es: ["cada viernes 13 y 20"],
          ja: {:not_said, "said as two days, each with its weekday"}
        },
        tree: {:repeat, {1, "month"}, [weekdays: [{nil, 5}], days: [13, 20]], []}
      },
      %{
        name: :every_other_weekday_and_holiday,
        means: "a weekday of every other week and a day with a name in every year",
        slots: [],
        said: %{
          en: ["every other Monday and Christmas"],
          de: ["jeden zweiten Montag und Weihnachten"],
          fr: ["un lundi sur deux et Noël", "chaque lundi sur deux et Noël"],
          it: ["ogni due lunedì e Natale", "un lunedì su due e Natale"],
          es: ["cada dos lunes y Navidad", "un lunes de cada dos y Navidad"],
          ja: ["隔週月曜日とクリスマス"]
        },
        tree:
          {:repeat, :several,
           [
             any: [
               {{2, "week"}, [weekdays: [{nil, 1}]]},
               {{1, "year"}, [holiday: "Christmas Day"]}
             ]
           ], []}
      },
      %{
        name: :every_day_and_holiday,
        means: "every day there is, one of which has a name",
        slots: [],
        said: %{
          en: ["every day and Christmas"],
          de: ["jeden Tag und Weihnachten"],
          fr: ["chaque jour et Noël"],
          it: ["ogni giorno e Natale"],
          es: ["cada día y Navidad"],
          ja: ["毎日とクリスマス"]
        },
        tree:
          {:repeat, :several,
           [any: [{{1, "day"}, []}, {{1, "year"}, [holiday: "Christmas Day"]}]], []}
      },
      %{
        name: :every_weekday_and_two_dates,
        means: "a weekday of every week and two days of every year",
        slots: [],
        said: %{
          en: ["every Monday, June 5 and July 10"],
          de: ["jeden Montag, 5. Juni und 10. Juli"],
          fr: ["chaque lundi, 5 juin et 10 juillet"],
          it: ["ogni lunedì, 5 giugno e 10 luglio"],
          es: ["cada lunes, 5 de junio y 10 de julio"],
          ja: ["毎週月曜日と6月5日と7月10日"]
        },
        tree:
          {:repeat, :several,
           [
             any: [
               {{1, "week"}, [weekdays: [{nil, 1}]]},
               {{1, "year"}, [days: [5], months: [6]]},
               {{1, "year"}, [days: [10], months: [7]]}
             ]
           ], []}
      },
      %{
        name: :every_weekday_and_day_of_month_for_weeks,
        means: "days of two kinds, for as long as is said once of both",
        slots: [],
        said: %{
          en: ["every Monday and the 15th for (2|two) weeks"],
          de: ["jeden Montag und den 15. für 2 Wochen"],
          fr: ["chaque lundi et le 15 pendant 2 semaines"],
          it: ["ogni lunedì e il 15 per 2 settimane"],
          es: ["cada lunes y el 15 durante 2 semanas"],
          ja: ["毎週月曜日と毎月15日を2週間"]
        },
        tree:
          {:repeat, :several,
           [any: [{{1, "week"}, [weekdays: [{nil, 1}]]}, {{1, "month"}, [days: [15]]}]],
           [for: {2, "week"}]}
      },
      %{
        name: :every_weekday_and_date_until_a_year,
        means: "days of two kinds until a day whose year is that of neither",
        slots: [],
        said: %{
          en: ["every Monday and June 5 until March 1, 2030"],
          de: ["jeden Montag und am 5. Juni bis 1. März 2030"],
          fr: ["chaque lundi et le 5 juin jusqu'au 1er mars 2030"],
          it: ["ogni lunedì e il 5 giugno fino al 1 marzo 2030"],
          es: ["cada lunes y el 5 de junio hasta el 1 de marzo de 2030"],
          ja: ["2030年3月1日まで毎週月曜日と6月5日"]
        },
        tree:
          {:repeat, :several,
           [
             any: [{{1, "week"}, [weekdays: [{nil, 1}]]}, {{1, "year"}, [days: [5], months: [6]]}]
           ], [until: ~D[2030-03-01]]}
      },
      %{
        name: :every_day_of_month_as_a_number,
        means: "a day of every month, which French and Spanish write as a bare number",
        slots: [],
        said: %{
          en: ["every 15th"],
          de: ["jeden 15."],
          fr: ["chaque 15", "tous les 15", "chaque 15 du mois"],
          it: ["ogni 15", "tutti i 15", "ogni 15 del mese"],
          es: ["cada 15", "todos los 15", "cada 15 del mes"],
          ja: ["毎月15日"]
        },
        tree: {:repeat, {1, "month"}, [days: [15]], []}
      },
      %{
        name: :every_day_of_month_as_a_number_at_a_time,
        means: "a day of every month at a time",
        slots: [],
        said: %{
          en: ["every 15th at 9am"],
          de: ["jeden 15. um 9 Uhr"],
          fr: ["chaque 15 à 9h"],
          it: ["ogni 15 alle 9"],
          es: ["cada 15 a las 9"],
          ja: ["毎月15日の9時"]
        },
        tree: {:repeat, {1, "month"}, [days: [15]], [at: {:time, 9, 0, 0}]}
      },
      %{
        name: :every_number,
        means: "a number that says nothing of what it counts, which is refused",
        slots: [],
        said: %{
          en: ["every 15"],
          de:
            {:not_said, "refused, as `alle 15`, which is the 15th where a sentence ends with it"},
          fr: ["chaque 40"],
          it: ["ogni 40"],
          es: ["cada 40"],
          ja: ["毎15"]
        },
        tree: :refused
      },
      %{
        name: :every_day_of_two_months,
        means: "one day of two months, in every year",
        slots: [],
        said: %{
          en: ["every 5 June and July"],
          de: ["jeden 5. Juni und Juli"],
          fr: ["chaque 5 juin et juillet"],
          it: ["ogni 5 giugno e luglio"],
          es: ["cada 5 de junio y julio"],
          ja: ["毎年6月と7月の5日"]
        },
        tree:
          {:repeat, {1, "year"}, [any: [[days: [5], months: [6]], [days: [5], months: [7]]]], []}
      },
      %{
        name: :every_date_for_days,
        means: "so many days from a day of every year on",
        slots: [],
        said: %{
          en: ["every June 5 for (3|three) days"],
          de: ["jeden 5. Juni drei Tage lang", "jeden 5. Juni für 3 Tage"],
          fr: ["chaque 5 juin pendant 3 jours"],
          it: ["ogni 5 giugno per 3 giorni"],
          es: ["cada 5 de junio durante 3 días"],
          ja: ["毎年6月5日(から|に)3日間"]
        },
        tree: {:repeat, {1, "year"}, [days: [5], months: [6], lasts: {3, "day"}], []}
      },
      %{
        name: :every_weekday_for_days,
        means:
          "so many days from a weekday of every week on, where there are fewer than to the next",
        slots: [],
        said: %{
          en: ["every Monday for 3 days"],
          de: ["jeden Montag für 3 Tage"],
          fr: ["chaque lundi pendant 3 jours"],
          it: ["ogni lunedì per 3 giorni"],
          es: ["cada lunes durante 3 días"],
          ja: ["毎週月曜日(から|に)3日間"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 1}], lasts: {3, "day"}], []}
      },
      %{
        name: :every_day_of_month_for_a_week,
        means: "a week from a day of every month on",
        slots: [],
        said: %{
          en: ["every 15th for a week"],
          de: ["jeden 15. für eine Woche"],
          fr: ["le 15 de chaque mois pendant une semaine"],
          it: ["il 15 di ogni mese per una settimana"],
          es: ["el 15 de cada mes durante una semana"],
          ja: ["毎月15日から1週間"]
        },
        tree: {:repeat, {1, "month"}, [days: [15], lasts: {1, "week"}], []}
      },
      %{
        name: :minutes_before_every_weekday,
        means:
          "so many minutes before a weekday of every week, which is a time of the one before it",
        slots: [],
        said: %{
          en: ["(30 minutes|half an hour) before every Monday"],
          de: ["30 Minuten vor jedem Montag"],
          fr: ["30 minutes avant chaque lundi"],
          it: ["30 minuti prima di ogni lunedì"],
          es: ["30 minutos antes de cada lunes"],
          ja: ["毎週月曜日の30分前"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 7}]], [at: {:time, 23, 30, 0}]}
      },
      %{
        name: :hours_before_a_time_every_week,
        means: "so many hours before a time of every week",
        slots: [],
        said: %{
          en: ["2 hours before every Monday at 9am"],
          de: ["2 Stunden vor jedem Montag um 9 Uhr"],
          fr: ["2 heures avant chaque lundi à 9h"],
          it: ["2 ore prima di ogni lunedì alle 9:00"],
          es: ["2 horas antes de cada lunes a las 9:00"],
          ja: ["毎週月曜日午前9時の2時間前"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], [at: {:time, 7, 0, 0}]}
      },
      %{
        name: :months_before_every_holiday,
        means: "so many months before a day with a name, in every year",
        slots: [],
        said: %{
          en: ["(2|two) months before every Christmas"],
          de: ["2 Monate vor jedem Weihnachten"],
          fr: ["2 mois avant chaque Noël"],
          it: ["2 mesi prima di ogni Natale"],
          es: ["2 meses antes de cada Navidad"],
          ja: ["毎年クリスマスの2ヶ月前"]
        },
        tree: {:repeat, {1, "year"}, [holiday: "Christmas Day", away: {-2, "month"}], []}
      },
      %{
        name: :months_before_the_end_of_every_month,
        means:
          "so many months before the last day of every month, which ends on the last of a shorter one",
        slots: [],
        said: %{
          en: ["2 months before the end of every month"],
          de: ["2 Monate vor dem Ende jedes Monats"],
          fr: ["2 mois avant la fin de chaque mois"],
          it: ["2 mesi prima della fine di ogni mese"],
          es: ["2 meses antes del fin de cada mes"],
          ja: ["毎月末の2ヶ月前"]
        },
        tree: {:repeat, {1, "month"}, [days: [-1], away: {-2, "month"}], []}
      },
      %{
        name: :workdays_before_every_holiday,
        means: "so many working days before a day with a name, in every year",
        slots: [],
        said: %{
          en: ["2 (workdays|working days|business days) before every Christmas"],
          de: ["2 (Werktage|Arbeitstage) vor jedem Weihnachten"],
          fr: ["2 jours (ouvrés|ouvrables) avant chaque Noël"],
          it: ["2 giorni (lavorativi|feriali) prima di ogni Natale"],
          es: ["2 días (laborables|hábiles) antes de cada Navidad"],
          ja: ["毎年クリスマスの2営業日前"]
        },
        tree: {:repeat, {1, "year"}, [holiday: "Christmas Day", away: {-2, "workday"}], []}
      },
      %{
        name: :day_before_every_holiday,
        means: "the day before a day with a name, in every year",
        slots: [],
        said: %{
          en: ["the day before every Christmas", "the day before Christmas every year"],
          de: ["der Tag vor jedem Weihnachten"],
          fr: ["(la veille de|le jour avant) chaque Noël"],
          it: ["(la vigilia di|il giorno prima di) ogni Natale"],
          es: ["(la víspera de|el día antes de) cada Navidad"],
          ja: ["毎年クリスマスの前日"]
        },
        tree: {:repeat, {1, "year"}, [holiday: "Christmas Day", away: -1], []}
      },
      %{
        name: :day_after_every_holiday,
        means: "the day after a day with a name, in every year",
        slots: [],
        said: %{
          en: ["the day after every Easter"],
          de: ["der Tag nach jedem Ostern"],
          fr: ["le (lendemain de|jour après) chaque Pâques"],
          it: ["il giorno dopo ogni Pasqua"],
          es: ["el día después de cada Pascua"],
          ja: ["毎年復活祭の翌日"]
        },
        tree: {:repeat, {1, "year"}, [holiday: "Easter Sunday", away: 1], []}
      },
      %{
        name: :days_before_every_weekend,
        means: "so many days before every weekend, counted from its first day",
        slots: [],
        said: %{
          en: ["3 days before every weekend"],
          de: ["3 Tage vor jedem Wochenende"],
          fr: ["3 jours avant chaque week-end"],
          it: ["3 giorni prima di ogni fine settimana"],
          es: ["3 días antes de cada fin de semana"],
          ja: ["毎週末の3日前"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 3}]], []}
      },
      %{
        name: :days_after_every_weekend,
        means: "so many days after every weekend, counted from its last day",
        slots: [],
        said: %{
          en: ["2 days after every weekend"],
          de: ["2 Tage nach jedem Wochenende"],
          fr: ["2 jours après chaque week-end"],
          it: ["2 giorni dopo ogni fine settimana"],
          es: ["2 días después de cada fin de semana"],
          ja: ["毎週末の2日後"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 2}]], []}
      },
      %{
        name: :last_day_of_a_month_every_year,
        means: "the last day of a month of every year",
        slots: [],
        said: %{
          en: ["the (last day|end) of every June"],
          de: ["der letzte Tag jedes Juni", "Ende jedes Juni"],
          fr: ["le dernier jour de chaque mois de juin"],
          it: ["l'ultimo giorno di ogni giugno"],
          es: ["el último día de cada junio"],
          ja: ["毎年6月の末日"]
        },
        tree: {:repeat, {1, "year"}, [days: [-1], months: [6]], []}
      },
      %{
        name: :every_date_less_days,
        means: "so many days before a date of every year, taken from it",
        slots: [],
        said: %{
          en: ["every June 5 (-|minus) 3 days"],
          de: ["jeden 5. Juni (-|minus) 3 Tage"],
          fr: ["chaque 5 juin (-|moins) 3 jours"],
          it: ["ogni 5 giugno (-|meno) 3 giorni"],
          es: ["cada 5 de junio (-|menos) 3 días"],
          ja: ["毎年6月5日 - 3日"]
        },
        tree: {:repeat, {1, "year"}, [days: [2], months: [6]], []}
      },
      %{
        name: :end_of_every_other_quarter,
        means: "the last day of every second quarter",
        slots: [],
        said: %{
          en: ["the end of every other quarter"],
          de: ["Ende jedes zweiten Quartals"],
          fr: {:not_said, "said as every six months"},
          it: {:not_said, "said as every six months"},
          es: {:not_said, "said as every six months"},
          ja: {:not_said, "said as every six months"}
        },
        tree: {:repeat, {6, "month"}, [days: [-1], months: [3, 6, 9, 12]], []}
      },
      %{
        name: :every_two_dates,
        means: "two dates of every year",
        slots: [],
        said: %{
          en: ["every June 5 and July 10", "every year on June 5 and July 10"],
          de: ["jeden 5. Juni und 10. Juli", "jedes Jahr am 5. Juni und 10. Juli"],
          fr: ["chaque 5 juin et 10 juillet", "chaque année le 5 juin et le 10 juillet"],
          it: ["ogni 5 giugno e 10 luglio", "ogni anno il 5 giugno e il 10 luglio"],
          es: ["cada 5 de junio y 10 de julio", "cada año el 5 de junio y el 10 de julio"],
          ja: ["毎年6月5日と7月10日"]
        },
        tree:
          {:repeat, {1, "year"}, [any: [[days: [5], months: [6]], [days: [10], months: [7]]]], []}
      },
      %{
        name: :every_two_days_of_a_month,
        means: "two days of one month of every year",
        slots: [],
        said: %{
          en: ["every June 5 and 10"],
          de: ["jeden 5. und 10. Juni"],
          fr: ["chaque 5 et 10 juin"],
          it: ["ogni 5 e 10 giugno"],
          es: ["cada 5 y 10 de junio"],
          ja: ["毎年6月5日と10日"]
        },
        tree:
          {:repeat, {1, "year"}, [any: [[days: [5], months: [6]], [days: [10], months: [6]]]], []}
      },
      %{
        name: :every_two_holidays,
        means: "two days with names, in every year",
        slots: [],
        said: %{
          en: ["every Christmas and Easter"],
          de: ["jedes Weihnachten und Ostern"],
          fr: ["chaque Noël et Pâques"],
          it: ["ogni Natale e Pasqua"],
          es: ["cada Navidad y Pascua"],
          ja: ["毎年クリスマスと復活祭"]
        },
        tree:
          {:repeat, {1, "year"}, [any: [[holiday: "Christmas Day"], [holiday: "Easter Sunday"]]],
           []}
      },
      %{
        name: :every_two_dates_at,
        means: "two dates of every year at a time",
        slots: [],
        said: %{
          en: ["every June 5 and July 10 at 9am"],
          de: ["jeden 5. Juni und 10. Juli um 9 Uhr"],
          fr: ["chaque 5 juin et 10 juillet à 9h"],
          it: ["ogni 5 giugno e 10 luglio alle 9:00"],
          es: ["cada 5 de junio y 10 de julio a las 9:00"],
          ja: ["毎年6月5日と7月10日9時"]
        },
        tree:
          {:repeat, {1, "year"}, [any: [[days: [5], months: [6]], [days: [10], months: [7]]]],
           [at: {:time, 9, 0, 0}]}
      },
      %{
        name: :every_two_dates_but_a_year,
        means: "two dates of every year but one",
        slots: [],
        said: %{
          en: ["every June 5 and July 10 except 2028"],
          de: ["jeden 5. Juni und 10. Juli außer 2028"],
          fr: ["chaque 5 juin et 10 juillet sauf 2028"],
          it: ["ogni 5 giugno e 10 luglio tranne il 2028"],
          es: ["cada 5 de junio y 10 de julio excepto 2028"],
          ja: ["2028年を除く毎年6月5日と7月10日"]
        },
        tree:
          {:repeat, {1, "year"}, [any: [[days: [5], months: [6]], [days: [10], months: [7]]]],
           [except: [{:year, 2028}]]}
      },
      %{
        name: :every_stretch_of_days,
        means: "the days from one date to another, in every year",
        slots: [],
        said: %{
          en: ["every June 5 (to|through) July 10", "every year from June 5 to July 10"],
          de: ["jeden 5. Juni bis 10. Juli", "jedes Jahr vom 5. Juni bis 10. Juli"],
          fr: ["chaque 5 juin au 10 juillet", "chaque année du 5 juin au 10 juillet"],
          it: ["ogni 5 giugno al 10 luglio", "ogni anno dal 5 giugno al 10 luglio"],
          es: ["cada 5 de junio al 10 de julio", "cada año del 5 de junio al 10 de julio"],
          ja: ["毎年6月5日から7月10日[まで]"]
        },
        tree:
          {:repeat, {1, "year"}, [days: [5], months: [6], through: {:date, :every, 7, 10}], []}
      },
      %{
        name: :every_stretch_of_holidays,
        means: "the days from one with a name to another, in every year",
        slots: [],
        said: %{
          en: ["every Christmas to New Year's Eve"],
          de: ["jedes Weihnachten bis Silvester"],
          fr: ["chaque Noël à la Saint-Sylvestre"],
          it: ["ogni Natale a San Silvestro"],
          es: ["cada Navidad a Nochevieja"],
          ja: ["毎年クリスマスから大晦日まで"]
        },
        tree:
          {:repeat, {1, "year"},
           [holiday: "Christmas Day", through: {:holiday, :every, "New Year’s Eve"}], []}
      },
      %{
        name: :every_date_before_a_day,
        means: "a date of every year before a day of one year",
        slots: [],
        said: %{
          en: ["every June 5 before December 30, 2028"],
          de: ["jeden 5. Juni vor dem 30. Dezember 2028"],
          fr: ["chaque 5 juin avant le 30 décembre 2028"],
          it: ["ogni 5 giugno prima del 30 dicembre 2028"],
          es: ["cada 5 de junio antes del 30 de diciembre de 2028"],
          ja: ["2028年12月30日より前の毎年6月5日"]
        },
        tree: {:repeat, {1, "year"}, [days: [5], months: [6]], [until: ~D[2028-12-29]]}
      },
      %{
        name: :but_days_before_a_holiday,
        means: "a repeat that leaves out a day counted from another",
        slots: [],
        said: %{
          en: ["every Monday except 3 days before Christmas"],
          de: ["jeden Montag außer 3 Tage vor Weihnachten"],
          fr: ["tous les lundis sauf 3 jours avant Noël"],
          it: ["ogni lunedì tranne 3 giorni prima di Natale"],
          es: ["cada lunes excepto 3 días antes de Navidad"],
          ja: ["毎週月曜日クリスマスの3日前を除く"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, 1}]],
           [except: [{:away, -3, {:holiday, :every, "Christmas Day"}}]]}
      },
      %{
        name: :but_a_holiday_and_the_day_before,
        means: "a repeat that leaves out a day with a name and the day before another",
        slots: [],
        said: %{
          en: ["every day except Christmas and the day before Easter"],
          de: ["jeden Tag außer Weihnachten und dem Tag vor Ostern"],
          fr: ["chaque jour sauf Noël et la veille de Pâques"],
          it: ["ogni giorno tranne Natale e la vigilia di Pasqua"],
          es: ["cada día excepto Navidad y la víspera de Pascua"],
          ja: ["クリスマスと復活祭の1日前を除く毎日"]
        },
        tree:
          {:repeat, {1, "day"}, [],
           [
             except: [
               {:holiday, :every, "Christmas Day"},
               {:away, -1, {:holiday, :every, "Easter Sunday"}}
             ]
           ]}
      },
      %{
        name: :repeat_at_an_event_of_the_sky,
        means: "a repeat at the time of the sun, which is another each day",
        slots: [],
        said: %{
          en: ["every Monday at sunset", "sunset every day", "every Monday 1 hour before sunset"],
          de: ["jeden Montag bei Sonnenuntergang"],
          fr: ["chaque lundi au coucher du soleil"],
          it: ["ogni lunedì al tramonto"],
          es: ["cada lunes al atardecer"],
          ja: ["毎週月曜日の日没"]
        },
        tree: :refused
      },
      %{
        name: :so_often_in_every_month,
        means: "how often in every month, which names none of its days",
        slots: [],
        said: %{
          en: ["every month 2 times"],
          de: ["jeden Monat 2 Mal"],
          fr: ["chaque mois 2 fois"],
          it: ["ogni mese 2 volte"],
          es: ["cada mes 2 veces"],
          ja: ["毎月2回"]
        },
        tree: :refused
      },
      %{
        name: :middle_of_every_month,
        means: "the middle of every month, which is no one day",
        slots: [],
        said: %{
          en: ["the middle of every month"],
          de: ["Mitte jedes Monats"],
          fr: ["le milieu de chaque mois"],
          it: ["metà di ogni mese"],
          es: ["mediados de cada mes"],
          ja: ["毎月中旬"]
        },
        tree: :refused
      }
    ]
  end

  defp timed do
    [
      %{
        name: :every_weekday_at,
        means: "a weekday of every week at a time",
        slots: [day: {:weekday, [1, 5]}],
        said: %{
          en: ["(every|each) {day} at (6pm|18:00)"],
          de: ["jeden {day} um 18[:00] Uhr"],
          fr: ["chaque {day} à (18h|18:00)", "tous les {day.many} à 18h"],
          it: ["ogni {day} alle 18:00", "{day.many} alle 18:00"],
          es: ["cada {day} a las 18:00", "todos los {day.many} a las 18:00"],
          ja: ["毎週{day}(18時|18:00)"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, {:slot, :day}}]], [at: {:time, 18, 0, 0}]}
      },
      %{
        name: :every_day_at,
        means: "every day at a time",
        slots: [],
        said: %{
          en: ["every day at (9am|9)", "daily at 9am"],
          de: ["(jeden Tag|täglich) um 9[ Uhr]"],
          fr: ["(chaque jour|tous les jours) à 9h"],
          it: ["(ogni giorno|tutti i giorni) alle 9:00"],
          es: ["(cada día|todos los días) a las 9:00"],
          ja: ["毎日(9時|9:00)"]
        },
        tree: {:repeat, {1, "day"}, [], [at: {:time, 9, 0, 0}]}
      },
      %{
        name: :weekdays_with_their_hours,
        means: "the days of a week with their hours, which come round every week",
        slots: [],
        said: %{
          en: [
            "[open |every ]Monday (to|through) Friday (9 to 5|9am to 5pm)",
            "Mon-Fri (9-5|9am-5pm)",
            "Mondays to Fridays 9 to 5"
          ],
          de: [
            "[jeden ]Montag bis Freitag [von ]9 bis 17 Uhr",
            "(Mo-Fr|Mo.-Fr.) 9-17 Uhr",
            "montags bis freitags [von ]9 bis 17 Uhr"
          ],
          fr: ["[ouvert ]du lundi au vendredi de 9h à 17h", "lun-ven 9h-17h"],
          it: ["[aperto ]dal lunedì al venerdì dalle 9 alle 17", "lun-ven 9-17"],
          es: ["[abierto ]de lunes a viernes de 9:00 a 17:00", "lun-vie 9:00-17:00"],
          ja: ["[毎週]月曜日から金曜日まで9時から17時", "月〜金 9:00〜17:00"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [nil: 1, nil: 2, nil: 3, nil: 4, nil: 5]],
           [during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}]}
      },
      %{
        name: :weekdays_at_a_time,
        means: "the days of a week at a time, which come round every week",
        slots: [],
        said: %{
          en: ["(Monday|Mondays) to (Friday|Fridays) at 9am"],
          de: ["(Montag bis Freitag|montags bis freitags) um 9 Uhr"],
          fr: ["du lundi au vendredi à 9h"],
          it: ["dal lunedì al venerdì alle 9"],
          es: ["de lunes a viernes a las 9"],
          ja: ["[毎週]月曜日から金曜日まで9時"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [nil: 1, nil: 2, nil: 3, nil: 4, nil: 5]],
           [at: {:time, 9, 0, 0}]}
      },
      %{
        name: :weekdays_before_a_time,
        means: "the days of a week from midnight to a time, which come round every week",
        slots: [],
        said: %{
          en: ["Monday to Friday before (noon|12pm)", "weekdays before noon"],
          de: ["Montag bis Freitag vor (12 Uhr|Mittag)"],
          fr: ["du lundi au vendredi avant midi"],
          it: ["dal lunedì al venerdì prima di mezzogiorno"],
          es: ["de lunes a viernes antes del mediodía"],
          ja: ["(平日|月曜日から金曜日)の正午前"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [nil: 1, nil: 2, nil: 3, nil: 4, nil: 5]],
           [during: {{:time, 0, 0, 0}, {:time, 12, 0, 0}}]}
      },
      %{
        name: :until_six_each_week,
        means: "a day of every week from its beginning until a time",
        slots: [],
        said: %{
          en: ["every Monday until 6pm"],
          de: ["jeden Montag bis 18 Uhr"],
          fr: ["chaque lundi jusqu'à 18h"],
          it: ["ogni lunedì fino alle 18:00"],
          es: ["cada lunes hasta las 18:00"],
          ja: ["毎週月曜日18時まで"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [nil: 1]],
           [during: {{:time, 0, 0, 0}, {:time, 18, 0, 0}}]}
      },
      %{
        name: :from_nine_each_week,
        means: "a day of every week from a time until its end",
        slots: [],
        said: %{
          en: ["every Monday from 9am", "every Monday after 9am"],
          de: ["jeden Montag ab 9 Uhr"],
          fr: ["chaque lundi à partir de 9h"],
          it: ["ogni lunedì a partire dalle 9:00"],
          es: ["cada lunes a partir de las 9:00"],
          ja: ["毎週月曜日9時から"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [nil: 1]],
           [during: {{:time, 9, 0, 0}, {:time, 0, 0, 0}}]}
      },
      %{
        name: :both_ends_of_a_day,
        means: "a day of every week but for the hours between two times",
        slots: [],
        said: %{
          en: ["every Monday before 9am and after 5pm"],
          de: ["jeden Montag vor 9 Uhr und nach 17 Uhr"],
          fr: ["chaque lundi avant 9h et après 17h"],
          it: ["ogni lunedì prima delle 9:00 e dopo le 17:00"],
          es: ["cada lunes antes de las 9:00 y después de las 17:00"],
          ja: ["毎週月曜日9時前と17時以降"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [nil: 1]],
           [during: [{{:time, 0, 0, 0}, {:time, 9, 0, 0}}, {{:time, 17, 0, 0}, {:time, 0, 0, 0}}]]}
      },
      %{
        name: :five_is_after_noon,
        means: "a bare hour of a day, which is after noon where hours are said with AM and PM",
        slots: [],
        said: %{
          en: ["every Monday after 5"],
          de: {:not_said, "a clock of 24 hours has five in the morning"},
          fr: {:not_said, "a clock of 24 hours has five in the morning"},
          it: {:not_said, "a clock of 24 hours has five in the morning"},
          es: {:not_said, "a clock of 24 hours has five in the morning"},
          ja: {:not_said, "a clock of 24 hours has five in the morning"}
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [nil: 1]],
           [during: {{:time, 17, 0, 0}, {:time, 0, 0, 0}}]}
      },
      %{
        name: :workdays_with_a_dash,
        means: "the hours of every working day as two numbers with a dash",
        slots: [],
        said: %{
          en: ["every (weekday|workday) 9-5"],
          de: ["jeden Werktag 9-17"],
          fr: ["chaque jour ouvrable 9-17"],
          it: ["ogni giorno feriale 9-17"],
          es: ["cada día laborable 9-17"],
          ja: {:not_said, "writes the hour, as in 9時から17時"}
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [nil: 1, nil: 2, nil: 3, nil: 4, nil: 5]],
           [during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}]}
      },
      %{
        name: :hours_and_a_length,
        means: "the hours of a day of every week as two numbers, for so many weeks",
        slots: [],
        said: %{
          en: ["every Monday 9 to 5 for 3 weeks"],
          de: ["jeden Montag [von ]9 bis 17 für 3 Wochen"],
          fr: ["chaque lundi de 9 à 17 pendant 3 semaines"],
          it: ["ogni lunedì dalle 9 alle 17 per 3 settimane"],
          es: ["cada lunes de 9 a 17 durante 3 semanas"],
          ja: ["毎週月曜日9時から17時3週間"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [nil: 1]],
           [for: {3, "week"}, during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}]}
      },
      %{
        name: :time_before_the_days,
        means: "a time that is said before the days it is on",
        slots: [],
        said: %{
          en: ["9am on Mondays"],
          de: ["9 Uhr montags"],
          fr: ["9h tous les lundis"],
          it: ["alle 9 ogni lunedì"],
          es: ["a las 9 los lunes"],
          ja: {:not_said, "has the days first"}
        },
        tree: {:repeat, {1, "week"}, [weekdays: [nil: 1]], [at: {:time, 9, 0, 0}]}
      },
      %{
        name: :every_weekday_before,
        means: "a weekday of every week from midnight to a time",
        slots: [day: {:weekday, [1, 5]}],
        said: %{
          en: ["every {day} before 9[am]"],
          de: ["jeden {day} vor 9 Uhr"],
          fr: ["chaque {day} avant 9h"],
          it: ["ogni {day} prima delle 9[:00]"],
          es: ["cada {day} antes de las 9[:00]"],
          ja: ["毎週{day}[の]9時(前|以前)"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, {:slot, :day}}]],
           [during: {{:time, 0, 0, 0}, {:time, 9, 0, 0}}]}
      },
      %{
        name: :every_weekday_after,
        means: "a weekday of every week from a time to midnight",
        slots: [day: {:weekday, [1, 5]}],
        said: %{
          en: ["every {day} after (5pm|17:00)"],
          de: ["jeden {day} nach 17 Uhr"],
          fr: ["chaque {day} après 17h"],
          it: ["ogni {day} dopo le 17:00"],
          es: ["cada {day} después de las 17:00"],
          ja: ["毎週{day}[の]17時(以降|以後)"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, {:slot, :day}}]],
           [during: {{:time, 17, 0, 0}, {:time, 0, 0, 0}}]}
      },
      %{
        name: :every_weekday_during,
        means: "a weekday of every week from one time to another",
        slots: [day: {:weekday, [1, 5]}],
        said: %{
          en: [
            "every {day} from 9am to 5pm",
            "every {day} between 9am and 5pm",
            "every {day} 9am-5pm"
          ],
          de: ["jeden {day} [von ]9 bis 17 Uhr", "jeden {day} zwischen 9 und 17 Uhr"],
          fr: ["chaque {day} de 9h à 17h", "chaque {day} entre 9h et 17h"],
          it: ["ogni {day} dalle 9:00 alle 17:00", "ogni {day} tra le 9:00 e le 17:00"],
          es: ["cada {day} de 9:00 a 17:00", "cada {day} entre las 9:00 y las 17:00"],
          ja: ["毎週{day}9時から17時[まで]"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, {:slot, :day}}]],
           [during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}]}
      },
      %{
        name: :every_weekday_for_hours,
        means: "a weekday of every week from a time for a length of time",
        slots: [day: {:weekday, [1, 5]}],
        said: %{
          en: ["every {day} at 9am for (8|eight) hours"],
          de: ["jeden {day} um 9 Uhr (für 8 Stunden|acht Stunden lang)"],
          fr: ["chaque {day} à 9h pendant 8 heures"],
          it: ["ogni {day} alle 9:00 per 8 ore"],
          es: ["cada {day} a las 9:00 durante 8 horas"],
          ja: ["毎週{day}9時(から|に)8時間"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, {:slot, :day}}]],
           [during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}]}
      },
      %{
        name: :every_weekday_over_midnight,
        means: "a weekday of every week from one time to one on the next day",
        slots: [day: {:weekday, [1, 5]}],
        said: %{
          en: ["every {day} from 10pm to 2am"],
          de: ["jeden {day} von 22 bis 2 Uhr"],
          fr: ["chaque {day} de 22h à 2h"],
          it: ["ogni {day} dalle 22:00 alle 2:00"],
          es: ["cada {day} de 22:00 a 2:00"],
          ja: ["毎週{day}22時から2時まで"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, {:slot, :day}}]],
           [during: {{:time, 22, 0, 0}, {:time, 2, 0, 0}}]}
      },
      %{
        name: :every_weekday_at_until,
        means: "a weekday of every week at a time, until a date",
        slots: [day: {:weekday, [1, 5]}],
        said: %{
          en: [
            "every {day} at 6pm until December 15, 2028",
            "every {day} until December 15, 2028 at 6pm"
          ],
          de: ["jeden {day} um 18 Uhr bis 15. Dezember 2028"],
          fr: ["chaque {day} à 18h jusqu'au 15 décembre 2028"],
          it: ["ogni {day} alle 18:00 fino al 15 dicembre 2028"],
          es: ["cada {day} a las 18:00 hasta el 15 de diciembre de 2028"],
          ja: ["2028年12月15日まで毎週{day}18時"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, {:slot, :day}}]],
           [until: ~D[2028-12-15], at: {:time, 18, 0, 0}]}
      },
      %{
        name: :so_many_weekdays_at,
        means: "so many of a weekday at a time",
        slots: [day: {:weekday, [1, 5]}],
        said: %{
          en: ["every {day} at 9am 3 times", "every {day} 3 times at 9am"],
          de: ["jeden {day} um 9 Uhr dreimal", "jeden {day} dreimal um 9 Uhr"],
          fr: ["chaque {day} à 9h 3 fois"],
          it: ["ogni {day} alle 9:00 3 volte"],
          es: ["cada {day} a las 9:00 3 veces"],
          ja: ["毎週{day}9時3回"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, {:slot, :day}}]],
           [times: 3, at: {:time, 9, 0, 0}]}
      },
      %{
        name: :every_holiday_at,
        means: "a day with a name in every year, at a time",
        slots: [],
        said: %{
          en: ["every Christmas [Day] at 6pm"],
          de: ["jedes Weihnachten um 18 Uhr"],
          fr: ["chaque Noël à 18h"],
          it: ["ogni Natale alle 18:00"],
          es: ["cada Navidad a las 18:00"],
          ja: ["毎年クリスマス18時"]
        },
        tree: {:repeat, {1, "year"}, [holiday: "Christmas Day"], [at: {:time, 18, 0, 0}]}
      }
    ]
  end

  defp left_out do
    [
      %{
        name: :weekdays_of_two_months,
        means: "a weekday of two months of every year",
        slots: [second: {:choice, [7, 8]}],
        said: %{
          en: [
            {[second: 7], ["(Mondays|every Monday) in June and July"]},
            {[second: 8], ["(Mondays|every Monday) in June and August"]}
          ],
          de: [
            {[second: 7], ["(montags|jeden Montag) im Juni und Juli"]},
            {[second: 8], ["(montags|jeden Montag) im Juni und August"]}
          ],
          fr: [
            {[second: 7], ["(les lundis|chaque lundi) de juin et juillet"]},
            {[second: 8], ["(les lundis|chaque lundi) de juin et août"]}
          ],
          it: [
            {[second: 7], ["(tutti i lunedì|ogni lunedì) di giugno e luglio"]},
            {[second: 8], ["(tutti i lunedì|ogni lunedì) di giugno e agosto"]}
          ],
          es: [
            {[second: 7], ["(los lunes|cada lunes) de junio y julio"]},
            {[second: 8], ["(los lunes|cada lunes) de junio y agosto"]}
          ],
          ja: [
            {[second: 7], ["6月と7月の毎週月曜日"]},
            {[second: 8], ["6月と8月の毎週月曜日"]}
          ]
        },
        tree: [
          {[second: 7], {:repeat, {1, "year"}, [weekdays: [{nil, 1}], months: [6, 7]], []}},
          {[second: 8], {:repeat, {1, "year"}, [weekdays: [{nil, 1}], months: [6, 8]], []}}
        ]
      },
      %{
        name: :every_weekday_but_one,
        means: "a weekday of every week without a day of the year",
        slots: [day: {:weekday, [1, 5]}],
        said: %{
          en: [
            "every {day} (except|but not|excluding) [on ]January 4",
            "every {day} \\(except January 4\\)"
          ],
          de: ["jeden {day} außer [am] 4. Januar"],
          fr: ["chaque {day} sauf le 4 janvier"],
          it: ["ogni {day} (tranne|eccetto) il 4 gennaio"],
          es: ["cada {day} (excepto|salvo) el 4 de enero"],
          ja: ["1月4日(以外の|を除く)毎週{day}"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, {:slot, :day}}]],
           [except: [{:date, :every, 1, 4}]]}
      },
      %{
        name: :every_weekday_but_two,
        means: "a weekday of every week without two days",
        slots: [],
        said: %{
          en: ["every Monday except January 4 and January 18"],
          de: ["jeden Montag außer am 4. Januar und 18. Januar"],
          fr: ["chaque lundi sauf le 4 janvier et le 18 janvier"],
          it: ["ogni lunedì tranne il 4 gennaio e il 18 gennaio"],
          es: ["cada lunes excepto el 4 de enero y el 18 de enero"],
          ja: ["1月4日と1月18日を除く毎週月曜日"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, 1}]],
           [except: [{:date, :every, 1, 4}, {:date, :every, 1, 18}]]}
      },
      %{
        name: :every_weekday_but_days_of_a_month,
        means: "a weekday of every week without days that say their month once",
        slots: [],
        said: %{
          en: [
            "every Monday except January 4 and 11",
            "every Monday except January 4 and January 11"
          ],
          de: ["jeden Montag außer am 4. und 11. Januar"],
          fr: ["chaque lundi sauf les 4 et 11 janvier"],
          it: ["ogni lunedì tranne il 4 e l'11 gennaio"],
          es: ["cada lunes excepto el 4 y el 11 de enero"],
          ja: ["1月4日と11日を除く毎週月曜日"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, 1}]],
           [except: [{:date, :every, 1, 4}, {:date, :every, 1, 11}]]}
      },
      %{
        name: :every_date_but_a_year,
        means: "a day of every year but one",
        slots: [],
        said: %{
          en: ["every June 5 except [in ]2028"],
          de: ["jeden 5. Juni außer 2028"],
          fr: ["chaque 5 juin sauf [en ]2028"],
          it: ["ogni 5 giugno tranne (il|nel) 2028"],
          es: ["cada 5 de junio excepto [en ]2028"],
          ja: ["2028年を除く毎年6月5日"]
        },
        tree: {:repeat, {1, "year"}, [days: [5], months: [6]], [except: [{:year, 2028}]]}
      },
      %{
        name: :every_holiday_but_a_year,
        means: "a day with a name in every year but one",
        slots: [],
        said: %{
          en: ["every Christmas except [in ]2028"],
          de: ["jedes Weihnachten außer 2028"],
          fr: ["chaque Noël sauf [en ]2028"],
          it: ["ogni Natale tranne (il|nel) 2028"],
          es: ["cada Navidad excepto [en ]2028"],
          ja: ["2028年を除く毎年クリスマス"]
        },
        tree: {:repeat, {1, "year"}, [holiday: "Christmas Day"], [except: [{:year, 2028}]]}
      },
      %{
        name: :every_weekday_but_a_dated_day,
        means: "a weekday of every week without a day of one year",
        slots: [],
        said: %{
          en: ["every Monday except January 4, 2027"],
          de: ["jeden Montag außer am 4. Januar 2027"],
          fr: ["chaque lundi sauf le 4 janvier 2027"],
          it: ["ogni lunedì tranne il 4 gennaio 2027"],
          es: ["cada lunes excepto el 4 de enero de 2027"],
          ja: ["2027年1月4日を除く毎週月曜日"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], [except: [{:date, 2027, 1, 4}]]}
      },
      %{
        name: :every_weekday_but_a_month,
        means: "a weekday of every week without a month",
        slots: [day: {:weekday, [1, 5]}],
        said: %{
          en: ["every {day} except [in] January"],
          de: ["jeden {day} außer im Januar"],
          fr: ["chaque {day} sauf en janvier"],
          it: ["ogni {day} tranne a gennaio"],
          es: ["cada {day} excepto en enero"],
          ja: ["1月(以外の|を除く)毎週{day}"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, {:slot, :day}}]],
           [except: [{:month, :every, 1}]]}
      },
      %{
        name: :every_workday_but_a_holiday,
        means: "every working day without a day with a name",
        slots: [],
        said: %{
          en: ["every (weekday|workday) except Christmas"],
          de: ["jeden Werktag außer Weihnachten"],
          fr: ["chaque jour ouvré sauf Noël"],
          it: ["ogni giorno lavorativo tranne Natale"],
          es: ["cada día laborable excepto Navidad"],
          ja: ["クリスマス以外の毎営業日"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, 1}, {nil, 2}, {nil, 3}, {nil, 4}, {nil, 5}]],
           [except: [{:holiday, :every, "Christmas Day"}]]}
      },
      %{
        name: :every_day_but_weekday_and_date,
        means: "every day without a weekday and a day of the year",
        slots: [],
        said: %{
          en: ["every day except Sunday and January 1"],
          de: ["jeden Tag außer Sonntag und 1. Januar"],
          fr: ["tous les jours sauf le dimanche et le 1er janvier"],
          it: ["tutti i giorni tranne la domenica e il 1 gennaio"],
          es: ["todos los días excepto el domingo y el 1 de enero"],
          ja: ["日曜日と1月1日を除く毎日"]
        },
        tree: {:repeat, {1, "day"}, [], [except: [{:weekday, 7}, {:date, :every, 1, 1}]]}
      },
      %{
        name: :so_many_weekdays_but_one,
        means: "so many of a weekday, none of them a day that is left out",
        slots: [],
        said: %{
          en: ["every Monday 3 times except January 4"],
          de: ["jeden Montag dreimal außer am 4. Januar"],
          fr: ["chaque lundi 3 fois sauf le 4 janvier"],
          it: ["ogni lunedì 3 volte tranne il 4 gennaio"],
          es: ["cada lunes 3 veces excepto el 4 de enero"],
          ja: {:not_said, "said with the count last"}
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, 1}]],
           [times: 3, except: [{:date, :every, 1, 4}]]}
      },
      %{
        name: :every_weekday_at_but_one,
        means: "a weekday of every week at a time, without a day of the year",
        slots: [],
        said: %{
          en: ["every Monday at 6pm except January 4", "every Monday except January 4 at 6pm"],
          de: ["jeden Montag um 18 Uhr außer am 4. Januar"],
          fr: ["chaque lundi à 18h sauf le 4 janvier"],
          it: ["ogni lunedì alle 18:00 tranne il 4 gennaio"],
          es: ["cada lunes a las 18:00 excepto el 4 de enero"],
          ja: ["1月4日を除く毎週月曜日18時"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, 1}]],
           [at: {:time, 18, 0, 0}, except: [{:date, :every, 1, 4}]]}
      }
    ]
  end
end
