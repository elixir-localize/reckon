defmodule Reckon.Grammar.World do
  @moduledoc """
  The rules for the clocks of other places, and for the sun and the moon.

  """

  @london_in_tokyo {:convert, {:in_zone, {:time, 15, 0, 0}, "Europe/London"},
                    {:zone, "Asia/Tokyo"}}

  @doc false
  def rules do
    List.flatten([places(), sky()])
  end

  defp places do
    [
      %{
        name: :zone_difference,
        means: "how far apart the clocks of two places are",
        slots: [],
        said: %{
          en: [
            "time difference between London and Tokyo",
            "[how many] hours between London and Tokyo[?]"
          ],
          de: [
            "(Zeitunterschied|Zeitverschiebung) zwischen London und Tokio",
            "wie viele Stunden zwischen London und Tokio"
          ],
          fr: ["décalage [horaire] entre Londres et Tokyo"],
          es: ["diferencia horaria entre Londres y Tokio"],
          ja: ["ロンドンと東京の時差[は何時間][？]"]
        },
        tree: {:zone_difference, "Europe/London", "Asia/Tokyo"}
      },
      %{
        name: :time_there,
        means: "what a time in one place is in another",
        slots: [],
        said: %{
          en: [
            "3pm in London (is what time in|to|in) Tokyo",
            "3pm London [time] (in|to) Tokyo",
            "what time is it in Tokyo when it's 3pm in London[?]",
            "when it's 3pm in London, what time is it in Tokyo[?]"
          ],
          de: [
            "15 Uhr in London ist wie viel Uhr in Tokio[?]",
            "15 Uhr Londoner Zeit in Tokio",
            "wie viel Uhr ist es in Tokio, wenn es in London 15 Uhr ist[?]"
          ],
          fr: [
            "15 h à Londres, quelle heure à Tokyo",
            "15:00 heure de Londres à Tokyo",
            "quelle heure est-il à Tokyo quand il est 15 h à Londres"
          ],
          es: [
            "las 15:00 en Londres son qué hora en Tokio",
            "15:00 hora de Londres en Tokio",
            "qué hora es en Tokio cuando son las 15:00 en Londres"
          ],
          ja: ["ロンドンの15時は東京で何時[ですか]", "ロンドン時間の15時を東京で", "ロンドンが15時のとき東京は何時"]
        },
        tree: @london_in_tokyo
      },
      %{
        name: :time_there_asked,
        means: "what the time is now in another place",
        slots: [],
        said: %{
          en: ["[current] time in Tokyo", "what time is it in Tokyo[?]", "Tokyo time"],
          de: ["Uhrzeit in Tokio", "wie viel Uhr ist es in Tokio[?]"],
          fr: ["heure à Tokyo", "quelle heure est-il à Tokyo"],
          es: ["hora en Tokio", "qué hora es en Tokio"],
          ja: ["東京の時刻", "東京は[今]何時[ですか][？]"]
        },
        tree: {:convert, :now, {:zone, "Asia/Tokyo"}}
      },
      %{
        name: :clock_in_a_state,
        means: "what time it is in a state that has one time zone",
        slots: [],
        said: %{
          en: ["time in California"],
          de: ["Uhrzeit in Kalifornien"],
          fr: ["heure en Californie"],
          es: ["hora en California"],
          ja: ["カリフォルニア州の時刻"]
        },
        tree: {:convert, :now, {:zone, "America/Los_Angeles"}}
      }
    ]
  end

  defp sky do
    [
      %{
        name: :sunset_in_a_city,
        means: "when the sun sets in a city that has the time zone of another",
        slots: [],
        said: %{
          en: ["sunset in Munich on June 1, 2027"],
          de: ["Sonnenuntergang in München am 1. Juni 2027"],
          fr: ["coucher du soleil à Munich le 1er juin 2027"],
          es: ["puesta del sol en Múnich el 1 de junio de 2027"],
          ja: ["2027年6月1日 ミュンヘンの日の入り"]
        },
        tree: {:sky, :sunset, {:date, 2027, 6, 1}, {:point, {11.575, 48.1375}, "Europe/Berlin"}}
      },
      %{
        name: :sunset_in_a_country,
        means: "when the sun sets in a country or a state, which has many sunsets",
        slots: [],
        said: %{
          en: ["sunset in (France|California)"],
          de: ["Sonnenuntergang in (Frankreich|Kalifornien)"],
          fr: ["coucher du soleil en (France|Californie)"],
          es: ["puesta del sol en (Francia|California)"],
          ja: ["フランスの日の入り"]
        },
        tree: :refused
      },
      %{
        name: :sunset_at_an_airport,
        means: "when the sun sets at an airport, which is written as its code",
        slots: [],
        said: %{
          en: ["sunset (in|at) MUC on June 1, 2027"],
          de: ["Sonnenuntergang in MUC am 1. Juni 2027"],
          fr: ["coucher du soleil à MUC le 1er juin 2027"],
          es: ["puesta del sol en MUC el 1 de junio de 2027"],
          ja: ["2027年6月1日 MUCの日の入り"]
        },
        tree: {:sky, :sunset, {:date, 2027, 6, 1}, {:point, {11.7861, 48.3538}, "Europe/Berlin"}}
      },
      %{
        name: :sunset_in_five_weeks,
        means: "when the sun sets on a day that is counted from today",
        slots: [],
        said: %{
          en: ["sunset in Munich (in 5 weeks|5 weeks from now)", "sunset in 5 weeks in Munich"],
          de: ["Sonnenuntergang in München in 5 Wochen"],
          fr: ["coucher du soleil à Munich dans 5 semaines"],
          es: ["puesta del sol en Múnich dentro de 5 semanas"],
          ja: ["5週間後のミュンヘンの日の入り"]
        },
        tree:
          {:sky, :sunset, {:add, {:relative, :day, 0}, {:quantity, 5, "week"}},
           {:point, {11.575, 48.1375}, "Europe/Berlin"}}
      },
      %{
        name: :sunset_two_days_ago,
        means: "when the sun set on a day that is past",
        slots: [],
        said: %{
          en: ["sunset in Munich 2 days ago"],
          de: ["Sonnenuntergang in München vor 2 Tagen"],
          fr: ["coucher du soleil à Munich il y a 2 jours"],
          es: ["puesta del sol en Múnich hace 2 días"],
          ja: ["2日前のミュンヘンの日の入り"]
        },
        tree:
          {:sky, :sunset, {:sub, {:relative, :day, 0}, {:quantity, 2, "day"}},
           {:point, {11.575, 48.1375}, "Europe/Berlin"}}
      },
      %{
        name: :sunset_after_a_day,
        means: "when the sun sets on a day that is counted from another",
        slots: [],
        said: %{
          en: ["sunset in Munich 2 days after June 1, 2027"],
          de: ["Sonnenuntergang in München 2 Tage nach dem 1. Juni 2027"],
          fr: ["coucher du soleil à Munich 2 jours après le 1er juin 2027"],
          es: ["puesta del sol en Múnich 2 días después del 1 de junio de 2027"],
          ja: ["2027年6月1日の2日後のミュンヘンの日の入り"]
        },
        tree:
          {:sky, :sunset, {:add, {:date, 2027, 6, 1}, {:quantity, 2, "day"}},
           {:point, {11.575, 48.1375}, "Europe/Berlin"}}
      },
      %{
        name: :sunset_in_two_cities,
        means: "when the sun sets in two cities, or both rises and sets, which has two answers",
        slots: [],
        said: %{
          en: ["sunset in Berlin and Paris", "sunrise and sunset in Berlin"],
          de: [
            "Sonnenuntergang in Berlin und Paris",
            "Sonnenaufgang und Sonnenuntergang in Berlin"
          ],
          fr: [
            "coucher du soleil à Berlin et Paris",
            "lever du soleil et coucher du soleil à Berlin"
          ],
          es: ["puesta del sol en Berlín y París", "amanecer y atardecer en Berlín"],
          ja: ["東京とパリの日の入り", "東京の日の出と日の入り"]
        },
        tree: :refused
      },
      %{
        name: :moon_phase_in_days,
        means: "what the moon looks like on a day that is counted from today",
        slots: [],
        said: %{
          en: ["moon phase in 5 days"],
          de: ["Mondphase in 5 Tagen"],
          fr: ["phase de la lune dans 5 jours"],
          es: ["fase de la luna dentro de 5 días"],
          ja: ["5日後の月の満ち欠け"]
        },
        tree: {:sky, :moon_phase, {:add, {:relative, :day, 0}, {:quantity, 5, "day"}}, nil}
      },
      %{
        name: :full_moon_in_months,
        means: "when the moon is next full after a day that is counted from today",
        slots: [],
        said: %{
          en: ["full moon in 2 months"],
          de: ["Vollmond in 2 Monaten"],
          fr: ["pleine lune dans 2 mois"],
          es: ["luna llena dentro de 2 meses"],
          ja: ["2か月後の満月"]
        },
        tree: {:sky, :next_full_moon, {:add, {:relative, :day, 0}, {:quantity, 2, "month"}}, nil}
      },
      %{
        name: :moon_next,
        means: "when the moon is next full or new",
        slots: [phase: {:choice, [:full, :new]}],
        said: %{
          en: [
            {[phase: :full], ["next full moon", "when is the next full moon[?]"]},
            {[phase: :new], ["next new moon"]}
          ],
          de: [
            {[phase: :full], ["nächster Vollmond", "wann ist [der nächste] Vollmond[?]"]},
            {[phase: :new], ["nächster Neumond"]}
          ],
          fr: [
            {[phase: :full], ["prochaine pleine lune", "quand est la prochaine pleine lune"]},
            {[phase: :new], ["prochaine nouvelle lune"]}
          ],
          es: [
            {[phase: :full], ["próxima luna llena", "cuándo es la próxima luna llena"]},
            {[phase: :new], ["próxima luna nueva"]}
          ],
          ja: [
            {[phase: :full], ["次の満月[はいつ][ですか]"]},
            {[phase: :new], ["次の新月"]}
          ]
        },
        tree: [
          {[phase: :full], {:sky, :next_full_moon, nil, nil}},
          {[phase: :new], {:sky, :next_new_moon, nil, nil}}
        ]
      },
      %{
        name: :moon_last,
        means: "when the moon was last full or new",
        slots: [phase: {:choice, [:full, :new]}],
        said: %{
          en: [
            {[phase: :full], ["last full moon"]},
            {[phase: :new], ["last new moon", "when was the last new moon[?]"]}
          ],
          de: [
            {[phase: :full], ["letzter Vollmond"]},
            {[phase: :new], ["letzter Neumond", "wann war der letzte Neumond[?]"]}
          ],
          fr: [
            {[phase: :full], ["dernière pleine lune"]},
            {[phase: :new], ["dernière nouvelle lune"]}
          ],
          es: [
            {[phase: :full], ["última luna llena"]},
            {[phase: :new], ["última luna nueva"]}
          ],
          ja: [
            {[phase: :full], ["前回の満月"]},
            {[phase: :new], ["前回の新月[はいつ]"]}
          ]
        },
        tree: [
          {[phase: :full], {:sky, :last_full_moon, nil, nil}},
          {[phase: :new], {:sky, :last_new_moon, nil, nil}}
        ]
      },
      %{
        name: :moon_in_month,
        means: "when the moon is full in a month",
        slots: [month: {:month, [2, 6]}],
        said: %{
          en: ["full moon in {month}"],
          de: ["Vollmond im {month}"],
          fr: ["pleine lune en {month}"],
          es: ["luna llena en {month}"],
          ja: ["{month}の満月"]
        },
        tree: {:sky, :next_full_moon, {:month, :nearest, {:slot, :month}}, nil}
      },
      %{
        name: :daylight,
        means: "how long the sun is up on a day",
        slots: [],
        said: %{
          en: ["(day length|[hours of] daylight) in Tokyo on June 1, 2027"],
          de: ["Tageslänge in Tokio am 1. Juni 2027"],
          fr: ["durée du jour à Tokyo le 1er juin 2027"],
          es: ["(duración del día|horas de luz) en Tokio el 1 de junio de 2027"],
          ja: ["2027年6月1日の東京の(昼の長さ|日の長さ)"]
        },
        tree: {:sky, :daylight, {:date, 2027, 6, 1}, "Asia/Tokyo"}
      }
    ]
  end
end
