defmodule Reckon.Grammar.RepeatEnds do
  @moduledoc """
  The rules for a repeat that is said as a meeting or as the days of a week, and for one that
  says first when it ends.

  """

  @workweek [weekdays: [{nil, 1}, {nil, 2}, {nil, 3}, {nil, 4}, {nil, 5}]]
  @workdays @workweek ++ [position: [-1]]
  @nine_to_five {{:time, 9, 0, 0}, {:time, 17, 0, 0}}

  @doc false
  def rules do
    List.flatten([weeks(), ends_first(), meetings(), days_of_a_month(), working_days()])
  end

  defp weekly(which, bounds) do
    {:repeat, {1, "week"}, which, bounds}
  end

  defp monthly(which, bounds) do
    {:repeat, {1, "month"}, which, bounds}
  end

  defp weeks do
    [
      %{
        name: :workweek_until,
        means: "the days from one weekday to another in every week, until a date",
        slots: [date: {:date, [{2028, 12, 15}]}],
        said: %{
          en: ["Monday to Friday until {date.main}"],
          de: ["[von ]Montag bis Freitag bis [zum ]{date.main}"],
          fr: ["du lundi au vendredi jusqu'au {date.main}"],
          it: ["dal lunedì al venerdì fino {date.al}"],
          es: ["de lunes a viernes hasta el {date.main}"],
          ja: ["{date.main}まで月曜日から金曜日"]
        },
        tree: weekly(@workweek, until: ~D[2028-12-15])
      },
      %{
        name: :workweek_with_hours_until,
        means: "the hours of the days from one weekday to another in every week, until a date",
        slots: [date: {:date, [{2028, 12, 15}]}],
        said: %{
          en: ["until {date.main}, Monday to Friday 9 to 5"],
          de: ["bis [zum ]{date.main}, Montag bis Freitag [von ]9 bis 17 Uhr"],
          fr: ["jusqu'au {date.main}, du lundi au vendredi de 9h à 17h"],
          it: ["fino {date.al}, dal lunedì al venerdì dalle 9 alle 17"],
          es: ["hasta el {date.main}, de lunes a viernes de 9:00 a 17:00"],
          ja: ["{date.main}まで月曜日から金曜日9時から17時"]
        },
        tree: weekly(@workweek, until: ~D[2028-12-15], during: @nine_to_five)
      }
    ]
  end

  defp ends_first do
    [
      %{
        name: :closed_until,
        means: "a weekday of every week that something is closed on, until a date said first",
        slots: [date: {:date, [{2028, 12, 15}]}],
        said: %{
          en: ["until {date.main}, closed Mondays"],
          de: ["bis [zum ]{date.main}, montags geschlossen"],
          fr: ["jusqu'au {date.main}, fermé le lundi"],
          it: ["fino {date.al}, chiuso il lunedì"],
          es: ["hasta el {date.main}, cerrado los lunes"],
          ja: ["{date.main}まで月曜定休"]
        },
        tree: weekly([weekdays: [{nil, 1}]], until: ~D[2028-12-15])
      },
      %{
        name: :closed_from,
        means: "a weekday of every week that something is closed on, from a date said first",
        slots: [date: {:date, [{2028, 12, 15}]}],
        said: %{
          en: ["from {date.main}, closed Mondays"],
          de: ["ab [dem ]{date.main}, montags geschlossen"],
          fr: ["à partir du {date.main}, fermé le lundi"],
          it: ["{date.dal}, chiuso il lunedì"],
          es: ["(desde el|a partir del) {date.main}, cerrado los lunes"],
          ja: ["{date.main}から月曜定休"]
        },
        tree: weekly([weekdays: [{nil, 1}]], from: ~D[2028-12-15])
      }
    ]
  end

  defp meetings do
    [
      %{
        name: :weekly_meeting,
        means: "a weekday of every week that a meeting is on",
        slots: [day: {:weekday, [1, 4]}],
        said: %{
          en: ["weekly meeting on {day}"],
          de: ["wöchentliche Besprechung am {day}"],
          fr: ["réunion hebdomadaire le {day}"],
          it: ["riunione settimanale il {day}"],
          es: ["reunión semanal el {day}"],
          ja: ["毎週{day}の会議"]
        },
        tree: weekly([weekdays: [{nil, {:slot, :day}}]], [])
      },
      %{
        name: :weekly_meeting_at_a_time,
        means: "a time of a weekday of every week that a meeting is at",
        slots: [day: {:weekday, [1, 4]}],
        said: %{
          en: ["weekly meeting on {day} at 9am"],
          de: ["wöchentliche Besprechung am {day} um 9 Uhr"],
          fr: ["réunion hebdomadaire le {day} à 9h"],
          it: ["riunione settimanale il {day} alle 9"],
          es: ["reunión semanal el {day} a las 9:00"],
          ja: ["毎週{day}9時の会議"]
        },
        tree: weekly([weekdays: [{nil, {:slot, :day}}]], at: {:time, 9, 0, 0})
      },
      %{
        name: :monthly_meeting_until,
        means: "the last of a weekday in every month that a meeting is on, until a date",
        slots: [date: {:date, [{2028, 12, 15}]}],
        said: %{
          en: ["monthly meeting on the last Friday until {date.main}"],
          de: ["monatliches Treffen am letzten Freitag bis [zum ]{date.main}"],
          fr: ["réunion mensuelle le dernier vendredi jusqu'au {date.main}"],
          it: ["riunione mensile l'ultimo venerdì fino {date.al}"],
          es: ["reunión mensual el último viernes hasta el {date.main}"],
          ja: ["{date.main}まで毎月最終金曜日の会議"]
        },
        tree: monthly([weekdays: [{-1, 5}]], until: ~D[2028-12-15])
      }
    ]
  end

  defp days_of_a_month do
    [
      %{
        name: :two_days_of_every_month_at,
        means: "a time on two days of every month",
        slots: [],
        said: %{
          en: ["every month on the 5th and [the ]10th at 9am"],
          de: ["jeden Monat am 5. und [am ]10. um 9 Uhr"],
          fr: ["chaque mois le 5 et le 10 à 9h"],
          it: ["ogni mese il 5 e il 10 alle 9"],
          es: ["cada mes el 5 y el 10 a las 9:00"],
          ja: ["毎月5日と10日の9時"]
        },
        tree: monthly([days: [5, 10]], at: {:time, 9, 0, 0})
      },
      %{
        name: :days_of_every_month_at,
        means: "a time on each of the days from one to another in every month",
        slots: [],
        said: %{
          en: ["every month from the 5th to the 10th at 9am"],
          de: ["jeden Monat vom 5. bis [zum ]10. um 9 Uhr"],
          fr: ["chaque mois du 5 au 10 à 9h"],
          it: ["ogni mese dal 5 al 10 alle 9"],
          es: ["cada mes del 5 al 10 a las 9:00"],
          ja: ["毎月5日から10日まで9時"]
        },
        tree: monthly([days: [5, 6, 7, 8, 9, 10]], at: {:time, 9, 0, 0})
      }
    ]
  end

  defp working_days do
    [
      %{
        name: :last_working_day_so_many_times,
        means: "the last working day of so many months",
        slots: [],
        said: %{
          en: ["last working day of the month 3 times"],
          de: ["letzter Arbeitstag des Monats 3 Mal"],
          fr: ["dernier jour ouvré du mois 3 fois"],
          it: ["ultimo giorno lavorativo del mese 3 volte"],
          es: ["último día laborable del mes 3 veces"],
          ja: ["月の最終営業日を3回"]
        },
        tree: monthly(@workdays, times: 3)
      },
      %{
        name: :evening_hours_until,
        means: "the hours of every evening until a date",
        slots: [date: {:date, [{2028, 12, 15}]}],
        said: %{
          en: ["every evening 7-9 until {date.main}"],
          de: ["jeden Abend 19-21 Uhr bis [zum ]{date.main}"],
          fr: ["tous les soirs de 19h à 21h jusqu'au {date.main}"],
          it: ["ogni sera dalle 19 alle 21 fino {date.al}"],
          es: ["cada noche de 19:00 a 21:00 hasta el {date.main}"],
          ja: ["{date.main}まで毎晩19時から21時"]
        },
        tree:
          {:repeat, {1, "day"}, [],
           [until: ~D[2028-12-15], during: {{:time, 19, 0, 0}, {:time, 21, 0, 0}}]}
      }
    ]
  end
end
