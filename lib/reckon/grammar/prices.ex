defmodule Reckon.Grammar.Prices do
  @moduledoc """
  The rules for prices that are listed or are for several things, and for the tips and discounts beside them.

  """

  @doc false
  def rules do
    [
      %{
        name: :price_together,
        means: "what several things cost together",
        slots: [],
        said: %{
          en: ["3 [eggs] for €10"],
          de: ["3 [Eier] für 10 €"],
          fr: ["3 [œufs] pour 10 €"],
          it: ["3 uova per 10 €"],
          es: ["3 huevos por 10 €"],
          ja: ["3個で10ユーロ", "卵3個[で]10ユーロ"]
        },
        tree: {:money, :EUR, 10}
      },
      %{
        name: :nights_together,
        means: "what several nights or days cost together",
        slots: [],
        said: %{
          en: ["3 nights for €100"],
          de: ["3 Nächte für 100 €"],
          fr: ["3 nuits pour 100 €"],
          it: ["3 notti per 100 €"],
          es: ["3 noches por 100 €"],
          ja: ["3泊で100ユーロ"]
        },
        tree: {:money, :EUR, 100}
      },
      %{
        name: :price_for_each,
        means: "several things at a price for each",
        slots: [],
        said: %{
          en: ["3 tickets for €10 each"],
          de: ["3 Karten für 10 € pro Stück"],
          fr: ["3 billets pour 10 € chacun"],
          it: ["3 biglietti per 10 € ciascuno"],
          es: ["3 entradas por 10 € cada (una|uno)"],
          ja: {:not_said, "the price of one is said with a count of one, `1枚10ユーロ`"}
        },
        tree: {:at_price, {:number, 3}, {:money, :EUR, 10}}
      },
      %{
        name: :one_price_and_a_count,
        means: "the price of one thing, and how many there are",
        slots: [],
        said: %{
          en: {:not_said, "said with a word for each"},
          de: {:not_said, "said with a word for each"},
          fr: {:not_said, "said with a word for each"},
          it: {:not_said, "said with a word for each"},
          es: {:not_said, "said with a word for each"},
          ja: ["1個30円の卵3個"]
        },
        tree: {:mul, {:money, :JPY, 30}, {:number, 3}}
      },
      %{
        name: :count_and_one_price,
        means: "how many things there are, and the price of one",
        slots: [],
        said: %{
          en: {:not_said, "said with a word for each"},
          de: {:not_said, "said with a word for each"},
          fr: {:not_said, "said with a word for each"},
          it: {:not_said, "said with a word for each"},
          es: {:not_said, "said with a word for each"},
          ja: ["卵3個で1個30円"]
        },
        tree: {:mul, {:number, 3}, {:money, :JPY, 30}}
      },
      %{
        name: :two_prices,
        means: "two prices, each with what it is for",
        slots: [],
        said: %{
          en: ["coffee €4 (and|,) cake €6", "€4 for a coffee and €6 for a cake"],
          de: ["Kaffee 4 € und Kuchen 6 €", "Kaffee 4 €, Kuchen 6 €"],
          fr: ["café 4 € et gâteau 6 €", "café 4 €, gâteau 6 €"],
          it: ["caffè 4 € e torta 6 €", "caffè 4 €, torta 6 €"],
          es: ["café 4 € y pastel 6 €", "café 4 €, pastel 6 €"],
          ja: ["コーヒー4ユーロ(と|、)ケーキ6ユーロ"]
        },
        tree: {:add, {:money, :EUR, 4}, {:money, :EUR, 6}}
      },
      %{
        name: :two_bare_prices,
        means: "two prices and nothing else",
        slots: [],
        said: %{
          en: ["€45 and €30"],
          de: ["45 € und 30 €"],
          fr: ["45 € et 30 €"],
          it: ["45 € e 30 €"],
          es: ["45 € y 30 €"],
          ja: ["45ユーロと30ユーロ"]
        },
        tree: {:add, {:money, :EUR, 45}, {:money, :EUR, 30}}
      },
      %{
        name: :three_prices,
        means: "three prices in a list",
        slots: [],
        said: %{
          en: ["€45, €30 and €5", "rent €45, food €30 and coffee €5"],
          de: ["45 €, 30 € und 5 €"],
          fr: ["45 €, 30 € et 5 €"],
          it: ["45 €, 30 € e 5 €"],
          es: ["45 €, 30 € y 5 €"],
          ja: ["45ユーロ、30ユーロ、5ユーロ"]
        },
        tree: {:add, {:add, {:money, :EUR, 45}, {:money, :EUR, 30}}, {:money, :EUR, 5}}
      },
      %{
        name: :prices_to_people,
        means: "what is paid to each of two people",
        slots: [],
        said: %{
          en: ["€45 (to|for) Sam and €30 (to|for) Kim"],
          de: ["45 € (an|für) Sam und 30 € (an|für) Kim"],
          fr: ["45 € (à|pour) Sam et 30 € (à|pour) Kim"],
          it: ["45 € (a|per) Sam e 30 € (a|per) Kim"],
          es: ["45 € (a|para) Sam y 30 € (a|para) Kim"],
          ja: ["サムに45ユーロ、キムに30ユーロ"]
        },
        tree: {:add, {:money, :EUR, 45}, {:money, :EUR, 30}}
      },
      %{
        name: :several_at_prices,
        means: "several things at one price and several at another",
        slots: [],
        said: %{
          en: ["3 coffees at €4 and 2 cakes at €6"],
          de: ["3 Kaffee zu 4 € und 2 Kuchen zu 6 €"],
          fr: ["3 cafés à 4 € et 2 gâteaux à 6 €"],
          it: ["3 caffè a 4 € e 2 torte a 6 €"],
          es: ["3 cafés a 4 € y 2 pasteles a 6 €"],
          ja: {:not_said, "the price of one is said with a count of one, `1杯4ユーロ`"}
        },
        tree:
          {:add, {:at_price, {:number, 3}, {:money, :EUR, 4}},
           {:at_price, {:number, 2}, {:money, :EUR, 6}}}
      },
      %{
        name: :several_together,
        means: "what two lots of things cost together",
        slots: [],
        said: %{
          en: ["3 coffees for €12 and 2 cakes for €6"],
          de: ["3 Kaffee für 12 € und 2 Kuchen für 6 €"],
          fr: ["3 cafés pour 12 € et 2 gâteaux pour 6 €"],
          it: ["3 caffè per 12 € e 2 torte per 6 €"],
          es: ["3 cafés por 12 € y 2 pasteles por 6 €"],
          ja: ["コーヒー3杯12ユーロとケーキ2個6ユーロ"]
        },
        tree: {:add, {:money, :EUR, 12}, {:money, :EUR, 6}}
      },
      %{
        name: :tip_after,
        means: "a bill, and a tip said after it",
        slots: [],
        said: %{
          en: ["[the] bill was €64, tip 18%", "€64, 18% tip", "€64 (with|plus) tip 18%"],
          de: ["Rechnung 64 €, Trinkgeld 18 %", "64 € mit 18 % Trinkgeld"],
          fr: ["addition 64 €, pourboire 18 %", "64 € avec 18 % de pourboire"],
          it: ["conto 64 €, mancia 18%", "64 € con 18% di mancia"],
          es: ["cuenta 64 €, propina 18 %", "64 € con 18 % de propina"],
          ja: ["64ユーロ(に|と|、)チップ18%"]
        },
        tree: {:add, {:money, :EUR, 64}, {:percent, 18}}
      },
      %{
        name: :discount_after_prices,
        means: "a price, and a discount said after it",
        slots: [],
        said: %{
          en: ["jacket €80, discount 25%", "€80, 25% discount"],
          de: ["Jacke 80 €, Rabatt 25 %"],
          fr: ["veste 80 €, remise 25 %"],
          it: ["giacca 80 €, sconto 25%"],
          es: ["chaqueta 80 €, descuento 25 %"],
          ja: ["80ユーロ、割引25%"]
        },
        tree: {:sub, {:money, :EUR, 80}, {:percent, 25}}
      },
      %{
        name: :split_with_tip,
        means: "a bill that is split and has a tip on it",
        slots: [],
        said: %{
          en: ["€50 split 3 ways with [a] 15% tip"],
          de: ["50 € geteilt durch 3 mit 15 % Trinkgeld"],
          fr: ["50 € divisé par 3 avec 15 % de pourboire"],
          it: ["50 € diviso 3 con 15% di mancia"],
          es: ["50 € dividido entre 3 con 15 % de propina"],
          ja: ["50ユーロ÷3にチップ15%"]
        },
        tree: {:add, {:div, {:money, :EUR, 50}, {:number, 3}}, {:percent, 15}}
      },
      %{
        name: :rate_until_a_day,
        means: "what so much a day comes to by a day, which is not itself paid for",
        slots: [],
        said: %{
          en: ["€20 (per|a) day until June 5", "€20/day until June 5"],
          de: ["20 € pro Tag bis [zum] 5. Juni", "20 €/Tag bis 5. Juni"],
          fr: ["20 € par jour jusqu'au 5 juin", "20 €/jour jusqu'au 5 juin"],
          it: ["20 € al giorno fino al 5 giugno", "20 €/giorno fino al 5 giugno"],
          es: ["20 € (al|por) día hasta el 5 de junio", "20 €/día hasta el 5 de junio"],
          ja: ["1日20ユーロ 6月5日まで", "1日20ユーロ、6月5日まで", "6月5日まで1日20ユーロ"]
        },
        tree:
          {:mul, {:div, {:money, :EUR, 20}, {:unit, "day"}},
           {:until, "day", {:date, :nearest, 6, 5}}}
      },
      %{
        name: :rate_until_a_weekday,
        means: "what so much a day comes to by a day of the week",
        slots: [],
        said: %{
          en: ["€20 per day until Friday"],
          de: ["20 € pro Tag bis Freitag"],
          fr: ["20 € par jour jusqu'à vendredi"],
          it: ["20 € al giorno fino a venerdì"],
          es: ["20 € al día hasta el viernes"],
          ja: ["金曜日まで1日20ユーロ"]
        },
        tree:
          {:mul, {:div, {:money, :EUR, 20}, {:unit, "day"}},
           {:until, "day", {:weekday, :coming, 5}}}
      },
      %{
        name: :nights_until,
        means: "what so much a night comes to by a day",
        slots: [],
        said: %{
          en: ["€100 (per|a) night until Friday", "€100/night until Friday"],
          de: ["100 € pro Nacht bis Freitag"],
          fr: ["100 € par nuit jusqu'à vendredi"],
          it: ["100 € a notte fino a venerdì"],
          es: ["100 € por noche hasta el viernes"],
          ja: ["金曜日まで1泊100ユーロ"]
        },
        tree:
          {:mul, {:div, {:money, :EUR, 100}, {:unit, "night"}},
           {:until, "night", {:weekday, :coming, 5}}}
      },
      %{
        name: :wage_until,
        means: "what so much an hour comes to by a time of day",
        slots: [],
        said: %{
          en: ["€20 per hour until 5pm", "€20/hour until 5pm"],
          de: ["20 € pro Stunde bis 17 Uhr", "20 €/Stunde bis 17 Uhr"],
          fr: ["20 € par heure jusqu'à 17 h", "20 €/heure jusqu'à 17 h"],
          it: ["20 € all'ora fino alle 17:00", "20 €/ora fino alle 17:00"],
          es: ["20 € por hora hasta las 17:00", "20 €/hora hasta las 17:00"],
          ja: ["17時まで時給20ユーロ", "時給20ユーロで17時まで"]
        },
        tree:
          {:mul, {:div, {:money, :EUR, 20}, {:unit, "hour"}}, {:until, "hour", {:time, 17, 0, 0}}}
      },
      %{
        name: :wage_between_times,
        means: "what so much an hour comes to from one time of a day to another",
        slots: [],
        said: %{
          en: ["€20 per hour from 9am to 5pm", "€20/hour from 9am to 5pm"],
          de: ["20 €/Stunde von 9 [Uhr] bis 17 Uhr"],
          fr: ["20 €/heure de 9 h à 17 h"],
          it: ["20 €/ora dalle 9:00 alle 17:00"],
          es: ["20 €/hora de 9:00 a 17:00", "20 €/hora de las 9:00 a las 17:00"],
          ja: ["9時から17時まで時給20ユーロ", "時給20ユーロで9時から17時まで"]
        },
        tree:
          {:at_price, {:sub, {:time, 9, 0, 0}, {:time, 17, 0, 0}},
           {:div, {:money, :EUR, 20}, {:unit, "hour"}}}
      }
    ]
  end
end
