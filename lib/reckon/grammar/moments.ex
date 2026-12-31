defmodule Reckon.Grammar.Moments do
  @moduledoc """
  The rules for a time on a day beside another, `tomorrow at 9am and 5pm`, for the hours
  from one, `Monday at 9am for 2 hours`, and for a time in each of two places.

  """

  @monday {:at, {:weekday, :coming, 1}, {:time, 9, 0, 0}}
  @friday {:at, {:weekday, :coming, 5}, {:time, 17, 0, 0}}
  @two_hours {:quantity, 2, "hour"}

  @doc false
  def rules do
    List.flatten([times(), hours(), places(), repeats()])
  end

  defp times do
    [
      %{
        name: :two_times_on_a_day,
        means: "two times on one day, each of which is answered",
        slots: [],
        said: %{
          en: ["tomorrow at 9am and [at ]5pm"],
          de: ["morgen um 9 Uhr und [um ]17 Uhr"],
          fr: ["demain à 9h et [à ]17h"],
          it: ["domani alle 9:00 e alle 17:00"],
          es: ["mañana a las 9:00 y a las 17:00"],
          ja: ["明日[の]9時と17時"]
        },
        tree:
          {:together, {:at, {:relative, :day, 1}, {:time, 9, 0, 0}},
           {:at, {:relative, :day, 1}, {:time, 17, 0, 0}}}
      },
      %{
        name: :two_moments,
        means: "two times, each on a day of its own",
        slots: [],
        said: %{
          en: ["Monday at 9am and Friday at 5pm"],
          de: ["Montag um 9 Uhr und Freitag um 17 Uhr"],
          fr: ["lundi à 9h et vendredi à 17h"],
          it: ["lunedì alle 9:00 e venerdì alle 17:00"],
          es: ["lunes a las 9:00 y viernes a las 17:00"],
          ja: ["月曜日の9時と金曜日の17時"]
        },
        tree: {:together, @monday, @friday}
      },
      %{
        name: :hours_until_two_times,
        means: "how many hours until each of two times on one day",
        slots: [],
        said: %{
          en: ["hours until tomorrow at 9am and 5pm"],
          de: ["Stunden bis morgen um 9 Uhr und 17 Uhr"],
          fr: ["heures jusqu'à demain à 9h et 17h"],
          it: ["ore fino a domani alle 9:00 e alle 17:00"],
          es: ["horas hasta mañana a las 9:00 y a las 17:00"],
          ja: ["明日の9時と17時まで何時間"]
        },
        tree:
          {:together, {:until, "hour", {:at, {:relative, :day, 1}, {:time, 9, 0, 0}}},
           {:until, "hour", {:at, {:relative, :day, 1}, {:time, 17, 0, 0}}}}
      }
    ]
  end

  defp hours do
    [
      %{
        name: :hours_from_a_moment,
        means: "the hours from a time on a day, answered with both ends",
        slots: [],
        said: %{
          en: ["Monday at 9am for 2 hours"],
          de: ["Montag um 9 Uhr für 2 Stunden"],
          fr: ["lundi à 9h pendant 2 heures"],
          it: ["lunedì alle 9:00 per 2 ore"],
          es: ["lunes a las 9:00 durante 2 horas"],
          ja: ["月曜日の9時から2時間"]
        },
        tree: {:lasting, @monday, @two_hours}
      },
      %{
        name: :hours_from_a_time,
        means: "the hours or minutes from a time today, answered with both ends",
        slots: [],
        said: %{
          en: ["[meeting at |from ]2pm for 90 minutes"],
          de: ["[Besprechung um |ab ]14 Uhr für 90 Minuten"],
          fr: ["[réunion à |à |à partir de ]14h pendant 90 minutes"],
          it: ["[riunione ](alle|dalle) 14 per 90 minuti"],
          es: ["(reunión a|a|desde) las 14:00 durante 90 minutos"],
          ja: ["[会議 ]14時から90分[間]"]
        },
        tree:
          {:lasting, {:at, {:relative, :day, 0}, {:time, 14, 0, 0}}, {:quantity, 90, "minute"}}
      },
      %{
        name: :moment_to_moment,
        means: "how long it is from a time on one day to a time on another",
        slots: [],
        said: %{
          en: ["[from ]Monday at 9am to Friday at 5pm", "from Monday at 9am until Friday at 5pm"],
          de: ["[von ]Montag um 9 Uhr bis Freitag um 17 Uhr"],
          fr: ["de lundi à 9h (à|jusqu'à) vendredi à 17h"],
          it: [
            "da lunedì alle 9:00 a venerdì alle 17:00",
            "da lunedì alle 9:00 fino a venerdì alle 17:00"
          ],
          es: [
            "de lunes a las 9:00 a viernes a las 17:00",
            "desde lunes a las 9:00 hasta viernes a las 17:00"
          ],
          ja: ["月曜日の9時から金曜日の17時まで"]
        },
        tree: {:span, @monday, @friday}
      },
      %{
        name: :day_until_a_time,
        means: "the time on a day that something goes on until",
        slots: [],
        said: %{
          en: ["tomorrow until 5pm"],
          de: ["morgen bis 17 Uhr"],
          fr: ["demain jusqu'à 17h"],
          it: ["domani fino alle 17:00"],
          es: ["mañana hasta las 17:00"],
          ja: ["明日の17時まで"]
        },
        tree: {:at, {:relative, :day, 1}, {:time, 17, 0, 0}}
      },
      %{
        name: :hours_of_a_day_at_a_rate,
        means: "what the hours from one time of a day to another come to",
        slots: [],
        said: %{
          en: ["Monday 9am to 5pm at €20/hour", "€20/hour Monday 9am to 5pm"],
          de: ["Montag von 9 bis 17 Uhr zu 20 €/Stunde"],
          fr: ["lundi de 9h à 17h à 20 €/heure"],
          it: ["lunedì dalle 9:00 alle 17:00 a 20 €/ora"],
          es: ["lunes de 9:00 a 17:00 a 20 €/hora"],
          ja: ["月曜日の9時から17時まで時給20ユーロ"]
        },
        tree:
          {:at_price, {:span, @monday, {:time, 17, 0, 0}},
           {:div, {:money, :EUR, 20}, {:unit, "hour"}}}
      },
      %{
        name: :hours_from_a_moment_at_a_rate,
        means: "what a length from a time comes to",
        slots: [],
        said: %{
          en: ["Monday at 9am for 8 hours at €20/hour"],
          de: ["Montag um 9 Uhr für 8 Stunden zu 20 €/Stunde"],
          fr: ["lundi à 9h pendant 8 heures à 20 €/heure"],
          it: ["lunedì alle 9:00 per 8 ore a 20 €/ora"],
          es: ["lunes a las 9:00 durante 8 horas a 20 €/hora"],
          ja: {:not_said, "the wage comes first, as a product, `時給20ユーロで8時間`"}
        },
        tree: {:at_price, {:quantity, 8, "hour"}, {:div, {:money, :EUR, 20}, {:unit, "hour"}}}
      }
    ]
  end

  defp places do
    [
      %{
        name: :times_in_two_places,
        means: "a time on the clock of each of two places",
        slots: [],
        said: %{
          en: ["9am in Berlin and 5pm in Tokyo"],
          de: ["9 Uhr in Berlin und 17 Uhr in Tokio"],
          fr: ["9h à Berlin et 17h à Tokyo"],
          it: ["le 9:00 a Berlino e le 17:00 a Tokyo"],
          es: ["las 9:00 en Berlín y las 17:00 en Tokio"],
          ja: ["ベルリンの9時と東京の17時"]
        },
        tree:
          {:together, {:in_zone, {:time, 9, 0, 0}, "Europe/Berlin"},
           {:in_zone, {:time, 17, 0, 0}, "Asia/Tokyo"}}
      },
      %{
        name: :one_time_in_two_places,
        means: "one time on the clock of each of two places",
        slots: [],
        said: %{
          en: ["9am in Berlin and [in ]Tokyo"],
          de: ["9 Uhr in Berlin und [in ]Tokio"],
          fr: ["9h à Berlin et [à ]Tokyo"],
          it: ["le 9:00 a Berlino e [a ]Tokyo"],
          es: ["las 9:00 en Berlín y [en ]Tokio"],
          ja: ["ベルリンと東京の9時"]
        },
        tree:
          {:together, {:in_zone, {:time, 9, 0, 0}, "Europe/Berlin"},
           {:in_zone, {:time, 9, 0, 0}, "Asia/Tokyo"}}
      },
      %{
        name: :now_in_two_places,
        means: "what time it is in each of two places",
        slots: [],
        said: %{
          en: ["time in Berlin and Tokyo", "what time is it in Berlin and Tokyo"],
          de: ["Uhrzeit in Berlin und Tokio", "Wie spät ist es in Berlin und Tokio"],
          fr: ["quelle heure est-il à Berlin et [à ]Tokyo"],
          it: ["ora a Berlino e Tokyo", "che ore sono a Berlino e Tokyo"],
          es: ["hora en Berlín y Tokio"],
          ja: ["ベルリンと東京は今何時"]
        },
        tree:
          {:together, {:convert, :now, {:zone, "Europe/Berlin"}},
           {:convert, :now, {:zone, "Asia/Tokyo"}}}
      },
      %{
        name: :length_to_a_place,
        means: "how long the way to a place takes, which is a length and no time there",
        slots: [],
        said: %{
          en: ["flight of 9 hours to Tokyo", "9 hour flight to Tokyo"],
          de: ["Flug von 9 Stunden nach Tokio"],
          fr: ["trajet de 9 heures à Tokyo"],
          it: ["volo di 9 ore per Tokyo"],
          es: ["vuelo de 9 horas a Tokio"],
          ja: ["東京まで9時間"]
        },
        tree: {:quantity, 9, "hour"}
      }
    ]
  end

  defp repeats do
    [
      %{
        name: :hours_before_every_weekday_at,
        means: "a length before a time on a day that comes round",
        slots: [],
        said: %{
          en: ["3 hours before every Monday at noon"],
          de: ["3 Stunden vor jedem Montag um 12 Uhr mittags"],
          fr: ["3 heures avant chaque lundi à midi"],
          it: ["3 ore prima di ogni lunedì a mezzogiorno"],
          es: ["3 horas antes de cada lunes al mediodía"],
          ja: ["毎週月曜日の正午の3時間前"]
        },
        tree: {:repeat, {1, "week"}, [weekdays: [{nil, 1}]], [at: {:time, 9, 0, 0}]}
      },
      %{
        name: :every_other_weekday_at,
        means: "a weekday of every other week at a time",
        slots: [],
        said: %{
          en: ["every other Wednesday at 9am"],
          de: ["jeden zweiten Mittwoch um 9 Uhr"],
          fr: ["un mercredi sur deux à 9h"],
          it: ["un mercoledì su due alle 9:00"],
          es: ["un miércoles de cada dos a las 9:00"],
          ja: ["隔週水曜日の9時"]
        },
        tree: {:repeat, {2, "week"}, [weekdays: [{nil, 3}]], [at: {:time, 9, 0, 0}]}
      },
      %{
        name: :every_weekday_in_two_places,
        means: "a day that comes round with a time in each of two places",
        slots: [],
        said: %{
          en: ["every Monday at 9am in Berlin and 5pm in Tokyo"],
          de: ["jeden Montag um 9 Uhr in Berlin und [um ]17 Uhr in Tokio"],
          fr: ["chaque lundi à 9h à Berlin et [à ]17h à Tokyo"],
          it: ["ogni lunedì alle 9:00 a Berlino e alle 17:00 a Tokyo"],
          es: ["cada lunes a las 9:00 en Berlín y a las 17:00 en Tokio"],
          ja: ["毎週月曜日のベルリンの9時と東京の17時"]
        },
        tree:
          {:together,
           {:repeat, {1, "week"}, [weekdays: [{nil, 1}]],
            [at: {:time, 9, 0, 0}, zone: "Europe/Berlin"]},
           {:repeat, {1, "week"}, [weekdays: [{nil, 1}]],
            [at: {:time, 17, 0, 0}, zone: "Asia/Tokyo"]}}
      }
    ]
  end
end
