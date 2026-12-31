defmodule Reckon.Grammar.Measures do
  @moduledoc """
  The rules for units as they are typed, and for speeds, consumption and power.

  """

  @kilometers_an_hour {:div, {:quantity, 60, "kilometer"}, {:unit, "hour"}}

  @doc false
  def rules do
    List.flatten([units(), targets(), speeds(), others()])
  end

  defp units do
    [
      %{
        name: :square_unit,
        means: "an area with its unit in letters and a digit, or abbreviated",
        slots: [],
        said: %{
          en: ["12 (m2|m²|sqm|sq m|m^2)", "12m2"],
          de: ["12 (m2|m²|qm)", "12m2"],
          fr: ["12 (m2|m²)", "12m2"],
          it: ["12 (m2|m²)", "12m2"],
          es: ["12 (m2|m²)", "12m2"],
          ja: ["12(m2|m²|㎡|平米)"]
        },
        tree: {:quantity, 12, "square-meter"}
      },
      %{
        name: :cubic_unit,
        means: "a volume with a cubic unit, in litres",
        slots: [],
        said: %{
          en: ["3 (m3|m³|cu m) in (liters|litres|l)"],
          de: ["3 (m3|m³|cbm) in (Liter|l)"],
          fr: ["3 (m3|m³) en (litres|l)"],
          it: ["3 (m3|m³) in (litri|l)"],
          es: ["3 (m3|m³) en (litros|l)"],
          ja: ["3(m3|m³)をリットルに"]
        },
        tree: {:convert, {:quantity, 3, "cubic-meter"}, {:unit, "liter"}}
      },
      %{
        name: :american_area,
        means: "an area in square feet, abbreviated",
        slots: [],
        said: %{
          en: ["12 (sq ft|sq. ft|ft2|ft²|sqft)"],
          de: ["12 (ft2|ft²)"],
          fr: ["12 (ft2|ft²)"],
          it: ["12 (ft2|ft²)"],
          es: ["12 (ft2|ft²)"],
          ja: ["12(ft2|ft²)"]
        },
        tree: {:quantity, 12, "square-foot"}
      },
      %{
        name: :temperature_letter,
        means: "a temperature with the letter of its scale alone",
        slots: [scale: {:choice, [:fahrenheit, :celsius]}],
        said:
          Map.new([:en, :de, :fr, :es, :it, :ja], fn locale ->
            {locale, [{[scale: :fahrenheit], ["100 F"]}, {[scale: :celsius], ["100 C"]}]}
          end),
        tree: [
          {[scale: :fahrenheit], {:quantity, 100, "fahrenheit"}},
          {[scale: :celsius], {:quantity, 100, "celsius"}}
        ]
      },
      %{
        name: :spoons,
        means: "tablespoons in millilitres",
        slots: [],
        said: %{
          en: ["2 (tablespoons|tbsp) in ml"],
          de: ["2 (Esslöffel|EL) in ml"],
          fr: ["2 cuillères à soupe en ml"],
          it: ["2 cucchiai in ml"],
          es: ["2 cucharadas en ml"],
          ja: {:not_said, "of the same spoon, as in the rule japanese_spoons"}
        },
        tree: {:convert, {:quantity, 2, "tablespoon"}, {:unit, "milliliter"}}
      },
      %{
        name: :japanese_spoons,
        means: "Japanese tablespoons, which are said before their number",
        slots: [],
        said: %{
          en: {:not_said, "as in the rule spoons"},
          de: {:not_said, "as in the rule spoons"},
          fr: {:not_said, "as in the rule spoons"},
          it: {:not_said, "as in the rule spoons"},
          es: {:not_said, "as in the rule spoons"},
          ja: ["大さじ2をmlに"]
        },
        tree: {:convert, {:mul, {:unit, "osaji"}, {:number, 2}}, {:unit, "milliliter"}}
      },
      %{
        name: :fluid_ounces,
        means: "fluid ounces, abbreviated",
        slots: [],
        said: %{
          en: ["10 (fl oz|fl. oz|fluid ounces) in ml"],
          de: {:not_said, "where the unit is not used"},
          fr: {:not_said, "where the unit is not used"},
          it: {:not_said, "where the unit is not used"},
          es: {:not_said, "where the unit is not used"},
          ja: {:not_said, "where the unit is not used"}
        },
        tree: {:convert, {:quantity, 10, "fluid-ounce"}, {:unit, "milliliter"}}
      },
      %{
        name: :part_of_a_mile,
        means: "a quarter or a half of a mile",
        slots: [part: {:choice, [:quarter, :half]}],
        said: %{
          en: [
            {[part: :quarter], ["[a] quarter mile in meters"]},
            {[part: :half], ["half a mile in meters"]}
          ],
          de: [
            {[part: :quarter], ["1/4 Meile in Meter"]},
            {[part: :half], ["eine halbe Meile in Meter"]}
          ],
          fr: [
            {[part: :quarter], ["1/4 mile en mètres"]},
            {[part: :half], ["un demi-mile en mètres"]}
          ],
          it: [
            {[part: :quarter], ["1/4 di miglio in metri"]},
            {[part: :half], ["mezzo miglio in metri"]}
          ],
          es: [
            {[part: :quarter], ["1/4 milla en metros"]},
            {[part: :half], ["media milla en metros"]}
          ],
          ja: [
            {[part: :quarter], ["1/4マイルをメートルに"]},
            {[part: :half], ["0.5マイルをメートルに"]}
          ]
        },
        tree: [
          {[part: :quarter], {:convert, {:quantity, 0.25, "mile"}, {:unit, "meter"}}},
          {[part: :half], {:convert, {:quantity, 0.5, "mile"}, {:unit, "meter"}}}
        ]
      }
    ]
  end

  defp targets do
    [
      %{
        name: :two_units_together,
        means: "a quantity in two units, the larger first",
        slots: [kind: {:choice, [:length, :time]}],
        said: %{
          en: [
            {[kind: :length], ["180 cm in (feet and inches|ft and in)"]},
            {[kind: :time], ["2.5 hours in hours and minutes"]}
          ],
          de: [
            {[kind: :length], ["180 cm in Fuß und Zoll"]},
            {[kind: :time], ["2,5 Stunden in Stunden und Minuten"]}
          ],
          fr: [
            {[kind: :length], ["180 cm en pieds et pouces"]},
            {[kind: :time], ["2,5 heures en heures et minutes"]}
          ],
          it: [
            {[kind: :length], ["180 cm in piedi e pollici"]},
            {[kind: :time], ["2,5 ore in ore e minuti"]}
          ],
          es: [
            {[kind: :length], ["180 cm en pies y pulgadas"]},
            {[kind: :time], ["2,5 horas en horas y minutos"]}
          ],
          ja: [
            {[kind: :length], ["180cmをフィートとインチに"]},
            {[kind: :time], ["2.5時間を時間と分に"]}
          ]
        },
        tree: [
          {[kind: :length], {:convert, {:quantity, 180, "centimeter"}, {:unit, "foot-and-inch"}}},
          {[kind: :time], {:convert, {:quantity, 2.5, "hour"}, {:unit, "hour-and-minute"}}}
        ]
      },
      %{
        name: :asked_in_unit,
        means: "a conversion written as an equation or a question",
        slots: [],
        said: %{
          en: [
            "5 km = ? miles",
            "5 km (is|are|equals) how many miles[?]",
            "how many miles (is|are) 5 km[?]",
            "convert 5 km (to|into) miles"
          ],
          de: [
            "5 km = ? Meilen",
            "5 km sind wie viele Meilen[?]",
            "wie viele Meilen sind 5 km[?]",
            "wie viel sind 5 km in Meilen[?]"
          ],
          fr: [
            "5 km = ? miles",
            "5 km font combien de miles[?]",
            "combien de miles font 5 km[?]",
            "convertir 5 km en miles"
          ],
          it: [
            "5 km = ? miglia",
            "5 km sono quante miglia[?]",
            "quante miglia sono 5 km[?]",
            "convertire 5 km in miglia"
          ],
          es: [
            "5 km = ? millas",
            "5 km son cuántas millas[?]",
            "cuántas millas son 5 km[?]",
            "convertir 5 km (a|en) millas"
          ],
          ja: ["5 km = ? マイル", "5kmは何マイル[ですか]", "5kmをマイルに変換"]
        },
        tree: {:convert, {:quantity, 5, "kilometer"}, {:unit, "mile"}}
      }
    ]
  end

  defp speeds do
    [
      %{
        name: :time_at_speed,
        means: "how far a time at a speed goes",
        slots: [],
        said: %{
          en: ["2 hours at 60 km/h"],
          de: ["2 Stunden (bei|mit) 60 km/h"],
          fr: ["2 heures à 60 km/h"],
          it: ["2 ore a 60 km/h"],
          es: ["2 horas a 60 km/h"],
          ja: {:not_said, "with the speed first, as in the rule speed_for_time"}
        },
        tree: {:at_price, {:quantity, 2, "hour"}, @kilometers_an_hour}
      },
      %{
        name: :speed_for_time,
        means: "how far a speed goes in a time",
        slots: [],
        said: %{
          en: ["60 km/h for 2 hours", "60 km/h * 2 hours"],
          de: ["60 km/h für 2 Stunden", "60 km/h * 2 Stunden"],
          fr: ["60 km/h pendant 2 heures", "60 km/h * 2 heures"],
          it: ["60 km/h per 2 ore", "60 km/h * 2 ore"],
          es: ["60 km/h durante 2 horas", "60 km/h * 2 horas"],
          ja: ["時速60キロで2時間", "60 km/h * 2時間"]
        },
        tree: {:mul, @kilometers_an_hour, {:quantity, 2, "hour"}}
      },
      %{
        name: :distance_at_speed,
        means: "how long a distance takes at a speed",
        slots: [],
        said: %{
          en: ["[how long is] 90 km at 60 km/h", "90 kilometers at 60 km/h"],
          de: ["90 km (bei|mit) 60 km/h"],
          fr: ["90 km à 60 km/h"],
          it: ["90 km a 60 km/h"],
          es: ["90 km a 60 km/h"],
          ja: {:not_said, "with the speed first, as in the rule speed_over_distance"}
        },
        tree: {:at_price, {:quantity, 90, "kilometer"}, @kilometers_an_hour}
      },
      %{
        name: :speed_over_distance,
        means: "how long a distance takes, with the speed first",
        slots: [],
        said: %{
          en: {:not_said, "with the distance first, as in the rule distance_at_speed"},
          de: {:not_said, "with the distance first, as in the rule distance_at_speed"},
          fr: {:not_said, "with the distance first, as in the rule distance_at_speed"},
          it: {:not_said, "with the distance first, as in the rule distance_at_speed"},
          es: {:not_said, "with the distance first, as in the rule distance_at_speed"},
          ja: ["時速60キロで90キロ"]
        },
        tree: {:at_price, @kilometers_an_hour, {:quantity, 90, "kilometer"}}
      },
      %{
        name: :distance_in_time,
        means: "the speed that goes a distance in a time",
        slots: [],
        said: %{
          en: ["100 km in 2 hours", "100 km / 2 hours", "100 km per 2 hours"],
          de: ["100 km in 2 Stunden", "100 km / 2 Stunden"],
          fr: ["100 km en 2 heures", "100 km / 2 heures"],
          it: ["100 km in 2 ore", "100 km / 2 ore"],
          es: ["100 km en 2 horas", "100 km / 2 horas"],
          ja: ["100kmを2時間で", "2時間で100km", "100 km / 2時間"]
        },
        tree: {:div, {:quantity, 100, "kilometer"}, {:quantity, 2, "hour"}}
      }
    ]
  end

  defp others do
    [
      %{
        name: :fuel_by_the_gallon,
        means: "the fuel for a distance, at so many miles to the gallon",
        slots: [],
        said: %{
          en: ["90 miles at 30 (mpg|miles per gallon)"],
          de: {:not_said, "in litres, for each hundred kilometres"},
          fr: {:not_said, "in litres, for each hundred kilometres"},
          it: {:not_said, "in litres, for each hundred kilometres"},
          es: {:not_said, "in litres, for each hundred kilometres"},
          ja: {:not_said, "in litres, for each hundred kilometres"}
        },
        tree: {:at_price, {:quantity, 90, "mile"}, {:quantity, 30, "mile-per-gallon"}}
      },
      %{
        name: :energy,
        means: "the energy that a power uses in a time",
        slots: [],
        said: %{
          en: ["100 W for 5 hours in kWh", "100 watts * 5 hours in kWh"],
          de: ["100 W für 5 Stunden in kWh", "100 Watt * 5 Stunden in kWh"],
          fr: ["100 W pendant 5 heures en kWh"],
          it: ["100 W per 5 ore in kWh"],
          es: ["100 W durante 5 horas en kWh"],
          ja: {:not_said, "without the conversion, `100Wで5時間`"}
        },
        tree:
          {:convert, {:mul, {:quantity, 100, "watt"}, {:quantity, 5, "hour"}},
           {:unit, "kilowatt-hour"}}
      },
      %{
        name: :fuel_for_a_distance,
        means: "what a distance uses, at so much for each hundred kilometers",
        slots: [],
        said: %{
          en: ["400 km at 7 l/100 km", "400 km at 7 liters per 100 km"],
          de: ["400 km bei 7 (l/100 km|Liter pro 100 km)"],
          fr: ["400 km à 7 l/100 km"],
          it: ["400 km a 7 l/100 km"],
          es: ["400 km a 7 l/100 km"],
          ja: {:not_said, "puts what is used in the middle of a sentence"}
        },
        tree:
          {:at_price, {:quantity, 400, "kilometer"},
           {:div, {:quantity, 7, "liter"}, {:quantity, 100, "kilometer"}}}
      },
      %{
        name: :fuel_for_each_hundred,
        means: "what is used for each kilometer, for each hundred",
        slots: [],
        said: %{
          en: ["0.07 l/km (in|to) l/100 km"],
          de: ["0,07 l/km in l/100 km"],
          fr: ["0,07 l/km en l/100 km"],
          it: ["0,07 l/km in l/100 km"],
          es: ["0,07 l/km en l/100 km"],
          ja: ["0.07 l/km を l/100 km で"]
        },
        tree:
          {:convert, {:div, {:quantity, 0.07, "liter"}, {:unit, "kilometer"}},
           {:unit, "liter-per-100-kilometer"}}
      },
      %{
        name: :hours_and_a_quarter,
        means: "hours and a quarter of one",
        slots: [],
        said: %{
          en: ["2 and a quarter hours"],
          de: ["2,25 Stunden"],
          fr: ["2,25 heures"],
          it: ["(2|due) ore e un quarto"],
          es: ["(2|dos) horas y cuarto"],
          ja: ["2.25時間"]
        },
        tree: {:quantity, 2.25, "hour"}
      },
      %{
        name: :quarter_of_an_hour,
        means: "a quarter of an hour",
        slots: [],
        said: %{
          en: ["[a] quarter of an hour"],
          de: ["[eine] Viertelstunde"],
          fr: ["[un] quart d'heure"],
          it: ["[un] quarto d'ora"],
          es: ["[un] cuarto de hora"],
          ja: {:not_said, "said in minutes, `15分`"}
        },
        tree: {:quantity, 15, "minute"}
      },
      %{
        name: :three_quarters_of_an_hour,
        means: "three quarters of an hour",
        slots: [],
        said: %{
          en: ["three quarters of an hour"],
          de: ["[eine] Dreiviertelstunde", "drei viertel Stunden"],
          fr: ["trois quarts d'heure"],
          it: ["tre quarti d'ora"],
          es: ["tres cuartos de hora"],
          ja: {:not_said, "said in minutes, `45分`"}
        },
        tree: {:quantity, 45, "minute"}
      },
      %{
        name: :hour_and_a_half,
        means: "an hour and a half with no article",
        slots: [],
        said: %{
          en: ["an hour and a half"],
          de: ["anderthalb Stunden", "eineinhalb Stunden"],
          fr: ["une heure et demie"],
          it: ["un'ora e mezza"],
          es: ["[una] hora y media"],
          ja: ["1時間半"]
        },
        tree: {:quantity, 1.5, "hour"}
      },
      %{
        name: :time_for_each,
        means: "how long each of several things takes",
        slots: [],
        said: %{
          en: ["100 pages at 2 min (per page|each)"],
          de: ["100 Seiten zu 2 min pro Seite"],
          fr: ["100 pages à 2 min par page"],
          it: ["100 pagine a 2 min per pagina"],
          es: ["100 páginas a 2 min (por|cada) página"],
          ja: ["100ページを1ページ2分で"]
        },
        tree: {:at_price, {:number, 100}, {:quantity, 2, "minute"}}
      },
      %{
        name: :weight_for_each,
        means: "how much each of several things weighs",
        slots: [],
        said: %{
          en: ["5 boxes at 3 kg (per box|each)"],
          de: ["5 Kisten zu 3 kg pro Kiste"],
          fr: ["5 boîtes à 3 kg par boîte"],
          it: ["5 scatole a 3 kg per scatola"],
          es: ["5 cajas a 3 kg por caja"],
          ja: ["5箱を1箱3 kgで"]
        },
        tree: {:at_price, {:number, 5}, {:quantity, 3, "kilogram"}}
      },
      %{
        name: :time_and_a_count,
        means: "how long one thing takes, and how many there are",
        slots: [],
        said: %{
          en: {:not_said, "said with a word for each"},
          de: {:not_said, "said with a word for each"},
          fr: {:not_said, "said with a word for each"},
          it: {:not_said, "said with a word for each"},
          es: {:not_said, "said with a word for each"},
          ja: ["1ページ2分で100ページ"]
        },
        tree: {:mul, {:quantity, 2, "minute"}, {:number, 100}}
      },
      %{
        name: :pace,
        means: "minutes and seconds for each kilometre",
        slots: [],
        said: %{
          en: ["[pace] 5:30 per km", "5:30/km"],
          de: ["5:30 pro km", "5:30/km"],
          fr: ["5:30 par km", "5:30/km"],
          it: ["5:30 per km", "5:30/km"],
          es: ["5:30 por km", "5:30/km"],
          ja: ["5:30/km"]
        },
        tree: {:div, {:quantity, 5.5, "minute"}, {:unit, "kilometer"}}
      },
      %{
        name: :distance_at_pace,
        means: "how long a distance takes at a pace",
        slots: [],
        said: %{
          en: ["10 km at 5:30 per km", "10 km at 5:30/km"],
          de: ["10 km bei 5:30 pro km"],
          fr: ["10 km à 5:30 par km"],
          it: ["10 km a 5:30 per km"],
          es: ["10 km a 5:30 por km"],
          ja: ["10km @ 5:30/km"]
        },
        tree:
          {:at_price, {:quantity, 10, "kilometer"},
           {:div, {:quantity, 5.5, "minute"}, {:unit, "kilometer"}}}
      },
      %{
        name: :hyphenated_length,
        means: "a length of time written as one word with what it is of",
        slots: [],
        said: %{
          en: ["12-hour shift at €20/hour"],
          de: ["12-Stunden-Schicht zu 20 €/Stunde"],
          fr: ["poste de 12 heures à 20 €/heure"],
          it: ["turno di 12 ore a 20 €/ora"],
          es: ["turno de 12 horas a 20 €/hora"],
          ja: {:not_said, "said with what is paid for an hour first, `時給20ユーロで12時間`"}
        },
        tree: {:at_price, {:quantity, 12, "hour"}, {:div, {:money, :EUR, 20}, {:unit, "hour"}}}
      },
      %{
        name: :clock_lengths_added,
        means:
          "two lengths written as a clock has them, which are no times where one is added to the other",
        slots: [],
        said: %{
          en: ["1:30 + 0:45"],
          de: ["1:30 + 0:45"],
          fr: ["1:30 + 0:45"],
          it: ["1:30 + 0:45"],
          es: ["1:30 + 0:45"],
          ja: ["1:30 + 0:45"]
        },
        tree: {:add, {:quantity, 1.5, "hour"}, {:quantity, 0.75, "hour"}}
      },
      %{
        name: :clock_length_converted,
        means: "a length written as a clock has it, in minutes",
        slots: [],
        said: %{
          en: ["2:30 (in|to) minutes"],
          de: ["2:30 in Minuten"],
          fr: ["2:30 en minutes"],
          it: ["2:30 in minuti"],
          es: ["2:30 en minutos"],
          ja: ["2:30は何分"]
        },
        tree: {:convert, {:quantity, 2.5, "hour"}, {:unit, "minute"}}
      },
      %{
        name: :clock_length_multiplied,
        means: "a length written as a clock has it, so many times",
        slots: [],
        said: %{
          en: ["1:30 * 2", "1:30 x 2"],
          de: ["1:30 * 2", "1:30 x 2"],
          fr: ["1:30 * 2", "1:30 x 2"],
          it: ["1:30 * 2", "1:30 x 2"],
          es: ["1:30 * 2", "1:30 x 2"],
          ja: ["1:30 * 2", "1:30 x 2"]
        },
        tree: {:mul, {:quantity, 1.5, "hour"}, {:number, 2}}
      },
      %{
        name: :degrees_asked,
        means: "what a temperature is on another scale",
        slots: [],
        said: %{
          en: ["25 °C in °F"],
          de: ["25 °C in °F"],
          fr: ["25 °C en °F"],
          it: ["25 °C in °F"],
          es: ["25 °C en °F"],
          ja: ["25度は華氏何度[ですか]"]
        },
        tree: {:convert, {:quantity, 25, "celsius"}, {:unit, "fahrenheit"}}
      },
      %{
        name: :distance_at_speed_said_first,
        means: "how long a distance takes at a speed",
        slots: [],
        said: %{
          en: ["60 km at 80 km/h"],
          de: ["60 km bei 80 km/h"],
          fr: ["60 km à 80 km/h"],
          it: ["60 km a 80 km/h"],
          es: ["60 km a 80 km/h"],
          ja: ["60kmを時速80km[で]"]
        },
        tree:
          {:at_price, {:quantity, 60, "kilometer"},
           {:div, {:quantity, 80, "kilometer"}, {:unit, "hour"}}}
      },
      %{
        name: :speed_until,
        means: "how far something goes by a time of day",
        slots: [],
        said: %{
          en: ["60 km/h until 5pm"],
          de: ["60 km/h bis 17 Uhr"],
          fr: ["60 km/h jusqu'à 17 h"],
          it: ["60 km/h fino alle 17:00"],
          es: ["60 km/h hasta las 17:00"],
          ja: ["17時まで時速60km"]
        },
        tree:
          {:mul, {:div, {:quantity, 60, "kilometer"}, {:unit, "hour"}},
           {:until, "hour", {:time, 17, 0, 0}}}
      },
      %{
        name: :speed_between_times,
        means: "how far something goes from one time of a day to another",
        slots: [],
        said: %{
          en: ["60 km/h from 9am to 5pm"],
          de: ["60 km/h von 9 Uhr bis 17 Uhr"],
          fr: ["60 km/h de 9 h à 17 h"],
          it: ["60 km/h dalle 9:00 alle 17:00"],
          es: ["60 km/h de 9:00 a 17:00"],
          ja: ["9時から17時まで時速60km"]
        },
        tree:
          {:at_price, {:sub, {:time, 9, 0, 0}, {:time, 17, 0, 0}},
           {:div, {:quantity, 60, "kilometer"}, {:unit, "hour"}}}
      },
      %{
        name: :hours_a_day_until,
        means: "how long so many hours a day come to by a day",
        slots: [],
        said: %{
          en: ["2 hours (a|per) day until June 5"],
          de: ["2 Stunden pro Tag bis 5. Juni"],
          fr: ["2 heures par jour jusqu'au 5 juin"],
          it: ["2 ore al giorno fino al 5 giugno"],
          es: ["2 horas al día hasta el 5 de junio"],
          ja: {:not_said, "`1日2時間` is one day and two hours"}
        },
        tree:
          {:mul, {:div, {:quantity, 2, "hour"}, {:unit, "day"}},
           {:until, "day", {:date, :nearest, 6, 5}}}
      },
      %{
        name: :time_to_transfer,
        means: "how long a transfer takes at a speed in bits",
        slots: [],
        said: %{
          en: ["8 GB / 100 Mbps"],
          de: ["8 GB / 100 Mbps"],
          fr: ["8 Go / 100 Mbps"],
          it: ["8 GB / 100 Mbps"],
          es: ["8 GB / 100 Mbps"],
          ja: ["8GB / 100Mbps"]
        },
        tree: {:div, {:quantity, 8, "gigabyte"}, {:quantity, 100, "megabit-per-second"}}
      },
      %{
        name: :bytes_in_small_letters,
        means: "a size of data in another unit, whose letters are small",
        slots: [],
        said: %{
          en: ["500 (kB|kb) in (MB|mb)"],
          de: ["500 (kB|kb) in (MB|mb)"],
          fr: ["500 (Ko|ko) en (Mo|mo)"],
          it: ["500 (kB|kb) in (MB|mb)"],
          es: ["500 (kB|kb) en (MB|mb)"],
          ja: ["500(kB|kb)を(MB|mb)で"]
        },
        tree: {:convert, {:quantity, 500, "kilobyte"}, {:unit, "megabyte"}}
      },
      %{
        name: :time_to_transfer_in_bytes,
        means: "how long a transfer takes at a speed in bytes",
        slots: [],
        said: %{
          en: ["8 GB / 100 MBps"],
          de: ["8 GB / 100 MBps"],
          fr: ["8 Go / 100 MBps"],
          it: ["8 GB / 100 MBps"],
          es: ["8 GB / 100 MBps"],
          ja: ["8 GB / 100 MBps"]
        },
        tree: {:div, {:quantity, 8, "gigabyte"}, {:quantity, 100, "megabyte-per-second"}}
      },
      %{
        name: :metric_horsepower,
        means: "the power of an engine in metric horsepower, as kilowatts",
        slots: [],
        said: %{
          en: ["100 PS in kW", "100 metric horsepower in kW"],
          de: ["100 PS in kW", "100 Pferdestärken in kW"],
          fr: ["100 (ch|chevaux) en kW"],
          it: ["100 (CV|cavalli) in kW"],
          es: ["100 (CV|caballos) en kW"],
          ja: ["100PSをkWで", "100馬力をkWで"]
        },
        tree: {:convert, {:quantity, 100, "metric-horsepower"}, {:unit, "kilowatt"}}
      },
      %{
        name: :in_metric_horsepower,
        means: "kilowatts as metric horsepower",
        slots: [],
        said: %{
          en: ["75 kW in PS"],
          de: ["75 kW in PS"],
          fr: ["75 kW en ch"],
          it: ["75 kW in CV"],
          es: ["75 kW en CV"],
          ja: ["75kWをPSで"]
        },
        tree: {:convert, {:quantity, 75, "kilowatt"}, {:unit, "metric-horsepower"}}
      },
      %{
        name: :zentner,
        means: "a German hundredweight, which is 50 kilograms",
        slots: [],
        said: %{
          en: {:not_said, "has the hundredweight, of another size"},
          de: ["3 (Zentner|Ztr.) in kg"],
          fr: {:not_said, "has the quintal, of another size"},
          it: {:not_said, "has the hundredweight, of another size"},
          es: {:not_said, "has the quintal, of another size"},
          ja: {:not_said, "has no such unit"}
        },
        tree: {:convert, {:quantity, 3, "zentner"}, {:unit, "kilogram"}}
      },
      %{
        name: :japanese_volume,
        means: "rice and sake by the Japanese measure",
        slots: [unit: {:choice, [:go, :sho]}],
        said: %{
          en: {:not_said, "has no such unit"},
          de: {:not_said, "has no such unit"},
          fr: {:not_said, "has no such unit"},
          it: {:not_said, "has no such unit"},
          es: {:not_said, "has no such unit"},
          ja: [{[unit: :go], ["2合をmlで"]}, {[unit: :sho], ["2升をmlで"]}]
        },
        tree: [
          {[unit: :go], {:convert, {:quantity, 2, "go-jp"}, {:unit, "milliliter"}}},
          {[unit: :sho], {:convert, {:quantity, 2, "sho-jp"}, {:unit, "milliliter"}}}
        ]
      },
      %{
        name: :japanese_area,
        means: "land by the Japanese measure, as square meters",
        slots: [],
        said: %{
          en: {:not_said, "has no such unit"},
          de: {:not_said, "has no such unit"},
          fr: {:not_said, "has no such unit"},
          it: {:not_said, "has no such unit"},
          es: {:not_said, "has no such unit"},
          ja: ["30坪を(平方メートル|平米)で"]
        },
        tree: {:convert, {:quantity, 30, "tsubo"}, {:unit, "square-meter"}}
      },
      %{
        name: :consumption_in_mpg,
        means: "a consumption in the other way of saying it",
        slots: [],
        said: %{
          en: ["7 l/100 km (in|to) mpg"],
          de: ["7 l/100 km in mpg"],
          fr: ["7 l/100 km en mpg"],
          it: ["7 l/100 km in mpg"],
          es: ["7 l/100 km en mpg"],
          ja: ["7 l/100kmをmpgで"]
        },
        tree:
          {:convert, {:div, {:quantity, 7, "liter"}, {:quantity, 100, "kilometer"}},
           {:unit, "mile-per-gallon"}}
      },
      %{
        name: :mpg_in_consumption,
        means: "miles a gallon in litres for a distance",
        slots: [],
        said: %{
          en: ["30 mpg in l/100 km"],
          de: ["30 mpg in l/100 km"],
          fr: ["30 mpg en l/100 km"],
          it: ["30 mpg in l/100 km"],
          es: ["30 mpg en l/100 km"],
          ja: ["30 mpgをl/100kmで"]
        },
        tree: {:convert, {:quantity, 30, "mile-per-gallon"}, {:unit, "liter-per-100-kilometer"}}
      }
    ]
  end
end
