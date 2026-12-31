defmodule Reckon.Grammar.Dates do
  @moduledoc """
  The rules for days and longer periods.

  """

  @units [:day, :week, :month, :year]
  @lengths for unit <- @units, count <- [1, 2, 12], do: {count, unit}
  @short_lengths for unit <- @units, count <- [1, 2], do: {count, unit}
  @days [{2027, 3, 8}, {2027, 1, 31}, {2027, 6, 1}]

  @doc false
  def rules do
    List.flatten([
      from_now(),
      near(),
      weekdays(),
      calendar(),
      weeks(),
      inside(),
      moved(),
      named()
    ])
  end

  defp from_now do
    [
      %{
        name: :after_now,
        means: "a length of time counted forward from now",
        slots: [length: {:length, @lengths}],
        said: %{
          en: ["in {length}", "{length} from (today|now)"],
          de: ["in {length.dative}", "heute in {length.dative}"],
          fr: ["dans {length}"],
          it: ["(tra|fra) {length}"],
          es: ["(en|dentro de) {length}"],
          ja: ["{length}後[に]", "今日から{length}後"]
        },
        tree: {:add, {:relative, :day, 0}, {:slot, :length}}
      },
      %{
        name: :before_now,
        means: "a length of time counted back from now",
        slots: [length: {:length, @lengths}],
        said: %{
          en: ["{length} ago"],
          de: ["vor {length.dative}"],
          fr: ["il y a {length}"],
          it: ["{length} fa"],
          es: ["hace {length}"],
          ja: ["{length}前[に]"]
        },
        tree: {:sub, {:relative, :day, 0}, {:slot, :length}}
      }
    ]
  end

  defp named do
    [
      %{
        name: :holiday,
        means: "a day with a name, the nearest one there is",
        slots: [
          holiday: {:choice, ["Christmas Day", "Easter Sunday", "New Year’s Eve", "Halloween"]}
        ],
        said: %{
          en: [
            {[holiday: "Christmas Day"], ["[when is] Christmas[?]"]},
            {[holiday: "Easter Sunday"], ["[when is] Easter[?]"]},
            {[holiday: "New Year’s Eve"], ["[when is] New Year's Eve[?]"]},
            {[holiday: "Halloween"], ["[when is] Halloween[?]"]}
          ],
          de: [
            {[holiday: "Christmas Day"], ["[wann ist] Weihnachten[?]"]},
            {[holiday: "Easter Sunday"], ["[wann ist] Ostern[?]"]},
            {[holiday: "New Year’s Eve"], ["[wann ist] Silvester[?]"]},
            {[holiday: "Halloween"], ["[wann ist] Halloween[?]"]}
          ],
          fr: [
            {[holiday: "Christmas Day"], ["[quand est] Noël[ ?]"]},
            {[holiday: "Easter Sunday"], ["[quand est] Pâques[ ?]"]},
            {[holiday: "New Year’s Eve"], ["[quand est] la Saint-Sylvestre[ ?]"]},
            {[holiday: "Halloween"], ["[quand est] Halloween[ ?]"]}
          ],
          it: [
            {[holiday: "Christmas Day"], ["[quando è] Natale[?]"]},
            {[holiday: "Easter Sunday"], ["[quando è] Pasqua[?]"]},
            {[holiday: "New Year’s Eve"], ["[quando è] San Silvestro[?]"]},
            {[holiday: "Halloween"], ["[quando è] Halloween[?]"]}
          ],
          es: [
            {[holiday: "Christmas Day"], ["Navidad"]},
            {[holiday: "Easter Sunday"], ["Pascua"]},
            {[holiday: "New Year’s Eve"], ["Nochevieja"]},
            {[holiday: "Halloween"], ["Halloween"]}
          ],
          ja: [
            {[holiday: "Christmas Day"], ["クリスマス"]},
            {[holiday: "Easter Sunday"], ["イースター"]},
            {[holiday: "New Year’s Eve"], ["大晦日"]},
            {[holiday: "Halloween"], ["ハロウィン"]}
          ]
        },
        tree: {:holiday, :nearest, {:slot, :holiday}}
      },
      %{
        name: :holiday_in_year,
        means: "a day with a name, in a year",
        slots: [
          holiday: {:choice, ["Christmas Day", "Easter Sunday", "Halloween"]},
          year: {:year, [2027, 2028, 2031]}
        ],
        said: %{
          en: [
            {[holiday: "Christmas Day"], ["Christmas [in] {year}"]},
            {[holiday: "Easter Sunday"], ["Easter [in] {year}"]},
            {[holiday: "Halloween"], ["Halloween [in] {year}"]}
          ],
          de: [
            {[holiday: "Christmas Day"], ["Weihnachten {year}"]},
            {[holiday: "Easter Sunday"], ["Ostern {year}"]},
            {[holiday: "Halloween"], ["Halloween {year}"]}
          ],
          fr: [
            {[holiday: "Christmas Day"], ["Noël {year}"]},
            {[holiday: "Easter Sunday"], ["Pâques {year}"]},
            {[holiday: "Halloween"], ["Halloween {year}"]}
          ],
          it: [
            {[holiday: "Christmas Day"], ["Natale [del] {year}"]},
            {[holiday: "Easter Sunday"], ["Pasqua [del] {year}"]},
            {[holiday: "Halloween"], ["Halloween [del] {year}"]}
          ],
          es: [
            {[holiday: "Christmas Day"], ["Navidad [de] {year}"]},
            {[holiday: "Easter Sunday"], ["Pascua [de] {year}"]},
            {[holiday: "Halloween"], ["Halloween [de] {year}"]}
          ],
          ja: [
            {[holiday: "Christmas Day"], ["{year}年のクリスマス"]},
            {[holiday: "Easter Sunday"], ["{year}年のイースター"]},
            {[holiday: "Halloween"], ["{year}年のハロウィン"]}
          ]
        },
        tree: {:holiday, {:slot, :year}, {:slot, :holiday}}
      },
      %{
        name: :holiday_next_year,
        means: "a day with a name, in the year after this one",
        slots: [holiday: {:choice, ["Christmas Day", "Easter Sunday", "Halloween"]}],
        said: %{
          en: [
            {[holiday: "Christmas Day"], ["Christmas next year"]},
            {[holiday: "Easter Sunday"], ["Easter next year"]},
            {[holiday: "Halloween"], ["Halloween next year"]}
          ],
          de: [
            {[holiday: "Christmas Day"], ["Weihnachten nächstes Jahr"]},
            {[holiday: "Easter Sunday"], ["Ostern nächstes Jahr"]},
            {[holiday: "Halloween"], ["Halloween nächstes Jahr"]}
          ],
          fr: [
            {[holiday: "Christmas Day"], ["Noël l'année prochaine"]},
            {[holiday: "Easter Sunday"], ["Pâques l'année prochaine"]},
            {[holiday: "Halloween"], ["Halloween l'année prochaine"]}
          ],
          it: [
            {[holiday: "Christmas Day"], ["Natale (dell'anno prossimo|del prossimo anno)"]},
            {[holiday: "Easter Sunday"], ["Pasqua (dell'anno prossimo|del prossimo anno)"]},
            {[holiday: "Halloween"], ["Halloween (dell'anno prossimo|del prossimo anno)"]}
          ],
          es: [
            {[holiday: "Christmas Day"], ["Navidad del próximo año"]},
            {[holiday: "Easter Sunday"], ["Pascua del próximo año"]},
            {[holiday: "Halloween"], ["Halloween del próximo año"]}
          ],
          ja: [
            {[holiday: "Christmas Day"], ["来年のクリスマス"]},
            {[holiday: "Easter Sunday"], ["来年のイースター"]},
            {[holiday: "Halloween"], ["来年のハロウィン"]}
          ]
        },
        tree: {:holiday, {:relative, 1}, {:slot, :holiday}}
      },
      %{
        name: :last_holiday,
        means: "the last day of a name there was",
        slots: [holiday: {:choice, ["Christmas Day", "Easter Sunday", "Halloween"]}],
        said: %{
          en: [
            {[holiday: "Christmas Day"], ["last Christmas"]},
            {[holiday: "Easter Sunday"], ["last Easter"]},
            {[holiday: "Halloween"], ["last Halloween"]}
          ],
          de: [
            {[holiday: "Christmas Day"], ["letztes Weihnachten"]},
            {[holiday: "Easter Sunday"], ["letztes Ostern"]},
            {[holiday: "Halloween"], ["letztes Halloween"]}
          ],
          fr: [
            {[holiday: "Christmas Day"], ["Noël dernier"]},
            {[holiday: "Easter Sunday"], ["Pâques dernier"]},
            {[holiday: "Halloween"], ["Halloween dernier"]}
          ],
          it: [
            {[holiday: "Christmas Day"], ["Natale scorso", "lo scorso Natale"]},
            {[holiday: "Easter Sunday"], ["Pasqua scorsa", "la scorsa Pasqua"]},
            {[holiday: "Halloween"], ["Halloween scorso", "lo scorso Halloween"]}
          ],
          es: [
            {[holiday: "Christmas Day"], ["Navidad (pasado|pasada)"]},
            {[holiday: "Easter Sunday"], ["Pascua (pasado|pasada)"]},
            {[holiday: "Halloween"], ["Halloween (pasado|pasada)"]}
          ],
          ja: [
            {[holiday: "Christmas Day"], ["前のクリスマス"]},
            {[holiday: "Easter Sunday"], ["前のイースター"]},
            {[holiday: "Halloween"], ["前のハロウィン"]}
          ]
        },
        tree: {:holiday, :last, {:slot, :holiday}}
      },
      %{
        name: :next_holiday,
        means: "the next day of a name there is",
        slots: [holiday: {:choice, ["Christmas Day", "Easter Sunday", "Halloween"]}],
        said: %{
          en: [
            {[holiday: "Christmas Day"], ["next Christmas"]},
            {[holiday: "Easter Sunday"], ["next Easter"]},
            {[holiday: "Halloween"], ["next Halloween"]}
          ],
          de: [
            {[holiday: "Christmas Day"], ["nächstes Weihnachten"]},
            {[holiday: "Easter Sunday"], ["nächstes Ostern"]},
            {[holiday: "Halloween"], ["nächstes Halloween"]}
          ],
          fr: [
            {[holiday: "Christmas Day"], ["Noël prochain"]},
            {[holiday: "Easter Sunday"], ["Pâques prochain"]},
            {[holiday: "Halloween"], ["Halloween prochain"]}
          ],
          it: [
            {[holiday: "Christmas Day"], ["[il ]prossimo Natale", "Natale prossimo"]},
            {[holiday: "Easter Sunday"], ["[la ]prossima Pasqua", "Pasqua prossima"]},
            {[holiday: "Halloween"], ["[il ]prossimo Halloween", "Halloween prossimo"]}
          ],
          es: [
            {[holiday: "Christmas Day"], ["(próximo|próxima) Navidad", "Navidad que viene"]},
            {[holiday: "Easter Sunday"], ["(próximo|próxima) Pascua", "Pascua que viene"]},
            {[holiday: "Halloween"], ["(próximo|próxima) Halloween", "Halloween que viene"]}
          ],
          ja: [
            {[holiday: "Christmas Day"], ["次のクリスマス"]},
            {[holiday: "Easter Sunday"], ["次のイースター"]},
            {[holiday: "Halloween"], ["次のハロウィン"]}
          ]
        },
        tree: {:holiday, :next, {:slot, :holiday}}
      },
      %{
        name: :days_until_holiday,
        means: "how many days it is until a day with a name",
        slots: [
          holiday: {:choice, ["Christmas Day", "Easter Sunday", "New Year’s Eve", "Halloween"]}
        ],
        said: %{
          en: [
            {[holiday: "Christmas Day"], ["[how many] days until Christmas[?]"]},
            {[holiday: "Easter Sunday"], ["[how many] days until Easter[?]"]},
            {[holiday: "New Year’s Eve"], ["[how many] days until New Year's Eve[?]"]},
            {[holiday: "Halloween"], ["[how many] days until Halloween[?]"]}
          ],
          de: [
            {[holiday: "Christmas Day"], ["[wie viele] Tage bis Weihnachten[?]"]},
            {[holiday: "Easter Sunday"], ["[wie viele] Tage bis Ostern[?]"]},
            {[holiday: "New Year’s Eve"], ["[wie viele] Tage bis Silvester[?]"]},
            {[holiday: "Halloween"], ["[wie viele] Tage bis Halloween[?]"]}
          ],
          fr: [
            {[holiday: "Christmas Day"], ["[combien de] jours (avant|jusqu'à) Noël"]},
            {[holiday: "Easter Sunday"], ["[combien de] jours (avant|jusqu'à) Pâques"]},
            {[holiday: "New Year’s Eve"],
             ["[combien de] jours (avant|jusqu'à) la Saint-Sylvestre"]},
            {[holiday: "Halloween"], ["[combien de] jours (avant|jusqu'à) Halloween"]}
          ],
          it: [
            {[holiday: "Christmas Day"],
             ["[quanti] giorni fino a Natale[?]", "quanti giorni mancano a Natale[?]"]},
            {[holiday: "Easter Sunday"], ["[quanti] giorni fino a Pasqua[?]"]},
            {[holiday: "New Year’s Eve"], ["[quanti] giorni fino a San Silvestro[?]"]},
            {[holiday: "Halloween"], ["[quanti] giorni fino a Halloween[?]"]}
          ],
          es: [
            {[holiday: "Christmas Day"], ["[cuántos] días hasta Navidad"]},
            {[holiday: "Easter Sunday"], ["[cuántos] días hasta Pascua"]},
            {[holiday: "New Year’s Eve"], ["[cuántos] días hasta Nochevieja"]},
            {[holiday: "Halloween"], ["[cuántos] días hasta Halloween"]}
          ],
          ja: [
            {[holiday: "Christmas Day"], ["クリスマスまで[あと]何日"]},
            {[holiday: "Easter Sunday"], ["イースターまで[あと]何日"]},
            {[holiday: "New Year’s Eve"], ["大晦日まで[あと]何日"]},
            {[holiday: "Halloween"], ["ハロウィンまで[あと]何日"]}
          ]
        },
        tree: {:until, "day", {:holiday, :nearest, {:slot, :holiday}}}
      },
      %{
        name: :after_holiday,
        means: "a length of time after a day with a name",
        slots: [
          holiday: {:choice, ["Christmas Day", "Easter Sunday", "Halloween"]},
          length: {:length, [{3, :day}, {2, :week}]}
        ],
        said: %{
          en: [
            {[holiday: "Christmas Day"], ["{length} after Christmas"]},
            {[holiday: "Easter Sunday"], ["{length} after Easter"]},
            {[holiday: "Halloween"], ["{length} after Halloween"]}
          ],
          de: [
            {[holiday: "Christmas Day"], ["{length} nach Weihnachten"]},
            {[holiday: "Easter Sunday"], ["{length} nach Ostern"]},
            {[holiday: "Halloween"], ["{length} nach Halloween"]}
          ],
          fr: [
            {[holiday: "Christmas Day"], ["{length} après Noël"]},
            {[holiday: "Easter Sunday"], ["{length} après Pâques"]},
            {[holiday: "Halloween"], ["{length} après Halloween"]}
          ],
          it: [
            {[holiday: "Christmas Day"], ["{length} dopo Natale"]},
            {[holiday: "Easter Sunday"], ["{length} dopo Pasqua"]},
            {[holiday: "Halloween"], ["{length} dopo Halloween"]}
          ],
          es: [
            {[holiday: "Christmas Day"], ["{length} después de Navidad"]},
            {[holiday: "Easter Sunday"], ["{length} después de Pascua"]},
            {[holiday: "Halloween"], ["{length} después de Halloween"]}
          ],
          ja: [
            {[holiday: "Christmas Day"], ["クリスマスの{length}後"]},
            {[holiday: "Easter Sunday"], ["イースターの{length}後"]},
            {[holiday: "Halloween"], ["ハロウィンの{length}後"]}
          ]
        },
        tree: {:add, {:holiday, :nearest, {:slot, :holiday}}, {:slot, :length}}
      },
      %{
        name: :before_holiday,
        means: "a length of time before a day with a name",
        slots: [
          holiday: {:choice, ["Christmas Day", "Easter Sunday", "Halloween"]},
          length: {:length, [{3, :day}, {2, :week}]}
        ],
        said: %{
          en: [
            {[holiday: "Christmas Day"], ["{length} before Christmas"]},
            {[holiday: "Easter Sunday"], ["{length} before Easter"]},
            {[holiday: "Halloween"], ["{length} before Halloween"]}
          ],
          de: [
            {[holiday: "Christmas Day"], ["{length} vor Weihnachten"]},
            {[holiday: "Easter Sunday"], ["{length} vor Ostern"]},
            {[holiday: "Halloween"], ["{length} vor Halloween"]}
          ],
          fr: [
            {[holiday: "Christmas Day"], ["{length} avant Noël"]},
            {[holiday: "Easter Sunday"], ["{length} avant Pâques"]},
            {[holiday: "Halloween"], ["{length} avant Halloween"]}
          ],
          it: [
            {[holiday: "Christmas Day"], ["{length} prima di Natale"]},
            {[holiday: "Easter Sunday"], ["{length} prima di Pasqua"]},
            {[holiday: "Halloween"], ["{length} prima di Halloween"]}
          ],
          es: [
            {[holiday: "Christmas Day"], ["{length} antes de Navidad"]},
            {[holiday: "Easter Sunday"], ["{length} antes de Pascua"]},
            {[holiday: "Halloween"], ["{length} antes de Halloween"]}
          ],
          ja: [
            {[holiday: "Christmas Day"], ["クリスマスの{length}前"]},
            {[holiday: "Easter Sunday"], ["イースターの{length}前"]},
            {[holiday: "Halloween"], ["ハロウィンの{length}前"]}
          ]
        },
        tree: {:sub, {:holiday, :nearest, {:slot, :holiday}}, {:slot, :length}}
      },
      %{
        name: :every_holiday,
        means: "a day with a name, in every year",
        slots: [holiday: {:choice, ["Christmas Day", "Easter Sunday", "Halloween"]}],
        said: %{
          en: [
            {[holiday: "Christmas Day"], ["every Christmas", "Christmas every year"]},
            {[holiday: "Easter Sunday"], ["every Easter", "Easter every year"]},
            {[holiday: "Halloween"], ["every Halloween", "Halloween every year"]}
          ],
          de: [
            {[holiday: "Christmas Day"], ["jedes Weihnachten"]},
            {[holiday: "Easter Sunday"], ["jedes Ostern"]},
            {[holiday: "Halloween"], ["jedes Halloween"]}
          ],
          fr: [
            {[holiday: "Christmas Day"], ["chaque Noël"]},
            {[holiday: "Easter Sunday"], ["chaque Pâques"]},
            {[holiday: "Halloween"], ["chaque Halloween"]}
          ],
          it: [
            {[holiday: "Christmas Day"], ["ogni Natale"]},
            {[holiday: "Easter Sunday"], ["ogni Pasqua"]},
            {[holiday: "Halloween"], ["ogni Halloween"]}
          ],
          es: [
            {[holiday: "Christmas Day"], ["cada Navidad"]},
            {[holiday: "Easter Sunday"], ["cada Pascua"]},
            {[holiday: "Halloween"], ["cada Halloween"]}
          ],
          ja: [
            {[holiday: "Christmas Day"], ["毎年クリスマス"]},
            {[holiday: "Easter Sunday"], ["毎年イースター"]},
            {[holiday: "Halloween"], ["毎年ハロウィン"]}
          ]
        },
        tree: {:repeat, {1, "year"}, [holiday: {:slot, :holiday}], []}
      },
      %{
        name: :mothers_day,
        means: "a day whose date is that of the reader's territory",
        slots: [year: {:year, [2027, 2028, 2031]}],
        said: %{
          en: ["Mother's Day {year}"],
          de: ["Muttertag {year}"],
          fr: ["fête des mères {year}"],
          it: ["Festa della mamma {year}"],
          es: ["Día de la Madre {year}"],
          ja: ["{year}年の母の日"]
        },
        tree: {:holiday, {:slot, :year}, "Mother’s Day"}
      }
    ]
  end

  defp near do
    [
      %{
        name: :near_day,
        means: "a day named by how far it is from today",
        slots: [offset: {:choice, -2..2}],
        said: %{
          en: [
            {[offset: -2], ["the day before yesterday"]},
            {[offset: -1], ["yesterday"]},
            {[offset: 0], ["today"]},
            {[offset: 1], ["tomorrow"]},
            {[offset: 2], ["the day after tomorrow"]}
          ],
          de: [
            {[offset: -2], ["vorgestern"]},
            {[offset: -1], ["gestern"]},
            {[offset: 0], ["heute"]},
            {[offset: 1], ["morgen"]},
            {[offset: 2], ["übermorgen"]}
          ],
          fr: [
            {[offset: -2], ["avant-hier"]},
            {[offset: -1], ["hier"]},
            {[offset: 0], ["aujourd'hui"]},
            {[offset: 1], ["demain"]},
            {[offset: 2], ["après-demain"]}
          ],
          it: [
            {[offset: -2], ["l'altro ieri", "avantieri"]},
            {[offset: -1], ["ieri"]},
            {[offset: 0], ["oggi"]},
            {[offset: 1], ["domani"]},
            {[offset: 2], ["dopodomani"]}
          ],
          es: [
            {[offset: -2], ["anteayer", "antes de ayer"]},
            {[offset: -1], ["ayer"]},
            {[offset: 0], ["hoy"]},
            {[offset: 1], ["mañana"]},
            {[offset: 2], ["pasado mañana"]}
          ],
          ja: [
            {[offset: -2], ["一昨日", "おととい"]},
            {[offset: -1], ["昨日"]},
            {[offset: 0], ["今日", "本日"]},
            {[offset: 1], ["明日"]},
            {[offset: 2], ["明後日", "あさって"]}
          ]
        },
        tree: {:relative, :day, {:slot, :offset}}
      },
      %{
        name: :near_period,
        means: "a week, a month or a year named by how far it is from this one",
        slots: [unit: {:period, [:week, :month, :year]}, offset: {:choice, -2..2}],
        said: %{
          en: [
            {[offset: -2], ["the {unit} before last"]},
            {[offset: -1], ["last {unit}"]},
            {[offset: 0], ["this {unit}"]},
            {[offset: 1], ["next {unit}"]},
            {[offset: 2], ["the {unit} after next"]}
          ],
          de: [
            {[unit: :week, offset: -2], ["vorletzte Woche"]},
            {[unit: :week, offset: -1], ["letzte Woche", "in der letzten Woche"]},
            {[unit: :week, offset: 0], ["diese Woche", "in dieser Woche"]},
            {[unit: :week, offset: 1], ["(nächste|kommende) Woche", "in der nächsten Woche"]},
            {[unit: :week, offset: 2], ["übernächste Woche", "in der übernächsten Woche"]},
            {[unit: :month, offset: -2], ["[im] vorletzten Monat"]},
            {[unit: :month, offset: -1], ["[im] letzten Monat", "letzter Monat"]},
            {[unit: :month, offset: 0], ["diesen Monat", "in diesem Monat", "dieser Monat"]},
            {[unit: :month, offset: 1], ["[im] (nächsten|kommenden) Monat", "nächster Monat"]},
            {[unit: :month, offset: 2], ["[im] übernächsten Monat"]},
            {[unit: :year, offset: -2], ["vorletztes Jahr", "im vorletzten Jahr"]},
            {[unit: :year, offset: -1], ["(letztes|voriges) Jahr", "im letzten Jahr"]},
            {[unit: :year, offset: 0], ["dieses Jahr", "in diesem Jahr"]},
            {[unit: :year, offset: 1], ["(nächstes|kommendes) Jahr", "im nächsten Jahr"]},
            {[unit: :year, offset: 2], ["übernächstes Jahr", "im übernächsten Jahr"]}
          ],
          fr: [
            {[offset: [-2, 2]], {:not_said, "counted from now, as in the rule after_now"}},
            {[unit: :week, offset: -1], ["la semaine (dernière|passée)"]},
            {[unit: :week, offset: 0], ["cette semaine"]},
            {[unit: :week, offset: 1], ["la semaine prochaine"]},
            {[unit: :month, offset: -1], ["le mois (dernier|passé)"]},
            {[unit: :month, offset: 0], ["ce mois[-ci]"]},
            {[unit: :month, offset: 1], ["le mois prochain"]},
            {[unit: :year, offset: -1], ["l'année (dernière|passée)", "l'an dernier"]},
            {[unit: :year, offset: 0], ["cette année"]},
            {[unit: :year, offset: 1], ["l'année prochaine", "l'an prochain"]}
          ],
          it: [
            {[offset: [-2, 2]], {:not_said, "counted from now, as in the rule after_now"}},
            {[unit: :week, offset: -1], ["la settimana scorsa", "la scorsa settimana"]},
            {[unit: :week, offset: 0], ["questa settimana"]},
            {[unit: :week, offset: 1], ["la prossima settimana", "la settimana prossima"]},
            {[unit: :month, offset: -1], ["il mese scorso", "lo scorso mese"]},
            {[unit: :month, offset: 0], ["questo mese"]},
            {[unit: :month, offset: 1], ["il prossimo mese", "il mese prossimo"]},
            {[unit: :year, offset: -1], ["l'anno scorso", "lo scorso anno"]},
            {[unit: :year, offset: 0], ["quest'anno"]},
            {[unit: :year, offset: 1], ["il prossimo anno", "l'anno prossimo"]}
          ],
          es: [
            {[offset: 2], {:not_said, "counted from now, as in the rule after_now"}},
            {[unit: :week, offset: -2], ["la semana antepasada"]},
            {[unit: :week, offset: -1], ["la semana pasada"]},
            {[unit: :week, offset: 0], ["esta semana"]},
            {[unit: :week, offset: 1], ["la próxima semana", "la semana (que viene|próxima)"]},
            {[unit: :month, offset: -2], ["el mes antepasado"]},
            {[unit: :month, offset: -1], ["el mes pasado"]},
            {[unit: :month, offset: 0], ["este mes"]},
            {[unit: :month, offset: 1], ["el próximo mes", "el mes (que viene|próximo)"]},
            {[unit: :year, offset: -2], ["el año antepasado"]},
            {[unit: :year, offset: -1], ["el año pasado"]},
            {[unit: :year, offset: 0], ["este año"]},
            {[unit: :year, offset: 1], ["el próximo año", "el año (que viene|próximo)"]}
          ],
          ja: [
            {[unit: :week, offset: -2], ["先々週"]},
            {[unit: :week, offset: -1], ["先週"]},
            {[unit: :week, offset: 0], ["今週"]},
            {[unit: :week, offset: 1], ["来週"]},
            {[unit: :week, offset: 2], ["再来週"]},
            {[unit: :month, offset: -2], ["先々月"]},
            {[unit: :month, offset: -1], ["先月"]},
            {[unit: :month, offset: 0], ["今月"]},
            {[unit: :month, offset: 1], ["来月"]},
            {[unit: :month, offset: 2], ["再来月"]},
            {[unit: :year, offset: -2], ["一昨年", "おととし"]},
            {[unit: :year, offset: -1], ["昨年", "去年"]},
            {[unit: :year, offset: 0], ["今年"]},
            {[unit: :year, offset: 1], ["来年"]},
            {[unit: :year, offset: 2], ["再来年"]}
          ]
        },
        tree: {:relative, {:slot, :unit}, {:slot, :offset}}
      },
      %{
        name: :near_quarter,
        means: "a quarter named by how far it is from this one",
        slots: [offset: {:choice, -1..1}],
        said: %{
          en: [
            {[offset: -1], ["last quarter"]},
            {[offset: 0], ["this quarter"]},
            {[offset: 1], ["next quarter"]}
          ],
          de: [
            {[offset: -1], ["letztes Quartal", "im letzten Quartal"]},
            {[offset: 0], ["dieses Quartal", "in diesem Quartal"]},
            {[offset: 1], ["nächstes Quartal", "im nächsten Quartal"]}
          ],
          fr: [
            {[offset: -1], ["le trimestre dernier"]},
            {[offset: 0], ["ce trimestre"]},
            {[offset: 1], ["le trimestre prochain"]}
          ],
          it: [
            {[offset: -1], ["lo scorso trimestre"]},
            {[offset: 0], ["questo trimestre"]},
            {[offset: 1], ["il prossimo trimestre"]}
          ],
          es: [
            {[offset: -1], ["el trimestre pasado"]},
            {[offset: 0], ["este trimestre"]},
            {[offset: 1], ["el próximo trimestre"]}
          ],
          ja: [
            {[offset: -1], ["前四半期"]},
            {[offset: 0], ["今四半期"]},
            {[offset: 1], ["来四半期"]}
          ]
        },
        tree: {:relative, :quarter, {:slot, :offset}}
      }
    ]
  end

  defp weekdays do
    [
      %{
        name: :weekday,
        means: "a weekday: the coming one, the next or the last",
        slots: [day: {:weekday, 1..7}, side: {:choice, [:coming, :next, :last]}],
        said: %{
          en: [
            {[side: :coming], ["[(on|this)] {day}"]},
            {[side: :next], ["next {day}"]},
            {[side: :last], ["last {day}"]}
          ],
          de: [
            {[side: :coming], ["[(am|diesen)] {day}"]},
            {[side: :next], ["(nächsten|nächster) {day}"]},
            {[side: :last], ["(letzten|letzter) {day}"]}
          ],
          fr: [
            {[side: :coming], ["[ce] {day}"]},
            {[side: :next], ["{day} prochain"]},
            {[side: :last], ["{day} dernier"]}
          ],
          it: [
            {[side: :coming], ["[questo] {day}"]},
            {[side: :next], ["{day} prossimo", "[il] prossimo {day}"]},
            {[side: :last], ["{day} scorso", "[lo] scorso {day}"]}
          ],
          es: [
            {[side: :coming], ["[(el|este)] {day}"]},
            {[side: :next], ["el próximo {day}", "el {day} (próximo|que viene)"]},
            {[side: :last], ["el {day} pasado", "el pasado {day}"]}
          ],
          ja: [
            {[side: :coming], ["{day}"]},
            {[side: :next], ["次の{day}"]},
            {[side: :last], ["前の{day}"]}
          ]
        },
        tree: {:weekday, {:slot, :side}, {:slot, :day}}
      },
      %{
        name: :weekday_of_week,
        means: "a weekday of the next week or the last",
        slots: [day: {:weekday, [1, 5, 7]}, offset: {:choice, [-1, 1]}],
        said: %{
          en: [
            {[offset: -1], ["{day} [of] last week"]},
            {[offset: 1], ["{day} [of] next week"]}
          ],
          de: [{[offset: -1], ["{day} letzter Woche"]}, {[offset: 1], ["{day} nächster Woche"]}],
          fr: [
            {[offset: -1], ["{day} de la semaine dernière"]},
            {[offset: 1], ["{day} de la semaine prochaine"]}
          ],
          it: [
            {[offset: -1], ["{day} della settimana scorsa"]},
            {[offset: 1], ["{day} della (prossima settimana|settimana prossima)"]}
          ],
          es: [
            {[offset: -1], ["{day} de la semana pasada"]},
            {[offset: 1], ["{day} de la (próxima semana|semana que viene)"]}
          ],
          ja: [{[offset: -1], ["先週[の]{day}"]}, {[offset: 1], ["来週[の]{day}"]}]
        },
        tree: {:weekday_in, {:slot, :day}, {:relative, :week, {:slot, :offset}}}
      },
      %{
        name: :named_day,
        means: "a date with its weekday, which has to be the right one",
        slots: [
          weekday: {:weekday, [6, 2]},
          date: {:date, [{2027, 6, 5}, {2027, 1, 12}, {2027, 6, 1}]}
        ],
        said: %{
          en: ["{weekday}[,] {date}"],
          de: ["{weekday}, [den] {date}"],
          fr: ["[le] {weekday} {date}"],
          it: ["{weekday}[,] {date}"],
          es: ["[el] {weekday}[,] {date}"],
          ja: ["{date}{weekday}", "{date}\\({weekday.short}\\)"]
        },
        tree: [
          {[weekday: 6, date: {2027, 6, 5}], {:named_day, 6, {:slot, :date}}},
          {[weekday: 2, date: [{2027, 1, 12}, {2027, 6, 1}]], {:named_day, 2, {:slot, :date}}},
          {[], :refused}
        ]
      }
    ]
  end

  defp calendar do
    [
      %{
        name: :date,
        means: "a day of a month, in the year that puts it nearest",
        slots: [
          date: {:date, for(month <- 1..12, day <- [1, 2, 23, 28], do: {:nearest, month, day})}
        ],
        said: %{
          en: ["[on] {date}"],
          de: ["[(am|der)] {date}"],
          fr: ["[le] {date}"],
          it: ["{date}", "{date.il}"],
          es: ["[el] {date}"],
          ja: ["{date}[に]"]
        },
        tree: {:slot, :date}
      },
      %{
        name: :date_of_year,
        means: "a day of a month of a year",
        slots: [
          date:
            {:date,
             for(year <- [1984, 2027], month <- 1..12, day <- [1, 28], do: {year, month, day})}
        ],
        said: %{
          en: ["[on] {date}"],
          de: ["[am] {date}"],
          fr: ["[le] {date}"],
          it: ["{date}", "{date.il}"],
          es: ["[el] {date}"],
          ja: ["{date}[に]"]
        },
        tree: {:slot, :date}
      },
      %{
        name: :date_of_an_era,
        means: "a day of a year in the common era, or before it",
        slots: [year: {:choice, [325, -43]}],
        said: %{
          en: [
            {[year: 325],
             ["June 5[,] AD 325", "June 5, 325 (AD|CE)", "June 5[,] CE 325", "5 June 325 AD"]},
            {[year: -43], ["June 5, 44 (BC|BCE)", "5 June 44 BC"]}
          ],
          de: [{[year: 325], ["5. Juni 325 n. Chr."]}, {[year: -43], ["5. Juni 44 v. Chr."]}],
          fr: [{[year: 325], ["5 juin 325 ap. J.-C."]}, {[year: -43], ["5 juin 44 av. J.-C."]}],
          it: [
            {[year: 325], ["5 giugno 325 (d.C.|d. C.)"]},
            {[year: -43], ["5 giugno 44 (a.C.|a. C.)"]}
          ],
          es: [
            {[year: 325], ["5 de junio de 325 (d. C.|d.C.)"]},
            {[year: -43], ["5 de junio de 44 (a. C.|a.C.)"]}
          ],
          ja: [{[year: 325], ["西暦325年6月5日"]}, {[year: -43], ["紀元前44年6月5日"]}]
        },
        tree: [
          {[year: 325], {:date, 325, 6, 5}},
          {[year: -43], {:date, -43, 6, 5}}
        ]
      },
      %{
        name: :month_of_an_era,
        means: "a month of a year before the common era",
        slots: [],
        said: %{
          en: ["March 44 (BC|BCE)"],
          de: ["März 44 v. Chr."],
          fr: ["mars 44 av. J.-C."],
          it: ["marzo 44 (a.C.|a. C.)"],
          es: ["marzo de 44 (a. C.|a.C.)"],
          ja: ["紀元前44年3月"]
        },
        tree: {:month, -43, 3}
      },
      %{
        name: :impossible_date,
        means: "a day that the month does not have, which is refused",
        slots: [
          date:
            {:date,
             for(
               year <- [:nearest, 2027],
               {month, day} <- [{2, 30}, {4, 31}, {6, 31}, {11, 31}],
               do: {year, month, day}
             )}
        ],
        said: %{
          en: ["{date}"],
          de: ["{date}"],
          fr: ["{date}"],
          es: ["{date}"],
          it: ["{date}"],
          ja: ["{date}"]
        },
        tree: :refused
      },
      %{
        name: :month,
        means: "a month, in the year that puts it nearest",
        slots: [month: {:month, 1..12}],
        said: %{
          en: ["[in] {month}"],
          de: ["[im] {month}"],
          fr: ["[en] {month}", "au mois {month.of}"],
          it: ["[a] {month}"],
          es: ["[en] {month}"],
          ja: ["{month}[に]"]
        },
        tree: {:month, :nearest, {:slot, :month}}
      },
      %{
        name: :month_of_year,
        means: "a month of a year",
        slots: [month: {:month, 1..12}, year: {:year, [1984, 2027]}],
        said: %{
          en: ["[in] {month} {year}"],
          de: ["[im] {month} {year}"],
          fr: ["[en] {month} {year}"],
          it: ["[a] {month} [del ]{year}"],
          es: ["[en] {month} de[l] {year}"],
          ja: ["{year}年{month}[に]"]
        },
        tree: {:month, {:slot, :year}, {:slot, :month}}
      },
      %{
        name: :near_month,
        means: "the next month of a name, or the last",
        slots: [month: {:month, [1, 3, 6, 12]}, side: {:choice, [:next, :last]}],
        said: %{
          en: [{[side: :next], ["next {month}"]}, {[side: :last], ["last {month}"]}],
          de: [
            {[side: :next], ["(nächsten|nächster) {month}"]},
            {[side: :last], ["(letzten|letzter) {month}"]}
          ],
          fr: [{[side: :next], ["{month} prochain"]}, {[side: :last], ["{month} dernier"]}],
          it: [
            {[side: :next], ["{month} prossimo", "prossimo {month}"]},
            {[side: :last], ["{month} scorso", "scorso {month}"]}
          ],
          es: [
            {[side: :next], ["próximo {month}", "{month} próximo"]},
            {[side: :last], ["{month} pasado", "pasado {month}"]}
          ],
          ja: [{[side: :next], ["次の{month}"]}, {[side: :last], ["前の{month}"]}]
        },
        tree: {:month, {:slot, :side}, {:slot, :month}}
      },
      %{
        name: :month_of_near_year,
        means: "a month, or a day of one, of last year or the next",
        slots: [
          date: {:date, [{:nearest, 6, 1}, {:nearest, 10, 23}]},
          offset: {:choice, [-1, 1]}
        ],
        said: %{
          en: [{[offset: -1], ["{date} last year"]}, {[offset: 1], ["{date} next year"]}],
          de: [
            {[offset: -1], ["{date} letztes Jahr", "{date} letzten Jahres"]},
            {[offset: 1], ["{date} nächstes Jahr", "{date} nächsten Jahres"]}
          ],
          fr: [
            {[offset: -1], ["{date} [de] l'année dernière"]},
            {[offset: 1], ["{date} [de] l'année prochaine"]}
          ],
          it: [
            {[offset: -1], ["{date} dell'anno scorso"]},
            {[offset: 1], ["{date} (dell'anno prossimo|del prossimo anno)"]}
          ],
          es: [
            {[offset: -1], ["{date} del año pasado"]},
            {[offset: 1], ["{date} del (año que viene|próximo año)"]}
          ],
          ja: [{[offset: -1], ["(去年|昨年)[の]{date}"]}, {[offset: 1], ["来年[の]{date}"]}]
        },
        tree: [
          {[date: {:nearest, 6, 1}], {:date, {:relative, {:slot, :offset}}, 6, 1}},
          {[], {:date, {:relative, {:slot, :offset}}, 10, 23}}
        ]
      },
      %{
        name: :year,
        means: "a year, after the word for in",
        slots: [year: {:year, [1999, 2027]}],
        said: %{
          en: ["in {year}"],
          de: ["in {year}", "im Jahr {year}"],
          fr: ["en {year}"],
          it: ["nel {year}"],
          es: ["en {year}"],
          ja: ["{year}年[に]"]
        },
        tree: {:year, {:slot, :year}}
      },
      %{
        name: :quarter,
        means: "a quarter, in the year that puts it nearest",
        slots: [quarter: {:position, 1..4}],
        said: %{
          en: ["[in] [the] ({quarter}|{quarter.digits}) quarter", "Q{quarter.number}"],
          de: [
            "{quarter.es} Quartal",
            "im {quarter.en} Quartal",
            "{quarter.digits} Quartal",
            "Q{quarter.number}"
          ],
          fr: ["[(le|au)] {quarter.m} trimestre", "T{quarter.number}"],
          it: ["[(il|nel)] {quarter.m} trimestre", "T{quarter.number}"],
          es: ["[(el|en el)] {quarter.m} trimestre", "T{quarter.number}"],
          ja: ["{quarter}四半期"]
        },
        tree: {:quarter, :nearest, {:slot, :quarter}}
      },
      %{
        name: :quarter_of_year,
        means: "a quarter of a year",
        slots: [quarter: {:position, 1..4}, year: {:year, [1999, 2027]}],
        said: %{
          en: ["Q{quarter.number} {year}", "[in the] {quarter} quarter of {year}"],
          de: [
            "Q{quarter.number} {year}",
            "{quarter.digits} Quartal {year}",
            "{quarter.es} Quartal {year}"
          ],
          fr: ["T{quarter.number} {year}", "[au] {quarter.m} trimestre [de] {year}"],
          it: ["T{quarter.number} {year}", "{quarter.m} trimestre (del|) {year}"],
          es: ["T{quarter.number} {year}", "{quarter.m} trimestre de {year}"],
          ja: ["{year}年第{quarter.number}四半期"]
        },
        tree: {:quarter, {:slot, :year}, {:slot, :quarter}}
      },
      %{
        name: :quarter_of_near_year,
        means: "a quarter of this year, the last or the next, whether it is over or not",
        slots: [quarter: {:position, 1..4}, offset: {:choice, -1..1}],
        said: %{
          en: [
            {[offset: -1],
             ["[the] {quarter} quarter of last year", "Q{quarter.number} last year"]},
            {[offset: 0],
             ["[the] {quarter} quarter of (the|this) year", "Q{quarter.number} of this year"]},
            {[offset: 1],
             ["[the] {quarter} quarter of next year", "Q{quarter.number} of next year"]}
          ],
          de: [
            {[offset: -1], ["{quarter.es} Quartal letzten Jahres"]},
            {[offset: 0], ["{quarter.es} Quartal (des|dieses) Jahres"]},
            {[offset: 1], ["{quarter.es} Quartal nächsten Jahres"]}
          ],
          fr: [
            {[offset: -1], ["{quarter.m} trimestre de l'année dernière"]},
            {[offset: 0], ["{quarter.m} trimestre de (l'|cette )année"]},
            {[offset: 1], ["{quarter.m} trimestre de l'année prochaine"]}
          ],
          it: [
            {[offset: -1], ["{quarter.m} trimestre dell'anno scorso"]},
            {[offset: 0], ["{quarter.m} trimestre (dell'|di quest')anno"]},
            {[offset: 1], ["{quarter.m} trimestre dell'anno prossimo"]}
          ],
          es: [
            {[offset: -1], ["{quarter.m} trimestre del año pasado"]},
            {[offset: 0], ["{quarter.m} trimestre (del|de este) año"]},
            {[offset: 1], ["{quarter.m} trimestre del próximo año"]}
          ],
          ja: [
            {[offset: -1], ["去年の第{quarter.number}四半期"]},
            {[offset: 0], ["今年の第{quarter.number}四半期"]},
            {[offset: 1], ["来年の第{quarter.number}四半期"]}
          ]
        },
        tree: {:quarter, {:relative, {:slot, :offset}}, {:slot, :quarter}}
      }
    ]
  end

  defp weeks do
    [
      %{
        name: :workday_of_period,
        means: "a working day by its place in a year, a quarter or a week, which is one day",
        slots: [
          position: {:position, [1, 2, -1]},
          period: {:choice, [:year, :this_year, :this_quarter, :next_week]}
        ],
        said: %{
          en: [
            {[period: :year], ["[the] {position} working day (of|in) 2027"]},
            {[period: :this_year], ["[the] {position} working day of (the|this) year"]},
            {[period: :this_quarter], ["[the] {position} working day of (the|this) quarter"]},
            {[period: :next_week], ["[the] {position} working day of next week"]}
          ],
          de: [
            {[period: :year], ["[der] {position.er} (Arbeitstag|Werktag) im Jahr 2027"]},
            {[period: :this_year], ["{position.er} Arbeitstag (des|dieses) Jahres"]},
            {[period: :this_quarter], ["{position.er} Arbeitstag (des|dieses) Quartals"]},
            {[period: :next_week], ["{position.er} Arbeitstag nächster Woche"]}
          ],
          fr: [
            {[period: :year], ["[le] {position.m} jour ouvrable de 2027"]},
            {[period: :this_year], ["[le] {position.m} jour ouvrable de (l'|cette )année"]},
            {[period: :this_quarter], ["[le] {position.m} jour ouvrable (du|de ce) trimestre"]},
            {[period: :next_week], ["[le] {position.m} jour ouvrable de la semaine prochaine"]}
          ],
          it: [
            {[period: :year], ["[il] {position.m} giorno lavorativo del 2027"]},
            {[period: :this_year], ["{position.m} giorno lavorativo (dell'|di quest')anno"]},
            {[period: :this_quarter],
             ["{position.m} giorno lavorativo (del|di questo) trimestre"]},
            {[period: :next_week], ["{position.m} giorno lavorativo della prossima settimana"]}
          ],
          es: [
            {[period: :year], ["[el] {position.m} día laborable de 2027"]},
            {[period: :this_year], ["[el] {position.m} día laborable (del|de este) año"]},
            {[period: :this_quarter],
             ["[el] {position.m} día laborable (del|de este) trimestre"]},
            {[period: :next_week], ["[el] {position.m} día laborable de la próxima semana"]}
          ],
          ja: [
            {[period: :year, position: 1], ["2027年の最初の営業日"]},
            {[period: :year, position: 2], ["2027年の第2営業日"]},
            {[period: :year, position: -1], ["2027年の最終営業日"]},
            {[period: :this_year, position: 1], ["今年の最初の営業日"]},
            {[period: :this_year, position: 2], ["今年の第2営業日"]},
            {[period: :this_year, position: -1], ["今年の最後の営業日"]},
            {[period: :this_quarter, position: 1], ["今四半期の最初の営業日"]},
            {[period: :this_quarter, position: 2], ["今四半期の第2営業日"]},
            {[period: :this_quarter, position: -1], ["今四半期の最後の営業日"]},
            {[period: :next_week, position: 1], ["来週の最初の営業日"]},
            {[period: :next_week, position: 2], ["来週の第2営業日"]},
            {[period: :next_week, position: -1], ["来週の最後の営業日"]}
          ]
        },
        tree: [
          {[period: :year], {:nth, {:slot, :position}, :workday, {:year, 2027}}},
          {[period: :this_year], {:nth, {:slot, :position}, :workday, {:relative, :year, 0}}},
          {[period: :this_quarter],
           {:nth, {:slot, :position}, :workday, {:relative, :quarter, 0}}},
          {[period: :next_week], {:nth, {:slot, :position}, :workday, {:relative, :week, 1}}}
        ]
      },
      %{
        name: :weekday_of_period,
        means: "a weekday by its place in a year, half or quarter",
        slots: [
          position: {:position, [1, 2, -1]},
          period: {:choice, [:year, :this_year, :half, :quarter]}
        ],
        said: %{
          en: [
            {[period: :year], ["[the] {position} Friday (of|in) 2027"]},
            {[period: :this_year], ["[the] {position} Friday of (the|this) year"]},
            {[period: :half], ["[the] {position} Friday of the first half of 2027"]},
            {[period: :quarter], ["[the] {position} Friday (of|in) Q2 2027"]}
          ],
          de: [
            {[period: :year], ["[der] {position.er} Freitag im Jahr 2027"]},
            {[period: :this_year], ["{position.er} Freitag (des|dieses) Jahres"]},
            {[period: :half], ["{position.er} Freitag im ersten Halbjahr 2027"]},
            {[period: :quarter], ["{position.er} Freitag im Q2 2027"]}
          ],
          fr: [
            {[period: :year], ["[le] {position.m} vendredi de 2027"]},
            {[period: :this_year], ["[le] {position.m} vendredi de (l'|cette )année"]},
            {[period: :half], ["{position.m} vendredi du premier semestre 2027"]},
            {[period: :quarter], ["{position.m} vendredi du T2 2027"]}
          ],
          it: [
            {[period: :year], ["[(il|l')] {position.m} venerdì del 2027"]},
            {[period: :this_year], ["{position.m} venerdì (dell'anno|di quest'anno)"]},
            {[period: :half], ["{position.m} venerdì del primo semestre del 2027"]},
            {[period: :quarter], ["{position.m} venerdì del T2 2027"]}
          ],
          es: [
            {[period: :year], ["[el] {position.m} viernes de 2027"]},
            {[period: :this_year], ["[el] {position.m} viernes (del|de este) año"]},
            {[period: :half], ["{position.m} viernes del primer semestre de 2027"]},
            {[period: :quarter], ["{position.m} viernes del T2 2027"]}
          ],
          ja: [
            {[period: :year, position: 1], ["2027年[の]最初の金曜日"]},
            {[period: :year, position: 2], ["2027年の第2金曜日"]},
            {[period: :year, position: -1], ["2027年[の]最後の金曜日"]},
            {[period: :this_year, position: 1], ["今年[の]最初の金曜日"]},
            {[period: :this_year, position: 2], ["今年の第2金曜日"]},
            {[period: :this_year, position: -1], ["今年[の]最後の金曜日"]},
            {[period: :half, position: 1], ["2027年上半期の最初の金曜日"]},
            {[period: :half, position: 2], ["2027年上半期の第2金曜日"]},
            {[period: :half, position: -1], ["2027年上半期の最後の金曜日"]},
            {[period: :quarter, position: 1], ["Q2 2027の最初の金曜日"]},
            {[period: :quarter, position: 2], ["Q2 2027の第2金曜日"]},
            {[period: :quarter, position: -1], ["Q2 2027の最後の金曜日"]}
          ]
        },
        tree: [
          {[period: :year], {:nth, {:slot, :position}, {:weekday, 5}, {:year, 2027}}},
          {[period: :this_year],
           {:nth, {:slot, :position}, {:weekday, 5}, {:relative, :year, 0}}},
          {[period: :half], {:nth, {:slot, :position}, {:weekday, 5}, {:half, 2027, 1}}},
          {[period: :quarter], {:nth, {:slot, :position}, {:weekday, 5}, {:quarter, 2027, 2}}}
        ]
      },
      %{
        name: :week_of_month,
        means: "a week by its place in a month",
        slots: [position: {:position, [1, 2, 3, 4, -1]}, month: {:month, [2, 3, 6, 12]}],
        said: %{
          en: ["[in] [the] {position} week (of|in) {month}"],
          de: ["[die] {position.e} Woche im {month}", "in der {position.en} {month}woche"],
          fr: ["[(la|dans la)] {position.f} semaine {month.of}"],
          it: ["[(la|nella)] {position.f} settimana di {month}"],
          es: ["[(la|en la)] {position.f} semana de {month}"],
          ja: ["{month}[の]{position}週[に]"]
        },
        tree: {:nth, {:slot, :position}, :week, {:month, :nearest, {:slot, :month}}}
      },
      %{
        name: :week_of_month_of_year,
        means: "a week by its place in a month of a year",
        slots: [position: {:position, [1, 3, -1]}, month: {:month, [3, 6]}, year: {:year, [2027]}],
        said: %{
          en: ["[in the] {position} week of {month} {year}"],
          de: ["{position.e} Woche im {month} {year}"],
          fr: ["{position.f} semaine {month.of} {year}"],
          it: ["{position.f} settimana di {month} {year}"],
          es: ["{position.f} semana de {month} de {year}"],
          ja: ["{year}年{month}[の]{position}週"]
        },
        tree: {:nth, {:slot, :position}, :week, {:month, {:slot, :year}, {:slot, :month}}}
      },
      %{
        name: :week_of_near_month,
        means: "a week by its place in this month or the next",
        slots: [position: {:position, [1, 2, -1]}, offset: {:choice, [0, 1]}],
        said: %{
          en: [
            {[offset: 0], ["[the] {position} week of (the|this) month"]},
            {[offset: 1], ["[in the] {position} week of next month"]}
          ],
          de: [
            {[offset: 0], ["{position.e} Woche (des|dieses) Monats"]},
            {[offset: 1], ["{position.e} Woche [des] nächsten Monats"]}
          ],
          fr: [
            {[offset: 0], ["la {position.f} semaine du mois"]},
            {[offset: 1], ["la {position.f} semaine du mois prochain"]}
          ],
          it: [
            {[offset: 0], ["la {position.f} settimana (del|di questo) mese"]},
            {[offset: 1], ["la {position.f} settimana del (prossimo mese|mese prossimo)"]}
          ],
          es: [
            {[offset: 0], ["la {position.f} semana (del|de este) mes"]},
            {[offset: 1], ["la {position.f} semana del (próximo mes|mes que viene)"]}
          ],
          ja: [{[offset: 0], ["今月[の]{position}週"]}, {[offset: 1], ["来月[の]{position}週"]}]
        },
        tree: {:nth, {:slot, :position}, :week, {:relative, :month, {:slot, :offset}}}
      },
      %{
        name: :week_of_date,
        means: "the week a date is in",
        slots: [date: {:date, [{2027, 3, 8}, {2027, 1, 1}, {:nearest, 6, 20}]}],
        said: %{
          en: ["[the] week of {date.main}"],
          de: ["[die] Woche vom {date.main}"],
          fr: ["[la] semaine du {date.main}"],
          it: ["[la] settimana {date.del}"],
          es: ["[la] semana del {date.main}"],
          ja: ["{date.main}の週"]
        },
        tree: {:week_of, {:slot, :date}}
      }
    ]
  end

  defp inside do
    [
      %{
        name: :day_of_near_period,
        means: "the first or the last day of a period named from today",
        slots: [
          position: {:position, [1, -1]},
          unit: {:period, [:week, :month, :year]},
          offset: {:choice, [0, 1]}
        ],
        said: %{
          en: [
            {[offset: 0], ["[the] {position} day of (the|this) {unit}"]},
            {[offset: 1], ["[the] {position} day of next {unit}"]}
          ],
          de: [
            {[unit: :week, offset: 0], ["{position.er} Tag (der|dieser) Woche"]},
            {[unit: :week, offset: 1], ["{position.er} Tag (nächster|der nächsten) Woche"]},
            {[unit: :month, offset: 0], ["{position.er} Tag (des|dieses) Monats"]},
            {[unit: :month, offset: 1], ["{position.er} Tag [des] nächsten Monats"]},
            {[unit: :year, offset: 0], ["{position.er} Tag (des|dieses) Jahres"]},
            {[unit: :year, offset: 1], ["{position.er} Tag [des] nächsten Jahres"]}
          ],
          fr: [
            {[unit: :week, offset: 0], ["[le] {position.m} jour de la semaine"]},
            {[unit: :week, offset: 1], ["[le] {position.m} jour de la semaine prochaine"]},
            {[unit: :month, offset: 0], ["[le] {position.m} jour du mois"]},
            {[unit: :month, offset: 1], ["[le] {position.m} jour du mois prochain"]},
            {[unit: :year, offset: 0], ["[le] {position.m} jour de l'année"]},
            {[unit: :year, offset: 1], ["[le] {position.m} jour de l'année prochaine"]}
          ],
          it: [
            {[unit: :week, offset: 0], ["{position.m} giorno (della|di questa) settimana"]},
            {[unit: :week, offset: 1],
             ["{position.m} giorno della (prossima settimana|settimana prossima)"]},
            {[unit: :month, offset: 0], ["{position.m} giorno (del|di questo) mese"]},
            {[unit: :month, offset: 1],
             ["{position.m} giorno del (prossimo mese|mese prossimo)"]},
            {[unit: :year, offset: 0], ["{position.m} giorno (dell'anno|di quest'anno)"]},
            {[unit: :year, offset: 1],
             ["{position.m} giorno (del prossimo anno|dell'anno prossimo)"]}
          ],
          es: [
            {[unit: :week, offset: 0], ["[el] {position.m} día de (la|esta) semana"]},
            {[unit: :week, offset: 1],
             ["[el] {position.m} día de la (próxima semana|semana que viene)"]},
            {[unit: :month, offset: 0], ["[el] {position.m} día (del|de este) mes"]},
            {[unit: :month, offset: 1],
             ["[el] {position.m} día del (próximo mes|mes que viene)"]},
            {[unit: :year, offset: 0], ["[el] {position.m} día (del|de este) año"]},
            {[unit: :year, offset: 1], ["[el] {position.m} día del (próximo año|año que viene)"]}
          ],
          ja: [
            {[unit: :week, offset: 0, position: 1], ["今週の(最初の日|初日)"]},
            {[unit: :week, offset: 0, position: -1], ["今週の(最後の日|最終日)"]},
            {[unit: :week, offset: 1, position: 1], ["来週の(最初の日|初日)"]},
            {[unit: :week, offset: 1, position: -1], ["来週の(最後の日|最終日)"]},
            {[unit: :month, offset: 0, position: 1], ["今月の(最初の日|初日)"]},
            {[unit: :month, offset: 0, position: -1], ["今月の(最後の日|最終日)", "[今]月末"]},
            {[unit: :month, offset: 1, position: 1], ["来月の(最初の日|初日)"]},
            {[unit: :month, offset: 1, position: -1], ["来月の(最後の日|最終日)", "来月末"]},
            {[unit: :year, offset: 0, position: 1], ["今年の(最初の日|初日)"]},
            {[unit: :year, offset: 0, position: -1], ["今年の(最後の日|最終日)", "年末"]},
            {[unit: :year, offset: 1, position: 1], ["来年の(最初の日|初日)"]},
            {[unit: :year, offset: 1, position: -1], ["来年の(最後の日|最終日)"]}
          ]
        },
        tree: {:nth, {:slot, :position}, :day, {:relative, {:slot, :unit}, {:slot, :offset}}}
      },
      %{
        name: :first_day_of_month,
        means: "the first day of a month",
        slots: [month: {:month, [2, 4, 12]}, year: {:year, [2028]}],
        said: %{
          en: ["[the] first [day] of {month} {year}"],
          de: ["erster Tag im {month} {year}"],
          fr: ["[le] premier jour {month.of} {year}"],
          it: ["[il] primo giorno di {month} {year}"],
          es: ["[el] primer día de {month} de {year}"],
          ja: ["{year}年{month}の(最初の日|初日)"]
        },
        tree: {:date, {:slot, :year}, {:slot, :month}, 1}
      },
      %{
        name: :last_day_of_month,
        means: "the last day of a month",
        slots: [month: {:month, [2, 4, 12]}, year: {:year, [2028]}],
        said: %{
          en: ["[the] last [day] of {month} {year}"],
          de: ["letzter Tag im {month} {year}"],
          fr: ["[le] dernier jour {month.of} {year}"],
          it: ["[l']ultimo giorno di {month} {year}"],
          es: ["[el] último día de {month} de {year}"],
          ja: ["{year}年{month}(の最後の日|の最終日|末)"]
        },
        tree: {:nth, -1, :day, {:month, {:slot, :year}, {:slot, :month}}}
      },
      %{
        name: :weekday_of_month,
        means: "a weekday by its place in a month",
        slots: [
          position: {:position, [1, 2, 3, 4, -1]},
          day: {:weekday, [1, 5, 7]},
          month: {:month, [6]},
          year: {:year, [2027]}
        ],
        said: %{
          en: ["[the] ({position}|{position.digits}) {day} (of|in) {month} {year}"],
          de: ["({position.er}|{position.digits}) {day} im {month} {year}"],
          fr: ["({position.m}|{position.digits}) {day} {month.of} {year}"],
          it: ["({position.m}|{position.digits}) {day} di {month} [del ]{year}"],
          es: ["({position.m}|{position.digits}) {day} de {month} de {year}"],
          ja: ["{year}年{month}[の]{position}{day}"]
        },
        tree:
          {:repeat, {1, "year"},
           [weekdays: [{{:slot, :position}, {:slot, :day}}], months: [{:slot, :month}]],
           [from: ~D[2027-01-01], until: ~D[2027-12-31]]}
      }
    ]
  end

  defp moved do
    [
      %{
        name: :after_date,
        means: "a length of time after a date",
        slots: [length: {:length, @short_lengths}, date: {:date, @days}],
        said: %{
          en: ["{length} (after|from) {date.main}"],
          de: ["{length} nach dem {date.main}"],
          fr: ["{length} après le {date.main}"],
          it: ["{length} dopo {date.il}"],
          es: ["{length} después del {date.main}"],
          ja: ["{date.main}(の|から){length}後"]
        },
        tree: {:add, {:slot, :date}, {:slot, :length}}
      },
      %{
        name: :day_by_its_place_after_date,
        means: "a day by its place among those after a date",
        slots: [],
        said: %{
          en: ["the (third|3rd) day after June 5, 2027"],
          de: ["der (dritte|3.) Tag nach dem 5. Juni 2027"],
          fr: ["le (troisième|3e) jour après le 5 juin 2027"],
          it: ["il (terzo|3º) giorno dopo il 5 giugno 2027"],
          es: ["el (tercer|3.er) día después del 5 de junio de 2027"],
          ja: {:not_said, "said as so many days after, in the rule after_date"}
        },
        tree: {:add, {:date, 2027, 6, 5}, {:quantity, 3, "day"}}
      },
      %{
        name: :before_date,
        means: "a length of time before a date",
        slots: [length: {:length, @short_lengths}, date: {:date, @days}],
        said: %{
          en: ["{length} before {date.main}"],
          de: ["{length} vor dem {date.main}"],
          fr: ["{length} avant le {date.main}"],
          it: ["{length} prima {date.del}"],
          es: ["{length} antes del {date.main}"],
          ja: ["{date.main}の{length}前"]
        },
        tree: {:sub, {:slot, :date}, {:slot, :length}}
      },
      %{
        name: :date_plus_length,
        means: "a date with a length of time added or taken away",
        slots: [
          date: {:date, [{2027, 6, 15}, {:nearest, 6, 15}]},
          sign: {:choice, [:add, :sub]},
          length: {:length, @short_lengths}
        ],
        said:
          Map.new([:en, :de, :fr, :es, :it, :ja], fn locale ->
            {locale,
             [
               {[sign: :add], ["{date} + {length}"]},
               {[sign: :sub], ["{date} - {length}"]}
             ]}
          end),
        tree: {{:slot, :sign}, {:slot, :date}, {:slot, :length}}
      },
      %{
        name: :date_plus_long_unit,
        means: "a date moved by a unit that is a number of weeks, months or years",
        slots: [unit: {:choice, [:fortnight, :quarter, :decade]}],
        said: %{
          en: [
            {[unit: :fortnight],
             ["June 5, 2027 + 1 fortnight", "a fortnight after June 5, 2027"]},
            {[unit: :quarter], ["June 5, 2027 + 1 quarter"]},
            {[unit: :decade], ["June 5, 2027 + 1 decade", "a decade after June 5, 2027"]}
          ],
          de: [
            {[unit: :fortnight], {:not_said, "zwei Wochen, as in the rule date_plus_length"}},
            {[unit: :quarter], ["5. Juni 2027 + 1 Quartal"]},
            {[unit: :decade], ["5. Juni 2027 + 1 Jahrzehnt"]}
          ],
          fr: [
            {[unit: :fortnight], {:not_said, "deux semaines, as in the rule date_plus_length"}},
            {[unit: :quarter], ["5 juin 2027 + 1 trimestre"]},
            {[unit: :decade], ["5 juin 2027 + 1 décennie"]}
          ],
          it: [
            {[unit: :fortnight], {:not_said, "due settimane, as in the rule date_plus_length"}},
            {[unit: :quarter], ["5 giugno 2027 + 1 trimestre"]},
            {[unit: :decade], ["5 giugno 2027 + 1 decennio"]}
          ],
          es: [
            {[unit: :fortnight], {:not_said, "dos semanas, as in the rule date_plus_length"}},
            {[unit: :quarter], ["5 de junio de 2027 + 1 trimestre"]},
            {[unit: :decade], ["5 de junio de 2027 + 1 década"]}
          ],
          ja: [
            {[unit: :fortnight], {:not_said, "2週間, as in the rule date_plus_length"}},
            {[unit: :quarter], ["2027年6月5日 + 1四半期"]},
            {[unit: :decade], {:not_said, "10年, as in the rule date_plus_length"}}
          ]
        },
        tree: [
          {[unit: :fortnight], {:add, {:date, 2027, 6, 5}, {:quantity, 1, "fortnight"}}},
          {[unit: :quarter], {:add, {:date, 2027, 6, 5}, {:quantity, 1, "quarter"}}},
          {[unit: :decade], {:add, {:date, 2027, 6, 5}, {:quantity, 1, "decade"}}}
        ]
      },
      %{
        name: :fortnight_after_near_day,
        means: "a fortnight after a coming weekday or tomorrow",
        slots: [from: {:choice, [5, :tomorrow]}],
        said: %{
          en: [
            {[from: 5], ["a fortnight (on|from|after) Friday"]},
            {[from: :tomorrow], ["a fortnight [from] tomorrow"]}
          ],
          de: {:not_said, "in zwei Wochen, as in the rule after_near_day"},
          fr: {:not_said, "en quinze, as in the rule after_near_day"},
          it: {:not_said, "due settimane, as in the rule after_near_day"},
          es: {:not_said, "dos semanas, as in the rule after_near_day"},
          ja: {:not_said, "2週間, as in the rule after_near_day"}
        },
        tree: [
          {[from: 5], {:add, {:weekday, :coming, 5}, {:quantity, 1, "fortnight"}}},
          {[from: :tomorrow], {:add, {:relative, :day, 1}, {:quantity, 1, "fortnight"}}}
        ]
      },
      %{
        name: :after_near_day,
        means: "a length of time after a coming weekday or tomorrow",
        slots: [
          length: {:length, [{1, :week}, {2, :week}, {3, :day}]},
          from: {:choice, [5, :tomorrow]}
        ],
        said: %{
          en: [
            {[from: 5], ["{length} (from|after) Friday", "Friday + {length}"]},
            {[from: 5, length: {1, :week}], ["Friday week", "a week on Friday"]},
            {[from: :tomorrow, length: {1, :week}], ["a week tomorrow"]},
            {[from: :tomorrow, length: {2, :week}], ["two weeks tomorrow"]},
            {[from: :tomorrow], ["{length} from tomorrow", "tomorrow + {length}"]}
          ],
          de: [
            {[from: 5], ["Freitag in {length.dative}", "Freitag + {length}"]},
            {[from: :tomorrow], ["morgen in {length.dative}", "morgen + {length}"]}
          ],
          fr: [
            {[from: 5], ["{length} après vendredi", "vendredi + {length}"]},
            {[from: 5, length: {1, :week}], ["vendredi en huit"]},
            {[from: 5, length: {2, :week}], ["vendredi en quinze"]},
            {[from: :tomorrow, length: {1, :week}], ["demain en huit"]},
            {[from: :tomorrow, length: {2, :week}], ["demain en quinze"]},
            {[from: :tomorrow], ["{length} après demain", "demain + {length}"]}
          ],
          it: [
            {[from: 5], ["{length} dopo venerdì", "venerdì + {length}"]},
            {[from: :tomorrow], ["{length} dopo domani", "domani + {length}"]}
          ],
          es: [
            {[from: 5], ["{length} después del viernes", "viernes + {length}"]},
            {[from: :tomorrow], ["{length} después de mañana", "mañana + {length}"]}
          ],
          ja: [
            {[from: 5], ["金曜日(の|から){length}後", "金曜日 + {length}"]},
            {[from: :tomorrow], ["明日(の|から){length}後", "明日 + {length}"]}
          ]
        },
        tree: [
          {[from: 5], {:add, {:weekday, :coming, 5}, {:slot, :length}}},
          {[], {:add, {:relative, :day, 1}, {:slot, :length}}}
        ]
      },
      %{
        name: :weekday_weeks_on,
        means: "a weekday so many weeks after the one that is coming",
        slots: [],
        said: %{
          en: ["2 weeks (on |from |)Friday", "Friday in 2 weeks"],
          de: ["Freitag in 2 Wochen"],
          fr: {:not_said, "written with the length first, `2 semaines après vendredi`"},
          it: ["venerdì tra 2 settimane"],
          es: ["el viernes dentro de 2 semanas"],
          ja: ["金曜日の2週間後"]
        },
        tree: {:add, {:weekday, :coming, 5}, {:quantity, 2, "week"}}
      },
      %{
        name: :parts_of_a_year_on,
        means: "a year and a half, or half a year, from today",
        slots: [],
        said: %{
          en: ["1.5 years from now", "in 1.5 years", "in a year and a half"],
          de: ["in 1,5 Jahren", "in eineinhalb Jahren"],
          fr: ["dans 1,5 an", "dans un an et demi"],
          it: ["tra 1,5 anni", "tra un anno e mezzo"],
          es: ["dentro de 1,5 años", "dentro de un año y medio"],
          ja: ["1年半後"]
        },
        tree: {:add, {:relative, :day, 0}, {:quantity, 1.5, "year"}}
      },
      %{
        name: :fortnight_ago,
        means: "a fortnight before today",
        slots: [],
        said: %{
          en: ["a fortnight ago"],
          de: {:not_said, "zwei Wochen, as in the rule date_plus_length"},
          fr: {:not_said, "deux semaines, as in the rule date_plus_length"},
          it: {:not_said, "due settimane, as in the rule date_plus_length"},
          es: {:not_said, "dos semanas, as in the rule date_plus_length"},
          ja: {:not_said, "2週間, as in the rule date_plus_length"}
        },
        tree: {:sub, {:relative, :day, 0}, {:quantity, 1, "fortnight"}}
      },
      %{
        name: :noted_length_from_today,
        means: "a length of time from today after the words that say what it is of",
        slots: [],
        said: %{
          en: ["due in 30 days", "invoice due in 30 days", "due 30 days from now"],
          de: ["fällig in 30 Tagen"],
          fr: ["échéance dans 30 jours"],
          it: ["scade (tra|fra) 30 giorni"],
          es: ["vence (en|dentro de) 30 días"],
          ja: ["期限は30日後"]
        },
        tree: {:add, {:relative, :day, 0}, {:quantity, 30, "day"}}
      },
      %{
        name: :noted_length_ago,
        means: "a length of time before today after the words that say what it was",
        slots: [],
        said: %{
          en: ["paid 3 days ago"],
          de: ["bezahlt vor 3 Tagen"],
          fr: ["payé il y a 3 jours"],
          it: ["pagato 3 giorni fa"],
          es: ["pagado hace 3 días"],
          ja: ["3日前に支払い"]
        },
        tree: {:sub, {:relative, :day, 0}, {:quantity, 3, "day"}}
      },
      %{
        name: :slashed_year_first,
        means: "a date in figures with the year first and slashes",
        slots: [],
        said: %{
          en: ["2027/(06/05|6/5)"],
          de: ["2027/(06/05|6/5)"],
          fr: ["2027/(06/05|6/5)"],
          it: ["2027/(06/05|6/5)"],
          es: ["2027/(06/05|6/5)"],
          ja: ["2027/(06/05|6/5)"]
        },
        tree: {:date, 2027, 6, 5}
      },
      %{
        name: :weekday_after_next,
        means: "the weekday a week after the coming one",
        slots: [],
        said: %{
          en: ["[the ]Monday after next"],
          de: ["[am ]übernächsten Montag"],
          fr: {:not_said, "said with a length, `lundi en huit`"},
          it: {:not_said, "said with a length, `lunedì tra due settimane`"},
          es: {:not_said, "said with a length, `el lunes en una semana`"},
          ja: {:not_said, "said with a week, `再来週の月曜日`"}
        },
        tree: {:add, {:weekday, :next, 1}, {:quantity, 1, "week"}}
      },
      %{
        name: :weekday_before_last,
        means: "the weekday a week before the last one",
        slots: [],
        said: %{
          en: ["[the ]Monday before last"],
          de: ["[am ]vorletzten Montag"],
          fr: {:not_said, "said with a week"},
          it: {:not_said, "said with a week"},
          es: {:not_said, "said with a week"},
          ja: {:not_said, "said with a week, `先々週の月曜日`"}
        },
        tree: {:sub, {:weekday, :last, 1}, {:quantity, 1, "week"}}
      },
      %{
        name: :relative_day_at,
        means: "a time on a day so many days from today",
        slots: [],
        said: %{
          en: ["in 3 days at 3pm", "3 days from now at 3pm"],
          de: ["in 3 Tagen um 15 Uhr"],
          fr: ["dans 3 jours à 15h"],
          it: ["(tra|fra) 3 giorni alle 15:00"],
          es: ["(en|dentro de) 3 días a las 15:00"],
          ja: ["3日後の15時"]
        },
        tree: {:at, {:add, {:relative, :day, 0}, {:quantity, 3, "day"}}, {:time, 15, 0, 0}}
      },
      %{
        name: :relative_day_after_its_time,
        means: "a time, and the day it is on counted from today",
        slots: [],
        said: %{
          en: ["call at 3pm in 2 days", "3pm in 2 days"],
          de: ["Anruf um 15 Uhr in 2 Tagen"],
          fr: ["appel à 15h dans 2 jours"],
          it: ["alle 15:00 tra 2 giorni"],
          es: ["a las 15:00 en 2 días"],
          ja: {:not_said, "has the day first"}
        },
        tree: {:at, {:add, {:relative, :day, 0}, {:quantity, 2, "day"}}, {:time, 15, 0, 0}}
      },
      %{
        name: :day_of_no_month,
        means: "the next day of a month with that number",
        slots: [],
        said: %{
          en: ["[rent due] (the|on the|by the) 15th"],
          de: ["(der|am|zum|bis zum) 15."],
          fr: ["[loyer dû] le 15"],
          it: ["(il|il giorno) 15"],
          es: ["(el|el día) 15"],
          ja: ["15日[(に|まで)]"]
        },
        tree: {:day, :coming, 15}
      },
      %{
        name: :day_of_no_month_at_time,
        means: "that day at a time",
        slots: [],
        said: %{
          en: ["the 15th at 3pm"],
          de: ["am 15. um 15 Uhr"],
          fr: ["le 15 à 15h"],
          it: ["il 15 alle 15:00"],
          es: ["el 15 a las 15:00"],
          ja: {:not_said, "a day and its time have a month too, `1月15日の15時`"}
        },
        tree: {:at, {:day, :coming, 15}, {:time, 15, 0, 0}}
      },
      %{
        name: :day_of_no_month_moved,
        means: "so long after that day",
        slots: [],
        said: %{
          en: ["the 15th + 3 days"],
          de: ["der 15. + 3 Tage"],
          fr: ["le 15 + 3 jours"],
          it: ["il 15 + 3 giorni"],
          es: ["el 15 + 3 días"],
          ja: ["15日 + 3日間"]
        },
        tree: {:add, {:day, :coming, 15}, {:quantity, 3, "day"}}
      },
      %{
        name: :day_after_another,
        means: "the day after another, in the words there are for it",
        slots: [],
        said: %{
          en: ["the day following June 1, 2027"],
          de: ["der Folgetag des 1. Juni 2027"],
          fr: ["le lendemain du 1er juin 2027"],
          it: ["il giorno (dopo il|successivo al) 1 giugno 2027"],
          es: ["el día siguiente al 1 de junio de 2027"],
          ja: ["2027年6月1日の翌日"]
        },
        tree: {:add, {:date, 2027, 6, 1}, {:quantity, 1, "day"}}
      },
      %{
        name: :day_before_another,
        means: "the day before another, in the words there are for it",
        slots: [],
        said: %{
          en: ["the (day preceding|eve of) June 1, 2027"],
          de: ["der Vortag des 1. Juni 2027"],
          fr: ["la veille du 1er juin 2027"],
          it: ["(la vigilia del|il giorno prima del) 1 giugno 2027"],
          es: ["(la víspera del|el día anterior al) 1 de junio de 2027"],
          ja: ["2027年6月1日の前日"]
        },
        tree: {:sub, {:date, 2027, 6, 1}, {:quantity, 1, "day"}}
      },
      %{
        name: :length_counted_from,
        means: "so long from a day that it starts on",
        slots: [],
        said: %{
          en: ["90 days (from|starting|starting from|beginning) June 1, 2027"],
          de: ["90 Tage ab [dem] 1. Juni 2027"],
          fr: ["90 jours à (partir|compter) du 1er juin 2027"],
          it: ["90 giorni (dal|a partire dal) 1 giugno 2027"],
          es: ["90 días (desde el|a partir del) 1 de junio de 2027"],
          ja: ["2027年6月1日から90日"]
        },
        tree: {:add, {:date, 2027, 6, 1}, {:quantity, 90, "day"}}
      },
      %{
        name: :weekday_on_day,
        means: "the next day that is both a weekday and a day of the month",
        slots: [],
        said: %{
          en: ["[next] Friday [the] 13th"],
          de: ["Freitag, der 13.", "Freitag 13."],
          fr: ["vendredi [le] 13"],
          it: ["venerdì 13"],
          es: ["[el] viernes 13"],
          ja: ["13日の金曜日", "13日金曜日", "13日\\(金\\)"]
        },
        tree: {:named_day, 5, {:day, :coming, 13}}
      },
      %{
        name: :last_weekday_on_day,
        means: "the last day before today that is both",
        slots: [],
        said: %{
          en: ["last Friday [the] 13th"],
          de: ["letzter Freitag, der 13."],
          fr: ["vendredi 13 dernier", "vendredi dernier 13"],
          it: ["venerdì 13 scorso"],
          es: ["[el] viernes 13 pasado"],
          ja: {:not_said, "says `前の` of a weekday and not of its day"}
        },
        tree: {:named_day, 5, {:day, :last, 13}}
      },
      %{
        name: :days_until_weekday_on_day,
        means: "the days to a day that is both",
        slots: [],
        said: %{
          en: ["days until Friday [the] 13th"],
          de: ["Tage bis Freitag, dem 13."],
          fr: ["jours jusqu'au vendredi 13"],
          it: ["giorni fino a venerdì 13"],
          es: ["días hasta el viernes 13"],
          ja: ["13日の金曜日まで何日"]
        },
        tree: {:until, "day", {:named_day, 5, {:day, :coming, 13}}}
      },
      %{
        name: :weekday_on_day_at_time,
        means: "a day that is both, at a time",
        slots: [],
        said: %{
          en: ["Friday [the] 13th at 5pm"],
          de: ["Freitag, der 13. um 17 Uhr"],
          fr: ["vendredi le 13 à 17h"],
          it: ["venerdì 13 alle 17:00"],
          es: ["[el] viernes 13 a las 17:00"],
          ja: ["13日\\(金\\)17時"]
        },
        tree: {:at, {:named_day, 5, {:day, :coming, 13}}, {:time, 17, 0, 0}}
      },
      %{
        name: :weekday_on_day_moved,
        means: "so long after a day that is both",
        slots: [],
        said: %{
          en: ["3 days after Friday [the] 13th"],
          de: ["3 Tage nach Freitag, dem 13."],
          fr: ["3 jours après le vendredi 13"],
          it: ["3 giorni dopo venerdì 13"],
          es: ["3 días después del viernes 13"],
          ja: ["13日の金曜日の3日後"]
        },
        tree: {:add, {:named_day, 5, {:day, :coming, 13}}, {:quantity, 3, "day"}}
      },
      %{
        name: :two_holidays,
        means: "two days with a name, each the next there is",
        slots: [],
        said: %{
          en: ["Christmas (and|or) Easter"],
          de: ["Weihnachten (und|oder) Ostern"],
          fr: ["Noël (et|ou) Pâques"],
          it: ["Natale (e|o) Pasqua"],
          es: ["Navidad (y|o) Pascua"],
          ja: ["クリスマス(と|か)イースター"]
        },
        tree:
          {:together, {:holiday, :nearest, "Christmas Day"},
           {:holiday, :nearest, "Easter Sunday"}}
      },
      %{
        name: :two_dates,
        means: "two days of the year, each the next there is",
        slots: [],
        said: %{
          en: ["June 5 and July 10"],
          de: ["5. Juni und 10. Juli"],
          fr: ["5 juin et 10 juillet"],
          it: ["5 giugno e 10 luglio"],
          es: ["5 de junio y 10 de julio"],
          ja: ["6月5日と7月10日"]
        },
        tree: {:together, {:date, :nearest, 6, 5}, {:date, :nearest, 7, 10}}
      },
      %{
        name: :three_dates_of_a_month,
        means: "three days that say their month once",
        slots: [],
        said: %{
          en: ["June 5, 10 and 15"],
          de: ["5., 10. und 15. Juni"],
          fr: ["5, 10 et 15 juin"],
          it: ["5, 10 e 15 giugno"],
          es: ["5, 10 y 15 de junio"],
          ja: ["6月5日、10日と15日"]
        },
        tree:
          {:together, {:date, :nearest, 6, 5},
           {:together, {:date, :nearest, 6, 10}, {:date, :nearest, 6, 15}}}
      },
      %{
        name: :two_weekdays,
        means: "two weekdays to come",
        slots: [],
        said: %{
          en: ["Monday and Friday"],
          de: ["Montag und Freitag"],
          fr: ["lundi et vendredi"],
          it: ["lunedì e venerdì"],
          es: ["lunes y viernes"],
          ja: ["月曜日と金曜日"]
        },
        tree: {:together, {:weekday, :coming, 1}, {:weekday, :coming, 5}}
      },
      %{
        name: :two_weekdays_next_week,
        means: "two weekdays of next week",
        slots: [],
        said: %{
          en: ["Monday and Friday next week"],
          de: ["Montag und Freitag nächste Woche"],
          fr: ["lundi et vendredi de la semaine prochaine"],
          it: ["lunedì e venerdì della prossima settimana"],
          es: ["lunes y viernes de la próxima semana"],
          ja: ["来週の月曜日と金曜日"]
        },
        tree:
          {:together, {:weekday_in, 1, {:relative, :week, 1}},
           {:weekday_in, 5, {:relative, :week, 1}}}
      },
      %{
        name: :two_dates_of_a_year,
        means: "two days of one year, which is said once",
        slots: [],
        said: %{
          en: ["June 5 and July 10, 2028"],
          de: ["5. Juni und 10. Juli 2028"],
          fr: ["5 juin et 10 juillet 2028"],
          it: ["5 giugno e 10 luglio 2028"],
          es: ["5 de junio y 10 de julio de 2028"],
          ja: {:not_said, "said with the year first, `2028年6月5日と7月10日`"}
        },
        tree: {:together, {:date, 2028, 6, 5}, {:date, 2028, 7, 10}}
      },
      %{
        name: :two_weekdays_at_a_time,
        means: "two weekdays to come at a time that is said once",
        slots: [],
        said: %{
          en: ["Monday and Friday at 9am", "9am on Monday and Friday"],
          de: ["Montag und Freitag um 9 Uhr"],
          fr: ["lundi et vendredi à 9h"],
          it: ["lunedì e venerdì alle 9"],
          es: ["lunes y viernes a las 9"],
          ja: ["月曜日と金曜日の9時"]
        },
        tree:
          {:together, {:at, {:weekday, :coming, 1}, {:time, 9, 0, 0}},
           {:at, {:weekday, :coming, 5}, {:time, 9, 0, 0}}}
      },
      %{
        name: :days_until_two_holidays,
        means: "how many days until each of two days",
        slots: [],
        said: %{
          en: ["days until Christmas and Easter"],
          de: ["Tage bis Weihnachten und Ostern"],
          fr: ["jours jusqu'à Noël et Pâques"],
          it: ["giorni fino a Natale e Pasqua"],
          es: ["días hasta Navidad y Pascua"],
          ja: ["クリスマスと復活祭まで何日"]
        },
        tree:
          {:together, {:until, "day", {:holiday, :nearest, "Christmas Day"}},
           {:until, "day", {:holiday, :nearest, "Easter Sunday"}}}
      },
      %{
        name: :last_day_of_that_number,
        means: "the last day of a month with a number, before today",
        slots: [],
        said: %{
          en: ["last 13th", "the last 13th"],
          de: ["letzten 13.", "am letzten 13."],
          fr: ["le 13 dernier", "le dernier 13"],
          it: ["lo scorso 13", "il 13 scorso"],
          es: ["el pasado 13", "el 13 pasado"],
          ja: {:not_said, "a length, as the next 13 days are"}
        },
        tree: {:day, :last, 13}
      },
      %{
        name: :next_day_of_that_number,
        means: "the next day of a month with a number",
        slots: [],
        said: %{
          en: ["next 13th", "the next 13th"],
          de: ["nächsten 13.", "am nächsten 13."],
          fr: ["le 13 prochain", "le prochain 13"],
          it: ["il prossimo 13", "il 13 prossimo"],
          es: ["el próximo 13", "el 13 próximo"],
          ja: {:not_said, "a length, as the next 13 days are"}
        },
        tree: {:day, :coming, 13}
      },
      %{
        name: :named_day_and_holiday,
        means: "a weekday on a day of the month, and a day with a name",
        slots: [],
        said: %{
          en: ["Friday the 13th and Christmas", "Friday, the 13th and Christmas"],
          de: ["Freitag, der 13. und Weihnachten"],
          fr: ["vendredi 13 et Noël"],
          it: ["venerdì 13 e Natale"],
          es: ["viernes 13 y Navidad"],
          ja: ["13日の金曜日とクリスマス"]
        },
        tree:
          {:together, {:named_day, 5, {:day, :coming, 13}}, {:holiday, :nearest, "Christmas Day"}}
      },
      %{
        name: :two_named_days_of_one_weekday,
        means: "a weekday on either of two days of the month",
        slots: [],
        said: %{
          en: ["Friday the 13th and 20th"],
          de: ["Freitag, der 13. und 20."],
          fr: ["vendredi 13 et 20"],
          it: ["venerdì 13 e 20"],
          es: ["viernes 13 y 20"],
          ja: ["13日の金曜日と20日の金曜日"]
        },
        tree:
          {:together, {:named_day, 5, {:day, :coming, 13}}, {:named_day, 5, {:day, :coming, 20}}}
      },
      %{
        name: :day_of_month_and_holiday,
        means: "a day of the month, and a day with a name",
        slots: [],
        said: %{
          en: ["the 13th and Christmas"],
          de: ["der 13. und Weihnachten"],
          fr: ["le 13 et Noël"],
          it: ["il 13 e Natale"],
          es: ["el 13 y Navidad"],
          ja: ["13日とクリスマス"]
        },
        tree: {:together, {:day, :coming, 13}, {:holiday, :nearest, "Christmas Day"}}
      },
      %{
        name: :named_day_and_holiday_at_time,
        means: "a weekday on a day of the month and a day with a name, each at one time",
        slots: [],
        said: %{
          en: ["Friday the 13th and Christmas at 9am"],
          de: ["Freitag, der 13. und Weihnachten um 9 Uhr"],
          fr: ["vendredi 13 et Noël à 9h"],
          it: ["venerdì 13 e Natale alle 9:00"],
          es: ["viernes 13 y Navidad a las 9:00"],
          ja: ["13日の金曜日とクリスマスの午前9時"]
        },
        tree:
          {:together, {:at, {:named_day, 5, {:day, :coming, 13}}, {:time, 9, 0, 0}},
           {:at, {:holiday, :nearest, "Christmas Day"}, {:time, 9, 0, 0}}}
      },
      %{
        name: :two_weekdays_of_the_week_said_first,
        means: "two weekdays of a week, which Japanese says before them",
        slots: [],
        said: %{
          en: ["Monday and Wednesday next week"],
          de: ["Montag und Mittwoch nächste Woche"],
          fr: ["lundi et mercredi de la semaine prochaine"],
          it: ["lunedì e mercoledì della prossima settimana"],
          es: ["lunes y miércoles de la próxima semana"],
          ja: ["来週の月曜日と水曜日"]
        },
        tree:
          {:together, {:weekday_in, 1, {:relative, :week, 1}},
           {:weekday_in, 3, {:relative, :week, 1}}}
      },
      %{
        name: :days_before_two_holidays,
        means: "so many days before each of two days with a name",
        slots: [],
        said: %{
          en: ["3 days before Christmas (and|or) Easter"],
          de: ["3 Tage vor Weihnachten und Ostern"],
          fr: ["3 jours avant Noël et Pâques"],
          it: ["3 giorni prima di Natale e Pasqua"],
          es: ["3 días antes de Navidad y Pascua"],
          ja: ["クリスマスとイースターの3日前"]
        },
        tree:
          {:together, {:sub, {:holiday, :nearest, "Christmas Day"}, {:quantity, 3, "day"}},
           {:sub, {:holiday, :nearest, "Easter Sunday"}, {:quantity, 3, "day"}}}
      },
      %{
        name: :workdays_before_two_holidays,
        means: "so many working days before each of two days with a name",
        slots: [],
        said: %{
          en: ["2 workdays before Christmas and Easter"],
          de: ["2 Werktage vor Weihnachten und Ostern"],
          fr: ["2 jours ouvrés avant Noël et Pâques"],
          it: ["2 giorni lavorativi prima di Natale e Pasqua"],
          es: ["2 días laborables antes de Navidad y Pascua"],
          ja: ["クリスマスとイースターの2営業日前"]
        },
        tree:
          {:together, {:workdays, -2, {:holiday, :nearest, "Christmas Day"}},
           {:workdays, -2, {:holiday, :nearest, "Easter Sunday"}}}
      },
      %{
        name: :half_a_day_before_a_holiday,
        means: "half a day before a day with a name, which is noon of the one before it",
        slots: [],
        said: %{
          en: ["half a day before Christmas"],
          de: ["einen halben Tag vor Weihnachten"],
          fr: ["une demi-journée avant Noël"],
          it: ["mezza giornata prima di Natale"],
          es: ["medio día antes de Navidad"],
          ja: ["クリスマスの半日前"]
        },
        tree: {:sub, {:holiday, :nearest, "Christmas Day"}, {:quantity, 0.5, "day"}}
      },
      %{
        name: :days_and_a_half_from_now,
        means: "so many days and a half from now",
        slots: [],
        said: %{
          en: ["2.5 days from now", "in 2.5 days"],
          de: ["in 2,5 Tagen"],
          fr: ["dans 2,5 jours"],
          it: ["tra 2,5 giorni"],
          es: ["en 2,5 días"],
          ja: ["2.5日後"]
        },
        tree: {:add, :now, {:quantity, 2.5, "day"}}
      }
    ]
  end
end
