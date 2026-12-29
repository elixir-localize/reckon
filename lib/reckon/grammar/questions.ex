defmodule Reckon.Grammar.Questions do
  @moduledoc """
  The rules for lines that ask how many of one thing there are in another, and
  for proportions.

  """

  @doc false
  def rules do
    List.flatten([how_many(), proportions()])
  end

  defp how_many do
    [
      %{
        name: :units_in_unit,
        means: "how many of one unit there are in another",
        slots: [
          pair: {:choice, [{"hour", "week"}, {"minute", "day"}, {"month", "year"}]}
        ],
        said: %{
          en: [
            {[pair: {"hour", "week"}], ["[how many] hours in a week[?]"]},
            {[pair: {"minute", "day"}],
             ["how many minutes are [there] in a day[?]", "how many minutes does a day have[?]"]},
            {[pair: {"month", "year"}], ["how many months in a year[?]"]}
          ],
          de: [
            {[pair: {"hour", "week"}],
             ["wie viele Stunden hat eine Woche[?]", "[wie viele] Stunden in einer Woche"]},
            {[pair: {"minute", "day"}], ["wie viele Minuten hat ein Tag[?]"]},
            {[pair: {"month", "year"}], ["wie viele Monate hat ein Jahr[?]"]}
          ],
          fr: [
            {[pair: {"hour", "week"}], ["combien d'heures (dans|en) une semaine[ ?]"]},
            {[pair: {"minute", "day"}], ["combien de minutes dans un jour"]},
            {[pair: {"month", "year"}], ["combien de mois dans un an"]}
          ],
          it: [
            {[pair: {"hour", "week"}],
             ["quante ore (ci sono in|ha) una settimana[?]", "quante ore in una settimana"]},
            {[pair: {"minute", "day"}], ["quanti minuti ha un giorno[?]"]},
            {[pair: {"month", "year"}], ["quanti mesi ha un anno[?]"]}
          ],
          es: [
            {[pair: {"hour", "week"}],
             ["cuántas horas (hay en|tiene) una semana", "cuántas horas en una semana"]},
            {[pair: {"minute", "day"}], ["cuántos minutos tiene un día"]},
            {[pair: {"month", "year"}], ["cuántos meses tiene un año"]}
          ],
          ja: [
            {[pair: {"hour", "week"}], ["1週間は何時間[ですか][？]"]},
            {[pair: {"minute", "day"}], ["1日は何分"]},
            {[pair: {"month", "year"}], ["1年は何か月"]}
          ]
        },
        tree: [
          {[pair: {"hour", "week"}], {:convert, {:quantity, 1, "week"}, {:unit, "hour"}}},
          {[pair: {"minute", "day"}], {:convert, {:quantity, 1, "day"}, {:unit, "minute"}}},
          {[pair: {"month", "year"}], {:convert, {:quantity, 1, "year"}, {:unit, "month"}}}
        ]
      },
      %{
        name: :days_in_month,
        means: "how many days a month has",
        slots: [month: {:month, [2, 6, 12]}],
        said: %{
          en: ["[how many] days in {month}[?]", "how many days does {month} have[?]"],
          de: ["wie viele Tage hat (|der ){month}[?]", "[wie viele] Tage im {month}"],
          fr: ["[combien de] jours en {month}"],
          it: ["quanti giorni ha {month}[?]", "[quanti] giorni (a|in) {month}"],
          es: ["cuántos días tiene {month}", "[cuántos] días en {month}"],
          ja: ["{month}は何日"]
        },
        tree: {:convert, {:month, :nearest, {:slot, :month}}, {:unit, "day"}}
      },
      %{
        name: :days_in_year,
        means: "how many days a year has",
        slots: [year: {:year, [2027, 2028]}],
        said: %{
          en: ["[how many] days in {year}[?]"],
          de: ["wie viele Tage hat [das Jahr] {year}[?]"],
          fr: ["[combien de] jours en {year}"],
          it: ["[quanti] giorni nel {year}[?]"],
          es: ["cuántos días tiene {year}", "[cuántos] días en {year}"],
          ja: ["{year}年は何日"]
        },
        tree: {:convert, {:year, {:slot, :year}}, {:unit, "day"}}
      }
    ]
  end

  defp proportions do
    [
      %{
        name: :how_long_until,
        means: "how far off a day or a time is",
        slots: [day: {:choice, [:day, :time]}],
        said: %{
          en: [
            {[day: :day], ["how long until June 1[?]"]},
            {[day: :time], ["how long until 5 pm[?]"]}
          ],
          de: [
            {[day: :day], ["wie lange [noch] bis 1. Juni[?]", "wie lange bis zum 1. Juni"]},
            {[day: :time], ["wie lange [noch] bis 17 Uhr[?]"]}
          ],
          fr: [
            {[day: :day], ["combien de temps (jusqu'au|avant le) 1er juin"]},
            {[day: :time], ["combien de temps jusqu'à 17 h"]}
          ],
          it: [
            {[day: :day], ["quanto [tempo] manca al 1 giugno[?]"]},
            {[day: :time], ["quanto [tempo] manca alle 17:00[?]"]}
          ],
          es: [
            {[day: :day], ["cuánto [tiempo] falta para el 1 de junio"]},
            {[day: :time], ["cuánto [tiempo] falta para las 17:00"]}
          ],
          ja: {:not_said, "asked in a unit, `6月1日まであと何日`"}
        },
        tree: [
          {[day: :day], {:until, :length, {:date, :nearest, 6, 1}}},
          {[day: :time], {:until, :length, {:time, 17, 0, 0}}}
        ]
      },
      %{
        name: :how_long_since,
        means: "how long it is since a day, and how old it makes somebody",
        slots: [],
        said: %{
          en: ["how long since June 1, 1980[?]", "how old if born June 1, 1980[?]"],
          de: ["wie lange seit 1. Juni 1980", "wie alt wenn geboren am 1. Juni 1980"],
          fr: ["combien de temps depuis le 1er juin 1980"],
          it: ["quanto tempo dal 1 giugno 1980"],
          es: ["cuánto tiempo desde el 1 de junio de 1980"],
          ja: {:not_said, "asked in a unit, `1980年6月1日から何年`"}
        },
        tree: {:since, :length, {:date, 1980, 6, 1}}
      },
      %{
        name: :proportion,
        means: "the number that is to one as two others are to each other",
        slots: [hole: {:choice, [1, 2, 3, 4]}],
        said: %{
          en: [
            {[hole: 1], ["what is to 10 as 3 is to 6[?]"]},
            {[hole: 2], ["5 is to what as 3 is to 6[?]"]},
            {[hole: 3], ["5 is to 10 as what is to 6[?]"]},
            {[hole: 4], ["5 is to 10 as 3 is to what[?]"]}
          ],
          de: [
            {[hole: 1], ["was verhält sich zu 10 wie 3 zu 6"]},
            {[hole: 2], ["5 verhält sich zu was wie 3 zu 6"]},
            {[hole: 3], ["5 verhält sich zu 10 wie was zu 6"]},
            {[hole: 4], ["5 verhält sich zu 10 wie 3 zu was"]}
          ],
          fr: [
            {[hole: 1], ["quoi est à 10 ce que 3 est à 6"]},
            {[hole: 2], ["5 est à quoi ce que 3 est à 6"]},
            {[hole: 3], ["5 est à 10 ce que quoi est à 6"]},
            {[hole: 4], ["5 est à 10 ce que 3 est à quoi"]}
          ],
          it: [
            {[hole: 1], ["quanto sta a 10 come 3 sta a 6"]},
            {[hole: 2], ["5 sta a quanto come 3 sta a 6"]},
            {[hole: 3], ["5 sta a 10 come quanto sta a 6"]},
            {[hole: 4], ["5 sta a 10 come 3 sta a quanto"]}
          ],
          es: [
            {[hole: 1], ["qué es a 10 como 3 es a 6"]},
            {[hole: 2], ["5 es a qué como 3 es a 6"]},
            {[hole: 3], ["5 es a 10 como qué es a 6"]},
            {[hole: 4], ["5 es a 10 como 3 es a qué"]}
          ],
          ja: {:not_said, "written as a sum, `10 × 3 ÷ 5`"}
        },
        tree: [
          {[hole: 1], {:proportion, {:number, 6}, {:number, 10}, {:number, 3}}},
          {[hole: 2], {:proportion, {:number, 3}, {:number, 5}, {:number, 6}}},
          {[hole: 3], {:proportion, {:number, 10}, {:number, 5}, {:number, 6}}},
          {[hole: 4], {:proportion, {:number, 5}, {:number, 10}, {:number, 3}}}
        ]
      },
      %{
        name: :day_asked,
        means: "which day it will be or was",
        slots: [],
        said: %{
          en: ["what day is it in 100 days[?]", "what date will it be in 100 days[?]"],
          de: ["welcher Tag ist in 100 Tagen[?]"],
          fr: ["quel jour (serons-nous|sera-t-on) dans 100 jours"],
          it: ["che (giorno|data) sarà tra 100 giorni[?]"],
          es: ["qué (día|fecha) será dentro de 100 días"],
          ja: ["100日後は何日[ですか]", "100日後は何月何日"]
        },
        tree: {:add, {:relative, :day, 0}, {:quantity, 100, "day"}}
      },
      %{
        name: :weekday_asked,
        means: "which weekday it will be or was",
        slots: [],
        said: %{
          en: ["what day of the week is it in 100 days[?]", "what weekday is it in 100 days"],
          de: ["welcher Wochentag ist in 100 Tagen[?]"],
          fr: ["quel jour de la semaine (|serons-nous )dans 100 jours"],
          it: ["che giorno della settimana sarà tra 100 giorni[?]"],
          es: ["qué día de la semana será dentro de 100 días"],
          ja: ["100日後は何曜日[ですか]"]
        },
        tree: {:weekday_of, {:add, {:relative, :day, 0}, {:quantity, 100, "day"}}}
      },
      %{
        name: :week_number,
        means: "the number of the week that a day is in, by the weeks of the reader's territory",
        slots: [date: {:date, [{2027, 6, 5}, {2027, 1, 1}, {2026, 12, 28}]}],
        said: %{
          en: ["week number (of|for) {date.main}", "what week (is|was) {date.main}[?]"],
          de: [
            "welche (Kalenderwoche|KW) ist der {date.main}[?]",
            "(Kalenderwoche|KW) am {date.main}"
          ],
          fr: ["numéro de semaine du {date.main}", "quelle semaine est le {date.main}[?]"],
          it: ["numero della settimana {date.del}", "che settimana è {date.il}[?]"],
          es: ["número de semana del {date.main}", "en qué semana cae el {date.main}[?]"],
          ja: ["{date.main}は(何週目|第何週)[ですか][?]", "{date.main}の週番号"]
        },
        tree: {:place_in_year, :week, {:slot, :date}}
      },
      %{
        name: :iso_week_number,
        means: "the number of the week that a day is in, by ISO 8601",
        slots: [date: {:date, [{2027, 6, 5}, {2027, 1, 1}]}],
        said: %{
          en: ["ISO week number of {date.main}"],
          de: {:not_said, "`KW` is that week already"},
          fr: ["ISO numéro de semaine du {date.main}"],
          it: ["ISO numero della settimana {date.del}"],
          es: ["ISO número de semana del {date.main}"],
          ja: ["ISO {date.main}の週番号"]
        },
        tree: {:place_in_year, :iso_week, {:slot, :date}}
      },
      %{
        name: :week_number_now,
        means: "the number of this week",
        slots: [],
        said: %{
          en: ["what week (is it|number is it)[?]", "current week number"],
          de: ["welche (Kalenderwoche|KW) haben wir[?]", "aktuelle KW"],
          fr: ["en quelle semaine sommes-nous"],
          it: ["in che settimana siamo[?]"],
          es: ["en qué semana estamos"],
          ja: {:not_said, "names the day, `今日は第何週`"}
        },
        tree: {:place_in_year, :week, {:relative, :day, 0}}
      },
      %{
        name: :day_of_year,
        means: "the number of a day in its year",
        slots: [date: {:date, [{2027, 6, 5}, {2028, 12, 31}]}],
        said: %{
          en: ["what day of the year is {date.main}[?]"],
          de: ["welcher Tag des Jahres ist der {date.main}[?]"],
          fr: ["quel jour de l'année est le {date.main}[?]"],
          it: ["che giorno dell'anno è {date.il}[?]"],
          es: ["qué día del año es el {date.main}[?]"],
          ja: ["{date.main}は年の何日目[?]"]
        },
        tree: {:place_in_year, :day, {:slot, :date}}
      },
      %{
        name: :leap_year,
        means: "whether a year is a leap year",
        slots: [year: {:year, [2028, 2027, 2100, 2000]}],
        said: %{
          en: ["is {year} a leap year[?]"],
          de: ["ist {year} ein Schaltjahr[?]"],
          fr: ["{year} est-elle [une année ]bissextile[?]"],
          it: ["il {year} è [un anno ]bisestile[?]"],
          es: ["es {year} [un año ]bisiesto[?]"],
          ja: ["{year}年は(うるう年|閏年)[ですか][?]"]
        },
        tree: {:leap_year?, {:year, {:slot, :year}}}
      },
      %{
        name: :time_until,
        means: "how long it is until a time of day",
        slots: [],
        said: %{
          en: ["time until 5 pm"],
          de: ["Zeit bis 17 Uhr"],
          fr: ["temps jusqu'à 17 h"],
          it: ["tempo fino alle 17:00"],
          es: ["tiempo hasta las 17:00"],
          ja: {:not_said, "asked in a unit, `17時まで何時間`"}
        },
        tree: {:until, :length, {:time, 17, 0, 0}}
      },
      %{
        name: :time_since,
        means: "how long it is since a time of day",
        slots: [],
        said: %{
          en: ["(time|how long) since 9 am[?]"],
          de: ["wie lange seit 9 Uhr[?]"],
          fr: ["combien de temps depuis 9 h"],
          it: ["quanto tempo dalle 9:00"],
          es: ["cuánto tiempo desde las 9:00"],
          ja: {:not_said, "asked in a unit, `9時から何時間`"}
        },
        tree: {:since, :length, {:time, 9, 0, 0}}
      },
      %{
        name: :one_held_in_another,
        means: "how many of one unit there are in one of another",
        slots: [],
        said: %{
          en: ["how many inches (are |)in a foot", "inches in a foot"],
          de: ["(wie viele |)Zoll in einem Fuß"],
          fr: ["(combien de |)pouces dans un pied"],
          it: ["(quanti |)pollici in un piede"],
          es: ["(cuántas |)pulgadas en un pie"],
          ja: ["1フィートは何インチ"]
        },
        tree: {:convert, {:quantity, 1, "foot"}, {:unit, "inch"}}
      },
      %{
        name: :age_in_other_words,
        means: "the age of someone, in other words than how old they are",
        slots: [],
        said: %{
          en: [
            "age (born|if born|when born) March 3, 1985",
            "age of someone born March 3, 1985",
            "born March 3, 1985, how old"
          ],
          de: ["Alter bei Geburt am 3. März 1985"],
          fr: ["âge si né le 3 mars 1985"],
          it: ["quanti anni ha chi è nato il 3 marzo 1985", "età di chi è nato il 3 marzo 1985"],
          es: [
            "cuántos años tiene alguien nacido el 3 de marzo de 1985",
            "edad si nació el 3 de marzo de 1985"
          ],
          ja: {:not_said, "does not ask this"}
        },
        tree: {:since, :length, {:date, 1985, 3, 3}}
      }
    ]
  end
end
