defmodule Reckon.Grammar.RepeatTimes do
  @moduledoc """
  The rules for when in a day something comes round, and for the days it leaves out.

  """

  @monday {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], []}

  @doc false
  def rules do
    List.flatten([times(), clocks(), parts(), hourly(), places(), ranges(), years()])
  end

  defp monday(bounds) do
    put_elem(@monday, 3, bounds)
  end

  defp times do
    [
      %{
        name: :every_weekday_at_two_times,
        means: "a weekday of every week at two times, each of which is one of it",
        slots: [day: {:weekday, [1, 5]}],
        said: %{
          en: ["every {day} at (9am and 5pm|9 and 5pm|9am & 5pm)"],
          de: ["jeden {day} um 9 [Uhr ]und [um ]17 Uhr"],
          fr: ["chaque {day} à 9h et [à ]17h"],
          it: ["ogni {day} alle 9:00 e [al]le 17:00"],
          es: ["cada {day} a las 9:00 y [a ]las 17:00"],
          ja: ["毎週{day}[の](午前9時と午後5時|9時と17時)"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, {:slot, :day}}]],
           [at: [{:time, 9, 0, 0}, {:time, 17, 0, 0}]]}
      },
      %{
        name: :every_day_at_three_times,
        means: "every day at three times",
        slots: [],
        said: %{
          en: ["every day at (9am, 1pm and 5pm|9, 1 and 5pm)"],
          de: ["jeden Tag um 9, 13 und 17 Uhr"],
          fr: ["chaque jour à 9h, 13h et 17h"],
          it: ["ogni giorno alle 9:00, 13:00 e 17:00"],
          es: ["cada día a las 9:00, 13:00 y 17:00"],
          ja: ["毎日9時、13時と17時"]
        },
        tree:
          {:repeat, {1, "day"}, [],
           [at: [{:time, 9, 0, 0}, {:time, 13, 0, 0}, {:time, 17, 0, 0}]]}
      },
      %{
        name: :every_weekday_during_two,
        means: "a weekday of every week with hours before and after a break",
        slots: [],
        said: %{
          en: ["every Monday from 9am to 12pm and [from ]2pm to 5pm"],
          de: ["jeden Montag [von ]9 bis 12 und [von ]14 bis 17 Uhr"],
          fr: ["chaque lundi de 9h à 12h et de 14h à 17h"],
          it: ["ogni lunedì dalle 9:00 alle 12:00 e dalle 14:00 alle 17:00"],
          es: ["cada lunes de 9:00 a 12:00 y de 14:00 a 17:00"],
          ja: ["毎週月曜日9時から12時と14時から17時"]
        },
        tree:
          monday(
            during: [
              {{:time, 9, 0, 0}, {:time, 12, 0, 0}},
              {{:time, 14, 0, 0}, {:time, 17, 0, 0}}
            ]
          )
      },
      %{
        name: :so_many_weekdays_at_two_times,
        means: "so many of a repeat that comes at two times, which counts each",
        slots: [],
        said: %{
          en: ["every Monday at 9am and 5pm 3 times"],
          de: ["jeden Montag um 9 und 17 Uhr dreimal"],
          fr: ["chaque lundi à 9h et 17h 3 fois"],
          it: ["ogni lunedì alle 9:00 e alle 17:00 3 volte"],
          es: ["cada lunes a las 9:00 y las 17:00 3 veces"],
          ja: ["毎週月曜日9時と17時3回"]
        },
        tree: monday(times: 3, at: [{:time, 9, 0, 0}, {:time, 17, 0, 0}])
      }
    ]
  end

  defp clocks do
    [
      %{
        name: :every_weekday_at_in_a_place,
        means: "a weekday of every week at a time on the clock of a place, whose days they are",
        slots: [day: {:weekday, [1, 5]}],
        said: %{
          en: [
            "every {day} at 6pm [in] Sydney",
            "every {day} at 6pm Sydney time",
            "every {day} in Sydney at 6pm"
          ],
          de: ["jeden {day} um 18 Uhr [in] Sydney"],
          fr: ["chaque {day} à 18h [à] Sydney", "chaque {day} à 18h heure de Sydney"],
          it: ["ogni {day} alle 18:00 [a] Sydney"],
          es: ["cada {day} a las 18:00 [en] Sydney"],
          ja: ["毎週{day}シドニー時間午後6時", "シドニーの毎週{day}午後6時"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, {:slot, :day}}]],
           [at: {:time, 18, 0, 0}, zone: "Australia/Sydney"]}
      },
      %{
        name: :every_day_during_in_a_place,
        means: "every day from one time to another on the clock of a place",
        slots: [],
        said: %{
          en: ["every day from 9am to 5pm [in] Honolulu"],
          de: ["jeden Tag von 9 bis 17 Uhr [in] Honolulu"],
          fr: ["chaque jour de 9h à 17h [à] Honolulu"],
          it: ["ogni giorno dalle 9:00 alle 17:00 [a] Honolulu"],
          es: ["cada día de 9:00 a 17:00 [en] Honolulu"],
          ja: ["毎日ホノルル時間9時から17時"]
        },
        tree:
          {:repeat, {1, "day"}, [],
           [during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}, zone: "Pacific/Honolulu"]}
      }
    ]
  end

  defp parts do
    [
      %{
        name: :every_weekday_in_a_part,
        means: "a part of a weekday of every week, whose hours are those of the language",
        slots: [day: {:weekday, [1, 5]}, part: {:choice, [:morning, :evening]}],
        said: %{
          en: [
            {[part: :morning], ["every {day} morning", "every {day} in the morning"]},
            {[part: :evening], ["every {day} evening", "{day} evenings"]}
          ],
          de: [
            {[part: :morning], ["jeden {day} (morgens|Morgen)"]},
            {[part: :evening], ["jeden {day} abends", "jeden {day}abend"]}
          ],
          fr: [
            {[part: :morning], ["chaque {day} matin", "tous les {day.many} matin"]},
            {[part: :evening], ["chaque {day} soir", "tous les {day.many} soir"]}
          ],
          it: [
            {[part: :morning], ["ogni {day} mattina", "{day.many} mattina"]},
            {[part: :evening], ["ogni {day} sera"]}
          ],
          es: [
            {[part: :morning],
             ["cada {day} por la mañana", "todos los {day.many} por la mañana"]},
            {[part: :evening], {:not_said, "Spanish has no evening between `tarde` and `noche`"}}
          ],
          ja: [
            {[part: :morning], ["毎週{day}[の]朝"]},
            {[part: :evening], ["毎週{day}[の]夕方"]}
          ]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, {:slot, :day}}]],
           [part: {:hours, {:slot, :part}}]}
      },
      %{
        name: :every_weekday_at_night,
        means: "the night of a weekday of every week, which ends on the next day",
        slots: [],
        said: %{
          en: ["every Friday (night|at night)"],
          de: ["jeden Freitag nachts"],
          fr: ["chaque vendredi (nuit|dans la nuit)"],
          it: ["ogni venerdì notte"],
          es: ["cada viernes por la noche"],
          ja: ["毎週金曜日[の]夜"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 5}]], [part: {:hours, :night}]}
      },
      %{
        name: :every_afternoon,
        means: "the afternoon of every day",
        slots: [],
        said: %{
          en: ["(every|each) afternoon"],
          de: ["jeden Nachmittag"],
          fr: ["(chaque|tous les) après-midi"],
          it: ["(ogni pomeriggio|tutti i pomeriggi)"],
          es: ["(cada tarde|todas las tardes)"],
          ja: {:not_said, "`毎昼` is not a word, and `昼` is the middle of the day"}
        },
        tree: {:repeat, {1, "day"}, [], [part: {:hours, :afternoon}]}
      },
      %{
        name: :every_evening_at,
        means: "an hour of the evening of every day, which is after noon",
        slots: [],
        said: %{
          en: ["every evening at (7|7pm)", "every night at 7"],
          de: ["jeden Abend um (7|19) Uhr"],
          fr: ["(chaque soir|tous les soirs) à (7h|19h)"],
          it: ["(ogni sera|tutte le sere) alle (7|19:00)"],
          es: ["(cada noche|todas las noches) a las (7|19:00)"],
          ja: ["毎晩7時"]
        },
        tree: {:repeat, {1, "day"}, [], [at: {:time, 19, 0, 0}]}
      },
      %{
        name: :every_morning_at,
        means: "an hour of the morning of every day, as an hour with no part of the day is",
        slots: [],
        said: %{
          en: ["every morning at (7|7am)", "daily at 7"],
          de: ["jeden Morgen um 7[ Uhr]", "täglich um 7"],
          fr: ["(chaque matin|tous les matins) à 7h"],
          it: ["(ogni mattina|tutte le mattine) alle 7[:00]"],
          es: ["cada mañana a las 7[:00]", "a diario a las 7"],
          ja: ["毎朝7時"]
        },
        tree: {:repeat, {1, "day"}, [], [at: {:time, 7, 0, 0}]}
      }
    ]
  end

  defp hourly do
    [
      %{
        name: :every_hour,
        means: "a moment every hour, the first of them now",
        slots: [],
        said: %{
          en: ["(every|each) hour", "hourly"],
          de: ["jede Stunde", "stündlich"],
          fr: ["chaque heure", "toutes les heures"],
          it: ["ogni ora"],
          es: ["cada hora"],
          ja: ["毎時[間]", "1時間ごと"]
        },
        tree: {:repeat, {1, "hour"}, [], []}
      },
      %{
        name: :every_so_many_hours,
        means: "a moment every so many hours or minutes",
        slots: [],
        said: %{
          en: ["every 2 hours"],
          de: ["alle 2 Stunden"],
          fr: ["toutes les 2 heures"],
          it: ["ogni 2 ore"],
          es: ["cada 2 horas"],
          ja: ["2時間(ごと|おき)"]
        },
        tree: {:repeat, {2, "hour"}, [], []}
      },
      %{
        name: :every_half_hour,
        means: "a moment every half hour, which is every thirty minutes",
        slots: [],
        said: %{
          en: ["every (half hour|half an hour|30 minutes)"],
          de: ["jede halbe Stunde", "alle 30 Minuten"],
          fr: ["toutes les (demi-heures|30 minutes)"],
          it: ["ogni (mezz'ora|30 minuti)"],
          es: ["cada (media hora|30 minutos)"],
          ja: ["30分(ごと|おき)"]
        },
        tree: {:repeat, {30, "minute"}, [], []}
      },
      %{
        name: :every_so_many_hours_during,
        means: "the moments of every so many hours from one time of each day to another",
        slots: [],
        said: %{
          en: ["every 2 hours (from 9am to 5pm|between 9am and 5pm)"],
          de: ["alle 2 Stunden von 9 bis 17 Uhr"],
          fr: ["toutes les 2 heures de 9h à 17h"],
          it: ["ogni 2 ore dalle 9:00 alle 17:00"],
          es: ["cada 2 horas de 9:00 a 17:00"],
          ja: ["2時間ごと9時から17時[まで]"]
        },
        tree: {:repeat, {2, "hour"}, [], [during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}]}
      },
      %{
        name: :every_so_many_hours_in_a_place,
        means: "the moments of every so many hours of each day on the clock of a place",
        slots: [],
        said: %{
          en: ["every 2 hours from 9am to 5pm [in] Sydney"],
          de: ["alle 2 Stunden von 9 bis 17 Uhr [in] Sydney"],
          fr: ["toutes les 2 heures de 9h à 17h [à] Sydney"],
          it: ["ogni 2 ore dalle 9:00 alle 17:00 [a] Sydney"],
          es: ["cada 2 horas de 9:00 a 17:00 [en] Sydney"],
          ja: ["2時間ごとシドニー時間9時から17時[まで]"]
        },
        tree:
          {:repeat, {2, "hour"}, [],
           [during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}, zone: "Australia/Sydney"]}
      },
      %{
        name: :every_hour_from,
        means: "a moment every hour, counted from a time today and still to come",
        slots: [],
        said: %{
          en: ["every hour (from|starting at) 9am"],
          de: ["jede Stunde ab 9 Uhr"],
          fr: ["toutes les heures à partir de 9h"],
          it: ["ogni ora (dalle|a partire dalle) 9:00"],
          es: ["cada hora (desde|a partir de) las 9:00"],
          ja: ["1時間ごと9時から"]
        },
        tree: {:repeat, {1, "hour"}, [], [from: {:time, 9, 0, 0}]}
      },
      %{
        name: :every_hour_until,
        means: "a moment every hour until a time today, which may be one of them",
        slots: [],
        said: %{
          en: ["every hour until 11:30pm"],
          de: ["jede Stunde bis 23:30 Uhr"],
          fr: ["toutes les heures jusqu'à 23h30"],
          it: ["ogni ora fino alle 23:30"],
          es: ["cada hora hasta las 23:30"],
          ja: ["1時間ごと23:30まで"]
        },
        tree: {:repeat, {1, "hour"}, [], [until: {:time, 23, 30, 0}]}
      },
      %{
        name: :so_many_hours_for,
        means: "a moment every so many hours for a length of time",
        slots: [],
        said: %{
          en: ["every 2 hours for 3 days"],
          de: ["alle 2 Stunden für 3 Tage"],
          fr: ["toutes les 2 heures pendant 3 jours"],
          it: ["ogni 2 ore per 3 giorni"],
          es: ["cada 2 horas durante 3 días"],
          ja: ["2時間ごと3日間"]
        },
        tree: {:repeat, {2, "hour"}, [], [for: {3, "day"}]}
      },
      %{
        name: :so_many_hours_counted,
        means: "so many moments, every so many hours",
        slots: [],
        said: %{
          en: ["every 2 hours 4 times"],
          de: ["alle 2 Stunden 4 Mal"],
          fr: ["toutes les 2 heures 4 fois"],
          it: ["ogni 2 ore 4 volte"],
          es: ["cada 2 horas 4 veces"],
          ja: ["2時間ごと4回"]
        },
        tree: {:repeat, {2, "hour"}, [], [times: 4]}
      }
    ]
  end

  defp places do
    [
      %{
        name: :every_weekday_but_a_place,
        means: "a weekday of every week without the first or the last of each month",
        slots: [place: {:choice, [1, -1]}],
        said: %{
          en: [
            {[place: 1], ["every Monday except the first[ Monday][ of the month]"]},
            {[place: -1], ["every Monday except the last[ Monday][ of the month]"]}
          ],
          de: [
            {[place: 1], ["jeden Montag außer dem ersten[ Montag][ im Monat]"]},
            {[place: -1], ["jeden Montag außer dem letzten[ Montag][ des Monats]"]}
          ],
          fr: [
            {[place: 1], ["chaque lundi sauf le premier[ lundi][ du mois]"]},
            {[place: -1], ["chaque lundi sauf le dernier[ lundi][ du mois]"]}
          ],
          it: [
            {[place: 1], ["ogni lunedì tranne il primo[ lunedì][ del mese]"]},
            {[place: -1], ["ogni lunedì tranne l'ultimo[ lunedì][ del mese]"]}
          ],
          es: [
            {[place: 1], ["cada lunes excepto el (primero|primer lunes)[ del mes]"]},
            {[place: -1], ["cada lunes excepto el último[ lunes][ del mes]"]}
          ],
          ja: [
            {[place: 1], ["(最初の|第1)月曜日を除く毎週月曜日"]},
            {[place: -1], ["最後の月曜日を除く毎週月曜日"]}
          ]
        },
        tree: monday(except: [{:weekday, {:slot, :place}, 1}])
      },
      %{
        name: :every_weekday_but_two_places,
        means: "a weekday of every week without two places of each month",
        slots: [],
        said: %{
          en: ["every Monday except the first and third[ Monday]"],
          de: ["jeden Montag außer dem ersten und dritten[ Montag]"],
          fr: ["chaque lundi sauf le premier et le troisième"],
          it: ["ogni lunedì tranne il primo e il terzo"],
          es: ["cada lunes excepto el primero y el tercero"],
          ja: ["第1月曜日と第3月曜日を除く毎週月曜日"]
        },
        tree: monday(except: [{:weekday, 1, 1}, {:weekday, 3, 1}])
      },
      %{
        name: :every_weekday_but_the_first_two,
        means: "a weekday of every week without the first two of each month",
        slots: [],
        said: %{
          en: ["every Monday except the first (two|2)"],
          de: ["jeden Montag außer den ersten zwei"],
          fr: ["chaque lundi sauf les deux premiers"],
          it: ["ogni lunedì tranne i primi due"],
          es: ["cada lunes excepto los dos primeros"],
          ja: ["最初の2回を除く毎週月曜日"]
        },
        tree: monday(except: [{:weekday, 1, 1}, {:weekday, 2, 1}])
      },
      %{
        name: :bounded_weekday_but_a_place,
        means: "a weekday until a date without the first or the last of them all",
        slots: [place: {:choice, [1, -1]}],
        said: %{
          en: [
            {[place: 1], ["every Monday until December 15, 2028 except the first"]},
            {[place: -1], ["every Monday until December 15, 2028 except the last"]}
          ],
          de: [
            {[place: 1], ["jeden Montag bis 15. Dezember 2028 außer dem ersten"]},
            {[place: -1], ["jeden Montag bis 15. Dezember 2028 außer dem letzten"]}
          ],
          fr: [
            {[place: 1], ["chaque lundi jusqu'au 15 décembre 2028 sauf le premier"]},
            {[place: -1], ["chaque lundi jusqu'au 15 décembre 2028 sauf le dernier"]}
          ],
          it: [
            {[place: 1], ["ogni lunedì fino al 15 dicembre 2028 tranne il primo"]},
            {[place: -1], ["ogni lunedì fino al 15 dicembre 2028 tranne l'ultimo"]}
          ],
          es: [
            {[place: 1], ["cada lunes hasta el 15 de diciembre de 2028 excepto el primero"]},
            {[place: -1], ["cada lunes hasta el 15 de diciembre de 2028 excepto el último"]}
          ],
          ja: {:not_said, "said with the weekday, as in the rule every_weekday_but_a_place"}
        },
        tree: monday(until: ~D[2028-12-15], except: [{:place, {:slot, :place}, :all}])
      },
      %{
        name: :every_weekday_but_a_day_of_the_month,
        means: "a weekday of every week without a day of every month",
        slots: [],
        said: %{
          en: ["every Friday except the 13th"],
          de: ["jeden Freitag außer (am|dem) 13."],
          fr: ["chaque vendredi sauf le 13"],
          it: ["ogni venerdì tranne il 13"],
          es: ["cada viernes excepto el 13"],
          ja: ["13日を除く毎週金曜日"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [{nil, 5}]], [except: [{:date, :every, :every, 13}]]}
      },
      %{
        name: :every_day_but_the_last,
        means: "every day but the last of each month",
        slots: [],
        said: %{
          en: ["every day except the last day of the month"],
          de: ["jeden Tag außer dem letzten Tag des Monats"],
          fr: ["chaque jour sauf le dernier jour du mois"],
          it: ["ogni giorno tranne l'ultimo giorno del mese"],
          es: ["cada día excepto el último día del mes"],
          ja: ["最終日を除く毎日"]
        },
        tree: {:repeat, {1, "day"}, [], [except: [{:date, :every, :every, -1}]]}
      }
    ]
  end

  defp ranges do
    [
      %{
        name: :every_weekday_but_a_range,
        means: "a weekday of every week without the days from one of the year to another",
        slots: [],
        said: %{
          en: [
            "every Monday except [from ]June 7 to June 21",
            "every Monday except June 7 to 21",
            "every Monday except between June 7 and June 21"
          ],
          de: [
            "jeden Montag außer vom 7. bis [zum ]21. Juni",
            "jeden Montag außer 7. bis 21. Juni"
          ],
          fr: ["chaque lundi sauf du 7 au 21 juin"],
          it: ["ogni lunedì tranne dal 7 al 21 giugno"],
          es: ["cada lunes excepto del 7 al 21 de junio"],
          ja: ["6月7日から[6月]21日[まで]を除く毎週月曜日"]
        },
        tree: monday(except: [{:through, {:date, :every, 6, 7}, {:date, :every, 6, 21}}])
      },
      %{
        name: :every_weekday_but_over_new_year,
        means: "a weekday of every week without the days from one year into the next",
        slots: [],
        said: %{
          en: ["every Monday except December 20 to January 5"],
          de: ["jeden Montag außer vom 20. Dezember bis 5. Januar"],
          fr: ["chaque lundi sauf du 20 décembre au 5 janvier"],
          it: ["ogni lunedì tranne dal 20 dicembre al 5 gennaio"],
          es: ["cada lunes excepto del 20 de diciembre al 5 de enero"],
          ja: ["12月20日から1月5日を除く毎週月曜日"]
        },
        tree: monday(except: [{:through, {:date, :every, 12, 20}, {:date, :every, 1, 5}}])
      },
      %{
        name: :every_weekday_but_months,
        means: "a weekday of every week without the months from one to another",
        slots: [],
        said: %{
          en: ["every Monday except [from ]June to August"],
          de: ["jeden Montag außer [von ]Juni bis August"],
          fr: ["chaque lundi sauf de juin à août"],
          it: ["ogni lunedì tranne da giugno ad agosto"],
          es: ["cada lunes excepto de junio a agosto"],
          ja: ["6月から8月を除く毎週月曜日"]
        },
        tree: monday(except: [{:through, {:month, :every, 6}, {:month, :every, 8}}])
      },
      %{
        name: :every_weekday_but_a_dated_range,
        means: "a weekday of every week without the days of one year from one to another",
        slots: [],
        said: %{
          en: ["every Monday except June 7 to June 21, 2027"],
          de: ["jeden Montag außer vom 7. Juni bis 21. Juni 2027"],
          fr: ["chaque lundi sauf du 7 juin au 21 juin 2027"],
          it: ["ogni lunedì tranne dal 7 giugno al 21 giugno 2027"],
          es: ["cada lunes excepto del 7 de junio al 21 de junio de 2027"],
          ja: ["2027年6月7日から2027年6月21日を除く毎週月曜日"]
        },
        tree: monday(except: [{:through, {:date, 2027, 6, 7}, {:date, 2027, 6, 21}}])
      },
      %{
        name: :so_many_weekdays_after_a_day_left_out,
        means: "so many of a weekday, the count after the day that is left out",
        slots: [],
        said: %{
          en: ["every Monday except June 7 [and ]3 times"],
          de: ["jeden Montag außer am 7. Juni [und ]3 Mal"],
          fr: ["chaque lundi sauf le 7 juin [et ]3 fois"],
          it: ["ogni lunedì tranne il 7 giugno [e ]3 volte"],
          es: ["cada lunes excepto el 7 de junio [y ]3 veces"],
          ja: ["6月7日を除く毎週月曜日3回"]
        },
        tree: monday(times: 3, except: [{:date, :every, 6, 7}])
      }
    ]
  end

  defp years do
    [
      %{
        name: :every_year_but_one,
        means: "this day of every year but one",
        slots: [],
        said: %{
          en: ["every year except [in ]2028"],
          de: ["jedes Jahr außer 2028"],
          fr: ["chaque année sauf [en ]2028", "tous les ans sauf [en ]2028"],
          it: ["ogni anno tranne (il|nel) 2028"],
          es: ["cada año excepto [en ]2028"],
          ja: ["2028年を除く毎年"]
        },
        tree: {:repeat, {1, "year"}, [], [except: [{:year, 2028}]]}
      },
      %{
        name: :every_date_but_years,
        means: "a day of every year without the years from one to another",
        slots: [],
        said: %{
          en: ["every June 5 except [from ]2028 to 2030"],
          de: ["jeden 5. Juni außer [von ]2028 bis 2030"],
          fr: ["chaque 5 juin sauf de 2028 à 2030"],
          it: ["ogni 5 giugno tranne dal 2028 al 2030"],
          es: ["cada 5 de junio excepto de 2028 a 2030"],
          ja: ["2028年から2030年を除く毎年6月5日"]
        },
        tree:
          {:repeat, {1, "year"}, [days: [5], months: [6]],
           [except: [{:through, {:year, 2028}, {:year, 2030}}]]}
      }
    ]
  end
end
