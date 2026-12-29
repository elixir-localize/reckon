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
