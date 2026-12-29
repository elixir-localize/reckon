defmodule Reckon.Grammar.Counts do
  @moduledoc """
  The rules for how many days of a kind a period has, and for what is left of
  one.

  """

  @doc false
  def rules do
    List.flatten([weekdays(), workdays(), remaining()])
  end

  defp weekdays do
    [
      %{
        name: :weekdays_in,
        means: "how many of a weekday a period has",
        slots: [period: {:choice, [:month, :quarter, :year, :this_year]}],
        said: %{
          en: [
            {[period: :month], ["(how many|number of) Mondays [are there] in June 2027"]},
            {[period: :quarter], ["how many Mondays in Q2 2027"]},
            {[period: :year], ["(how many|number of) Mondays [are there] in 2027"]},
            {[period: :this_year], ["how many Mondays this year"]}
          ],
          de: [
            {[period: :month], ["(wie viele|Anzahl der) Montage [gibt es] im Juni 2027"]},
            {[period: :quarter], ["wie viele Montage im Q2 2027"]},
            {[period: :year], ["(wie viele|Anzahl der) Montage 2027"]},
            {[period: :this_year], ["wie viele Montage dieses Jahr"]}
          ],
          fr: [
            {[period: :month], ["(combien|nombre) de lundis [y a-t-il] en juin 2027"]},
            {[period: :quarter], ["combien de lundis au T2 2027"]},
            {[period: :year], ["(combien|nombre) de lundis [y a-t-il] en 2027"]},
            {[period: :this_year], ["combien de lundis cette année"]}
          ],
          it: [
            {[period: :month], ["(quanti|numero di) lunedì [ci sono] a giugno 2027"]},
            {[period: :quarter], ["quanti lunedì ci sono nel T2 2027"]},
            {[period: :year], ["(quanti|numero di) lunedì [ci sono] nel 2027"]},
            {[period: :this_year], ["quanti lunedì ci sono quest'anno"]}
          ],
          es: [
            {[period: :month], ["(cuántos|número de) lunes [hay] en junio de 2027"]},
            {[period: :quarter], ["cuántos lunes hay en el T2 2027"]},
            {[period: :year], ["(cuántos|número de) lunes [hay] en 2027"]},
            {[period: :this_year], ["cuántos lunes hay este año"]}
          ],
          ja: [
            {[period: :month], ["2027年6月に月曜日は何回", "2027年6月の月曜日の数"]},
            {[period: :quarter], ["Q2 2027の月曜日の数"]},
            {[period: :year], ["2027年に月曜日は何回", "2027年の月曜日の数"]},
            {[period: :this_year], ["今年の月曜日の数"]}
          ]
        },
        tree: [
          {[period: :month], {:weekdays_between, 1, {:month, 2027, 6}, {:month, 2027, 6}}},
          {[period: :quarter], {:weekdays_between, 1, {:quarter, 2027, 2}, {:quarter, 2027, 2}}},
          {[period: :year], {:weekdays_between, 1, {:year, 2027}, {:year, 2027}}},
          {[period: :this_year],
           {:weekdays_between, 1, {:relative, :year, 0}, {:relative, :year, 0}}}
        ]
      },
      %{
        name: :weekdays_until,
        means: "how many of a weekday there are before a month begins",
        slots: [],
        said: %{
          en: ["how many Mondays [are there] until June"],
          de: ["wie viele Montage [gibt es] bis Juni"],
          fr: ["combien de lundis [y a-t-il] jusqu'en juin"],
          it: ["quanti lunedì [ci sono] fino a giugno"],
          es: ["cuántos lunes [hay] hasta junio"],
          ja: {:not_said, "まで has the month in it"}
        },
        tree:
          {:weekdays_between, 1, {:relative, :day, 0},
           {:sub, {:month, :nearest, 6}, {:quantity, 1, "day"}}}
      },
      %{
        name: :weekdays_from_to,
        means: "how many of a weekday there are between two dates",
        slots: [],
        said: %{
          en: ["how many Mondays (from June 1, 2027 to|between June 1, 2027 and) August 31, 2027"],
          de: [
            "wie viele Montage (vom 1. Juni 2027 bis|zwischen 1. Juni 2027 und) 31. August 2027"
          ],
          fr: [
            "combien de lundis (du 1er juin 2027 au|entre le 1er juin 2027 et le) 31 août 2027"
          ],
          it: ["quanti lunedì (dal 1 giugno 2027 al|tra il 1 giugno 2027 e il) 31 agosto 2027"],
          es: [
            "cuántos lunes (del 1 de junio de 2027 al|entre el 1 de junio de 2027 y el) 31 de agosto de 2027"
          ],
          ja: ["2027年6月1日から2027年8月31日まで月曜日は何回"]
        },
        tree: {:weekdays_between, 1, {:date, 2027, 6, 1}, {:date, 2027, 8, 31}}
      },
      %{
        name: :weekdays_left,
        means: "how many of a weekday are left in a year, with today",
        slots: [],
        said: %{
          en: ["how many Mondays [are] left (this year|in the year)"],
          de: ["wie viele Montage noch dieses Jahr"],
          fr: ["combien de lundis reste-t-il cette année"],
          it: ["quanti lunedì restano quest'anno"],
          es: ["cuántos lunes quedan este año"],
          ja: ["今年の残りの月曜日の数"]
        },
        tree: {:weekdays_between, 1, {:relative, :day, 0}, {:relative, :year, 0}}
      },
      %{
        name: :weekends_in,
        means: "how many weekends a period has, each counted by its first day",
        slots: [period: {:choice, [:month, :this_year]}],
        said: %{
          en: [
            {[period: :month], ["(how many|number of) weekends [are there] in June 2027"]},
            {[period: :this_year], ["how many weekends this year"]}
          ],
          de: [
            {[period: :month], ["(wie viele|Anzahl der) Wochenenden [gibt es] im Juni 2027"]},
            {[period: :this_year], ["wie viele Wochenenden dieses Jahr"]}
          ],
          fr: [
            {[period: :month], ["(combien|nombre) de week-ends [y a-t-il] en juin 2027"]},
            {[period: :this_year], ["combien de week-ends cette année"]}
          ],
          it: [
            {[period: :month],
             ["(quanti|numero di) (fine settimana|weekend) [ci sono] a giugno 2027"]},
            {[period: :this_year], ["quanti (fine settimana|weekend) ci sono quest'anno"]}
          ],
          es: [
            {[period: :month], ["(cuántos|número de) fines de semana [hay] en junio de 2027"]},
            {[period: :this_year], ["cuántos fines de semana hay este año"]}
          ],
          ja: [
            {[period: :month], ["2027年6月(に週末は何回|の週末の数)"]},
            {[period: :this_year], ["今年の週末の数"]}
          ]
        },
        tree: [
          {[period: :month], {:weekdays_between, 6, {:month, 2027, 6}, {:month, 2027, 6}}},
          {[period: :this_year],
           {:weekdays_between, 6, {:relative, :year, 0}, {:relative, :year, 0}}}
        ]
      }
    ]
  end

  defp workdays do
    [
      %{
        name: :workdays_in_period,
        means: "how many working days a period has",
        slots: [period: {:choice, [:quarter, :half, :this_month, :next_week]}],
        said: %{
          en: [
            {[period: :quarter], ["[how many] workdays in Q2 2027"]},
            {[period: :half], ["workdays in the first half of 2027"]},
            {[period: :this_month], ["[how many] working days this month"]},
            {[period: :next_week], ["workdays next week"]}
          ],
          de: [
            {[period: :quarter], ["[wie viele] Arbeitstage im Q2 2027"]},
            {[period: :half], ["Arbeitstage im ersten Halbjahr 2027"]},
            {[period: :this_month], ["[wie viele] Arbeitstage diesen Monat"]},
            {[period: :next_week], ["Arbeitstage nächste Woche"]}
          ],
          fr: [
            {[period: :quarter], ["[combien de] jours ouvrés au T2 2027"]},
            {[period: :half], ["jours ouvrés au premier semestre 2027"]},
            {[period: :this_month], ["[combien de] jours ouvrés ce mois[-ci]"]},
            {[period: :next_week], ["jours ouvrés la semaine prochaine"]}
          ],
          it: [
            {[period: :quarter], ["[quanti] giorni lavorativi nel T2 2027"]},
            {[period: :half], ["giorni lavorativi nel primo semestre del 2027"]},
            {[period: :this_month], ["[quanti] giorni lavorativi questo mese"]},
            {[period: :next_week], ["giorni lavorativi la prossima settimana"]}
          ],
          es: [
            {[period: :quarter], ["[cuántos] días laborables en el T2 2027"]},
            {[period: :half], ["días laborables en el primer semestre de 2027"]},
            {[period: :this_month], ["[cuántos] días laborables este mes"]},
            {[period: :next_week], ["días laborables la próxima semana"]}
          ],
          ja: [
            {[period: :quarter], ["Q2 2027の営業日[数]"]},
            {[period: :half], ["2027年上半期の営業日[数]"]},
            {[period: :this_month], ["今月の営業日[数]"]},
            {[period: :next_week], ["来週の営業日[数]"]}
          ]
        },
        tree: [
          {[period: :quarter], {:workdays_between, {:quarter, 2027, 2}, {:quarter, 2027, 2}}},
          {[period: :half], {:workdays_between, {:half, 2027, 1}, {:half, 2027, 1}}},
          {[period: :this_month],
           {:workdays_between, {:relative, :month, 0}, {:relative, :month, 0}}},
          {[period: :next_week],
           {:workdays_between, {:relative, :week, 1}, {:relative, :week, 1}}}
        ]
      },
      %{
        name: :workdays_until_period,
        means: "how many working days there are, with today, before a period begins or ends",
        slots: [end: {:choice, [:month, :end_of_month]}],
        said: %{
          en: [
            {[end: :month], ["[how many] workdays until June"]},
            {[end: :end_of_month], ["[how many] working days until the end of the month"]}
          ],
          de: [
            {[end: :month], ["[wie viele] Arbeitstage bis Juni"]},
            {[end: :end_of_month],
             ["[wie viele] Arbeitstage bis (Monatsende|zum Ende des Monats)"]}
          ],
          fr: [
            {[end: :month], ["[combien de] jours ouvrés jusqu'en juin"]},
            {[end: :end_of_month], ["[combien de] jours ouvrés jusqu'à la fin du mois"]}
          ],
          it: [
            {[end: :month], ["[quanti] giorni lavorativi fino a giugno"]},
            {[end: :end_of_month],
             ["[quanti] giorni lavorativi fino (a fine mese|alla fine del mese)"]}
          ],
          es: [
            {[end: :month], ["[cuántos] días laborables hasta junio"]},
            {[end: :end_of_month],
             ["[cuántos] días laborables hasta (fin de mes|el final del mes)"]}
          ],
          ja: [
            {[end: :month], {:not_said, "まで has the month in it"}},
            {[end: :end_of_month], ["月末まで何営業日", "月末までの営業日[数]"]}
          ]
        },
        tree: [
          {[end: :month],
           {:workdays_between, {:relative, :day, 0},
            {:sub, {:month, :nearest, 6}, {:quantity, 1, "day"}}}},
          {[end: :end_of_month],
           {:workdays_between, {:relative, :day, 0}, {:nth, -1, :day, {:relative, :month, 0}}}}
        ]
      },
      %{
        name: :workdays_left,
        means: "how many working days are left in a month, with today",
        slots: [],
        said: %{
          en: ["[how many] workdays [are] left this month", "workdays left in the month"],
          de: ["[wie viele] Arbeitstage noch diesen Monat"],
          fr: ["jours ouvrés restants ce mois[-ci]", "combien de jours ouvrés reste-t-il ce mois"],
          it: ["quanti giorni lavorativi restano questo mese"],
          es: ["cuántos días laborables quedan este mes"],
          ja: ["今月の残りの営業日[数]"]
        },
        tree: {:workdays_between, {:relative, :day, 0}, {:relative, :month, 0}}
      }
    ]
  end

  defp remaining do
    [
      %{
        name: :days_left,
        means: "how many days there are to the last of a period",
        slots: [period: {:choice, [:month, :year]}],
        said: %{
          en: [
            {[period: :month], ["[how many] days [are] left (this month|in the month)"]},
            {[period: :year], ["[how many] days [are] left (this year|in the year)"]}
          ],
          de: [
            {[period: :month],
             ["wie viele Tage noch diesen Monat", "Tage übrig in diesem Monat"]},
            {[period: :year], ["wie viele Tage noch dieses Jahr", "Tage übrig in diesem Jahr"]}
          ],
          fr: [
            {[period: :month], ["combien de jours reste-t-il ce mois", "jours restants ce mois"]},
            {[period: :year],
             ["combien de jours reste-t-il cette année", "jours restants cette année"]}
          ],
          it: [
            {[period: :month],
             ["quanti giorni (restano|mancano) questo mese", "giorni rimanenti questo mese"]},
            {[period: :year], ["quanti giorni restano quest'anno", "giorni rimanenti quest'anno"]}
          ],
          es: [
            {[period: :month], ["cuántos días quedan este mes", "días que quedan este mes"]},
            {[period: :year], ["cuántos días quedan este año", "días restantes este año"]}
          ],
          ja: [
            {[period: :month], ["今月(はあと何日|の残り日数)"]},
            {[period: :year], ["今年(はあと何日|の残り日数)"]}
          ]
        },
        tree: [
          {[period: :month], {:until, "day", {:nth, -1, :day, {:relative, :month, 0}}}},
          {[period: :year], {:until, "day", {:nth, -1, :day, {:relative, :year, 0}}}}
        ]
      },
      %{
        name: :hours_left,
        means: "how many hours there are before a day is over",
        slots: [],
        said: %{
          en: ["[how many] hours [are] left today"],
          de: ["wie viele Stunden noch heute", "Stunden übrig heute"],
          fr: ["combien d'heures reste-t-il aujourd'hui", "heures restantes aujourd'hui"],
          it: ["quante ore restano oggi"],
          es: ["cuántas horas quedan hoy"],
          ja: ["今日(はあと何時間|の残り時間)"]
        },
        tree: {:until, "hour", {:relative, :day, 1}}
      },
      %{
        name: :days_left_until,
        means: "how many days are left before a day",
        slots: [],
        said: %{
          en: ["[how many] days [are] left until June 5"],
          de: ["wie viele Tage noch bis [zum] 5. Juni"],
          fr: ["(combien de jours reste-t-il|jours restants) jusqu'au 5 juin"],
          it: ["(quanti giorni restano|giorni che restano) fino al 5 giugno"],
          es: ["(cuántos días quedan|días que quedan) hasta el 5 de junio"],
          ja: ["6月5日まであと何日"]
        },
        tree: {:until, "day", {:date, :nearest, 6, 5}}
      },
      %{
        name: :number_of_units,
        means: "how many days or weeks a period has",
        slots: [period: {:choice, [:month, :year]}],
        said: %{
          en: [
            {[period: :month], ["number of days in June"]},
            {[period: :year], ["number of days in 2028"]}
          ],
          de: [
            {[period: :month], ["Anzahl der Tage im Juni"]},
            {[period: :year], ["Anzahl der Tage in 2028"]}
          ],
          fr: [
            {[period: :month], ["nombre de jours en juin"]},
            {[period: :year], ["nombre de jours en 2028"]}
          ],
          it: [
            {[period: :month], ["numero di giorni (a|in) giugno"]},
            {[period: :year], ["numero di giorni nel 2028"]}
          ],
          es: [
            {[period: :month], ["número de días en junio"]},
            {[period: :year], ["número de días en 2028"]}
          ],
          ja: [
            {[period: :month], ["6月の日数"]},
            {[period: :year], ["2028年の日数"]}
          ]
        },
        tree: [
          {[period: :month], {:convert, {:month, :nearest, 6}, {:unit, "day"}}},
          {[period: :year], {:convert, {:year, 2028}, {:unit, "day"}}}
        ]
      }
    ]
  end
end
