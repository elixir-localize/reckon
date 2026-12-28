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
          es: ["lunes a las 9:00 durante 2 horas"],
          ja: ["月曜日の9時から2時間"]
        },
        tree: {:lasting, @monday, @two_hours}
      },
      %{
        name: :moment_to_moment,
        means: "how long it is from a time on one day to a time on another",
        slots: [],
        said: %{
          en: ["[from ]Monday at 9am to Friday at 5pm", "from Monday at 9am until Friday at 5pm"],
          de: ["[von ]Montag um 9 Uhr bis Freitag um 17 Uhr"],
          fr: ["de lundi à 9h (à|jusqu'à) vendredi à 17h"],
          es: [
            "de lunes a las 9:00 a viernes a las 17:00",
            "desde lunes a las 9:00 hasta viernes a las 17:00"
          ],
          ja: ["月曜日の9時から金曜日の17時まで"]
        },
        tree: {:span, @monday, @friday}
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
          es: ["las 9:00 en Berlín y las 17:00 en Tokio"],
          ja: ["ベルリンの9時と東京の17時"]
        },
        tree:
          {:together, {:in_zone, {:time, 9, 0, 0}, "Europe/Berlin"},
           {:in_zone, {:time, 17, 0, 0}, "Asia/Tokyo"}}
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
          es: ["un miércoles de cada dos a las 9:00"],
          ja: ["隔週水曜日の9時"]
        },
        tree: {:repeat, {2, "week"}, [weekdays: [{nil, 3}]], [at: {:time, 9, 0, 0}]}
      }
    ]
  end
end
