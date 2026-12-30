defmodule Reckon.Grammar.Times do
  @moduledoc """
  The rules for times of day and the spans between them.

  """

  @times [{9, 0}, {14, 30}, {17, 45}, {18, 0}]
  @places ["Asia/Tokyo", "Europe/London", "America/New_York", "Australia/Sydney"]
  @lengths [{2, :hour}, {1, :hour}, {30, :minute}]

  @doc false
  def rules do
    List.flatten([alone(), on_day(), spans(), elsewhere(), from_now()])
  end

  defp alone do
    [
      %{
        name: :working_hours,
        means: "the hours of a working day, whose later one is in the afternoon",
        slots: [],
        said: %{
          en: ["[from ]9 to 5", "9am to 5", "9:00 to 5:00"],
          de: ["[von ]9 bis 5"],
          fr: ["[de ]9 à 5"],
          it: ["dalle 9 alle 5"],
          es: ["[de ]9 a 5", "de las 9 a las 5"],
          ja: ["9から5"]
        },
        tree: {:span, {:time, 9, 0, 0}, {:time, 17, 0, 0}}
      },
      %{
        name: :now,
        means: "the moment the line is read",
        slots: [],
        said: %{
          en: ["now"],
          de: ["jetzt"],
          fr: ["maintenant"],
          es: ["ahora"],
          it: ["(adesso|ora)"],
          ja: ["今"]
        },
        tree: :now
      },
      %{
        name: :time,
        means: "a time of day",
        slots: [
          time:
            {:time, for(hour <- [1, 7, 9, 13, 18, 23], minute <- [0, 5, 30], do: {hour, minute})}
        ],
        said: %{
          en: ["[at] {time}"],
          de: ["[um] {time}"],
          fr: ["{time.main}", "à {time}"],
          it: ["{time}", "{time.alle}"],
          es: ["{time}", "a las {time.main}"],
          ja: ["{time}[に]"]
        },
        tree: {:slot, :time}
      },
      %{
        name: :noon,
        means: "the middle of the day or of the night",
        slots: [hour: {:choice, [0, 12]}],
        said: %{
          en: [{[hour: 12], ["[at] noon", "midday"]}, {[hour: 0], ["[at] midnight"]}],
          de: [{[hour: 12], ["12 Uhr mittags"]}, {[hour: 0], ["Mitternacht", "um Mitternacht"]}],
          fr: [{[hour: 12], ["[à] midi"]}, {[hour: 0], ["[à] minuit"]}],
          it: [{[hour: 12], ["[a] mezzogiorno"]}, {[hour: 0], ["[a] mezzanotte"]}],
          es: [{[hour: 12], ["[al] mediodía"]}, {[hour: 0], ["[a] medianoche"]}],
          ja: [{[hour: 12], ["正午"]}, {[hour: 0], ["午前0時"]}]
        },
        tree: {:time, {:slot, :hour}, 0, 0}
      },
      %{
        name: :time_plus_length,
        means: "a time of day with a length of time added or taken away",
        slots: [
          time: {:time, @times},
          sign: {:choice, [:add, :sub]},
          length: {:length, @lengths}
        ],
        said:
          Map.new([:en, :de, :fr, :es, :it, :ja], fn locale ->
            {locale,
             [
               {[sign: :add], ["{time.clock} + {length}"]},
               {[sign: :sub], ["{time.clock} - {length}"]}
             ]}
          end),
        tree: {{:slot, :sign}, {:slot, :time}, {:slot, :length}}
      }
    ]
  end

  defp from_now do
    [
      %{
        name: :moment_from_now,
        means: "hours or minutes counted from now",
        slots: [
          length: {:length, [{1, :hour}, {2, :hour}, {1, :minute}, {5, :minute}]},
          sign: {:choice, [:add, :sub]}
        ],
        said: %{
          en: [
            {[sign: :add], ["in {length}", "{length} from now"]},
            {[sign: :sub], ["{length} ago"]}
          ],
          de: [{[sign: :add], ["in {length.dative}"]}, {[sign: :sub], ["vor {length.dative}"]}],
          fr: [{[sign: :add], ["dans {length}"]}, {[sign: :sub], ["il y a {length}"]}],
          it: [{[sign: :add], ["(tra|fra) {length}"]}, {[sign: :sub], ["{length} fa"]}],
          es: [{[sign: :add], ["(en|dentro de) {length}"]}, {[sign: :sub], ["hace {length}"]}],
          ja: [{[sign: :add], ["{length}後[に]"]}, {[sign: :sub], ["{length}前[に]"]}]
        },
        tree: {{:slot, :sign}, :now, {:slot, :length}}
      }
    ]
  end

  defp on_day do
    [
      %{
        name: :time_on_near_day,
        means: "a time on a day named from today",
        slots: [day: {:choice, [0, 1]}, time: {:time, @times}],
        said: %{
          en: [
            {[day: 0], ["today at {time}", "{time} today"]},
            {[day: 1], ["tomorrow [at] {time}", "{time} tomorrow"]}
          ],
          de: [{[day: 0], ["heute um {time}"]}, {[day: 1], ["morgen [um] {time}"]}],
          fr: [
            {[day: 0], ["aujourd'hui à {time}"]},
            {[day: 1], ["demain à {time}", "demain {time.clock}", "{time} demain"]}
          ],
          it: [{[day: 0], ["oggi {time.alle}"]}, {[day: 1], ["domani {time.alle}"]}],
          es: [{[day: 0], ["hoy a las {time}"]}, {[day: 1], ["mañana a las {time}"]}],
          ja: [{[day: 0], ["今日[の]{time}"]}, {[day: 1], ["明日[の]{time}[に]"]}]
        },
        tree: {:at, {:relative, :day, {:slot, :day}}, {:slot, :time}}
      },
      %{
        name: :hour_on_day,
        means: "an hour alone, after a day and the word for at",
        slots: [day: {:weekday, [1, 5]}],
        said: %{
          en: ["{day} at 9"],
          de: ["{day} um 9"],
          fr: {:not_said, "written with an h, as in the rule time_on_weekday"},
          it: ["{day} alle 9"],
          es: ["[el] {day} a las 9"],
          ja: {:not_said, "written with 時, as in the rule time_on_weekday"}
        },
        tree: {:at, {:weekday, :coming, {:slot, :day}}, {:time, 9, 0, 0}}
      },
      %{
        name: :tonight,
        means: "an hour after the evening or the morning it is in",
        slots: [when: {:choice, [:tonight, :tomorrow_morning, :tomorrow_evening]}],
        said: %{
          en: [
            {[when: :tonight], ["tonight at 8[:00]", "this evening at 8"]},
            {[when: :tomorrow_morning], ["tomorrow morning at 9"]},
            {[when: :tomorrow_evening], ["tomorrow evening at 7:30"]}
          ],
          de: [
            {[when: :tonight], ["heute Abend um 8 [Uhr]", "heute Abend um 20 Uhr"]},
            {[when: :tomorrow_morning], ["morgen (früh|Vormittag) um 9 [Uhr]"]},
            {[when: :tomorrow_evening], ["morgen Abend um 7:30 [Uhr]"]}
          ],
          fr: [
            {[when: :tonight], ["ce soir à 8 h", "ce soir à 20 h"]},
            {[when: :tomorrow_morning], ["demain matin à 9 h"]},
            {[when: :tomorrow_evening], ["demain soir à 7 h 30"]}
          ],
          it: [
            {[when: :tonight], ["stasera alle 8[:00]", "questa sera alle 8"]},
            {[when: :tomorrow_morning], ["domani mattina alle 9", "domattina alle 9"]},
            {[when: :tomorrow_evening], ["domani sera alle 7:30"]}
          ],
          es: [
            {[when: :tonight], ["esta noche a las 8[:00]"]},
            {[when: :tomorrow_morning], ["mañana por la mañana a las 9"]},
            {[when: :tomorrow_evening], ["mañana por la tarde a las 7:30"]}
          ],
          ja: [
            {[when: :tonight], ["今夜[の]8時"]},
            {[when: :tomorrow_morning], ["明日の朝9時"]},
            {[when: :tomorrow_evening], ["明日の夜7時半"]}
          ]
        },
        tree: [
          {[when: :tonight], {:at, {:relative, :day, 0}, {:time, 20, 0, 0}}},
          {[when: :tomorrow_morning], {:at, {:relative, :day, 1}, {:time, 9, 0, 0}}},
          {[when: :tomorrow_evening], {:at, {:relative, :day, 1}, {:time, 19, 30, 0}}}
        ]
      },
      %{
        name: :part_hours_from_now,
        means: "hours that are not whole, counted from now",
        slots: [hours: {:choice, [0.5, 1.5]}],
        said: %{
          en: [
            {[hours: 0.5], ["in half an hour"]},
            {[hours: 1.5], ["in 1.5 hours", "in an hour and a half"]}
          ],
          de: [
            {[hours: 0.5], ["in einer halben Stunde"]},
            {[hours: 1.5], ["in 1,5 Stunden", "in anderthalb Stunden"]}
          ],
          fr: [
            {[hours: 0.5], ["dans une demi-heure"]},
            {[hours: 1.5], ["dans 1,5 heure", "dans une heure et demie"]}
          ],
          it: [
            {[hours: 0.5], ["(tra|fra) mezz'ora"]},
            {[hours: 1.5], ["tra 1,5 ore", "tra un'ora e mezza"]}
          ],
          es: [
            {[hours: 0.5], ["en media hora", "dentro de media hora"]},
            {[hours: 1.5], ["en 1,5 horas", "en una hora y media"]}
          ],
          ja: [
            {[hours: 0.5], ["0.5時間後"]},
            {[hours: 1.5], ["1.5時間後", "1時間半後"]}
          ]
        },
        tree: {:add, :now, {:quantity, {:slot, :hours}, "hour"}}
      },
      %{
        name: :zone_by_offset,
        means: "a time by its distance from Universal Time",
        slots: [],
        said: %{
          en: ["9 am (UTC|GMT)+2 in Tokyo"],
          de: ["9 Uhr (UTC|GMT)+2 in Tokio"],
          fr: ["9:00 (UTC|GMT)+2 à Tokyo"],
          it: ["9:00 (UTC|GMT)+2 a Tokyo"],
          es: ["9:00 (UTC|GMT)+2 en Tokio"],
          ja: ["9:00 (UTC|GMT)+2 を東京で"]
        },
        tree: {:convert, {:in_zone, {:time, 9, 0, 0}, "+02:00"}, {:zone, "Asia/Tokyo"}}
      },
      %{
        name: :time_on_weekday,
        means: "a time on a weekday",
        slots: [day: {:weekday, [1, 5]}, time: {:time, @times}],
        said: %{
          en: ["{day} [at] {time}", "{time} on {day}"],
          de: ["{day} [um] {time}", "{time} am {day}"],
          fr: ["{day} à {time}", "{day} {time.clock}"],
          it: ["{day} {time.alle}"],
          es: ["[el] {day} a las {time}"],
          ja: ["{day}[の]{time}[に]"]
        },
        tree: {:at, {:weekday, :coming, {:slot, :day}}, {:slot, :time}}
      },
      %{
        name: :time_on_date,
        means: "a time on a date",
        slots: [date: {:date, [{2027, 6, 15}, {:nearest, 6, 15}]}, time: {:time, @times}],
        said: %{
          en: ["{date.main} at {time}", "{time} on {date.main}"],
          de: ["[am] {date.main} [um] {time}", "{time} am {date.main}"],
          fr: ["[le] {date.main} à {time}"],
          it: ["[il ]{date.main} {time.alle}"],
          es: ["[el] {date.main} a las {time}"],
          ja: ["{date.main}[の]{time}"]
        },
        tree: {:at, {:slot, :date}, {:slot, :time}}
      }
    ]
  end

  defp spans do
    [
      %{
        name: :time_span,
        means: "the time between two times of day",
        slots: [from: {:time, [{9, 0}, {8, 30}]}, to: {:time, [{17, 0}, {12, 15}]}],
        said: %{
          en: [
            "[from] {from} to {to}",
            "between {from.main} and {to.main}",
            "{from}(-| – |–){to}"
          ],
          de: [
            "[von] {from} bis {to}",
            "zwischen {from.main} und {to.main}",
            "{from}(-| – |–){to}"
          ],
          fr: ["de {from} à {to}", "entre {from.main} et {to.main}", "{from}(-| – |–){to}"],
          it: ["{from.dalle} {to.alle}", "tra {from.le} e {to.le}", "{from}(-| – |–){to}"],
          es: ["de {from} a {to}", "entre las {from.main} y las {to.main}", "{from}(-| – |–){to}"],
          ja: ["{from}から{to}まで", "{from}(〜|～|-|–){to}"]
        },
        tree: {:span, {:slot, :from}, {:slot, :to}}
      },
      %{
        name: :time_difference,
        means: "how far apart two times of day are, whichever is first",
        slots: [from: {:time, [{9, 0}, {17, 30}]}, to: {:time, [{17, 0}, {12, 15}]}],
        said:
          Map.new([:en, :de, :fr, :es, :it, :ja], fn locale ->
            {locale, ["{from.clock} - {to.clock}"]}
          end),
        tree: {:sub, {:slot, :from}, {:slot, :to}}
      },
      %{
        name: :overnight,
        means: "the time from an evening to the morning after",
        slots: [from: {:time, [{22, 0}]}, to: {:time, [{6, 0}, {7, 30}]}],
        said: %{
          en: ["[from] {from} to {to}"],
          de: ["[von] {from} bis {to}"],
          fr: ["de {from} à {to}"],
          it: ["{from.dalle} {to.alle}"],
          es: ["de {from} a {to}"],
          ja: ["{from}から{to}まで"]
        },
        tree: {:span, {:slot, :from}, {:slot, :to}}
      },
      %{
        name: :span_on_day,
        means: "the time between two times of one day",
        slots: [
          day: {:choice, [:tomorrow, :date]},
          from: {:time, [{9, 0}]},
          to: {:time, [{17, 30}]}
        ],
        said: %{
          en: [
            {[day: :tomorrow], ["tomorrow [from] {from} to {to}"]},
            {[day: :date], ["June 15, 2027 from {from} to {to}"]}
          ],
          de: [
            {[day: :tomorrow], ["morgen von {from} bis {to}"]},
            {[day: :date], ["15. Juni 2027 von {from} bis {to}"]}
          ],
          fr: [
            {[day: :tomorrow], ["demain de {from} à {to}"]},
            {[day: :date], ["le 15 juin 2027 de {from} à {to}"]}
          ],
          it: [
            {[day: :tomorrow], ["domani {from.dalle} {to.alle}"]},
            {[day: :date], ["15 giugno 2027 {from.dalle} {to.alle}"]}
          ],
          es: [
            {[day: :tomorrow], ["mañana de {from} a {to}"]},
            {[day: :date], ["15 de junio de 2027 de {from} a {to}"]}
          ],
          ja: [
            {[day: :tomorrow], ["明日[の]{from}から{to}まで"]},
            {[day: :date], ["2027年6月15日[の]{from}から{to}まで"]}
          ]
        },
        tree: [
          {[day: :tomorrow], {:span, {:at, {:relative, :day, 1}, {:slot, :from}}, {:slot, :to}}},
          {[], {:span, {:at, {:date, 2027, 6, 15}, {:slot, :from}}, {:slot, :to}}}
        ]
      },
      %{
        name: :hours_on_another_clock,
        means: "the hours of a day in one place, on the clock of another",
        slots: [],
        said: %{
          en: ["9am to 5pm London in (New York|New York time)"],
          de: ["9 bis 17 Uhr London in New York"],
          fr: ["9h à 17h Londres à New York"],
          it: ["dalle 9 alle 17 Londra a New York", "dalle 9 alle 17 di Londra a New York"],
          es: ["9:00 a 17:00 Londres en Nueva York"],
          ja: ["ロンドン時間9時から17時をニューヨークで", "ロンドンの9時から17時をニューヨークで"]
        },
        tree:
          {:convert, {:span, {:time, 9, 0, 0}, {:in_zone, {:time, 17, 0, 0}, "Europe/London"}},
           {:zone, "America/New_York"}}
      },
      %{
        name: :hours_there,
        means: "the hours of a day in a place, which are on its clock",
        slots: [],
        said: %{
          en: ["9am to 5pm (|in )New York"],
          de: ["9 bis 17 Uhr (|in )New York"],
          fr: ["9h à 17h (|à )New York"],
          it: ["dalle 9:00 alle 17:00 (|a )New York"],
          es: ["9:00 a 17:00 (|en )Nueva York"],
          ja: ["ニューヨークの9時から17時"]
        },
        tree: {:span, {:time, 9, 0, 0}, {:in_zone, {:time, 17, 0, 0}, "America/New_York"}}
      },
      %{
        name: :hours_there_elsewhere,
        means: "the hours of a day in a place that `in` names, on the clock of another",
        slots: [],
        said: %{
          en: ["9am to 5pm in London in New York"],
          de: ["9 bis 17 Uhr in London in New York"],
          fr: ["9h à 17h à Londres à New York"],
          it: ["dalle 9 alle 17 a Londra a New York"],
          es: ["9:00 a 17:00 en Londres en Nueva York"],
          ja: ["ロンドンの9時から17時をニューヨークで"]
        },
        tree:
          {:convert, {:span, {:time, 9, 0, 0}, {:in_zone, {:time, 17, 0, 0}, "Europe/London"}},
           {:zone, "America/New_York"}}
      },
      %{
        name: :time_in_a_place,
        means: "a time in a place, which is on the clock there",
        slots: [time: {:time, [{9, 0}, {18, 30}]}, place: {:place, @places}],
        said: %{
          en: ["{time} (|in ){place}", "in {place} at {time}"],
          de: ["{time} (|in ){place}", "in {place} um {time}"],
          fr: ["{time} (|à ){place}", "à {place} à {time}"],
          it: ["{time} (|a ){place}", "a {place} {time.alle}"],
          es: ["{time} (|en ){place}", "en {place} a las {time}"],
          ja: ["{place}(の|で|時間){time}"]
        },
        tree: {:in_zone, {:slot, :time}, {:slot, :place}}
      },
      %{
        name: :time_there_on_a_day,
        means: "a time in a place on a day",
        slots: [time: {:time, [{9, 0}, {18, 30}]}, place: {:place, @places}],
        said: %{
          en: [
            "tomorrow at {time} in {place}",
            "{time} in {place} tomorrow",
            "{time} tomorrow in {place}"
          ],
          de: ["morgen um {time} in {place}", "{time} in {place} morgen"],
          fr: ["demain à {time} à {place}", "{time} à {place} demain"],
          it: ["domani {time.alle} a {place}", "{time} a {place} domani"],
          es: ["mañana a las {time} en {place}", "{time} en {place} mañana"],
          ja: ["{place}の明日{time}", "明日{place}で{time}"]
        },
        tree: {:in_zone, {:at, {:relative, :day, 1}, {:slot, :time}}, {:slot, :place}}
      },
      %{
        name: :length_beside_time_there,
        means: "a length before or after a time in a place",
        slots: [],
        said: %{
          en: ["6pm in Tokyo - 2 hours", "2 hours before 6pm in Tokyo"],
          de: ["18 Uhr in Tokio - 2 Stunden", "2 Stunden vor 18 Uhr in Tokio"],
          fr: ["18h à Tokyo - 2 heures", "2 heures avant 18h à Tokyo"],
          it: ["18:00 a Tokyo - 2 ore", "2 ore prima delle 18:00 a Tokyo"],
          es: ["18:00 en Tokio - 2 horas", "2 horas antes de las 18:00 en Tokio"],
          ja: ["東京の18時の2時間前"]
        },
        tree: {:sub, {:in_zone, {:time, 18, 0, 0}, "Asia/Tokyo"}, {:quantity, 2, "hour"}}
      },
      %{
        name: :sum_there,
        means: "a sum with a time, which is on the clock of the place after it",
        slots: [],
        said: %{
          en: ["(5pm + 1 hour) in Tokyo"],
          de: ["(17 Uhr + 1 Stunde) in Tokio"],
          fr: ["(17:00 + 1 heure) à Tokyo"],
          it: ["(17:00 + 1 ora) a Tokyo"],
          es: ["(17:00 + 1 hora) en Tokio"],
          ja: [{:not_said, "the place is written before the time and is only its own"}]
        },
        tree: {:in_zone, {:add, {:time, 17, 0, 0}, {:quantity, 1, "hour"}}, "Asia/Tokyo"}
      },
      %{
        name: :now_and_a_length_there,
        means: "the time it will be in a place",
        slots: [],
        said: %{
          en: ["now + 2 hours in Tokyo"],
          de: ["jetzt + 2 Stunden in Tokio"],
          fr: ["maintenant + 2 heures à Tokyo"],
          it: ["adesso + 2 ore a Tokyo"],
          es: ["ahora + 2 horas en Tokio"],
          ja: ["(今+2時間)を東京で"]
        },
        tree: {:convert, {:add, :now, {:quantity, 2, "hour"}}, {:zone, "Asia/Tokyo"}}
      },
      %{
        name: :length_from_now_there,
        means: "the time in a place after a length of time",
        slots: [],
        said: %{
          en: ["(in 2 hours|2 hours from now) in Tokyo"],
          de: ["in 2 Stunden in Tokio"],
          fr: ["dans 2 heures à Tokyo"],
          it: ["(tra|fra) 2 ore a Tokyo"],
          es: ["(en|dentro de) 2 horas en Tokio"],
          ja: ["2時間後を東京で"]
        },
        tree: {:convert, {:add, :now, {:quantity, 2, "hour"}}, {:zone, "Asia/Tokyo"}}
      },
      %{
        name: :length_ago_there,
        means: "the time it was in a place a length of time ago",
        slots: [],
        said: %{
          en: ["2 hours ago in Tokyo"],
          de: ["vor 2 Stunden in Tokio"],
          fr: ["il y a 2 heures à Tokyo"],
          it: ["2 ore fa a Tokyo"],
          es: ["hace 2 horas en Tokio"],
          ja: ["2時間前を東京で"]
        },
        tree: {:convert, {:sub, :now, {:quantity, 2, "hour"}}, {:zone, "Asia/Tokyo"}}
      },
      %{
        name: :time_less_now,
        means: "the time between now and a time of today",
        slots: [time: {:time, [{9, 0}, {18, 0}]}],
        said: %{
          en: ["{time} - now"],
          de: ["{time} - jetzt"],
          fr: ["{time} - maintenant"],
          it: ["{time} - adesso"],
          es: ["{time} - ahora"],
          ja: ["{time} - 今"]
        },
        tree: {:sub, {:slot, :time}, :now}
      },
      %{
        name: :time_to_now,
        means: "how long it is since the last time a clock had an hour",
        slots: [time: {:time, [{9, 0}, {18, 0}]}],
        said: %{
          en: ["{time} to now"],
          de: ["{time} bis jetzt"],
          fr: ["{time} à maintenant"],
          it: ["dalle {time} (ad adesso|a ora|fino ad ora)"],
          es: ["{time} a ahora"],
          ja: ["{time}から今まで"]
        },
        tree: {:span, {:slot, :time}, :now}
      },
      %{
        name: :now_to_time_there,
        means: "how long it is until a time in a place",
        slots: [],
        said: %{
          en: ["now to 6pm (in |)Tokyo"],
          de: ["jetzt bis 18 Uhr (in |)Tokio"],
          fr: ["maintenant à 18h (à |)Tokyo"],
          it: ["(da |)adesso alle 18 a Tokyo"],
          es: ["ahora a 18:00 (en |)Tokio"],
          ja: ["今から東京の18時まで"]
        },
        tree: {:span, :now, {:in_zone, {:time, 18, 0, 0}, "Asia/Tokyo"}}
      },
      %{
        name: :time_to_a_place,
        means: "a time that is converted to a place, and is in none itself",
        slots: [],
        said: %{
          en: ["6pm to Tokyo", "convert 6pm to Tokyo time"],
          de: [{:not_said, "`nach Tokio` is said of a journey"}],
          fr: [{:not_said, "the same word says where a time is"}],
          it: {:not_said, "`a Tokyo` is where the time is"},
          es: [{:not_said, "`a Tokio` is said of a journey"}],
          ja: ["18時を東京で"]
        },
        tree: :refused
      },
      %{
        name: :morning_span_on_day,
        means: "the hours of a morning, on a day",
        slots: [],
        said: %{
          en: ["tomorrow 9am-11am"],
          de: ["morgen 9-11 Uhr"],
          fr: ["demain 9h-11h"],
          it: ["domani 9:00-11:00"],
          es: ["mañana 9h-11h"],
          ja: ["明日9時-11時"]
        },
        tree: {:span, {:at, {:relative, :day, 1}, {:time, 9, 0, 0}}, {:time, 11, 0, 0}}
      },
      %{
        name: :span_less_break,
        means: "the time between two times of day, less a break",
        slots: [
          from: {:time, [{9, 0}]},
          to: {:time, [{17, 30}]},
          length: {:length, [{30, :minute}, {1, :hour}]}
        ],
        said: %{
          en: ["{from} to {to} - {length}"],
          de: ["{from} bis {to} - {length}"],
          fr: ["de {from} à {to} - {length}"],
          it: ["{from.dalle} {to.alle} - {length}"],
          es: ["de {from} a {to} - {length}"],
          ja: ["{from}から{to}まで - {length}"]
        },
        tree: {:span, {:slot, :from}, {:sub, {:slot, :to}, {:slot, :length}}}
      }
    ]
  end

  defp elsewhere do
    [
      %{
        name: :now_elsewhere,
        means: "the time it is in another place",
        slots: [place: {:place, @places}],
        said: %{
          en: [
            "now in {place}",
            "[what] time in {place}",
            "what time is it in {place}[?]",
            "[current] time in {place}[?]"
          ],
          de: ["jetzt in {place}", "Uhrzeit in {place}", "wie spät ist es in {place}[?]"],
          fr: [
            "maintenant à {place}",
            "heure à {place}",
            "heure de {place}",
            "quelle heure est-il à {place}[?]"
          ],
          it: [
            "adesso a {place}",
            "ora a {place}",
            "ora di {place}",
            "che ore sono a {place}[?]",
            "che ora è a {place}[?]"
          ],
          es: [
            "ahora en {place}",
            "hora en {place}",
            "hora de {place}",
            "qué hora es en {place}[?]"
          ],
          ja: ["{place}の(今|時刻)", "{place}は今何時[?]"]
        },
        tree: {:convert, :now, {:zone, {:slot, :place}}}
      },
      %{
        name: :time_elsewhere,
        means: "a time of one place in another",
        slots: [
          time: {:time, [{9, 0}, {18, 30}]},
          from: {:place, ["America/New_York", "Australia/Sydney"]},
          to: {:place, ["Asia/Tokyo", "Europe/London"]}
        ],
        said: %{
          en: ["{time} {from} in {to}", "{time} in {from} to {to}"],
          de: ["{time} {from} in {to}"],
          fr: ["{time} {from} à {to}"],
          it: ["{time} {from} a {to}"],
          es: ["{time} {from} en {to}"],
          ja: ["{from}の{time}を{to}で"]
        },
        tree: {:convert, {:in_zone, {:slot, :time}, {:slot, :from}}, {:zone, {:slot, :to}}}
      },
      %{
        name: :hours_before_an_hour,
        means: "a length before or after an hour",
        slots: [],
        said: %{
          en: ["8 hours before 6am"],
          de: ["8 Stunden vor 6 Uhr"],
          fr: ["8 heures avant 6h"],
          it: ["8 ore prima delle 6"],
          es: ["8 horas antes de las 6"],
          ja: ["6時の8時間前"]
        },
        tree: {:sub, {:time, 6, 0, 0}, {:quantity, 8, "hour"}}
      },
      %{
        name: :time_booked_for,
        means: "the time that a table or a room is booked",
        slots: [],
        said: %{
          en: ["table for 5 at 6pm", "room 5 at 6pm"],
          de: ["(Tisch für|Zimmer) 5 um 18 Uhr"],
          fr: ["table pour 5 à 18h"],
          it: ["tavolo per 5 alle 18:00"],
          es: ["mesa para 5 a las 18:00"],
          ja: ["18時に5人"]
        },
        tree: {:time, 18, 0, 0}
      },
      %{
        name: :day_and_time_booked_for,
        means: "the day and the time that a table is booked",
        slots: [],
        said: %{
          en: ["dinner for 4 tomorrow at 6pm"],
          de: ["Tisch für 4 morgen um 18 Uhr"],
          fr: ["table pour 4 demain à 18h"],
          it: ["tavolo per 4 domani alle 18:00"],
          es: ["mesa para 4 mañana a las 18:00"],
          ja: ["明日18時に4人"]
        },
        tree: {:at, {:relative, :day, 1}, {:time, 18, 0, 0}}
      }
    ]
  end
end
