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
          it: ["(differenza oraria|differenza di fuso orario) tra Londra e Tokyo"],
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
          it: [
            "15:00 ora di Londra a Tokyo",
            "che ore sono a Tokyo quando sono le 15:00 a Londra"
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
          it: ["ora a Tokyo", "che ore sono a Tokyo"],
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
          it: ["ora in California"],
          es: ["hora en California"],
          ja: ["カリフォルニア州の時刻"]
        },
        tree: {:convert, :now, {:zone, "America/Los_Angeles"}}
      },
      %{
        name: :time_in_a_smaller_city,
        means: "what time it is in a city that no time zone is named for",
        slots: [],
        said: %{
          en: ["[current] time in Nice", "what time is it in Nice[?]", "Nice time"],
          de: ["Uhrzeit in Nizza"],
          fr: ["heure à Nice", "quelle heure est-il à Nice"],
          it: ["ora a Nizza"],
          es: ["hora en Niza"],
          ja: ["ニースの時刻", "ニースは[今]何時"]
        },
        tree: {:convert, :now, {:zone, "Europe/Paris"}}
      },
      %{
        name: :time_in_a_city_of_a_state,
        means: "what time it is in a city whose state or country is beside it",
        slots: [],
        said: %{
          en: ["time in Granada[,] Spain"],
          de: ["Uhrzeit in Granada, Spanien"],
          fr: ["heure à Grenade, Espagne"],
          it: ["ora a Granada, Spagna"],
          es: ["hora en Granada, España"],
          ja: ["スペインのグラナダの時刻"]
        },
        tree: {:convert, :now, {:zone, "Europe/Madrid"}}
      },
      %{
        name: :time_there_in_a_smaller_city,
        means: "what a time in one place is in a city that no time zone is named for",
        slots: [],
        said: %{
          en: ["3pm London in Sapporo", "3pm in London is what time in Sapporo"],
          de: ["15 Uhr Londoner Zeit in Sapporo"],
          fr: ["15:00 heure de Londres à Sapporo"],
          it: ["15:00 ora di Londra a Sapporo"],
          es: ["15:00 hora de Londres en Sapporo"],
          ja: ["ロンドン時間の15時を札幌で"]
        },
        tree: @london_in_tokyo
      },
      %{
        name: :time_in_one_of_several,
        means: "what time it is in a city whose name several have",
        slots: [],
        said: %{
          en: ["time in Springfield", "3pm London in Springfield"],
          de: ["Uhrzeit in Springfield"],
          fr: ["heure à Springfield"],
          it: ["ora a Springfield"],
          es: ["hora en Springfield"],
          ja: ["スプリングフィールドの時刻"]
        },
        tree: :refused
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
          it: ["tramonto a Monaco di Baviera il 1 giugno 2027"],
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
          it: ["tramonto in (Francia|California)"],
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
          it: ["tramonto a MUC il 1 giugno 2027"],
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
          it: ["tramonto a Monaco di Baviera tra 5 settimane"],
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
          it: ["tramonto a Monaco di Baviera 2 giorni fa"],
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
          it: ["tramonto a Monaco di Baviera 2 giorni dopo il 1 giugno 2027"],
          es: ["puesta del sol en Múnich 2 días después del 1 de junio de 2027"],
          ja: ["2027年6月1日の2日後のミュンヘンの日の入り"]
        },
        tree:
          {:sky, :sunset, {:add, {:date, 2027, 6, 1}, {:quantity, 2, "day"}},
           {:point, {11.575, 48.1375}, "Europe/Berlin"}}
      },
      %{
        name: :sunset_in_two_cities,
        means: "when the sun sets in each of two cities",
        slots: [],
        said: %{
          en: ["sunset in Berlin and Tokyo on June 1, 2027"],
          de: ["Sonnenuntergang in Berlin und Tokio am 1. Juni 2027"],
          fr: ["coucher du soleil à Berlin et Tokyo le 1er juin 2027"],
          it: ["tramonto a Berlino e Tokyo il 1 giugno 2027"],
          es: ["puesta del sol en Berlín y Tokio el 1 de junio de 2027"],
          ja: ["2027年6月1日のベルリンと東京の日の入り"]
        },
        tree:
          {:together, {:sky, :sunset, {:date, 2027, 6, 1}, "Europe/Berlin"},
           {:sky, :sunset, {:date, 2027, 6, 1}, "Asia/Tokyo"}}
      },
      %{
        name: :moon_phase_in_days,
        means: "what the moon looks like on a day that is counted from today",
        slots: [],
        said: %{
          en: ["moon phase in 5 days"],
          de: ["Mondphase in 5 Tagen"],
          fr: ["phase de la lune dans 5 jours"],
          it: ["fase della luna tra 5 giorni"],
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
          it: ["luna piena tra 2 mesi"],
          es: ["luna llena dentro de 2 meses"],
          ja: ["2か月後の満月"]
        },
        tree: {:sky, :next_full_moon, {:add, {:relative, :day, 0}, {:quantity, 2, "month"}}, nil}
      },
      %{
        name: :before_sunset,
        means: "a length of time before the sun sets, or after it rises",
        slots: [],
        said: %{
          en: ["(1|an) hour before [the] sunset in Munich", "sunset in Munich - 1 hour"],
          de: [
            "(1|eine) Stunde vor [dem] Sonnenuntergang in München",
            "Sonnenuntergang in München - 1 Stunde"
          ],
          fr: [
            "(1|une) heure avant le coucher du soleil à Munich",
            "coucher du soleil à Munich - 1 heure"
          ],
          it: [
            "(1|un') ora prima del tramonto a Monaco di Baviera",
            "tramonto a Monaco di Baviera - 1 ora"
          ],
          es: [
            "(1|una) hora antes de la puesta del sol en Múnich",
            "puesta del sol en Múnich - 1 hora"
          ],
          ja: ["ミュンヘンの日の入りの1時間前", "ミュンヘンの日の入り - 1時間"]
        },
        tree:
          {:sub, {:sky, :sunset, nil, {:point, {11.575, 48.1375}, "Europe/Berlin"}},
           {:quantity, 1, "hour"}}
      },
      %{
        name: :after_sunrise_on_a_day,
        means: "a length of time after the sun rises on a day",
        slots: [],
        said: %{
          en: [
            "30 minutes after sunrise in Tokyo on June 1, 2027",
            "sunrise in Tokyo on June 1, 2027 + 30 minutes"
          ],
          de: ["30 Minuten nach Sonnenaufgang in Tokio am 1. Juni 2027"],
          fr: ["30 minutes après le lever du soleil à Tokyo le 1er juin 2027"],
          it: ["30 minuti dopo l'alba a Tokyo il 1 giugno 2027"],
          es: ["30 minutos después del amanecer en Tokio el 1 de junio de 2027"],
          ja: ["2027年6月1日の東京の日の出の30分後"]
        },
        tree:
          {:add, {:sky, :sunrise, {:date, 2027, 6, 1}, "Asia/Tokyo"}, {:quantity, 30, "minute"}}
      },
      %{
        name: :next_sunset,
        means: "when the sun next sets, which may be tomorrow",
        slots: [],
        said: %{
          en: ["[the] next sunset in Tokyo"],
          de: ["nächster Sonnenuntergang in Tokio"],
          fr: ["[le] prochain coucher du soleil à Tokyo"],
          it: ["[il] prossimo tramonto a Tokyo"],
          es: ["[la] próxima puesta del sol en Tokio"],
          ja: ["東京の次の日の入り"]
        },
        tree: {:sky, :sunset, :next, "Asia/Tokyo"}
      },
      %{
        name: :last_sunrise,
        means: "when the sun last rose, which may be yesterday",
        slots: [],
        said: %{
          en: ["[the] (last|previous) sunrise in Tokyo"],
          de: ["letzter Sonnenaufgang in Tokio"],
          fr: ["[le] dernier lever du soleil à Tokyo"],
          it: ["l'ultima alba a Tokyo"],
          es: ["último amanecer en Tokio"],
          ja: ["東京の前回の日の出"]
        },
        tree: {:sky, :sunrise, :last, "Asia/Tokyo"}
      },
      %{
        name: :before_next_sunset,
        means: "a length of time before the sun next sets",
        slots: [],
        said: %{
          en: ["1 hour before the next sunset in Tokyo"],
          de: ["1 Stunde vor dem nächsten Sonnenuntergang in Tokio"],
          fr: ["1 heure avant le prochain coucher du soleil à Tokyo"],
          it: ["1 ora prima del prossimo tramonto a Tokyo"],
          es: ["1 hora antes de la próxima puesta del sol en Tokio"],
          ja: ["東京の次の日の入りの1時間前"]
        },
        tree: {:sub, {:sky, :sunset, :next, "Asia/Tokyo"}, {:quantity, 1, "hour"}}
      },
      %{
        name: :until_sunset,
        means: "how long it is until the sun sets",
        slots: [],
        said: %{
          en: ["(how long|time) until sunset in Munich[?]"],
          de: ["wie lange bis [zum] Sonnenuntergang in München"],
          fr: ["combien de temps jusqu'au coucher du soleil à Munich"],
          it: ["quanto manca al tramonto a Monaco di Baviera"],
          es: ["cuánto falta para la puesta del sol en Múnich"],
          ja: {:not_said, "asked in a unit, `日の入りまで何分`"}
        },
        tree:
          {:until, :length, {:sky, :sunset, nil, {:point, {11.575, 48.1375}, "Europe/Berlin"}}}
      },
      %{
        name: :minutes_until_sunset,
        means: "how many minutes it is until the sun sets",
        slots: [],
        said: %{
          en: ["minutes until sunset in Munich"],
          de: ["Minuten bis [zum] Sonnenuntergang in München"],
          fr: ["minutes jusqu'au coucher du soleil à Munich"],
          it: ["minuti fino al tramonto a Monaco di Baviera"],
          es: ["minutos hasta la puesta del sol en Múnich"],
          ja: ["ミュンヘンの日の入りまで何分"]
        },
        tree:
          {:until, "minute", {:sky, :sunset, nil, {:point, {11.575, 48.1375}, "Europe/Berlin"}}}
      },
      %{
        name: :days_until_full_moon,
        means: "how many days it is until the moon is next full",
        slots: [],
        said: %{
          en: ["days until [the next] full moon"],
          de: ["Tage bis [zum] Vollmond"],
          fr: ["jours jusqu'à la [prochaine] pleine lune"],
          it: ["giorni fino alla [prossima] luna piena"],
          es: ["días hasta la [próxima] luna llena"],
          ja: ["満月まで[あと]何日"]
        },
        tree: {:until, "day", {:sky, :next_full_moon, nil, nil}}
      },
      %{
        name: :before_full_moon,
        means: "the time that is some days before the moon is next full",
        slots: [],
        said: %{
          en: ["3 days before [the next] full moon"],
          de: ["3 Tage vor [dem] Vollmond"],
          fr: ["3 jours avant la [prochaine] pleine lune"],
          it: ["3 giorni prima della [prossima] luna piena"],
          es: ["3 días antes de la [próxima] luna llena"],
          ja: ["満月の3日前"]
        },
        tree: {:sub, {:sky, :next_full_moon, nil, nil}, {:quantity, 3, "day"}}
      },
      %{
        name: :days_before_sunset,
        means: "some days before the sun sets, which is no one time",
        slots: [],
        said: %{
          en: ["2 days before sunset in Berlin"],
          de: ["2 Tage vor Sonnenuntergang in Berlin"],
          fr: ["2 jours avant le coucher du soleil à Berlin"],
          it: ["2 giorni prima del tramonto a Berlino"],
          es: ["2 días antes de la puesta del sol en Berlín"],
          ja: ["ベルリンの日の入りの2日前"]
        },
        tree: :refused
      },
      %{
        name: :how_long_until_time_there,
        means: "how long it is until a time in another place",
        slots: [],
        said: %{
          en: ["how long until 6 pm (Berlin|in Berlin)"],
          de: ["wie lange bis 18 Uhr in Berlin"],
          fr: ["combien de temps jusqu'à 18 h à Berlin"],
          it: ["quanto manca alle 18:00 a Berlino"],
          es: ["cuánto falta para las 18:00 en Berlín"],
          ja: {:not_said, "asked in a unit, `ベルリンの18時まで何時間`"}
        },
        tree: {:until, :length, {:in_zone, {:time, 18, 0, 0}, "Europe/Berlin"}}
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
          it: [
            {[phase: :full], ["prossima luna piena", "quando è la prossima luna piena"]},
            {[phase: :new], ["prossima luna nuova"]}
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
          it: [{[phase: :full], ["ultima luna piena"]}, {[phase: :new], ["ultima luna nuova"]}],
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
          it: ["luna piena (a|di) {month}"],
          es: ["luna llena en {month}"],
          ja: ["{month}の満月"]
        },
        tree: {:sky, :next_full_moon, {:month, :nearest, {:slot, :month}}, nil}
      },
      %{
        name: :moon_phases,
        means: "when the moon is next in one of its other phases",
        slots: [
          phase:
            {:choice,
             [
               :waxing_crescent,
               :first_quarter,
               :waxing_gibbous,
               :waning_gibbous,
               :last_quarter,
               :waning_crescent
             ]}
        ],
        said: %{
          en: [
            {[phase: :waxing_crescent], ["[next] waxing crescent"]},
            {[phase: :first_quarter], ["[next] first quarter moon"]},
            {[phase: :waxing_gibbous], ["[next] waxing gibbous moon"]},
            {[phase: :waning_gibbous], ["[next] waning gibbous moon"]},
            {[phase: :last_quarter], ["[next] last quarter moon"]},
            {[phase: :waning_crescent], ["[next] waning crescent"]}
          ],
          de: [
            {[phase: :waxing_crescent], ["[nächste] zunehmende Mondsichel"]},
            {[phase: :first_quarter], ["[nächster] zunehmender Halbmond"]},
            {[phase: :waxing_gibbous], ["[nächster] zunehmender Dreiviertelmond"]},
            {[phase: :waning_gibbous], ["[nächster] abnehmender Dreiviertelmond"]},
            {[phase: :last_quarter], ["[nächster] abnehmender Halbmond"]},
            {[phase: :waning_crescent], ["[nächste] abnehmende Mondsichel"]}
          ],
          fr: [
            {[phase: :waxing_crescent], ["[prochain] premier croissant de lune"]},
            {[phase: :first_quarter], ["[prochain] premier quartier de lune"]},
            {[phase: :waxing_gibbous], ["[prochaine] lune gibbeuse croissante"]},
            {[phase: :waning_gibbous], ["[prochaine] lune gibbeuse décroissante"]},
            {[phase: :last_quarter], ["[prochain] dernier quartier de lune"]},
            {[phase: :waning_crescent], ["[prochain] dernier croissant de lune"]}
          ],
          it: [
            {[phase: :waxing_crescent], ["[prossima] luna crescente"]},
            {[phase: :first_quarter], ["[prossimo] primo quarto"]},
            {[phase: :waxing_gibbous], ["[prossima] luna gibbosa crescente"]},
            {[phase: :waning_gibbous], ["[prossima] luna gibbosa calante"]},
            {[phase: :last_quarter], ["[prossimo] ultimo quarto"]},
            {[phase: :waning_crescent], ["[prossima] luna calante"]}
          ],
          es: [
            {[phase: :waxing_crescent], ["[próxima] luna creciente"]},
            {[phase: :first_quarter], ["[próximo] cuarto creciente"]},
            {[phase: :waxing_gibbous], ["[próxima] luna gibosa creciente"]},
            {[phase: :waning_gibbous], ["[próxima] luna gibosa menguante"]},
            {[phase: :last_quarter], ["[próximo] cuarto menguante"]},
            {[phase: :waning_crescent], ["[próxima] luna menguante"]}
          ],
          ja: [
            {[phase: :waxing_crescent], ["[次の]三日月"]},
            {[phase: :first_quarter], ["[次の]上弦の月"]},
            {[phase: :waxing_gibbous], ["[次の]十三夜月"]},
            {[phase: :waning_gibbous], ["[次の]十六夜月"]},
            {[phase: :last_quarter], ["[次の]下弦の月"]},
            {[phase: :waning_crescent], ["[次の]有明月"]}
          ]
        },
        tree: [
          {[phase: :waxing_crescent], {:sky, :next_waxing_crescent, nil, nil}},
          {[phase: :first_quarter], {:sky, :next_first_quarter, nil, nil}},
          {[phase: :waxing_gibbous], {:sky, :next_waxing_gibbous, nil, nil}},
          {[phase: :waning_gibbous], {:sky, :next_waning_gibbous, nil, nil}},
          {[phase: :last_quarter], {:sky, :next_last_quarter, nil, nil}},
          {[phase: :waning_crescent], {:sky, :next_waning_crescent, nil, nil}}
        ]
      },
      %{
        name: :moon_in_year,
        means: "when the moon is first full in a year",
        slots: [year: {:year, [2027]}],
        said: %{
          en: ["full moon [in] {year}"],
          de: ["Vollmond {year}"],
          fr: ["pleine lune [en] {year}"],
          it: ["luna piena {year}"],
          es: ["luna llena [en] {year}"],
          ja: ["{year}年の満月"]
        },
        tree: {:sky, :next_full_moon, {:year, {:slot, :year}}, nil}
      },
      %{
        name: :solstices,
        means: "when the sun is next at a solstice or an equinox",
        slots: [season: {:choice, [:spring, :summer, :autumn, :winter]}],
        said: %{
          en: [
            {[season: :spring], ["[next] spring equinox"]},
            {[season: :summer], ["[next] summer solstice"]},
            {[season: :autumn], ["[next] (autumn|fall) equinox"]},
            {[season: :winter], ["[next] winter solstice"]}
          ],
          de: [
            {[season: :spring], ["[nächste] Frühlings-Tagundnachtgleiche"]},
            {[season: :summer], ["[nächste] Sommersonnenwende"]},
            {[season: :autumn], ["[nächste] Herbst-Tagundnachtgleiche"]},
            {[season: :winter], ["[nächste] Wintersonnenwende"]}
          ],
          fr: [
            {[season: :spring], ["[prochain] équinoxe de printemps"]},
            {[season: :summer], ["[prochain] solstice d'été"]},
            {[season: :autumn], ["[prochain] équinoxe d'automne"]},
            {[season: :winter], ["[prochain] solstice d'hiver"]}
          ],
          it: [
            {[season: :spring], ["[prossimo] equinozio di primavera"]},
            {[season: :summer], ["[prossimo] solstizio d'estate"]},
            {[season: :autumn], ["[prossimo] equinozio d'autunno"]},
            {[season: :winter], ["[prossimo] solstizio d'inverno"]}
          ],
          es: [
            {[season: :spring], ["[próximo] equinoccio de primavera"]},
            {[season: :summer], ["[próximo] solsticio de verano"]},
            {[season: :autumn], ["[próximo] equinoccio de otoño"]},
            {[season: :winter], ["[próximo] solsticio de invierno"]}
          ],
          ja: [
            {[season: :spring], ["[次の]春分"]},
            {[season: :summer], ["[次の]夏至"]},
            {[season: :autumn], ["[次の]秋分"]},
            {[season: :winter], ["[次の]冬至"]}
          ]
        },
        tree: [
          {[season: :spring], {:sky, :next_march_equinox, nil, nil}},
          {[season: :summer], {:sky, :next_june_solstice, nil, nil}},
          {[season: :autumn], {:sky, :next_september_equinox, nil, nil}},
          {[season: :winter], {:sky, :next_december_solstice, nil, nil}}
        ]
      },
      %{
        name: :solstices_in_year,
        means: "when the sun is at a solstice or an equinox in a year",
        slots: [season: {:choice, [:spring, :summer, :autumn, :winter]}, year: {:year, [2027]}],
        said: %{
          en: [
            {[season: :spring], ["spring equinox {year}"]},
            {[season: :summer], ["summer solstice {year}"]},
            {[season: :autumn], ["(autumn|fall) equinox {year}"]},
            {[season: :winter], ["winter solstice {year}"]}
          ],
          de: [
            {[season: :spring], ["Frühlings-Tagundnachtgleiche {year}"]},
            {[season: :summer], ["Sommersonnenwende {year}"]},
            {[season: :autumn], ["Herbst-Tagundnachtgleiche {year}"]},
            {[season: :winter], ["Wintersonnenwende {year}"]}
          ],
          fr: [
            {[season: :spring], ["équinoxe de printemps {year}"]},
            {[season: :summer], ["solstice d'été {year}"]},
            {[season: :autumn], ["équinoxe d'automne {year}"]},
            {[season: :winter], ["solstice d'hiver {year}"]}
          ],
          it: [
            {[season: :spring], ["equinozio di primavera {year}"]},
            {[season: :summer], ["solstizio d'estate {year}"]},
            {[season: :autumn], ["equinozio d'autunno {year}"]},
            {[season: :winter], ["solstizio d'inverno {year}"]}
          ],
          es: [
            {[season: :spring], ["equinoccio de primavera {year}"]},
            {[season: :summer], ["solsticio de verano {year}"]},
            {[season: :autumn], ["equinoccio de otoño {year}"]},
            {[season: :winter], ["solsticio de invierno {year}"]}
          ],
          ja: [
            {[season: :spring], ["{year}年の春分"]},
            {[season: :summer], ["{year}年の夏至"]},
            {[season: :autumn], ["{year}年の秋分"]},
            {[season: :winter], ["{year}年の冬至"]}
          ]
        },
        tree: [
          {[season: :spring], {:sky, :next_march_equinox, {:year, {:slot, :year}}, nil}},
          {[season: :summer], {:sky, :next_june_solstice, {:year, {:slot, :year}}, nil}},
          {[season: :autumn], {:sky, :next_september_equinox, {:year, {:slot, :year}}, nil}},
          {[season: :winter], {:sky, :next_december_solstice, {:year, {:slot, :year}}, nil}}
        ]
      },
      %{
        name: :solstice_beside_now,
        means: "the solstice or the equinox that is next, or was last",
        slots: [side: {:choice, [:solstice, :equinox, :last_solstice, :last_equinox]}],
        said: %{
          en: [
            {[side: :solstice], ["next solstice"]},
            {[side: :equinox], ["next equinox"]},
            {[side: :last_solstice], ["last solstice"]},
            {[side: :last_equinox], ["last equinox"]}
          ],
          de: [
            {[side: :solstice], ["nächste Sonnenwende"]},
            {[side: :equinox], ["nächste Tagundnachtgleiche"]},
            {[side: :last_solstice], ["letzte Sonnenwende"]},
            {[side: :last_equinox], ["letzte Tagundnachtgleiche"]}
          ],
          fr: [
            {[side: :solstice], ["prochain solstice"]},
            {[side: :equinox], ["prochain équinoxe"]},
            {[side: :last_solstice], ["dernier solstice"]},
            {[side: :last_equinox], ["dernier équinoxe"]}
          ],
          it: [
            {[side: :solstice], ["prossimo solstizio"]},
            {[side: :equinox], ["prossimo equinozio"]},
            {[side: :last_solstice], ["ultimo solstizio"]},
            {[side: :last_equinox], ["ultimo equinozio"]}
          ],
          es: [
            {[side: :solstice], ["próximo solsticio"]},
            {[side: :equinox], ["próximo equinoccio"]},
            {[side: :last_solstice], ["último solsticio"]},
            {[side: :last_equinox], ["último equinoccio"]}
          ],
          ja: [
            {[side: :solstice], ["次の至点"]},
            {[side: :equinox], ["次の分点"]},
            {[side: :last_solstice], ["前回の至点"]},
            {[side: :last_equinox], ["前回の分点"]}
          ]
        },
        tree: [
          {[side: :solstice], {:sky, :next_solstice, nil, nil}},
          {[side: :equinox], {:sky, :next_equinox, nil, nil}},
          {[side: :last_solstice], {:sky, :last_solstice, nil, nil}},
          {[side: :last_equinox], {:sky, :last_equinox, nil, nil}}
        ]
      },
      %{
        name: :solstice_there,
        means: "a solstice named for the season it begins in a place south of the equator",
        slots: [],
        said: %{
          en: ["winter solstice in Sydney"],
          de: ["Wintersonnenwende in Sydney"],
          fr: ["solstice d'hiver à Sydney"],
          it: ["solstizio d'inverno a Sydney"],
          es: ["solsticio de invierno en Sídney"],
          ja: ["シドニーの冬至"]
        },
        tree: {:convert, {:sky, :next_june_solstice, nil, nil}, {:zone, "Australia/Sydney"}}
      },
      %{
        name: :days_until_solstice,
        means: "how many days it is until a solstice",
        slots: [],
        said: %{
          en: ["days until [the] winter solstice"],
          de: ["Tage bis zur Wintersonnenwende"],
          fr: ["jours jusqu'au solstice d'hiver"],
          it: ["giorni fino al solstizio d'inverno"],
          es: ["días hasta el solsticio de invierno"],
          ja: ["冬至まで何日"]
        },
        tree: {:until, "day", {:sky, :next_december_solstice, nil, nil}}
      },
      %{
        name: :sunset_on_full_moon,
        means: "when the sun sets on the day that the moon is next full",
        slots: [],
        said: %{
          en: ["sunset in Tokyo on the next full moon"],
          de: ["Sonnenuntergang in Tokio am nächsten Vollmond"],
          fr: ["coucher du soleil à Tokyo à la prochaine pleine lune"],
          it: ["tramonto a Tokyo alla prossima luna piena"],
          es: ["puesta del sol en Tokio en la próxima luna llena"],
          ja: ["次の満月の東京の日の入り"]
        },
        tree: {:sky, :sunset, {:sky, :next_full_moon, nil, nil}, "Asia/Tokyo"}
      },
      %{
        name: :sunset_on_solstice,
        means: "when the sun sets on the day of a solstice",
        slots: [],
        said: %{
          en: ["sunset in Tokyo on the summer solstice"],
          de: ["Sonnenuntergang in Tokio (zur|am Tag der) Sommersonnenwende"],
          fr: ["coucher du soleil à Tokyo au solstice d'été"],
          it: ["tramonto a Tokyo al solstizio d'estate"],
          es: ["puesta del sol en Tokio en el solsticio de verano"],
          ja: ["夏至の東京の日の入り"]
        },
        tree: {:sky, :sunset, {:sky, :next_june_solstice, nil, nil}, "Asia/Tokyo"}
      },
      %{
        name: :days_between_phases,
        means: "how many days it is from one phase of the moon to the first of another after it",
        slots: [],
        said: %{
          en: ["days between the next new moon and the next full moon"],
          de: ["Tage zwischen dem nächsten Neumond und dem nächsten Vollmond"],
          fr: ["jours entre la prochaine nouvelle lune et la prochaine pleine lune"],
          it: ["giorni tra la prossima luna nuova e la prossima luna piena"],
          es: ["días entre la próxima luna nueva y la próxima luna llena"],
          ja: ["次の新月から次の満月まで何日"]
        },
        tree:
          {:convert, {:span, {:sky, :next_new_moon, nil, nil}, {:sky, :next_full_moon, nil, nil}},
           {:unit, "day"}}
      },
      %{
        name: :days_between_solstices,
        means: "how many days it is from an equinox to the first solstice after it",
        slots: [],
        said: %{
          en: ["days between the spring equinox and the summer solstice"],
          de: ["Tage zwischen der Frühlings-Tagundnachtgleiche und der Sommersonnenwende"],
          fr: ["jours entre l'équinoxe de printemps et le solstice d'été"],
          it: ["giorni tra l'equinozio di primavera e il solstizio d'estate"],
          es: ["días entre el equinoccio de primavera y el solsticio de verano"],
          ja: ["春分から夏至まで何日"]
        },
        tree:
          {:convert,
           {:span, {:sky, :next_march_equinox, nil, nil}, {:sky, :next_june_solstice, nil, nil}},
           {:unit, "day"}}
      },
      %{
        name: :golden_hour,
        means: "the hours before the sun sets, from when it is six degrees high",
        slots: [],
        said: %{
          en: ["golden hour in Tokyo on June 1, 2027"],
          de: ["goldene Stunde in Tokio am 1. Juni 2027"],
          fr: ["heure dorée à Tokyo le 1er juin 2027"],
          it: ["ora dorata a Tokyo il 1 giugno 2027"],
          es: ["hora dorada en Tokio el 1 de junio de 2027"],
          ja: ["2027年6月1日の東京のゴールデンアワー"]
        },
        tree: {:sky, :golden_hour, {:date, 2027, 6, 1}, "Asia/Tokyo"}
      },
      %{
        name: :morning_golden_hour,
        means: "the hours after the sun rises, until it is six degrees high",
        slots: [],
        said: %{
          en: ["morning golden hour in Tokyo on June 1, 2027"],
          de: ["(goldene Stunde am Morgen|morgendliche goldene Stunde) in Tokio am 1. Juni 2027"],
          fr: ["heure dorée du matin à Tokyo le 1er juin 2027"],
          it: ["ora dorata del mattino a Tokyo il 1 giugno 2027"],
          es: ["hora dorada de la mañana en Tokio el 1 de junio de 2027"],
          ja: ["2027年6月1日の東京の朝のゴールデンアワー"]
        },
        tree: {:sky, :morning_golden_hour, {:date, 2027, 6, 1}, "Asia/Tokyo"}
      },
      %{
        name: :every_full_moon,
        means: "the day of every full moon",
        slots: [],
        said: %{
          en: ["every full moon", "full moon every month"],
          de: ["(jeden|bei jedem) Vollmond"],
          fr: ["chaque pleine lune", "toutes les pleines lunes"],
          it: ["ogni luna piena", "tutte le lune piene"],
          es: ["cada luna llena", "todas las lunas llenas"],
          ja: ["毎月[の]満月", "満月(ごと|のたびに)"]
        },
        tree: {:repeat, {1, "month"}, [phase: :full_moon], []}
      },
      %{
        name: :every_other_full_moon_at_a_time,
        means: "every other full moon, at a time",
        slots: [],
        said: %{
          en: ["every (other|second) full moon at 8pm"],
          de: ["jeden zweiten Vollmond um 20 Uhr"],
          fr: ["toutes les (2|deux) pleines lunes à 20h"],
          it: ["ogni due lune piene alle 20:00"],
          es: ["cada dos lunas llenas a las 20:00"],
          ja: {:not_said, "has no short way to count them"}
        },
        tree: {:repeat, {2, "month"}, [phase: :full_moon], [at: {:time, 20, 0, 0}]}
      },
      %{
        name: :full_moons_in_year,
        means: "the days of a year that the moon is full on",
        slots: [],
        said: %{
          en: ["full moons in 2028"],
          de: ["Vollmonde [im Jahr ]2028"],
          fr: ["pleines lunes (en|de) 2028"],
          it: ["lune piene (nel|del) 2028"],
          es: ["lunas llenas (en|de) 2028"],
          ja: ["2028年の満月ごと"]
        },
        tree:
          {:repeat, {1, "month"}, [phase: :full_moon],
           [from: ~D[2028-01-01], until: ~D[2028-12-31]]}
      },
      %{
        name: :full_moons_of_a_month,
        means: "the days of one month of every year that the moon is full on",
        slots: [],
        said: %{
          en: ["every full moon in June", "full moons in June"],
          de: ["(jeden|jeder) Vollmond im Juni"],
          fr: ["chaque pleine lune (de|en) juin"],
          it: ["ogni luna piena di giugno"],
          es: ["cada luna llena de junio"],
          ja: ["毎年6月の満月"]
        },
        tree: {:repeat, {1, "month"}, [phase: :full_moon, months: [6]], []}
      },
      %{
        name: :two_phases,
        means: "the days of two phases of the moon, whenever they are",
        slots: [],
        said: %{
          en: ["every full moon and new moon"],
          de: ["jeden Vollmond und Neumond"],
          fr: ["chaque pleine lune et nouvelle lune"],
          it: ["ogni luna piena e luna nuova"],
          es: ["cada luna llena y luna nueva"],
          ja: ["満月と新月ごと", "毎月の満月と新月"]
        },
        tree: {:repeat, {1, "month"}, [any: [[phase: :full_moon], [phase: :new_moon]]], []}
      },
      %{
        name: :every_monday_at_sunset,
        means: "a day of every week at the time that the sun sets on it in a place",
        slots: [],
        said: %{
          en: [
            "every Monday at sunset in Tokyo",
            "sunset every Monday in Tokyo",
            "sunset on Mondays in Tokyo"
          ],
          de: ["jeden Montag bei Sonnenuntergang in Tokio"],
          fr: ["chaque lundi au coucher du soleil à Tokyo"],
          it: ["ogni lunedì al tramonto a Tokyo"],
          es: ["cada lunes al atardecer en Tokio"],
          ja: ["毎週月曜日の東京の日の入り"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [nil: 1]],
           [at: {:sky, :sunset, nil, "Asia/Tokyo"}, zone: "Asia/Tokyo"]}
      },
      %{
        name: :golden_hour_every_saturday,
        means: "the hours of low sun on a day of every week",
        slots: [],
        said: %{
          en: ["golden hour in Tokyo every Saturday"],
          de: ["goldene Stunde in Tokio jeden Samstag"],
          fr: ["heure dorée à Tokyo chaque samedi"],
          it: ["ora dorata a Tokyo ogni sabato"],
          es: ["hora dorada en Tokio cada sábado"],
          ja: ["毎週土曜日の東京のゴールデンアワー"]
        },
        tree:
          {:repeat, {1, "week"}, [weekdays: [nil: 6]],
           [during: {:sky, :golden_hour, nil, "Asia/Tokyo"}, zone: "Asia/Tokyo"]}
      },
      %{
        name: :sunset_every_full_moon,
        means: "when the sun sets in a place on the day of every full moon",
        slots: [],
        said: %{
          en: ["sunset in Tokyo every full moon"],
          de: ["Sonnenuntergang in Tokio bei jedem Vollmond"],
          fr: ["coucher du soleil à Tokyo chaque pleine lune"],
          it: ["tramonto a Tokyo ogni luna piena"],
          es: ["puesta de sol en Tokio cada luna llena"],
          ja: ["満月ごとの東京の日の入り"]
        },
        tree:
          {:repeat, {1, "month"}, [phase: :full_moon],
           [at: {:sky, :sunset, nil, "Asia/Tokyo"}, zone: "Asia/Tokyo"]}
      },
      %{
        name: :how_many_full_moons,
        means: "how many full moons a year has",
        slots: [],
        said: %{
          en: ["how many full moons in 2028"],
          de: ["wie viele Vollmonde [im Jahr ]2028"],
          fr: ["combien de pleines lunes en 2028"],
          it: ["quante lune piene nel 2028"],
          es: ["cuántas lunas llenas en 2028"],
          ja: ["2028年の満月は何回"]
        },
        tree: {:phases_between, :full_moon, {:year, 2028}, {:year, 2028}}
      },
      %{
        name: :last_full_moon_of_year,
        means: "the last time in a year that the moon is full",
        slots: [],
        said: %{
          en: ["last full moon (of|in) 2028"],
          de: ["letzter Vollmond [des Jahres ]2028"],
          fr: ["dernière pleine lune de 2028"],
          it: ["ultima luna piena del 2028"],
          es: ["última luna llena de 2028"],
          ja: ["2028年の最後の満月"]
        },
        tree: {:sky, :last_full_moon, {:year, 2028}, nil}
      },
      %{
        name: :every_solstice,
        means: "the day of a solstice in every year",
        slots: [],
        said: %{
          en: ["every summer solstice", "summer solstice every year"],
          de: ["jede Sommersonnenwende"],
          fr: ["chaque solstice d'été"],
          it: ["ogni solstizio d'estate"],
          es: ["cada solsticio de verano"],
          ja: ["毎年[の]夏至"]
        },
        tree: {:repeat, {1, "year"}, [phase: :june_solstice], []}
      },
      %{
        name: :daylight,
        means: "how long the sun is up on a day",
        slots: [],
        said: %{
          en: ["(day length|[hours of] daylight) in Tokyo on June 1, 2027"],
          de: ["Tageslänge in Tokio am 1. Juni 2027"],
          fr: ["durée du jour à Tokyo le 1er juin 2027"],
          it: ["(durata del giorno|ore di luce) a Tokyo il 1 giugno 2027"],
          es: ["(duración del día|horas de luz) en Tokio el 1 de junio de 2027"],
          ja: ["2027年6月1日の東京の(昼の長さ|日の長さ)"]
        },
        tree: {:sky, :daylight, {:date, 2027, 6, 1}, "Asia/Tokyo"}
      },
      %{
        name: :sunset_in_a_city_of_a_state,
        means: "when the sun sets in a city whose state or country is beside it",
        slots: [],
        said: %{
          en: ["sunset in Portland, (Oregon|OR) on June 1, 2027"],
          de: ["Sonnenuntergang in Portland, Oregon am 1. Juni 2027"],
          fr: ["coucher du soleil à Portland, Oregon le 1er juin 2027"],
          it: ["tramonto a Portland, Oregon il 1 giugno 2027"],
          es: ["puesta del sol en Portland, Oregón el 1 de junio de 2027"],
          ja: ["2027年6月1日 オレゴン州ポートランドの日の入り"]
        },
        tree:
          {:sky, :sunset, {:date, 2027, 6, 1},
           {:point, {-122.6792, 45.515}, "America/Los_Angeles"}}
      },
      %{
        name: :sunset_in_no_such_state,
        means: "when the sun sets in a city that the state beside it does not have",
        slots: [],
        said: %{
          en: ["sunset in Portland, Texas"],
          de: ["Sonnenuntergang in Portland, Texas"],
          fr: ["coucher du soleil à Portland, Texas"],
          it: ["tramonto a Portland, Texas"],
          es: ["puesta del sol en Portland, Texas"],
          ja: ["テキサス州ポートランドの日の入り"]
        },
        tree: :refused
      },
      %{
        name: :sunset_in_one_of_several,
        means: "when the sun sets in a city whose name several have",
        slots: [],
        said: %{
          en: ["sunset in Springfield"],
          de: ["Sonnenuntergang in Springfield"],
          fr: ["coucher du soleil à Springfield"],
          it: ["tramonto a Springfield"],
          es: ["puesta del sol en Springfield"],
          ja: ["スプリングフィールドの日の入り"]
        },
        tree: :refused
      },
      %{
        name: :sunset_on_another_clock,
        means: "when the sun sets in one place, on the clock of another",
        slots: [],
        said: %{
          en: ["sunset in Tokyo on June 1, 2027 in London time"],
          de: ["Sonnenuntergang in Tokio am 1. Juni 2027 in London Zeit"],
          fr: ["coucher du soleil à Tokyo le 1er juin 2027 en heure de Londres"],
          it: ["tramonto a Tokyo il 1 giugno 2027 in ora di Londra"],
          es: ["puesta del sol en Tokio el 1 de junio de 2027 en hora de Londres"],
          ja: ["2027年6月1日の東京の日の入りをロンドン時間で"]
        },
        tree:
          {:convert, {:sky, :sunset, {:date, 2027, 6, 1}, "Asia/Tokyo"}, {:zone, "Europe/London"}}
      },
      %{
        name: :from_sunrise_to_sunset,
        means: "how long the sun is up in a place on a day",
        slots: [],
        said: %{
          en: [
            "[time] (from sunrise to|between sunrise and) sunset in Tokyo on June 1, 2027",
            "sunset - sunrise in Tokyo on June 1, 2027"
          ],
          de: [
            "von Sonnenaufgang bis Sonnenuntergang in Tokio am 1. Juni 2027",
            "Zeit zwischen Sonnenaufgang und Sonnenuntergang in Tokio am 1. Juni 2027"
          ],
          fr: [
            "du lever [du soleil] au coucher du soleil à Tokyo le 1er juin 2027",
            "temps entre le lever [du soleil] et le coucher du soleil à Tokyo le 1er juin 2027"
          ],
          it: [
            "dall'alba al tramonto a Tokyo il 1 giugno 2027",
            "tempo tra l'alba e il tramonto a Tokyo il 1 giugno 2027"
          ],
          es: [
            "del amanecer al atardecer en Tokio el 1 de junio de 2027",
            "tiempo entre el amanecer y el atardecer en Tokio el 1 de junio de 2027"
          ],
          ja: ["2027年6月1日の東京の日の出から日の入りまで[の時間]"]
        },
        tree:
          {:span, {:sky, :sunrise, {:date, 2027, 6, 1}, "Asia/Tokyo"},
           {:sky, :sunset, {:date, 2027, 6, 1}, "Asia/Tokyo"}}
      },
      %{
        name: :sunrise_and_sunset,
        means: "when the sun rises and when it sets, which are two answers",
        slots: [],
        said: %{
          en: ["sunrise and sunset in Tokyo on June 1, 2027"],
          de: ["Sonnenaufgang und Sonnenuntergang in Tokio am 1. Juni 2027"],
          fr: ["lever [du soleil] et coucher du soleil à Tokyo le 1er juin 2027"],
          it: ["alba e tramonto a Tokyo il 1 giugno 2027"],
          es: ["amanecer y atardecer en Tokio el 1 de junio de 2027"],
          ja: ["2027年6月1日の東京の日の出と日の入り"]
        },
        tree:
          {:together, {:sky, :sunrise, {:date, 2027, 6, 1}, "Asia/Tokyo"},
           {:sky, :sunset, {:date, 2027, 6, 1}, "Asia/Tokyo"}}
      },
      %{
        name: :sunset_less_sunrise,
        means: "how long the sun is up, with the place and the day said twice",
        slots: [],
        said: %{
          en: ["sunset in Tokyo on June 1, 2027 - sunrise in Tokyo on June 1, 2027"],
          de: [
            "Sonnenuntergang in Tokio am 1. Juni 2027 - Sonnenaufgang in Tokio am 1. Juni 2027"
          ],
          fr: [
            "coucher du soleil à Tokyo le 1er juin 2027 - lever du soleil à Tokyo le 1er juin 2027"
          ],
          it: ["tramonto a Tokyo il 1 giugno 2027 - alba a Tokyo il 1 giugno 2027"],
          es: [
            "atardecer en Tokio el 1 de junio de 2027 - amanecer en Tokio el 1 de junio de 2027"
          ],
          ja: ["2027年6月1日の東京の日の入り - 2027年6月1日の東京の日の出"]
        },
        tree:
          {:span, {:sky, :sunrise, {:date, 2027, 6, 1}, "Asia/Tokyo"},
           {:sky, :sunset, {:date, 2027, 6, 1}, "Asia/Tokyo"}}
      },
      %{
        name: :sunset_at_a_time,
        means: "a sunset with a time beside it, which it does not go by",
        slots: [],
        said: %{
          en: ["sunset in Tokyo on June 1, 2027 at 5pm"],
          de: ["Sonnenuntergang in Tokio am 1. Juni 2027 um 17 Uhr"],
          fr: ["coucher du soleil à Tokyo le 1er juin 2027 à 17h"],
          it: ["tramonto a Tokyo il 1 giugno 2027 alle 17:00"],
          es: ["puesta del sol en Tokio el 1 de junio de 2027 a las 17:00"],
          ja: ["2027年6月1日17時の東京の日の入り"]
        },
        tree: :refused
      },
      %{
        name: :daylight_and_more,
        means: "a length of time added to how long the sun is up",
        slots: [],
        said: %{
          en: ["day length in Tokyo on June 1, 2027 + 1 hour"],
          de: ["Tageslänge in Tokio am 1. Juni 2027 + 1 Stunde"],
          fr: ["durée du jour à Tokyo le 1er juin 2027 + 1 heure"],
          it: ["durata del giorno a Tokyo il 1 giugno 2027 + 1 ora"],
          es: ["duración del día en Tokio el 1 de junio de 2027 + 1 hora"],
          ja: ["2027年6月1日の東京の昼の長さ + 1時間"]
        },
        tree: {:add, {:sky, :daylight, {:date, 2027, 6, 1}, "Asia/Tokyo"}, {:quantity, 1, "hour"}}
      }
    ]
  end
end
