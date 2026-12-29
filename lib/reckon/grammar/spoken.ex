defmodule Reckon.Grammar.Spoken do
  @moduledoc """
  The rules for sums said in words around a value, and for rates over a length
  of time.

  """

  @doc false
  def rules do
    List.flatten([
      told(),
      multiples(),
      shared(),
      changed(),
      around(),
      compared(),
      change(),
      rates()
    ])
  end

  defp told do
    [
      %{
        name: :told_sum,
        means: "a sum told as something to do",
        slots: [sum: {:choice, [:add, :sub, :mul, :div]}],
        said: %{
          en: [
            {[sum: :add], ["add 12 and 4"]},
            {[sum: :sub], ["(subtract|take) 4 from 12"]},
            {[sum: :mul], ["multiply 12 by 4"]},
            {[sum: :div], ["divide 12 by 4"]}
          ],
          de: [
            {[sum: :add], ["(addiere|addieren) 12 und 4"]},
            {[sum: :sub], ["(subtrahiere|subtrahieren) 4 von 12", "ziehe 4 von 12 ab"]},
            {[sum: :mul], ["(multipliziere|multiplizieren) 12 mit 4"]},
            {[sum: :div], ["(teile|dividiere) 12 durch 4"]}
          ],
          fr: [
            {[sum: :add], ["(additionner|additionnez) 12 et 4"]},
            {[sum: :sub], ["(soustraire|retirer) 4 de 12", "enlever 4 à 12"]},
            {[sum: :mul], ["(multiplier|multipliez) 12 par 4"]},
            {[sum: :div], ["(diviser|divisez) 12 par 4"]}
          ],
          it: [
            {[sum: :add], ["(somma|sommare) 12 e 4"]},
            {[sum: :sub], ["(sottrai|sottrarre) 4 da 12"]},
            {[sum: :mul], ["(moltiplica|moltiplicare) 12 per 4"]},
            {[sum: :div], ["(dividi|dividere) 12 per 4"]}
          ],
          es: [
            {[sum: :add], ["(suma|sumar) 12 y 4"]},
            {[sum: :sub], ["(resta|restar) 4 (de|a) 12"]},
            {[sum: :mul], ["(multiplica|multiplicar) 12 por 4"]},
            {[sum: :div], ["(divide|dividir) 12 (entre|por) 4"]}
          ],
          ja: [
            {[sum: :add], ["12と4を足す", "12に4を足す"]},
            {[sum: :sub], ["12から4を引く"]},
            {[sum: :mul], ["12と4をかける", "12に4をかける"]},
            {[sum: :div], ["12を4で割る"]}
          ]
        },
        tree: {{:slot, :sum}, {:number, 12}, {:number, 4}}
      },
      %{
        name: :told_with_units,
        means: "money, a measurement or days to take away, told as something to do",
        slots: [what: {:choice, [:money, :length, :days]}],
        said: %{
          en: [
            {[what: :money], ["subtract 10% from €50"]},
            {[what: :length], ["subtract 3 km from 10 km"]},
            {[what: :days], ["subtract 3 days from June 5, 2027"]}
          ],
          de: [
            {[what: :money], ["subtrahiere 10 % von €50"]},
            {[what: :length], ["subtrahiere 3 km von 10 km"]},
            {[what: :days], ["subtrahiere 3 Tage von 5. Juni 2027"]}
          ],
          fr: [
            {[what: :money], ["soustraire 10 % de €50"]},
            {[what: :length], ["soustraire 3 km de 10 km"]},
            {[what: :days], ["soustraire 3 jours de 5 juin 2027"]}
          ],
          it: [
            {[what: :money], ["sottrarre 10% da 50 €"]},
            {[what: :length], ["sottrarre 3 km da 10 km"]},
            {[what: :days], ["sottrarre 3 giorni da 5 giugno 2027"]}
          ],
          es: [
            {[what: :money], ["restar 10 % de €50"]},
            {[what: :length], ["restar 3 km de 10 km"]},
            {[what: :days], ["restar 3 días a 5 de junio de 2027"]}
          ],
          ja: [
            {[what: :money], ["€50から10%を引く"]},
            {[what: :length], ["10 kmから3 kmを引く"]},
            {[what: :days], ["2027年6月5日から3日を引く"]}
          ]
        },
        tree: [
          {[what: :money], {:sub, {:money, :EUR, 50}, {:percent, 10}}},
          {[what: :length], {:sub, {:quantity, 10, "kilometer"}, {:quantity, 3, "kilometer"}}},
          {[what: :days], {:sub, {:date, 2027, 6, 5}, {:quantity, 3, "day"}}}
        ]
      }
    ]
  end

  defp multiples do
    [
      %{
        name: :double,
        means: "twice a value",
        slots: [value: {:number, [40]}],
        said: %{
          en: ["(double|twice) {value}"],
          de: ["doppelt {value}", "das Doppelte von {value}"],
          fr: ["le double de {value}"],
          it: ["il doppio di {value}"],
          es: ["el doble de {value}"],
          ja: {:not_said, "after the value, as in the rule times_as_much"}
        },
        tree: {:mul, {:number, 2}, {:slot, :value}}
      },
      %{
        name: :times_as_much,
        means: "a value a number of times over, with the number last",
        slots: [value: {:number, [40]}],
        said: %{
          en: {:not_said, "before the value, as in the rule double"},
          de: {:not_said, "before the value, as in the rule double"},
          fr: {:not_said, "before the value, as in the rule double"},
          it: {:not_said, "before the value, as in the rule double"},
          es: {:not_said, "before the value, as in the rule double"},
          ja: ["{value}の2倍", "{value}の倍"]
        },
        tree: {:mul, {:slot, :value}, {:number, 2}}
      },
      %{
        name: :squared,
        means: "a number to the second power",
        slots: [value: {:number, [5, 12]}],
        said: %{
          en: ["{value} squared", "{value} to the power of 2", "{value}^2", "{value}²"],
          de: ["{value} (zum|im) Quadrat", "{value} hoch 2", "{value}^2", "{value}²"],
          fr: ["{value} au carré", "{value} puissance 2", "{value}^2", "{value}²"],
          it: ["{value} al quadrato", "{value} elevato a 2", "{value}^2", "{value}²"],
          es: ["{value} al cuadrado", "{value} elevado a 2", "{value}^2", "{value}²"],
          ja: ["{value}の2乗", "{value}^2", "{value}²"]
        },
        tree: {:pow, {:slot, :value}, {:number, 2}}
      },
      %{
        name: :square_root,
        means: "the square root of a number",
        slots: [value: {:number, [16, 2]}],
        said: %{
          en: ["[the] square root of {value}"],
          de: ["[die] Quadratwurzel aus {value}", "Wurzel aus {value}"],
          fr: ["[la] racine carrée de {value}"],
          it: ["[la] radice quadrata di {value}"],
          es: ["[la] raíz cuadrada de {value}"],
          ja: ["{value}の平方根"]
        },
        tree: {:pow, {:slot, :value}, {:number, 0.5}}
      }
    ]
  end

  defp shared do
    [
      %{
        name: :split,
        means: "an amount shared by a number of people",
        slots: [money: {:money, [{:EUR, 90}]}],
        said: %{
          en: [
            "split {money} (between|among) 3 people",
            "{money} / 3 people",
            "split {money} by 3"
          ],
          de: ["teile {money} durch 3", "{money} durch 3 Personen", "{money} / 3 Personen"],
          fr: ["partager {money} entre 3 personnes", "{money} / 3 personnes"],
          it: ["dividere {money} (tra|fra) 3 persone", "{money} / 3 persone"],
          es: ["dividir {money} entre 3 personas", "{money} / 3 personas"],
          ja: ["{money}を3人で割る", "{money} ÷ 3人"]
        },
        tree: {:div, {:slot, :money}, {:number, 3}}
      }
    ]
  end

  defp changed do
    [
      %{
        name: :percent_more,
        means: "a value and a percentage more, with the percentage first",
        slots: [value: {:number, [100, 80]}],
        said: %{
          en: ["20% more than {value}"],
          de: ["20 % mehr als {value}"],
          fr: ["20 % de plus que {value}"],
          it: ["20% in più di {value}"],
          es: ["20 % más que {value}"],
          ja: ["{value}より20%多い"]
        },
        tree: {:on, {:percent, 20}, {:slot, :value}}
      },
      %{
        name: :percent_less,
        means: "a value and a percentage less, with the percentage first",
        slots: [value: {:number, [100, 80]}],
        said: %{
          en: ["20% less than {value}"],
          de: ["20 % weniger als {value}"],
          fr: ["20 % de moins que {value}"],
          it: ["20% in meno di {value}"],
          es: ["20 % menos que {value}"],
          ja: ["{value}より20%少ない"]
        },
        tree: {:off, {:percent, 20}, {:slot, :value}}
      },
      %{
        name: :increase,
        means: "a value made larger by a percentage",
        slots: [value: {:number, [100, 80]}],
        said: %{
          en: ["increase {value} by 20%"],
          de: ["erhöhe {value} um 20 %"],
          fr: ["augmenter {value} de 20 %"],
          it: ["aumentare {value} del 20%"],
          es: ["aumentar {value} un 20 %"],
          ja: {:not_said, "with the verb last, as in the rule increase_verb_last"}
        },
        tree: {:add, {:slot, :value}, {:percent, 20}}
      },
      %{
        name: :increase_verb_last,
        means: "a value made larger by a percentage, with the verb last",
        slots: [value: {:number, [100, 80]}],
        said: %{
          en: {:not_said, "with the verb first, as in the rule increase"},
          de: {:not_said, "with the verb first, as in the rule increase"},
          fr: {:not_said, "with the verb first, as in the rule increase"},
          it: {:not_said, "with the verb first, as in the rule increase"},
          es: {:not_said, "with the verb first, as in the rule increase"},
          ja: ["{value}を20%増やす"]
        },
        tree: {:on, {:percent, 20}, {:slot, :value}}
      },
      %{
        name: :tenths_off,
        means: "an amount less a number of tenths",
        slots: [],
        said: %{
          en: {:not_said, "in percent, as in the rule percent_off"},
          de: {:not_said, "in percent, as in the rule percent_off"},
          fr: {:not_said, "in percent, as in the rule percent_off"},
          it: {:not_said, "in percent, as in the rule percent_off"},
          es: {:not_said, "in percent, as in the rule percent_off"},
          ja: ["8000円の(3|三)割引"]
        },
        tree: {:off, {:percent, 30}, {:money, :JPY, 8000}}
      },
      %{
        name: :tip,
        means: "a tip on an amount, answered with the tip alone",
        slots: [money: {:money, [{:EUR, 45}]}],
        said: %{
          en: ["20% tip on {money}"],
          de: ["20 % Trinkgeld auf {money}"],
          fr: ["20 % de pourboire sur {money}"],
          it: ["20% di mancia su {money}"],
          es: ["20 % de propina sobre {money}"],
          ja: ["{money}の20%"]
        },
        tree: {:of, {:percent, 20}, {:slot, :money}}
      },
      %{
        name: :dozen,
        means: "twelve of something",
        slots: [],
        said: %{
          en: ["a dozen [eggs]"],
          de: ["ein Dutzend [Eier]"],
          fr: ["une douzaine [d'œufs]"],
          it: ["una dozzina"],
          es: ["una docena"],
          ja: ["1ダース"]
        },
        tree: {:number, 12}
      },
      %{
        name: :decrease,
        means: "a value made smaller by a percentage",
        slots: [value: {:number, [100, 80]}],
        said: %{
          en: ["(decrease|reduce) {value} by 20%", "{value} less 20%"],
          de: ["(reduziere|verringere) {value} um 20 %", "{value} abzüglich 20 %"],
          fr: ["réduire {value} de 20 %"],
          it: ["ridurre {value} del 20%"],
          es: ["reducir {value} un 20 %"],
          ja: {:not_said, "with the verb last, `100を20%減らす`"}
        },
        tree: {:sub, {:slot, :value}, {:percent, 20}}
      }
    ]
  end

  # The words stand after the amount, or on both sides of it.
  defp around do
    [
      %{
        name: :shared_after,
        means: "an amount shared by a number of people, with the sharing said after it",
        slots: [money: {:money, [{:EUR, 90}]}],
        said: %{
          en: [
            "{money} (split|shared|divided) (between|among) 3 [people]",
            "{money} (split|shared) equally between 3 [people]",
            "{money} split 3 ways",
            "{money} (among|between) 3 people"
          ],
          de: ["{money} (aufgeteilt|verteilt) auf 3 [Personen]", "{money} (auf|unter) 3 Personen"],
          fr: [
            "{money} (partagé|partagés|répartis) entre 3 [personnes]",
            "{money} entre 3 personnes"
          ],
          it: ["{money} divisi (tra|fra) 3 [persone]"],
          es: ["{money} (repartidos|divididos) entre 3 [personas]", "{money} entre 3 [personas]"],
          ja: ["{money}を3人で(割り勘|分ける)", "{money}を3等分"]
        },
        tree: {:div, {:slot, :money}, {:number, 3}}
      },
      %{
        name: :sum_shared,
        means: "an amount with a tip, the whole of it shared",
        slots: [money: {:money, [{:EUR, 90}]}],
        said: %{
          en: ["{money} (plus|with) 20% tip split 3 ways", "{money} + 20% split between 3 people"],
          de: ["{money} plus 20 % Trinkgeld aufgeteilt auf 3 Personen"],
          fr: ["{money} plus 20 % de pourboire partagés entre 3 personnes"],
          it: ["{money} più 20% di mancia divisi tra 3 persone"],
          es: ["{money} más 20 % de propina repartidos entre 3 personas"],
          ja: {:not_said, "in two lines, the tip and then the share"}
        },
        tree: {:div, {:add, {:slot, :money}, {:percent, 20}}, {:number, 3}}
      },
      %{
        name: :amount_each,
        means: "an amount for each of a number of people",
        slots: [money: {:money, [{:EUR, 15}]}],
        said: %{
          en: ["{money} (each|per person|a head) for 4 [people]"],
          de: ["{money} pro (Person|Kopf) für 4 Personen"],
          fr: ["{money} (par personne|chacun) pour 4 personnes"],
          it: ["{money} (a persona|ciascuno) per 4 persone"],
          es: ["{money} (por persona|cada uno) para 4 personas"],
          ja: ["(1|一)人[あたり]{money}で4人"]
        },
        tree: {:mul, {:slot, :money}, {:number, 4}}
      },
      %{
        name: :discount_after,
        means: "an amount with a percentage taken off, said after it",
        slots: [money: {:money, [{:EUR, 90}]}],
        said: %{
          en: [
            "{money} (with|at) 20% off",
            "{money} with a 20% discount",
            "{money} (reduced|decreased|discounted) by 20%"
          ],
          de: [
            "{money} (mit|abzüglich) 20 % Rabatt",
            "{money} um 20 % (reduziert|billiger)",
            "{money} reduziert um 20 %"
          ],
          fr: ["{money} avec 20 % de (réduction|remise)", "{money} réduit de 20 %"],
          it: ["{money} con [il] 20% di sconto", "{money} (ridotto|scontato) del 20%"],
          es: ["{money} con [un] 20 % de descuento", "{money} (reducido|rebajado) un 20 %"],
          ja: ["{money}から20%(引き|割引)"]
        },
        tree: {:sub, {:slot, :money}, {:percent, 20}}
      },
      %{
        name: :rise_after,
        means: "an amount with a percentage added, said after it",
        slots: [money: {:money, [{:EUR, 90}]}],
        said: %{
          en: [
            "{money} with [a] 20% tip",
            "{money} plus [a] 20% tip",
            "{money} (increased|raised) by 20%"
          ],
          de: [
            "{money} (mit|plus) 20 % Trinkgeld",
            "{money} um 20 % (erhöht|teurer)",
            "{money} erhöht um 20 %"
          ],
          fr: ["{money} (avec|plus) 20 % de pourboire", "{money} augmenté de 20 %"],
          it: ["{money} (con|più) [il] 20% di mancia", "{money} aumentato del 20%"],
          es: ["{money} (con|más) [un] 20 % de propina", "{money} aumentado un 20 %"],
          ja: ["{money}に20%(上乗せ|増し)"]
        },
        tree: {:add, {:slot, :money}, {:percent, 20}}
      },
      %{
        name: :half_price,
        means: "half of a price",
        slots: [money: {:money, [{:EUR, 90}]}, said: {:choice, [:before, :after]}],
        said: %{
          en: [
            {[said: :before], ["half (off|price) {money}"]},
            {[said: :after], ["{money} half (off|price)", "{money} at half price"]}
          ],
          de: [
            {[said: :before], ["halber Preis {money}"]},
            {[said: :after], ["{money} zum halben Preis"]}
          ],
          fr: [
            {[said: :before], ["(moitié prix|demi-tarif) {money}"]},
            {[said: :after], ["{money} (à moitié prix|demi-tarif)"]}
          ],
          it: [
            {[said: :before], ["[a] metà prezzo {money}"]},
            {[said: :after], ["{money} a metà prezzo"]}
          ],
          es: [
            {[said: :before], ["[a] mitad de precio {money}"]},
            {[said: :after], ["{money} a mitad de precio"]}
          ],
          ja: [
            {[said: :before], ["半額 {money}"]},
            {[said: :after], ["{money}[の]半額"]}
          ]
        },
        tree: [
          {[said: :before], {:mul, {:number, 0.5}, {:slot, :money}}},
          {[said: :after], {:mul, {:slot, :money}, {:number, 0.5}}}
        ]
      },
      %{
        name: :portion_told,
        means: "a tip, asked for before its percentage",
        slots: [money: {:money, [{:EUR, 45}]}],
        said: %{
          en: ["tip 20% on {money}"],
          de: ["Trinkgeld 20 % auf {money}"],
          fr: ["pourboire 20 % sur {money}"],
          it: ["mancia 20% su {money}"],
          es: ["propina 20 % sobre {money}"],
          ja: {:not_said, "with the amount first, as in the rule tip"}
        },
        tree: {:of, {:percent, 20}, {:slot, :money}}
      }
    ]
  end

  defp compared do
    [
      %{
        name: :in_percent,
        means: "a part of a whole, answered in percent",
        slots: [],
        said: %{
          en: ["50 (out of|of|/) 200 (as a percentage|in percent|in %)"],
          de: ["50 (von|/) 200 (in Prozent|in %)"],
          fr: ["50 (sur|/) 200 (en pourcentage|en %)"],
          it: ["50 (su|/) 200 (in percentuale|in %)"],
          es: ["50 (de|/) 200 (en porcentaje|en %)"],
          ja: ["200のうち50は何(%|パーセント)"]
        },
        tree: {:what_percent, :percent_of, {:number, 50}, {:number, 200}}
      },
      %{
        name: :fraction_in_percent,
        means: "a number written as a percentage",
        slots: [],
        said: %{
          en: ["0.25 (as a percentage|in percent|in %|to percent)"],
          de: ["0,25 (in Prozent|in %)"],
          fr: ["0,25 (en pourcentage|en %)"],
          it: ["0,25 (in percentuale|in %)"],
          es: ["0,25 (en porcentaje|en %)"],
          ja: ["0.25を(パーセント|%)で"]
        },
        tree: {:what_percent, :percent_of, {:number, 0.25}, {:number, 1}}
      },
      %{
        name: :difference,
        means: "how far apart two values are",
        slots: [pair: {:choice, [:rising, :falling]}],
        said: %{
          en: [
            {[pair: :rising], ["[the] difference between 50 and 60"]},
            {[pair: :falling], ["[the] difference between 60 and 50"]}
          ],
          de: [
            {[pair: :rising], ["(Differenz|Unterschied) zwischen 50 und 60"]},
            {[pair: :falling], ["(Differenz|Unterschied) zwischen 60 und 50"]}
          ],
          fr: [
            {[pair: :rising], ["différence entre 50 et 60"]},
            {[pair: :falling], ["différence entre 60 et 50"]}
          ],
          it: [
            {[pair: :rising], ["differenza tra 50 e 60"]},
            {[pair: :falling], ["differenza tra 60 e 50"]}
          ],
          es: [
            {[pair: :rising], ["diferencia entre 50 y 60"]},
            {[pair: :falling], ["diferencia entre 60 y 50"]}
          ],
          ja: [{[pair: :rising], ["50と60の差"]}, {[pair: :falling], ["60と50の差"]}]
        },
        tree: [
          {[pair: :rising], {:difference, {:number, 50}, {:number, 60}}},
          {[pair: :falling], {:difference, {:number, 60}, {:number, 50}}}
        ]
      },
      %{
        name: :percent_change,
        means: "how much more or less one value is than an earlier one, in percent",
        slots: [change: {:choice, [:rise, :fall]}],
        said: %{
          en: [
            {[change: :rise], ["(percent|percentage) (change|increase) from 50 to 60"]},
            {[change: :fall], ["(percent|percentage) decrease from 60 to 50"]}
          ],
          de: [
            {[change: :rise], ["prozentuale (Änderung|Steigerung) von 50 auf 60"]},
            {[change: :fall], ["prozentualer Rückgang von 60 auf 50"]}
          ],
          fr: [
            {[change: :rise], ["(augmentation|variation) en pourcentage de 50 à 60"]},
            {[change: :fall], ["baisse en pourcentage de 60 à 50"]}
          ],
          it: [
            {[change: :rise], ["(aumento|variazione) percentuale da 50 a 60"]},
            {[change: :fall], ["diminuzione percentuale da 60 a 50"]}
          ],
          es: [
            {[change: :rise], ["(aumento|variación) porcentual de 50 a 60"]},
            {[change: :fall], ["disminución porcentual de 60 a 50"]}
          ],
          ja: [
            {[change: :rise], ["50から60への(変化率|増加率)"]},
            {[change: :fall], ["60から50への減少率"]}
          ]
        },
        tree: [
          {[change: :rise], {:what_percent, :percent_more, {:number, 60}, {:number, 50}}},
          {[change: :fall], {:what_percent, :percent_off, {:number, 50}, {:number, 60}}}
        ]
      }
    ]
  end

  defp change do
    [
      %{
        name: :small_change,
        means: "an amount with its hundredths named",
        slots: [said: {:choice, [:both, :alone]}],
        said: %{
          en: [
            {[said: :both], ["€5 [and] 50 cents"]},
            {[said: :alone], {:not_said, "of a currency of the reader's own"}}
          ],
          de: [
            {[said: :both], ["5 (€|Euro) [und] 50 Cent", "5 (€|Euro) 50"]},
            {[said: :alone], ["50 Cent"]}
          ],
          fr: [
            {[said: :both], ["5 (€|euros) [et] 50 centimes", "5 (€|euros) 50"]},
            {[said: :alone], ["50 centimes"]}
          ],
          it: [
            {[said: :both], ["5 (€|euro) e 50 centesimi", "5 euro e 50"]},
            {[said: :alone], ["50 centesimi"]}
          ],
          es: [
            {[said: :both], ["5 (€|euros) (con|y) 50 céntimos", "5 euros con 50"]},
            {[said: :alone], ["50 céntimos"]}
          ],
          ja: {:not_said, "of the yen, which has no hundredths in use"}
        },
        tree: [
          {[said: :both], {:money, :EUR, Decimal.new("5.5")}},
          {[said: :alone], {:money, :EUR, Decimal.new("0.5")}}
        ]
      }
    ]
  end

  defp rates do
    [
      %{
        name: :rate_for_length,
        means: "a rate paid for a length of time",
        slots: [money: {:money, [{:EUR, 20}]}],
        said: %{
          en: ["{money}/hour for 8 hours", "{money} (an|per) hour for 8 hours"],
          de: ["{money}/Stunde für 8 Stunden", "{money} pro Stunde für 8 Stunden"],
          fr: ["{money}/heure pendant 8 heures", "{money} par heure pendant 8 heures"],
          it: ["{money}/ora per 8 ore", "{money} all'ora per 8 ore"],
          es: ["{money}/hora durante 8 horas", "{money} por hora durante 8 horas"],
          ja: ["時給{money}で8時間", "1時間{money}で8時間"]
        },
        tree: {:mul, {:div, {:slot, :money}, {:unit, "hour"}}, {:quantity, 8, "hour"}}
      },
      %{
        name: :length_each_day,
        means: "a length of time each day, for a number of days",
        slots: [],
        said: %{
          en: ["8 hours (a|per) day for 5 days"],
          de: ["8 Stunden pro Tag für 5 Tage"],
          fr: ["8 heures par jour pendant 5 jours"],
          it: ["8 ore al giorno per 5 giorni"],
          es: ["8 horas (al|por) día durante 5 días"],
          ja: {:not_said, "`5日` is the fifth of a month, so the days are counted first"}
        },
        tree: {:mul, {:div, {:quantity, 8, "hour"}, {:unit, "day"}}, {:quantity, 5, "day"}}
      },
      %{
        name: :distance_over_speed,
        means: "a distance divided by a speed",
        slots: [],
        said: %{
          en: ["100 km / 80 km/h", "100 km divided by 80 km/h"],
          de: ["100 km / 80 km/h", "100 km geteilt durch 80 km/h"],
          fr: ["100 km / 80 km/h", "100 km divisé par 80 km/h"],
          it: ["100 km / 80 km/h", "100 km diviso 80 km/h"],
          es: ["100 km / 80 km/h", "100 km dividido por 80 km/h"],
          ja: ["100 km / 80 km/h", "100 km ÷ 80 km/h"]
        },
        tree:
          {:div, {:quantity, 100, "kilometer"},
           {:div, {:quantity, 80, "kilometer"}, {:unit, "hour"}}}
      },
      %{
        name: :listed_values,
        means: "what several values on one line come to",
        slots: [wanted: {:choice, [:sum, :average, :median, :minimum, :maximum]}],
        said: %{
          en: [
            {[wanted: :sum], ["[the] (sum|total) of 10, 20 and 60"]},
            {[wanted: :average], ["[what is] [the] (average|mean) of 10, 20[,] and 60"]},
            {[wanted: :median], ["median of 10, 20, 60"]},
            {[wanted: :minimum], ["(min|minimum|smallest) of 10, 20 and 60"]},
            {[wanted: :maximum], ["(max|maximum|largest) of 10, 20 and 60"]}
          ],
          de: [
            {[wanted: :sum], ["[die] Summe (von|aus) 10, 20 und 60"]},
            {[wanted: :average], ["[der] (Durchschnitt|Mittelwert) von 10, 20 und 60"]},
            {[wanted: :median], ["Median von 10, 20 und 60"]},
            {[wanted: :minimum], ["Minimum von 10, 20 und 60"]},
            {[wanted: :maximum], ["Maximum von 10, 20 und 60"]}
          ],
          fr: [
            {[wanted: :sum], ["[la] somme de 10, 20 et 60"]},
            {[wanted: :average], ["[la] moyenne de 10, 20 et 60"]},
            {[wanted: :median], ["médiane de 10, 20 et 60"]},
            {[wanted: :minimum], ["minimum de 10, 20 et 60"]},
            {[wanted: :maximum], ["maximum de 10, 20 et 60"]}
          ],
          it: [
            {[wanted: :sum], ["[la] somma di 10, 20 e 60"]},
            {[wanted: :average], ["[la] media di 10, 20 e 60"]},
            {[wanted: :median], ["mediana di 10, 20 e 60"]},
            {[wanted: :minimum], ["minimo di 10, 20 e 60"]},
            {[wanted: :maximum], ["massimo di 10, 20 e 60"]}
          ],
          es: [
            {[wanted: :sum], ["[la] suma de 10, 20 y 60"]},
            {[wanted: :average], ["[el] promedio de 10, 20 y 60", "media de 10, 20 y 60"]},
            {[wanted: :median], ["mediana de 10, 20 y 60"]},
            {[wanted: :minimum], ["mínimo de 10, 20 y 60"]},
            {[wanted: :maximum], ["máximo de 10, 20 y 60"]}
          ],
          ja: [
            {[wanted: :sum], ["10と20と60の合計"]},
            {[wanted: :average], ["10と20と60の平均[は]"]},
            {[wanted: :median], ["10と20と60の中央値"]},
            {[wanted: :minimum], ["10と20と60の最小値"]},
            {[wanted: :maximum], ["10と20と60の最大値"]}
          ]
        },
        tree: {:aggregate, {:slot, :wanted}, [{:number, 10}, {:number, 20}, {:number, 60}]}
      },
      %{
        name: :listed_measures,
        means: "the average of several measures",
        slots: [],
        said: %{
          en: ["average of 5 km, 10 km and 600 m"],
          de: ["Durchschnitt von 5 km, 10 km und 600 m"],
          fr: ["moyenne de 5 km, 10 km et 600 m"],
          it: ["media di 5 km, 10 km e 600 m"],
          es: ["promedio de 5 km, 10 km y 600 m"],
          ja: ["5kmと10kmと600mの平均"]
        },
        tree:
          {:aggregate, :average,
           [
             {:quantity, 5, "kilometer"},
             {:quantity, 10, "kilometer"},
             {:quantity, 600, "meter"}
           ]}
      },
      %{
        name: :product_of,
        means: "two numbers multiplied",
        slots: [],
        said: %{
          en: ["[the] product of 4 and 5"],
          de: ["[das] Produkt von 4 und 5"],
          fr: ["[le] produit de 4 et 5"],
          it: ["[il] prodotto di 4 e 5"],
          es: ["[el] producto de 4 y 5"],
          ja: ["4と5の積"]
        },
        tree: {:mul, {:number, 4}, {:number, 5}}
      },
      %{
        name: :more_than,
        means: "a number more or less than another",
        slots: [way: {:choice, [:add, :sub]}],
        said: %{
          en: [
            {[way: :add], ["3 more than 10"]},
            {[way: :sub], ["3 (less|fewer) than 10"]}
          ],
          de: [
            {[way: :add], ["3 mehr als 10"]},
            {[way: :sub], ["3 weniger als 10"]}
          ],
          fr: [
            {[way: :add], ["3 de plus que 10"]},
            {[way: :sub], ["3 de moins que 10"]}
          ],
          it: [{[way: :add], ["3 più di 10"]}, {[way: :sub], ["3 meno di 10"]}],
          es: [
            {[way: :add], ["3 más que 10"]},
            {[way: :sub], ["3 menos que 10"]}
          ],
          ja: [
            {[way: :add], ["10より3(多い|大きい)"]},
            {[way: :sub], ["10より3(少ない|小さい)"]}
          ]
        },
        tree: [
          {[way: :add], {:add, {:number, 10}, {:number, 3}}},
          {[way: :sub], {:sub, {:number, 10}, {:number, 3}}}
        ]
      },
      %{
        name: :slashed_share,
        means: "a part of a number, written with a slash",
        slots: [],
        said: %{
          en: ["1/3 of 90"],
          de: ["1/3 von 90"],
          fr: ["1/3 de 90"],
          it: ["1/3 di 90"],
          es: ["1/3 de 90"],
          ja: ["90の3分の1"]
        },
        tree: {:of, {:div, {:number, 1}, {:number, 3}}, {:number, 90}}
      },
      %{
        name: :percentage_asked,
        means: "what percentage one number is of another, with the question first",
        slots: [],
        said: %{
          en: ["what (percent|percentage) is 50 of 200[?]"],
          de: ["wie viel Prozent sind 50 von 200[?]"],
          fr: ["quel pourcentage (est|représente) 50 sur 200"],
          it: ["che percentuale è 50 di 200"],
          es: ["qué porcentaje es 50 de 200"],
          ja: ["200のうち50は何%"]
        },
        tree: {:what_percent, :percent_of, {:number, 50}, {:number, 200}}
      },
      %{
        name: :sign_in_words,
        means: "a negative number in words",
        slots: [],
        said: %{
          en: ["(minus|negative) ten + 5"],
          de: ["minus zehn + 5"],
          fr: ["moins dix + 5"],
          it: ["meno dieci + 5"],
          es: ["menos diez + 5"],
          ja: ["マイナス10 + 5"]
        },
        tree: {:add, {:number, -10}, {:number, 5}}
      },
      %{
        name: :about_a_number,
        means: "a number that is about right, which is that number",
        slots: [],
        said: %{
          en: ["(about|around|approximately) 50"],
          de: ["(etwa|ungefähr) 50"],
          fr: ["environ 50"],
          it: ["(circa|approssimativamente) 50"],
          es: ["(unos|alrededor de|aproximadamente) 50"],
          ja: ["約50"]
        },
        tree: {:number, 50}
      },
      %{
        name: :about_a_measure,
        means: "a measure that is about right",
        slots: [],
        said: %{
          en: ["(about|around) 50 km"],
          de: ["etwa 50 km"],
          fr: ["environ 50 km"],
          it: ["circa 50 km"],
          es: ["unos 50 km"],
          ja: ["約50km"]
        },
        tree: {:quantity, 50, "kilometer"}
      },
      %{
        name: :remark_in_brackets,
        means: "a remark in brackets beside an amount",
        slots: [],
        said: %{
          en: ["€50 \\(lunch\\)"],
          de: ["50 € \\(Mittagessen\\)"],
          fr: ["50 € \\(déjeuner\\)"],
          it: ["50 € \\(pranzo\\)"],
          es: ["50 € \\(comida\\)"],
          ja: ["50ユーロ(\\(|（)昼食(\\)|）)"]
        },
        tree: {:money, :EUR, 50}
      },
      %{
        name: :named_portion,
        means: "the part of an amount that is named before its rate",
        slots: [],
        said: %{
          en: ["(tip|commission|fee|discount) [of ]20% on €80", "a (tip|discount) of 20% on €80"],
          de: ["(Trinkgeld|Provision|Gebühr|Rabatt) [von ]20 % auf 80 €"],
          fr: ["(pourboire|commission|remise|réduction|frais) de 20 % sur 80 €"],
          it: ["(mancia|commissione|sconto) del 20% su 80 €"],
          es: ["(propina|comisión|descuento|recargo) (del|de) 20 % sobre 80 €"],
          ja: {:not_said, "after the amount, `80ユーロの20%`"}
        },
        tree: {:of, {:percent, 20}, {:money, :EUR, 80}}
      },
      %{
        name: :named_fee,
        means: "a fee with its rate before it",
        slots: [],
        said: %{
          en: ["20% (fee|commission|royalty) on €80"],
          de: ["20 % (Gebühr|Provision) auf 80 €"],
          fr: ["20 % de (frais|commission) sur 80 €"],
          it: ["20% di commissione su 80 €"],
          es: ["20 % de comisión sobre 80 €"],
          ja: {:not_said, "after the amount, `80ユーロの20%`"}
        },
        tree: {:of, {:percent, 20}, {:money, :EUR, 80}}
      },
      %{
        name: :root_sign,
        means: "a square root as a calculator writes it",
        slots: [],
        said: %{
          en: ["sqrt\\(16\\)", "√16", "sqrt 16"],
          de: ["sqrt\\(16\\)", "√16"],
          fr: ["sqrt\\(16\\)", "√16"],
          it: ["sqrt\\(16\\)", "√16"],
          es: ["sqrt\\(16\\)", "√16"],
          ja: ["sqrt\\(16\\)", "√16"]
        },
        tree: {:pow, {:number, 16}, {:number, 0.5}}
      },
      %{
        name: :root_of_a_sum,
        means: "the square root of a sum in brackets",
        slots: [],
        said: %{
          en: ["sqrt\\(\\(2+2\\)*4\\)"],
          de: ["sqrt\\(\\(2+2\\)*4\\)"],
          fr: ["sqrt\\(\\(2+2\\)*4\\)"],
          it: ["sqrt\\(\\(2+2\\)*4\\)"],
          es: ["sqrt\\(\\(2+2\\)*4\\)"],
          ja: ["sqrt\\(\\(2+2\\)*4\\)"]
        },
        tree: {:pow, {:mul, {:add, {:number, 2}, {:number, 2}}, {:number, 4}}, {:number, 0.5}}
      },
      %{
        name: :sum_with_equals,
        means: "a sum with the sign that ends it on paper",
        slots: [],
        said: %{
          en: ["5 + 6 ="],
          de: ["5 + 6 ="],
          fr: ["5 + 6 ="],
          it: ["5 + 6 ="],
          es: ["5 + 6 ="],
          ja: ["5+6="]
        },
        tree: {:add, {:number, 5}, {:number, 6}}
      },
      %{
        name: :so_many_times,
        means: "a value so many times over in one word",
        slots: [],
        said: %{
          en: ["thrice 15"],
          de: ["dreimal 15"],
          fr: {:not_said, "in two words, `trois fois 15`"},
          it: {:not_said, "in two words, `tre volte 15`"},
          es: {:not_said, "in two words, `tres veces 15`"},
          ja: {:not_said, "after the value, `15の3倍`"}
        },
        tree: {:mul, {:number, 3}, {:number, 15}}
      },
      %{
        name: :sum_asked_with_wa,
        means: "a sum with the particle that asks what it is",
        slots: [],
        said: %{
          en: {:not_said, "asked with words, `what is 5 + 6`"},
          de: {:not_said, "asked with words"},
          fr: {:not_said, "asked with words"},
          it: {:not_said, "asked with words"},
          es: {:not_said, "asked with words"},
          ja: ["5+6は"]
        },
        tree: {:add, {:number, 5}, {:number, 6}}
      },
      %{
        name: :percentage_of_money,
        means: "what percentage one amount of money is of another",
        slots: [],
        said: %{
          en: [
            "€20 is what (%|percent|percentage) of €80[?]",
            "what (percent|percentage) is €20 of €80",
            "€20 as a percentage of €80",
            "€20 of €80 in percent"
          ],
          de: [
            "20 € sind wie viel (%|Prozent) von 80 €[?]",
            "wie viel Prozent sind 20 € von 80 €",
            "20 € in Prozent von 80 €"
          ],
          fr: [
            "20 € représentent quel pourcentage de 80 €",
            "quel pourcentage de 80 € représentent 20 €",
            "20 € en pourcentage de 80 €"
          ],
          it: ["20 € è che percentuale di 80 €", "che percentuale di 80 € è 20 €"],
          es: [
            "20 € es qué porcentaje de 80 €",
            "qué porcentaje de 80 € es 20 €",
            "20 € como porcentaje de 80 €"
          ],
          ja: ["20ユーロは80ユーロの何(%|パーセント)"]
        },
        tree: {:what_percent, :percent_of, {:money, :EUR, 20}, {:money, :EUR, 80}}
      },
      %{
        name: :change_of_length,
        means: "how much longer one length is than another, in percent",
        slots: [],
        said: %{
          en: ["percent (change|increase) from 50 km to 60 km"],
          de: ["prozentuale (Änderung|Steigerung) von 50 km auf 60 km"],
          fr: ["(augmentation|variation) en pourcentage de 50 km à 60 km"],
          it: ["(aumento|variazione) percentuale da 50 km a 60 km"],
          es: ["(aumento|variación) porcentual de 50 km a 60 km"],
          ja: ["50 kmから60 kmへの(変化率|増加率)"]
        },
        tree:
          {:what_percent, :percent_more, {:quantity, 60, "kilometer"},
           {:quantity, 50, "kilometer"}}
      },
      %{
        name: :power_said_first,
        means: "a power said before the number it is of",
        slots: [],
        said: %{
          en: ["[the] square of 5"],
          de: ["[das] Quadrat von 5"],
          fr: ["[le] carré de 5"],
          it: ["[il] quadrato di 5"],
          es: ["[el] cuadrado de 5"],
          ja: {:not_said, "as 5の2乗"}
        },
        tree: {:pow, {:number, 5}, {:number, 2}}
      },
      %{
        name: :power_of_a_length,
        means: "a power of a length in words, which may be of its number alone",
        slots: [],
        said: %{
          en: ["3 m (squared|cubed)", "square root of 16 m²", "√16 m²", "12 km ^ 5 km"],
          de: ["3 m zum Quadrat", "Quadratwurzel aus 16 m²", "√16 m²", "12 km ^ 5 km"],
          fr: ["3 m au (carré|cube)", "racine carrée de 16 m²", "√16 m²", "12 km ^ 5 km"],
          it: ["3 m al (quadrato|cubo)", "radice quadrata di 16 m²", "√16 m²", "12 km ^ 5 km"],
          es: ["3 m al (cuadrado|cubo)", "raíz cuadrada de 16 m²", "√16 m²", "12 km ^ 5 km"],
          ja: ["16平方メートルの平方根", "√16 m²", "12 km ^ 5 km"]
        },
        tree: :refused
      },
      %{
        name: :sum_in_square_brackets,
        means: "a sum of money in square or curly brackets",
        slots: [],
        said: %{
          en: ["\\[€2 + €3\\] * 4", "\\{€2 + €3\\} * 4"],
          de: ["\\[2 € + 3 €\\] * 4"],
          fr: ["\\[2 € + 3 €\\] * 4"],
          it: ["\\[2 € + 3 €\\] * 4"],
          es: ["\\[2 € + 3 €\\] * 4"],
          ja: ["\\[2ユーロ + 3ユーロ\\] * 4"]
        },
        tree: {:mul, {:add, {:money, :EUR, 2}, {:money, :EUR, 3}}, {:number, 4}}
      },
      %{
        name: :so_many_of_a_measure,
        means: "a number of things, each of one size",
        slots: [],
        said: %{
          en: ["6 bottles of 750 ml"],
          de: ["6 Flaschen (à|zu|von) 750 ml"],
          fr: ["6 bouteilles de 750 ml"],
          it: ["6 bottiglie da 750 ml"],
          es: ["6 botellas de 750 ml"],
          ja: {:not_said, "as 750 ml × 6"}
        },
        tree: {:mul, {:number, 6}, {:quantity, 750, "milliliter"}}
      },
      %{
        name: :periods_of_work,
        means: "a number of days or weeks, each with so many hours",
        slots: [],
        said: %{
          en: ["5 weeks of 38 hours"],
          de: ["5 Wochen (à|zu) 38 Stunden"],
          fr: ["5 semaines de 38 heures"],
          it: ["5 settimane da 38 ore"],
          es: ["5 semanas de 38 horas"],
          ja: {:not_said, "as 38時間 × 5"}
        },
        tree: {:mul, {:number, 5}, {:quantity, 38, "hour"}}
      },
      %{
        name: :heads_at_a_price,
        means: "a price a head for a number of people",
        slots: [],
        said: %{
          en: ["12 people at €35 (a|per) head"],
          de: ["12 Personen zu 35 € pro Kopf"],
          fr: ["12 personnes à 35 € par tête"],
          it: ["12 persone a 35 € a testa"],
          es: ["12 personas a 35 € por cabeza"],
          ja: {:not_said, "as 1人35ユーロで12人"}
        },
        tree: {:at_price, {:number, 12}, {:money, :EUR, 35}}
      },
      %{
        name: :discount_after_a_comma,
        means: "a percentage taken off the price before a comma",
        slots: [],
        said: %{
          en: ["€120, 25% off", "€120, (less|minus) 25%"],
          de: ["120 €, 25 % Rabatt", "120 €, minus 25 %"],
          fr: ["120 €, 25 % de (remise|réduction)", "120 €, moins 25 %"],
          it: ["120 €, 25% di sconto", "120 €, meno 25%"],
          es: ["120 €, 25 % de descuento", "120 €, menos 25 %"],
          ja: {:not_said, "with の, as 120ユーロの25%引き"}
        },
        tree: {:sub, {:money, :EUR, 120}, {:percent, 25}}
      },
      %{
        name: :day_with_a_break,
        means: "the hours worked in a day, without its break",
        slots: [],
        said: %{
          en: ["9am to 5pm with a 30 (min|minute) break", "9:00-17:00, 30 min lunch"],
          de: ["9 bis 17 Uhr mit 30 Minuten Pause", "9:00-17:00, 30 Minuten Pause"],
          fr: ["9h à 17h avec 30 minutes de pause"],
          it: ["dalle 9:00 alle 17:00 con 30 minuti di pausa"],
          es: ["de 9:00 a 17:00 con 30 minutos de descanso"],
          ja: ["9時から17時、休憩30分"]
        },
        tree: {:span, {:time, 9, 0, 0}, {:sub, {:time, 17, 0, 0}, {:quantity, 30, "minute"}}}
      },
      %{
        name: :length_said_twice,
        means: "a length of time from a date to another, which says it twice",
        slots: [],
        said: %{
          en: ["2 weeks from June 1 to June 15"],
          de: ["2 Wochen vom 1. Juni bis 15. Juni"],
          fr: ["2 semaines du 1er juin au 15 juin"],
          it: ["2 settimane dal 1 giugno al 15 giugno"],
          es: ["2 semanas del 1 de junio al 15 de junio"],
          ja: ["6月1日から6月15日まで2週間"]
        },
        tree: :refused
      },
      %{
        name: :people_at_a_time,
        means: "a day at a number of people, which is no time of day",
        slots: [],
        said: %{
          en: ["Friday at 20 people"],
          de: ["Freitag um 20 Personen"],
          fr: ["vendredi à 20 personnes"],
          it: ["venerdì alle 20 persone"],
          es: ["viernes a 20 personas"],
          ja: {:not_said, "金曜 has no word for at"}
        },
        tree: :refused
      },
      %{
        name: :nights_at_a_price,
        means: "a price a night, for a number of nights",
        slots: [],
        said: %{
          en: ["€80 (a|per) night for 5 nights"],
          de: ["80 € pro Nacht für 5 Nächte"],
          fr: ["80 € par nuit pour 5 nuits"],
          it: ["80 € a notte per 5 notti"],
          es: ["80 € por noche para 5 noches"],
          ja: ["1泊80ユーロで5泊"]
        },
        tree: {:mul, {:div, {:money, :EUR, 80}, {:unit, "night"}}, {:quantity, 5, "night"}}
      },
      %{
        name: :rent_for_months,
        means: "a price a month, with what it is for and how long",
        slots: [],
        said: %{
          en: ["€900 a month rent for 6 months"],
          de: ["900 €/Monat Miete für 6 Monate"],
          fr: ["900 €/mois loyer pour 6 mois"],
          it: ["900 €/mese affitto per 6 mesi"],
          es: ["900 €/mes alquiler para 6 meses"],
          ja: {:not_said, "with what it is for first, as 家賃"}
        },
        tree: {:mul, {:div, {:money, :EUR, 900}, {:unit, "month"}}, {:quantity, 6, "month"}}
      },
      %{
        name: :price_for_two_counts,
        means:
          "a price for some people for some nights, which may be for each night or for them all",
        slots: [],
        said: %{
          en: ["€45 per person for 3 people for 2 nights"],
          de: ["45 € pro Person für 3 Personen für 2 Nächte"],
          fr: ["45 € par personne pour 3 personnes pour 2 nuits"],
          it: ["45 € a persona per 3 persone per 2 notti"],
          es: ["45 € por persona para 3 personas para 2 noches"],
          ja: ["1人45ユーロで3人で2泊"]
        },
        tree: :refused
      },
      %{
        name: :about_ten,
        means: "ten of something, as one word",
        slots: [],
        said: %{
          en: {:not_said, "has no such word"},
          de: {:not_said, "has no such word"},
          fr: ["une dizaine [d'œufs]"],
          it: ["una decina [di uova]"],
          es: ["una decena [de huevos]"],
          ja: {:not_said, "has no such word"}
        },
        tree: {:number, 10}
      },
      %{
        name: :about_twenty,
        means: "twenty of something, as one word",
        slots: [],
        said: %{
          en: {:not_said, "has no such word"},
          de: {:not_said, "has no such word"},
          fr: ["une vingtaine [d'œufs]"],
          it: ["una ventina [di uova]"],
          es: ["una veintena [de huevos]"],
          ja: {:not_said, "has no such word"}
        },
        tree: {:number, 20}
      },
      %{
        name: :about_fifty,
        means: "fifty of something, as one word",
        slots: [],
        said: %{
          en: {:not_said, "has no such word"},
          de: {:not_said, "has no such word"},
          fr: ["une cinquantaine [d'œufs]"],
          it: {:not_said, "as in the rule about_twenty"},
          es: {:not_said, "has no such word"},
          ja: {:not_said, "has no such word"}
        },
        tree: {:number, 50}
      },
      %{
        name: :hundreds_of,
        means: "two hundred, as a word for a hundred of something",
        slots: [],
        said: %{
          en: ["two hundred"],
          de: ["zweihundert"],
          fr: ["deux centaines"],
          it: {:not_said, "in one word, `duecento`"},
          es: ["dos centenares"],
          ja: ["二百"]
        },
        tree: {:number, 200}
      },
      %{
        name: :hundreds_of_thousands,
        means: "a hundred of a thousand, which is no hundred and a thousand",
        slots: [],
        said: %{
          en: ["two hundred thousand"],
          de: ["zweihunderttausend"],
          fr: ["deux cent mille"],
          it: ["duecentomila"],
          es: ["doscientos mil"],
          ja: ["二十万"]
        },
        tree: {:number, 200_000}
      },
      %{
        name: :hundred_and_eighty,
        means: "a hundred with more after it",
        slots: [],
        said: %{
          en: ["one hundred [and] eighty"],
          de: ["einhundertachtzig", "hundertachtzig"],
          fr: ["cent quatre-vingts"],
          it: ["centottanta"],
          es: ["ciento ochenta"],
          ja: ["百八十"]
        },
        tree: {:number, 180}
      }
    ]
  end
end
