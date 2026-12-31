defmodule Reckon.Grammar.Amounts do
  @moduledoc """
  The rules for numbers, percentages, quantities and money.

  """

  @every_locale [:en, :de, :fr, :es, :it, :ja]
  @conversions [
    {{5, "kilometer"}, "mile"},
    {{10, "mile"}, "kilometer"},
    {{3, "meter"}, "foot"},
    {{12, "inch"}, "centimeter"},
    {{70, "kilogram"}, "pound"},
    {{8, "ounce"}, "gram"},
    {{2, "liter"}, "milliliter"},
    {{20, "celsius"}, "fahrenheit"},
    {{2, "gigabyte"}, "megabyte"},
    {{50, "square-meter"}, "square-foot"}
  ]

  @doc false
  def rules do
    List.flatten([
      numbers(),
      arithmetic(),
      shares(),
      percentages(),
      questions(),
      measures(),
      rates(),
      money(),
      finance()
    ])
  end

  defp everywhere(templates) do
    Map.new(@every_locale, &{&1, templates})
  end

  defp numbers do
    [
      %{
        name: :number,
        means: "a number, in digits or in words",
        slots: [number: {:number, [2, 3, 5, 10, 12, 21, 100, 250, 1000, 1234, 1_234_567, 1234.5]}],
        said: everywhere(["{number}"]),
        tree: {:slot, :number}
      },
      %{
        name: :negative,
        means: "a number less than nothing",
        slots: [number: {:choice, [-5]}],
        said: %{
          en: ["(-|−)5", "(minus|negative) 5"],
          de: ["(-|−)5", "(minus|negativ) 5"],
          fr: ["(-|−)5", "moins 5"],
          it: ["(-|−)5", "meno 5"],
          es: ["(-|−)5", "menos 5"],
          ja: ["(-|−)5", "マイナス5"]
        },
        tree: {:number, {:slot, :number}}
      },
      %{
        name: :negative_measure,
        means: "a measurement or an amount of money less than nothing",
        slots: [what: {:choice, [:length, :money]}],
        said: %{
          en: [
            {[what: :length], ["(minus|negative) 5 km", "-5 km"]},
            {[what: :money], ["(minus|negative) €5", "-€5"]}
          ],
          de: [{[what: :length], ["minus 5 km", "-5 km"]}, {[what: :money], ["minus €5", "-€5"]}],
          fr: [{[what: :length], ["moins 5 km", "-5 km"]}, {[what: :money], ["moins €5", "-€5"]}],
          it: [{[what: :length], ["meno 5 km", "-5 km"]}, {[what: :money], ["meno 5 €", "-€5"]}],
          es: [{[what: :length], ["menos 5 km", "-5 km"]}, {[what: :money], ["menos €5", "-€5"]}],
          ja: [
            {[what: :length], ["マイナス5 km", "-5 km"]},
            {[what: :money], ["マイナス€5", "-€5"]}
          ]
        },
        tree: [
          {[what: :length], {:quantity, -5, "kilometer"}},
          {[what: :money], {:neg, {:money, :EUR, 5}}}
        ]
      },
      %{
        name: :less_a_negative,
        means: "a sum whose second number is less than nothing",
        slots: [operator: {:choice, [:add, :mul]}],
        said: %{
          en: [
            {[operator: :add], ["8 + -5", "8 + minus 5"]},
            {[operator: :mul], ["8 * -5", "8 times minus 5"]}
          ],
          de: [
            {[operator: :add], ["8 + -5", "8 plus minus 5"]},
            {[operator: :mul], ["8 * -5", "8 mal minus 5"]}
          ],
          fr: [
            {[operator: :add], ["8 + -5", "8 + moins 5"]},
            {[operator: :mul], ["8 * -5", "8 fois moins 5"]}
          ],
          it: [
            {[operator: :add], ["8 + -5", "8 + meno 5"]},
            {[operator: :mul], ["8 * -5", "8 * meno 5"]}
          ],
          es: [
            {[operator: :add], ["8 + -5", "8 + menos 5"]},
            {[operator: :mul], ["8 * -5", "8 * menos 5"]}
          ],
          ja: [
            {[operator: :add], ["8 + -5", "8 + マイナス5"]},
            {[operator: :mul], ["8 * -5", "8 * マイナス5"]}
          ]
        },
        tree: {{:slot, :operator}, {:number, 8}, {:number, -5}}
      },
      %{
        name: :scale,
        means: "a number of thousands, millions or more",
        slots: [power: {:choice, [3, 6, 9]}],
        said: %{
          en: [
            {[power: 3], ["(2|two) thousand"]},
            {[power: 6], ["(2|two) million"]},
            {[power: 9], ["(2|two) billion"]}
          ],
          de: [
            {[power: 3], ["2 Tausend", "zweitausend"]},
            {[power: 6], ["(2|zwei) Millionen", "2 Mio."]},
            {[power: 9], ["(2|zwei) Milliarden", "2 Mrd."]}
          ],
          fr: [
            {[power: 3], ["(2|deux) mille"]},
            {[power: 6], ["(2|deux) millions"]},
            {[power: 9], ["(2|deux) milliards"]}
          ],
          it: [
            {[power: 3], ["(2|due) mila"]},
            {[power: 6], ["(2|due) milioni"]},
            {[power: 9], ["(2|due) miliardi"]}
          ],
          es: [
            {[power: 3], ["(2|dos) mil"]},
            {[power: 6], ["(2|dos) millones"]},
            {[power: 9], ["(2|dos) mil millones"]}
          ],
          ja: [
            {[power: 3], ["2千", "二千"]},
            {[power: 6], ["200万", "二百万"]},
            {[power: 9], ["20億", "二十億"]}
          ]
        },
        tree: [
          {[power: 3], {:number, 2000}},
          {[power: 6], {:number, 2_000_000}},
          {[power: 9], {:number, 2_000_000_000}}
        ]
      }
    ]
  end

  defp arithmetic do
    [
      %{
        name: :sum,
        means: "two numbers joined by a sign",
        slots: [
          operator: {:choice, [:add, :sub, :mul, :div, :pow]},
          left: {:number, [12]},
          right: {:number, [5]}
        ],
        said:
          everywhere([
            {[operator: :add], ["{left} + {right}", "{left.digits}+{right.digits}"]},
            {[operator: :sub], ["{left} (-|−|–) {right}"]},
            {[operator: :mul], ["{left} (*|×|x) {right}"]},
            {[operator: :div], ["{left} (/|÷) {right}"]},
            {[operator: :pow], ["{left.digits}[ ]^[ ]{right.digits}"]}
          ]),
        tree: {{:slot, :operator}, {:slot, :left}, {:slot, :right}}
      },
      %{
        name: :sum_in_words,
        means: "two numbers joined by a word",
        slots: [
          operator: {:choice, [:add, :sub, :mul, :div]},
          left: {:number, [12]},
          right: {:number, [5]}
        ],
        said: %{
          en: [
            {[operator: :add], ["{left} plus {right}"]},
            {[operator: :sub], ["{left} minus {right}"]},
            {[operator: :mul], ["{left} times {right}", "{left} multiplied by {right}"]},
            {[operator: :div], ["{left} divided by {right}"]}
          ],
          de: [
            {[operator: :add], ["{left} plus {right}"]},
            {[operator: :sub], ["{left} minus {right}"]},
            {[operator: :mul], ["{left} mal {right}"]},
            {[operator: :div], ["{left} (geteilt durch|durch) {right}"]}
          ],
          fr: [
            {[operator: :add], ["{left} plus {right}"]},
            {[operator: :sub], ["{left} moins {right}"]},
            {[operator: :mul], ["{left} fois {right}"]},
            {[operator: :div], ["{left} divisé par {right}"]}
          ],
          it: [
            {[operator: :add], ["{left} più {right}"]},
            {[operator: :sub], ["{left} meno {right}"]},
            {[operator: :mul], ["{left} (per|moltiplicato per) {right}"]},
            {[operator: :div], ["{left} (diviso|diviso per) {right}"]}
          ],
          es: [
            {[operator: :add], ["{left} más {right}"]},
            {[operator: :sub], ["{left} menos {right}"]},
            {[operator: :mul], ["{left} por {right}"]},
            {[operator: :div], ["{left} (entre|dividido por|dividido entre) {right}"]}
          ],
          ja: [
            {[operator: :add], ["{left}足す{right}"]},
            {[operator: :sub], ["{left}引く{right}"]},
            {[operator: :mul], ["{left}(掛ける|かける){right}"]},
            {[operator: :div], ["{left}割る{right}"]}
          ]
        },
        tree: {{:slot, :operator}, {:slot, :left}, {:slot, :right}}
      },
      %{
        name: :precedence,
        means: "multiplication before addition, and brackets before both",
        slots: [brackets: {:choice, [false, true]}],
        said:
          everywhere([
            {[brackets: false], ["2 + 3 * 4"]},
            {[brackets: true], ["\\(2 + 3\\) * 4", "\\[2 + 3\\] * 4", "\\{2 + 3\\} * 4"]}
          ]),
        tree: [
          {[brackets: false], {:add, {:number, 2}, {:mul, {:number, 3}, {:number, 4}}}},
          {[brackets: true], {:mul, {:add, {:number, 2}, {:number, 3}}, {:number, 4}}}
        ]
      },
      %{
        name: :sign_of_power,
        means: "a minus sign before a power, which is taken after it unless in brackets",
        slots: [brackets: {:choice, [false, true]}],
        said:
          everywhere([
            {[brackets: false], ["-3^2", "-3²"]},
            {[brackets: true], ["\\(-3\\)^2", "\\(-3\\)²"]}
          ]),
        tree: [
          {[brackets: false], {:neg, {:pow, {:number, 3}, {:number, 2}}}},
          {[brackets: true], {:pow, {:number, -3}, {:number, 2}}}
        ]
      },
      %{
        name: :from_left,
        means: "subtraction and division from the left, and powers from the right",
        slots: [operator: {:choice, [:sub, :div, :pow]}],
        said:
          everywhere([
            {[operator: :sub], ["20 - 5 - 3"]},
            {[operator: :div], ["100 / 5 / 2"]},
            {[operator: :pow], ["2 ^ 3 ^ 2"]}
          ]),
        tree: [
          {[operator: :sub], {:sub, {:sub, {:number, 20}, {:number, 5}}, {:number, 3}}},
          {[operator: :div], {:div, {:div, {:number, 100}, {:number, 5}}, {:number, 2}}},
          {[operator: :pow], {:pow, {:number, 2}, {:pow, {:number, 3}, {:number, 2}}}}
        ]
      }
    ]
  end

  defp shares do
    [
      %{
        name: :share,
        means: "a share of a number, in words",
        slots: [
          share: {:choice, [{1, 2}, {1, 3}, {2, 3}, {1, 4}, {3, 4}]},
          number: {:number, [60]}
        ],
        said: %{
          en: [
            {[share: {1, 2}], ["[a] half of {number}"]},
            {[share: {1, 3}], ["(a|one) third of {number}"]},
            {[share: {2, 3}], ["two thirds of {number}"]},
            {[share: {1, 4}], ["(a|one) quarter of {number}"]},
            {[share: {3, 4}], ["three quarters of {number}"]}
          ],
          de: [
            {[share: {1, 2}], ["[die] Hälfte von {number}"]},
            {[share: {1, 3}], ["ein Drittel von {number}"]},
            {[share: {2, 3}], ["zwei Drittel von {number}"]},
            {[share: {1, 4}], ["ein Viertel von {number}"]},
            {[share: {3, 4}], ["drei Viertel von {number}"]}
          ],
          fr: [
            {[share: {1, 2}], ["[la] moitié de {number}"]},
            {[share: {1, 3}], ["un tiers de {number}"]},
            {[share: {2, 3}], ["deux tiers de {number}"]},
            {[share: {1, 4}], ["un quart de {number}"]},
            {[share: {3, 4}], ["trois quarts de {number}"]}
          ],
          it: [
            {[share: {1, 2}], ["[la] metà di {number}"]},
            {[share: {1, 3}], ["un terzo di {number}"]},
            {[share: {2, 3}], ["due terzi di {number}"]},
            {[share: {1, 4}], ["un quarto di {number}"]},
            {[share: {3, 4}], ["tre quarti di {number}"]}
          ],
          es: [
            {[share: {1, 2}], ["[la] mitad de {number}"]},
            {[share: {1, 3}], ["un tercio de {number}"]},
            {[share: {2, 3}], ["dos tercios de {number}"]},
            {[share: {1, 4}], ["un cuarto de {number}"]},
            {[share: {3, 4}], ["tres cuartos de {number}"]}
          ],
          ja: [
            {[share: {1, 2}], ["{number}の半分"]},
            {[share: {1, 3}], ["{number}の3分の1"]},
            {[share: {2, 3}], ["{number}の3分の2"]},
            {[share: {1, 4}], ["{number}の4分の1"]},
            {[share: {3, 4}], ["{number}の4分の3"]}
          ]
        },
        tree: [
          {[share: {1, 2}], {:of, {:div, {:number, 1}, {:number, 2}}, {:slot, :number}}},
          {[share: {1, 3}], {:of, {:div, {:number, 1}, {:number, 3}}, {:slot, :number}}},
          {[share: {2, 3}], {:of, {:div, {:number, 2}, {:number, 3}}, {:slot, :number}}},
          {[share: {1, 4}], {:of, {:div, {:number, 1}, {:number, 4}}, {:slot, :number}}},
          {[share: {3, 4}], {:of, {:div, {:number, 3}, {:number, 4}}, {:slot, :number}}}
        ]
      }
    ]
  end

  defp percentages do
    [
      %{
        name: :percent,
        means: "a percentage",
        slots: [percent: {:percent, [5, 20, 12.5]}],
        said: %{
          en: ["{percent}"],
          de: ["{percent}"],
          fr: ["{percent}"],
          it: ["{percent}"],
          es: ["{percent}"],
          ja: ["{percent}"]
        },
        tree: {:slot, :percent}
      },
      %{
        name: :percent_of,
        means: "a percentage of a number",
        slots: [percent: {:percent, [10, 12.5]}, number: {:number, [200, 1000]}],
        said: %{
          en: ["{percent} of {number}"],
          de: ["{percent} von {number}"],
          fr: ["{percent} de {number}"],
          it: ["[il] {percent} di {number}"],
          es: ["[el] {percent} de {number}"],
          ja: ["{number}の{percent}"]
        },
        tree: {:of, {:slot, :percent}, {:slot, :number}}
      },
      %{
        name: :percent_in_words,
        means: "a percentage written with a word",
        slots: [number: {:number, [200]}],
        said: %{
          en: ["(20|twenty) percent of {number}"],
          de: ["(20|zwanzig) Prozent von {number}"],
          fr: ["(20|vingt) pour cent de {number}"],
          it: ["(20|venti) per cento di {number}"],
          es: ["(20|veinte) por ciento de {number}"],
          ja: ["{number}の20パーセント"]
        },
        tree: {:of, {:percent, 20}, {:slot, :number}}
      },
      %{
        name: :percent_plus,
        means: "a number with a percentage added or taken away",
        slots: [
          number: {:number, [200]},
          sign: {:choice, [:add, :sub]},
          percent: {:percent, [10, 12.5]}
        ],
        said:
          everywhere([
            {[sign: :add], ["{number} + {percent}"]},
            {[sign: :sub], ["{number} - {percent}"]}
          ]),
        tree: {{:slot, :sign}, {:slot, :number}, {:slot, :percent}}
      },
      %{
        name: :percent_off,
        means: "a percentage left out of an amount, or put on it",
        slots: [
          side: {:choice, [:off, :on]},
          percent: {:percent, [25]},
          money: {:money, [{:EUR, 300}]}
        ],
        said: %{
          en: [{[side: :off], ["{percent} off {money}"]}, {[side: :on], ["{percent} on {money}"]}],
          de: [
            {[side: :off], ["{percent} Rabatt auf {money}"]},
            {[side: :on], ["{percent} auf {money}"]}
          ],
          fr: [
            {[side: :off], ["{percent} de (réduction|remise) sur {money}"]},
            {[side: :on], ["{percent} sur {money}"]}
          ],
          it: [
            {[side: :off], ["{percent} di sconto su {money}"]},
            {[side: :on], ["{percent} su {money}"]}
          ],
          es: [
            {[side: :off], ["{percent} de descuento (en|sobre) {money}"]},
            {[side: :on], ["{percent} sobre {money}"]}
          ],
          ja: [
            {[side: :off], ["{money}の{percent}(引き|オフ)"]},
            {[side: :on], ["{money}の{percent}増し"]}
          ]
        },
        tree: {{:slot, :side}, {:slot, :percent}, {:slot, :money}}
      }
    ]
  end

  defp questions do
    [
      %{
        name: :what_percent,
        means: "what percentage one number is of another",
        slots: [part: {:number, [20]}, whole: {:number, [200]}],
        said: %{
          en: [
            "{part.digits} is what (%|percent) of {whole.digits}[?]",
            "what (%|percent) of {whole.digits} is {part.digits}[?]"
          ],
          de: [
            "{part.digits} ist wie viel (%|Prozent) von {whole.digits}[?]",
            "wie viel Prozent von {whole.digits} ist {part.digits}[?]"
          ],
          fr: ["{part.digits} est quel (%|pourcentage) de {whole.digits}[?]"],
          it: [
            "{part.digits} è (che %|quale percentuale) di {whole.digits}[?]",
            "(che|quale) percentuale di {whole.digits} è {part.digits}[?]"
          ],
          es: [
            "{part.digits} es qué (%|porcentaje) de {whole.digits}[?]",
            "qué porcentaje de {whole.digits} es {part.digits}[?]"
          ],
          ja: ["{part.digits}は{whole.digits}の何(%|パーセント)[?]"]
        },
        tree: {:what_percent, :percent_of, {:slot, :part}, {:slot, :whole}}
      },
      %{
        name: :whole_of_percent,
        means: "the number a percentage of which is given",
        slots: [part: {:number, [20]}, percent: {:percent, [10]}],
        said: %{
          en: ["{part.digits} is {percent} of what[?]"],
          de: [
            "{part.digits} ist {percent} von was[?]",
            "{part.digits} sind {percent} von wie viel[?]"
          ],
          fr: [
            "{part.digits} est {percent} de quoi[?]",
            "{part.digits} est {percent} de combien[?]"
          ],
          it: ["{part.digits} è [il] {percent} di (che cosa|quanto)[?]"],
          es: [
            "{part.digits} es [el] {percent} de qué[?]",
            "{part.digits} es el {percent} de cuánto[?]"
          ],
          ja: ["{part.digits}は何の{percent}[?]", "{part.digits}はいくつの{percent}[?]"]
        },
        tree: {:whole, {:slot, :part}, {:slot, :percent}}
      }
    ]
  end

  defp measures do
    [
      %{
        name: :measure,
        means: "a quantity",
        slots: [
          measure:
            {:measure,
             for(
               unit <- ~w(meter kilometer centimeter mile foot inch kilogram gram pound ounce
                liter milliliter celsius fahrenheit gigabyte square-meter square-foot),
               count <- [1, 5],
               do: {count, unit}
             )}
        ],
        said: everywhere(["{measure}"]),
        tree: {:slot, :measure}
      },
      %{
        name: :length_of_time,
        means: "a length of time",
        slots: [
          length:
            {:length,
             for(
               unit <- [:minute, :hour, :day, :week, :month, :year],
               count <- [1, 3],
               do: {count, unit}
             )}
        ],
        said: everywhere(["{length.alone}"]),
        tree: {:slot, :length}
      },
      %{
        name: :convert,
        means: "a quantity in another unit",
        slots: [pair: {:conversion, @conversions}],
        said: %{
          en: ["{pair.from} (in|to|as) {pair.to}"],
          de: ["{pair.from} (in|zu) {pair.to}"],
          fr: ["{pair.from} en {pair.to}"],
          it: ["{pair.from} in {pair.to}"],
          es: ["{pair.from} (en|a) {pair.to}"],
          ja: ["{pair.from}を{pair.to}[(で|に)]"]
        },
        tree: {:slot, :pair}
      },
      %{
        name: :add_measures,
        means: "two quantities of one kind added, answered in the unit of the first",
        slots: [left: {:measure, [{5, "kilometer"}]}, right: {:measure, [{300, "meter"}]}],
        said: everywhere(["{left} + {right}"]),
        tree: {:add, {:slot, :left}, {:slot, :right}}
      },
      %{
        name: :add_lengths,
        means: "two lengths of time added",
        slots: [left: {:length, [{2, :hour}]}, right: {:length, [{30, :minute}]}],
        said: everywhere(["{left} + {right}"]),
        tree: {:add, {:slot, :left}, {:slot, :right}}
      },
      %{
        name: :mixed_lengths,
        means: "a length of time in two units",
        slots: [],
        said: %{
          en: ["2 hours [and] 30 minutes", "two and a half hours", "2h 30m"],
          de: ["2 Stunden [und] 30 Minuten", "zweieinhalb Stunden", "2 Std. 30 Min."],
          fr: ["2 heures [et] 30 minutes", "deux heures et demie", "2 h 30 min"],
          it: ["2 ore [e] 30 minuti", "due ore e mezza", "2 h 30 min"],
          es: ["2 horas [y] 30 minutos", "dos horas y media", "2 h 30 min"],
          ja: ["2時間30分", "2時間半"]
        },
        tree: {:quantity, 2.5, "hour"}
      },
      %{
        name: :scaled_measure,
        means: "a quantity multiplied or divided by a number",
        slots: [
          operator: {:choice, [:mul, :div]},
          measure: {:measure, [{12, "kilogram"}]},
          number: {:number, [3]}
        ],
        said:
          everywhere([
            {[operator: :mul], ["{measure} * {number}"]},
            {[operator: :div], ["{measure} / {number}"]}
          ]),
        tree: {{:slot, :operator}, {:slot, :measure}, {:slot, :number}}
      },
      %{
        name: :local_units,
        means: "a quantity in the units of the reader's country",
        slots: [measure: {:measure, [{42, "kilometer"}]}],
        said: %{
          en: ["{measure} in (local|preferred) units"],
          de: ["{measure} in (lokalen|bevorzugten) Einheiten"],
          fr: ["{measure} en unités (locales|préférées)"],
          it: ["{measure} in unità (locali|preferite)"],
          es: ["{measure} en unidades (locales|preferidas)"],
          ja: ["{measure}を(現地|優先)単位で"]
        },
        tree: {:convert, {:slot, :measure}, {:preferred, :default}}
      }
    ]
  end

  defp rates do
    [
      %{
        name: :feet_and_inches,
        means: "a height or a length in feet and inches",
        slots: [],
        said: %{
          en: ["5'3\" in cm", "5 ft 3 in in cm", "5 feet 3 inches in centimeters"],
          de: ["5'3\" in cm"],
          fr: ["5'3\" en cm"],
          it: ["5'3\" in cm"],
          es: ["5'3\" en cm"],
          ja: ["5'3\" をcmで", "5フィート3インチをセンチで"]
        },
        tree: {:convert, {:quantity, 5.25, "foot"}, {:unit, "centimeter"}}
      },
      %{
        name: :money_by_code_in_small_letters,
        means: "an amount by the code of its currency, however it is written",
        slots: [],
        said: %{
          en: ["20 (EUR|eur)"],
          de: ["20 (EUR|eur)"],
          fr: ["20 (EUR|eur)"],
          it: ["20 (EUR|eur)"],
          es: ["20 (EUR|eur)"],
          ja: ["20 (EUR|eur)"]
        },
        tree: {:money, :EUR, 20}
      },
      %{
        name: :money_in_currency,
        means: "an amount of money in another currency, which needs a rate of exchange",
        slots: [money: {:money, [{:EUR, 20}]}],
        said: %{
          en: ["{money} (in|to) (USD|dollars)"],
          de: ["{money} in (USD|Dollar)"],
          fr: ["{money} en (USD|dollars)"],
          it: ["{money} in (USD|dollari)"],
          es: ["{money} (en|a) (USD|dólares)"],
          ja: ["{money}を(USD|ドル)で"]
        },
        tree: {:convert, {:slot, :money}, {:currency, :USD}}
      },
      %{
        name: :rate,
        means: "an amount for each hour, day or other unit",
        slots: [money: {:money, [{:EUR, 20}]}, unit: {:unit, [:hour, :day, :week, :month, :year]}],
        said: %{
          en: ["{money}/{unit}", "{money} per {unit}", "{money} (a|an) {unit}"],
          de: ["{money}/{unit}", "{money} pro {unit}"],
          fr: ["{money}/{unit}", "{money} par {unit}"],
          it: ["{money}/{unit}", "{money} per {unit}"],
          es: ["{money}/{unit}", "{money} por {unit}"],
          ja: ["{money}/{unit}"]
        },
        tree: {:div, {:slot, :money}, {:unit, {:slot, :unit}}}
      },
      %{
        name: :time_at_rate,
        means: "a length of time at a price for each unit of it",
        slots: [length: {:length, [{8, :hour}]}, money: {:money, [{:EUR, 20}]}],
        said: %{
          en: ["{length} at {money}/hour", "{length} at {money} (an|per) hour"],
          de: ["{length} (zu|à) {money}/Stunde", "{length} zu {money} pro Stunde"],
          fr: ["{length} à {money}/heure", "{length} à {money} (par heure|l'heure)"],
          it: ["{length} a {money}/ora", "{length} a {money} (per ora|all'ora)"],
          es: ["{length} a {money}/hora", "{length} a {money} (por hora|la hora)"],
          ja: ["{length}で1時間{money}", "{length} @ {money}/時間"]
        },
        tree: {:at_price, {:slot, :length}, {:div, {:slot, :money}, {:unit, "hour"}}}
      },
      %{
        name: :things_at_price,
        means: "a number of things at a price for each",
        slots: [money: {:money, [{:EUR, 12}]}],
        said: %{
          en: ["3 tickets at {money}", "3 tickets at {money} each"],
          de: ["3 Tickets (zu|à) {money}", "3 Tickets zu je {money}"],
          fr: ["3 billets à {money}", "3 billets à {money} chacun"],
          it: ["3 biglietti a {money}", "3 biglietti a {money} ciascuno"],
          es: ["3 entradas a {money}", "3 entradas a {money} cada una"],
          ja: ["チケット3枚 @ {money}"]
        },
        tree: {:at_price, {:number, 3}, {:slot, :money}}
      },
      %{
        name: :rate_times_length,
        means: "a rate multiplied by a length of time",
        slots: [money: {:money, [{:EUR, 20}]}, length: {:length, [{8, :hour}]}],
        said: %{
          en: ["{money}/hour * {length}"],
          de: ["{money}/Stunde * {length}"],
          fr: ["{money}/heure * {length}"],
          it: ["{money}/ora * {length}"],
          es: ["{money}/hora * {length}"],
          ja: ["{money}/時間 * {length}"]
        },
        tree: {:mul, {:div, {:slot, :money}, {:unit, "hour"}}, {:slot, :length}}
      }
    ]
  end

  defp money do
    [
      %{
        name: :money,
        means: "an amount of money",
        slots: [
          money:
            {:money,
             for(code <- [:EUR, :USD, :JPY], amount <- [20, 1500], do: {code, amount}) ++
               [{:EUR, 12.5}, {:USD, 1234.5}]}
        ],
        said: everywhere(["{money}"]),
        tree: {:slot, :money}
      },
      %{
        name: :money_sum,
        means: "two amounts of money added or subtracted",
        slots: [
          operator: {:choice, [:add, :sub]},
          left: {:money, [{:EUR, 1500}]},
          right: {:money, [{:EUR, 20}]}
        ],
        said:
          everywhere([
            {[operator: :add], ["{left} + {right}"]},
            {[operator: :sub], ["{left} - {right}"]}
          ]),
        tree: {{:slot, :operator}, {:slot, :left}, {:slot, :right}}
      },
      %{
        name: :money_scaled,
        means: "an amount of money multiplied or divided",
        slots: [
          operator: {:choice, [:mul, :div]},
          money: {:money, [{:EUR, 1500}]},
          number: {:number, [3]}
        ],
        said:
          everywhere([
            {[operator: :mul], ["{money} * {number}"]},
            {[operator: :div], ["{money} / {number}"]}
          ]),
        tree: {{:slot, :operator}, {:slot, :money}, {:slot, :number}}
      },
      %{
        name: :money_and_percent,
        means: "an amount of money with a percentage of it, added or taken away",
        slots: [
          operator: {:choice, [:add, :sub]},
          money: {:money, [{:EUR, 80}]},
          percent: {:percent, [15]}
        ],
        said:
          everywhere([
            {[operator: :add], ["{money} + {percent}"]},
            {[operator: :sub], ["{money} - {percent}"]}
          ]),
        tree: {{:slot, :operator}, {:slot, :money}, {:slot, :percent}}
      },
      %{
        name: :percent_of_money,
        means: "a percentage of an amount of money",
        slots: [percent: {:percent, [15]}, money: {:money, [{:EUR, 80}]}],
        said: %{
          en: ["{percent} of {money}"],
          de: ["{percent} von {money}"],
          fr: ["{percent} de {money}"],
          it: ["[il] {percent} di {money}"],
          es: ["[el] {percent} de {money}"],
          ja: ["{money}の{percent}"]
        },
        tree: {:of, {:slot, :percent}, {:slot, :money}}
      }
    ]
  end

  defp finance do
    [
      %{
        name: :interest,
        means: "the interest on an amount over some years, compounded yearly",
        slots: [
          money: {:money, [{:EUR, 1000}]},
          length: {:length, [{3, :year}]},
          percent: {:percent, [7]}
        ],
        said: %{
          en: ["interest on {money.main} (for|over|after) {length} (at|@) {percent}"],
          de: ["Zinsen auf {money.main} für {length} zu {percent}"],
          fr: ["intérêts sur {money.main} pendant {length} à {percent}"],
          it: ["interessi su {money.main} per {length} al {percent}"],
          es: ["interés sobre {money.main} durante {length} al {percent}"],
          ja: ["{money.main}の{length}後の利息 {percent}"]
        },
        tree:
          {:finance, :interest,
           %{
             principal: {:slot, :money},
             rate: {:slot, :percent},
             years: {:number, 3},
             compounding: :annually
           }}
      },
      %{
        name: :future_value,
        means: "an amount after some years at a rate, compounded yearly",
        slots: [
          money: {:money, [{:EUR, 1000}]},
          length: {:length, [{3, :year}]},
          percent: {:percent, [7]}
        ],
        said: %{
          en: ["{money.main} (after|for|over) {length} (at|@) {percent}"],
          de: ["{money.main} nach {length.dative} zu {percent}"],
          fr: ["{money.main} après {length} à {percent}"],
          it: ["{money.main} dopo {length} al {percent}"],
          es: ["{money.main} después de {length} al {percent}"],
          ja: ["{money.main} {length}後 {percent}"]
        },
        tree:
          {:finance, :future_value,
           %{
             principal: {:slot, :money},
             rate: {:slot, :percent},
             years: {:number, 3},
             compounding: :annually
           }}
      },
      %{
        name: :repayment,
        means: "what is paid back each month on a loan",
        slots: [
          money: {:money, [{:EUR, 10_000}]},
          length: {:length, [{6, :year}]},
          percent: {:percent, [6]}
        ],
        said: %{
          en: [
            "monthly (repayment|payment) on {money.main} over {length} (at|@) {percent}",
            "monthly payment on a {money.main} (loan|mortgage) over {length} at {percent}"
          ],
          de: ["monatliche Rate für {money.main} über {length} zu {percent}"],
          fr: ["mensualité de {money.main} sur {length} à {percent}"],
          it: ["rata mensile di {money.main} per {length} al {percent}"],
          es: ["cuota mensual de {money.main} durante {length} al {percent}"],
          ja: ["{money.main} {length} {percent} 毎月の返済"]
        },
        tree:
          {:finance, :repayment,
           %{
             principal: {:slot, :money},
             rate: {:slot, :percent},
             years: {:number, 6},
             compounding: :annually,
             frequency: :monthly
           }}
      },
      %{
        name: :more_after_a_tip,
        means: "a sum that goes on after the name of a percentage",
        slots: [],
        said: %{
          en: ["€90 with a 20% tip plus €5", "€90 + 20% tip plus €5"],
          de: ["90 € plus 20 % Trinkgeld plus 5 €"],
          fr: ["90 € plus 20 % de pourboire plus 5 €"],
          it: ["90 € più 20% di mancia più 5 €"],
          es: ["90 € más 20 % de propina más 5 €"],
          ja: {:not_said, "puts the verb last"}
        },
        tree: {:add, {:add, {:money, :EUR, 90}, {:percent, 20}}, {:money, :EUR, 5}}
      },
      %{
        name: :price_of_so_many,
        means: "so many things at a price, with the price first",
        slots: [],
        said: %{
          en: {:not_said, "has the count first"},
          de: {:not_said, "has the count first"},
          fr: {:not_said, "has the count first"},
          it: {:not_said, "has the count first"},
          es: {:not_said, "has the count first"},
          ja: ["450円が3個", "450円で3個", "りんご450円が3個"]
        },
        tree: {:mul, {:money, :JPY, 450}, {:number, 3}}
      },
      %{
        name: :per_thing,
        means: "a price for each of something, and how many of it there are",
        slots: [],
        said: %{
          en: ["€10(/| per | a )ticket for 3 tickets", "€10(/| per )ticket (×|*) 3"],
          de: ["10 €(/| pro )Karte für 3 Karten", "10 € pro Karte × 3"],
          fr: ["10 €(/| par )billet pour 3 billets", "10 € par billet × 3"],
          it: ["10 €(/| per )biglietto per 3 biglietti", "10 € per biglietto × 3"],
          es: ["10 €(/| por )entrada para 3 entradas", "10 € por entrada × 3"],
          ja: {:not_said, "has the count first"}
        },
        tree: {:mul, {:money, :EUR, 10}, {:number, 3}}
      },
      %{
        name: :article_and_amount,
        means: "an amount with an article, taken from another or added to it",
        slots: [],
        said: %{
          en: ["€80 (less|minus) (a|the) €15 voucher"],
          de: ["80 € (minus|abzüglich) (ein|den) 15 € Gutschein"],
          fr: ["80 € moins (un|le) 15 €"],
          it: ["80 € meno (un|il) 15 €"],
          es: ["80 € menos (un|el) 15 €"],
          ja: {:not_said, "has no articles"}
        },
        tree: {:sub, {:money, :EUR, 80}, {:money, :EUR, 15}}
      },
      %{
        name: :monthly_for_months,
        means: "a price for each of an abbreviated length of time",
        slots: [],
        said: %{
          en: ["€10/mo for 24 months", "€10 (per|a) mo for 24 mos"],
          de: ["10 €/(Mon|Mon.|Mt.) für 24 Monate"],
          fr: {:not_said, "writes the whole word"},
          it: {:not_said, "writes the whole word"},
          es: {:not_said, "writes the whole word"},
          ja: {:not_said, "writes the whole word"}
        },
        tree: {:mul, {:div, {:money, :EUR, 10}, {:unit, "month"}}, {:quantity, 24, "month"}}
      },
      %{
        name: :hours_each_week,
        means: "hours worked each week for some weeks",
        slots: [],
        said: %{
          en: ["40 hours a week for 6 weeks"],
          de: ["40 Stunden pro Woche für 6 Wochen"],
          fr: ["40 heures par semaine pendant 6 semaines"],
          it: ["40 ore alla settimana per 6 settimane"],
          es: ["40 horas a la semana durante 6 semanas"],
          ja: ["週40時間(で|×)6週間"]
        },
        tree: {:mul, {:div, {:quantity, 40, "hour"}, {:unit, "week"}}, {:quantity, 6, "week"}}
      },
      %{
        name: :amount_doubled,
        means: "twice an amount",
        slots: [],
        said: %{
          en: ["€45 doubled"],
          de: ["45 € verdoppelt"],
          fr: ["45 € doublé"],
          it: ["45 € raddoppiati"],
          es: ["45 € (duplicado|doblado)"],
          ja: ["45ユーロの倍"]
        },
        tree: {:mul, {:money, :EUR, 45}, {:number, 2}}
      },
      %{
        name: :amount_halved,
        means: "half of an amount",
        slots: [],
        said: %{
          en: ["€45 (halved|in half)"],
          de: ["45 € halbiert"],
          fr: ["45 € en deux"],
          it: ["45 € (dimezzati|a metà)"],
          es: ["45 € a la mitad"],
          ja: ["45ユーロを半分に"]
        },
        tree: {:mul, {:money, :EUR, 45}, {:number, 0.5}}
      },
      %{
        name: :shared_in_words,
        means: "an amount shared, with how many said in words",
        slots: [],
        said: %{
          en: ["€90 split (into three|three ways|between three people)"],
          de: ["90 € geteilt durch drei [Personen]"],
          fr: ["90 € partagés en trois"],
          it: ["90 € divisi in tre"],
          es: ["90 € repartidos en tres"],
          ja: ["90ユーロを三等分"]
        },
        tree: {:div, {:money, :EUR, 90}, {:number, 3}}
      },
      %{
        name: :overtime_rate,
        means: "an amount at one and a half times",
        slots: [],
        said: %{
          en: ["time and a half (on|at) €20"],
          de: {:not_said, "1,5 × 20 €, as in the rule for products"},
          fr: {:not_said, "1,5 × 20 €, as in the rule for products"},
          it: {:not_said, "1,5 × 20 €, as in the rule for products"},
          es: {:not_said, "1,5 × 20 €, as in the rule for products"},
          ja: {:not_said, "20ユーロの1.5倍, as in the rule for multiples"}
        },
        tree: {:mul, {:number, 1.5}, {:money, :EUR, 20}}
      },
      %{
        name: :price_each_for,
        means: "a price for each of some people",
        slots: [],
        said: %{
          en: ["€240 each for 4 people"],
          de: ["je 240 € für 4 Personen"],
          fr: ["240 € chacun pour 4 personnes"],
          it: ["240 € ciascuno per 4 persone"],
          es: ["240 € cada uno para 4 personas"],
          ja: ["1人240ユーロで4人"]
        },
        tree: {:mul, {:money, :EUR, 240}, {:number, 4}}
      },
      %{
        name: :money_by_rate,
        means: "how long money lasts at so much an hour",
        slots: [],
        said: %{
          en: ["€1000 / €20/hour", "€1000 / €20 (per|an) hour"],
          de: ["1000 € / 20 €/Std."],
          fr: ["1000 € / 20 €/h"],
          it: ["1000 € / 20 €/h"],
          es: ["1000 € / 20 €/h"],
          ja: ["1000ユーロ÷時給20ユーロ", "€1000 ÷ €20/時間"]
        },
        tree: {:div, {:money, :EUR, 1000}, {:div, {:money, :EUR, 20}, {:unit, "hour"}}}
      },
      %{
        name: :distance_by_speed,
        means: "how long a distance takes at a speed",
        slots: [],
        said: %{
          en: ["300 km / 100 km/h", "300 km / 100 km per hour"],
          de: ["300 km / 100 km/h"],
          fr: ["300 km / 100 km/h"],
          it: ["300 km / 100 km/h"],
          es: ["300 km / 100 km/h"],
          ja: ["300km÷(100km/h|時速100km)"]
        },
        tree:
          {:div, {:quantity, 300, "kilometer"},
           {:div, {:quantity, 100, "kilometer"}, {:unit, "hour"}}}
      },
      %{
        name: :priced_things_counted,
        means: "so many of a thing at its price",
        slots: [],
        said: %{
          en: {:not_said, "3 apples at €2, as in the rule for an amount at a price"},
          de: {:not_said, "3 Äpfel zu je 2 €, as in the rule for an amount at a price"},
          fr: {:not_said, "3 pommes à 2 €, as in the rule for an amount at a price"},
          it: {:not_said, "3 mele a 2 €, as in the rule for an amount at a price"},
          es: {:not_said, "3 manzanas a 2 €, as in the rule for an amount at a price"},
          ja: ["2ユーロの(りんご|パン)[を]3個"]
        },
        tree: {:mul, {:money, :EUR, 2}, {:number, 3}}
      },
      %{
        name: :price_a_head,
        means: "what each of some people pays",
        slots: [],
        said: %{
          en: ["€300 for 12 people per person"],
          de: ["300 € für 12 Personen pro Person"],
          fr: ["300 € pour 12 personnes par personne"],
          it: ["300 € per 12 persone a persona"],
          es: ["300 € para 12 personas por persona"],
          ja: {:not_said, "300ユーロを12人で割る, as in the rule for sharing"}
        },
        tree: {:div, {:money, :EUR, 300}, {:number, 12}}
      },
      %{
        name: :times_a_week,
        means: "how many times in each week",
        slots: [],
        said: %{
          en: ["(3|three) times a week"],
          de: ["(3|drei) Mal pro Woche"],
          fr: ["(3|trois) fois par semaine"],
          it: ["(3|tre) volte (a|alla) settimana"],
          es: ["(3|tres) veces (por|a la) semana"],
          ja: {:not_said, "refused, as `週に3回`"}
        },
        tree: {:div, {:number, 3}, {:unit, "week"}}
      },
      %{
        name: :amount_times_a_day,
        means: "an amount that is taken some times in each day",
        slots: [],
        said: %{
          en: ["500 mg (twice|2 times|two times) a day", "500 mg twice daily"],
          de: ["500 mg (zweimal|2 Mal) am Tag", "500 mg zweimal täglich"],
          fr: ["500 mg (deux|2) fois par jour"],
          it: ["500 mg (due|2) volte al giorno"],
          es: ["500 mg (dos|2) veces al día"],
          ja: ["500mgを1日2回", "500mgを毎日2回"]
        },
        tree: {:div, {:mul, {:quantity, 500, "milligram"}, {:number, 2}}, {:unit, "day"}}
      },
      %{
        name: :shared_by_people,
        means: "an amount shared by some people",
        slots: [],
        said: %{
          en: [
            "split €90 between (3|three) [people]",
            "€90 split between (3|three) [people]",
            "share €90 between (3|three)"
          ],
          de: ["90 € geteilt durch (3|drei)"],
          fr: ["(partager|diviser) 90 € entre (3|trois)", "90 € partagés entre (3|trois)"],
          it: ["dividere 90 € (tra|fra) (3|tre)"],
          es: ["dividir 90 € entre (3|tres)"],
          ja: ["90ユーロを3人で割る"]
        },
        tree: {:div, {:money, :EUR, 90}, {:number, 3}}
      },
      %{
        name: :priced_notes,
        means: "how many of what has its price before it",
        slots: [],
        said: %{
          en: ["(3|three) €20 (notes|tickets)"],
          de: {:not_said, "as `3 Scheine zu 20 €`"},
          fr: {:not_said, "as `3 billets à 20 €`"},
          it: {:not_said, "as `3 biglietti a 20 €`"},
          es: {:not_said, "as `3 billetes a 20 €`"},
          ja: {:not_said, "as `20ユーロのチケット3枚`"}
        },
        tree: {:mul, {:number, 3}, {:money, :EUR, 20}}
      },
      %{
        name: :rate_changed,
        means: "a rate with a percentage of it added or taken away",
        slots: [],
        said: %{
          en: ["€20/hour + 20%"],
          de: ["20 €/Stunde + 20 %"],
          fr: ["20 €/heure + 20 %"],
          it: ["20 €/ora + 20%"],
          es: ["20 €/hora + 20 %"],
          ja: ["時給20ユーロ+20%"]
        },
        tree: {:add, {:div, {:money, :EUR, 20}, {:unit, "hour"}}, {:percent, 20}}
      },
      %{
        name: :rate_part,
        means: "a percentage of a rate",
        slots: [],
        said: %{
          en: ["20% of €20/hour"],
          de: ["20 % von 20 €/Stunde"],
          fr: ["20 % de 20 €/heure"],
          it: ["20% di 20 €/ora"],
          es: ["20 % de 20 €/hora"],
          ja: ["時給20ユーロの20%"]
        },
        tree: {:of, {:percent, 20}, {:div, {:money, :EUR, 20}, {:unit, "hour"}}}
      },
      %{
        name: :rate_divided,
        means: "a rate divided by a number",
        slots: [],
        said: %{
          en: ["€20/hour / 2"],
          de: ["20 €/Stunde / 2"],
          fr: ["20 €/heure / 2"],
          it: ["20 €/ora / 2"],
          es: ["20 €/hora / 2"],
          ja: ["時給20ユーロ÷2"]
        },
        tree: {:div, {:div, {:money, :EUR, 20}, {:unit, "hour"}}, {:number, 2}}
      },
      %{
        name: :rates_apart,
        means: "how far one rate is from another",
        slots: [],
        said: %{
          en: ["€30/hour - €20/hour"],
          de: ["30 €/Stunde - 20 €/Stunde"],
          fr: ["30 €/heure - 20 €/heure"],
          it: ["30 €/ora - 20 €/ora"],
          es: ["30 €/hora - 20 €/hora"],
          ja: ["時給30ユーロ-時給20ユーロ"]
        },
        tree:
          {:sub, {:div, {:money, :EUR, 30}, {:unit, "hour"}},
           {:div, {:money, :EUR, 20}, {:unit, "hour"}}}
      },
      %{
        name: :rates_compared,
        means: "how many times one rate is another",
        slots: [],
        said: %{
          en: ["€30/hour / €20/hour"],
          de: ["30 €/Stunde / 20 €/Stunde"],
          fr: ["30 €/heure / 20 €/heure"],
          it: ["30 €/ora / 20 €/ora"],
          es: ["30 €/hora / 20 €/hora"],
          ja: ["時給30ユーロ÷時給20ユーロ"]
        },
        tree:
          {:div, {:div, {:money, :EUR, 30}, {:unit, "hour"}},
           {:div, {:money, :EUR, 20}, {:unit, "hour"}}}
      },
      %{
        name: :noted_amount,
        means: "an amount with when, where or what it was for",
        slots: [],
        said: %{
          en: [
            "[dinner] €45 at 8pm",
            "[train] €45 on June 5",
            "taxi €45 (from the station|to the airport)",
            "€45 (at the bar|for petrol)",
            "dinner for 2 €45",
            "dinner €45, Paris"
          ],
          de: [
            "[Abendessen] 45 € um 20 Uhr",
            "[Zug] 45 € am 5. Juni",
            "Taxi 45 € (vom Bahnhof|zum Flughafen)"
          ],
          fr: [
            "dîner 45 € à 20h",
            "[train] 45 € le 5 juin",
            "taxi 45 € (de la gare|depuis la gare)"
          ],
          it: [
            "cena 45 € alle 20:00",
            "[treno] 45 € il 5 giugno",
            "taxi 45 € (dalla stazione|all'aeroporto)",
            "cena 45 € senza vino"
          ],
          es: [
            "cena 45 € a las 20:00",
            "[tren] 45 € el 5 de junio",
            "taxi 45 € (desde la estación|al aeropuerto)",
            "cena 45 € sin vino"
          ],
          ja: ["20時に夕食45ユーロ", "6月5日の電車45ユーロ", "駅からタクシー45ユーロ"]
        },
        tree: {:money, :EUR, 45}
      },
      %{
        name: :noted_length,
        means: "how far or how heavy, with when or where",
        slots: [],
        said: %{
          en: ["[run] 5 km at 7pm", "5 km (run at 7am|before breakfast|on June 5)"],
          de: ["5 km (um 19 Uhr|am 5. Juni)"],
          fr: ["5 km (le 5 juin|dans le parc)"],
          it: ["5 km (il 5 giugno|nel parco)"],
          es: ["5 km (el 5 de junio|en el parque)"],
          ja: ["6月5日に5km"]
        },
        tree: {:quantity, 5, "kilometer"}
      },
      %{
        name: :hours_a_week,
        means: "how long in each day or week",
        slots: [],
        said: %{
          en: ["8 hours a week"],
          de: ["8 Stunden (pro|in der) Woche"],
          fr: ["8 heures par semaine"],
          it: ["8 ore (a|alla) settimana"],
          es: ["8 horas (a la|por) semana"],
          ja: ["週8時間"]
        },
        tree: {:div, {:quantity, 8, "hour"}, {:unit, "week"}}
      },
      %{
        name: :minutes_a_day_for_a_month,
        means: "a length of time in each day over a month, by the mean month",
        slots: [],
        said: %{
          en: ["20 minutes a day for (1|a) month"],
          de: ["20 Minuten am Tag für (1|einen) Monat"],
          fr: ["20 minutes par jour pendant (1|un) mois"],
          it: ["20 minuti al giorno per (1|un) mese"],
          es: ["20 minutos al día durante (1|un) mes"],
          ja: ["1日20分で1か月"]
        },
        tree: {:mul, {:div, {:quantity, 20, "minute"}, {:unit, "day"}}, {:quantity, 1, "month"}}
      },
      %{
        name: :liters_a_day_for_days,
        means: "an amount in each day over a longer time",
        slots: [],
        said: %{
          en: ["2 liters a day for 10 days"],
          de: ["2 Liter am Tag für 10 Tage"],
          fr: ["2 litres par jour pendant 10 jours"],
          it: ["2 litri al giorno per 10 giorni"],
          es: ["2 litros al día durante 10 días"],
          ja: ["1日2リットルで10日"]
        },
        tree: {:mul, {:div, {:quantity, 2, "liter"}, {:unit, "day"}}, {:quantity, 10, "day"}}
      },
      %{
        name: :lengths_of_time_lasting,
        means: "a length of time, with the word for lasting that Japanese has",
        slots: [],
        said: %{
          en: ["90 minutes"],
          de: ["90 Minuten"],
          fr: ["90 minutes"],
          it: ["90 minuti"],
          es: ["90 minutos"],
          ja: ["90分間[の会議]", "会議は90分間"]
        },
        tree: {:quantity, 90, "minute"}
      },
      %{
        name: :months_lasting,
        means: "months, with the word for lasting that Japanese has",
        slots: [],
        said: %{
          en: ["3 months"],
          de: ["3 Monate"],
          fr: ["3 mois"],
          it: ["3 mesi"],
          es: ["3 meses"],
          ja: ["3(か月間|ヶ月間|カ月間|ヵ月間)"]
        },
        tree: {:quantity, 3, "month"}
      },
      %{
        name: :every_month,
        means: "an amount every month",
        slots: [],
        said: %{
          en: ["[rent] €30 (every|each) month", "every month €30"],
          de: ["[Miete] 30 € (jeden Monat|alle Monate)", "jeden Monat 30 €"],
          fr: ["[loyer] 30 € (chaque mois|tous les mois)", "chaque mois 30 €"],
          it: ["[affitto] 30 € (ogni mese|tutti i mesi)", "ogni mese 30 €"],
          es: ["[alquiler] 30 € (cada mes|todos los meses)", "cada mes 30 €"],
          ja: ["毎月30ユーロ", "30ユーロ毎月"]
        },
        tree: {:div, {:money, :EUR, 30}, {:unit, "month"}}
      },
      %{
        name: :every_month_for_a_year,
        means: "an amount every month, over a year",
        slots: [],
        said: %{
          en: ["€45 (every|each) month for a year"],
          de: ["45 € jeden Monat für ein Jahr"],
          fr: ["45 € chaque mois pendant un an"],
          it: ["45 € ogni mese per un anno"],
          es: ["45 € cada mes durante un año"],
          ja: ["毎月45ユーロで1年"]
        },
        tree: {:mul, {:div, {:money, :EUR, 45}, {:unit, "month"}}, {:quantity, 1, "year"}}
      },
      %{
        name: :distance_every_day,
        means: "a distance every day",
        slots: [],
        said: %{
          en: ["5 km every day", "every day 5 km"],
          de: ["5 km jeden Tag", "jeden Tag 5 km"],
          fr: ["5 km (chaque jour|tous les jours)"],
          it: ["5 km (ogni giorno|tutti i giorni)"],
          es: ["5 km (cada día|todos los días)"],
          ja: ["毎日5km"]
        },
        tree: {:div, {:quantity, 5, "kilometer"}, {:unit, "day"}}
      },
      %{
        name: :rate_asked_by_month,
        means: "what an amount a day comes to in a month, in a question",
        slots: [],
        said: %{
          en: ["(what is|how much is) €20/day per month", "what is €20/day in €/month"],
          de: ["was sind 20 €/Tag (pro|im) Monat"],
          fr: ["combien font 20 €/jour par mois"],
          it: ["quanto sono 20 €/giorno al mese"],
          es: ["cuánto son 20 €/día (al|por) mes"],
          ja: {:not_said, "asks it after the rate, as a rate of its own"}
        },
        tree:
          {:convert, {:div, {:money, :EUR, 20}, {:unit, "day"}},
           {:div, {:currency, :EUR}, {:unit, "month"}}}
      },
      %{
        name: :rate_then_by_month,
        means: "an amount a day, and what it comes to in a month",
        slots: [],
        said: %{
          en: ["€20/day is how much a month"],
          de: {:not_said, "asks it before the rate"},
          fr: {:not_said, "asks it before the rate"},
          it: {:not_said, "asks it before the rate"},
          es: {:not_said, "asks it before the rate"},
          ja: ["20ユーロ/日は月にいくら", "1日20ユーロは月(に|で|)いくら"]
        },
        tree: {:per, {:div, {:money, :EUR, 20}, {:unit, "day"}}, "month"}
      },
      %{
        name: :numbered_thing,
        means: "the price of a thing that has a number",
        slots: [],
        said: %{
          en: ["item #3 €20"],
          de: {:not_said, "writes the number after `Nr.`"},
          fr: ["article n° 3 20 €"],
          it: ["articolo n. 3 20 €"],
          es: ["artículo n.º 3 20 €"],
          ja: {:not_said, "writes the number after `第`"}
        },
        tree: {:money, :EUR, 20}
      },
      %{
        name: :halved_in_words,
        means: "an amount shared by two, with nobody named",
        slots: [],
        said: %{
          en: ["split €90 in (2|two)", "€90 (between|among) (2|two)", "cut €90 in two"],
          de: ["90 € auf (2|zwei) aufteilen", "90 € durch (2|zwei) teilen"],
          fr: ["90 € entre (2|deux)", "partager 90 € en (2|deux)"],
          it: ["90 € diviso (2|due)", "90 € diviso in (2|due)"],
          es: ["90 € entre (2|dos)", "90 € dividido en (2|dos)"],
          ja: ["90ユーロを(2|二)人で割る"]
        },
        tree: {:div, {:money, :EUR, 90}, {:number, 2}}
      }
    ]
  end
end
