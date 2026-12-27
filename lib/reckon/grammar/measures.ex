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
          Map.new([:en, :de, :fr, :es, :ja], fn locale ->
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
          es: ["(2|dos) horas y cuarto"],
          ja: ["2.25時間"]
        },
        tree: {:quantity, 2.25, "hour"}
      }
    ]
  end
end
