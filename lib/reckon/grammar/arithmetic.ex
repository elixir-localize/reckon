defmodule Reckon.Grammar.Arithmetic do
  @moduledoc """
  The rules for remainders, factorials, parts of a whole and products with no sign.

  """

  @doc false
  def rules do
    [
      %{
        name: :remainder,
        means: "what is left when one number is divided by another",
        slots: [],
        said: %{
          en: ["10 (mod|modulo) 3", "[the] remainder of 10 (divided by|/|÷) 3"],
          de: ["10 (mod|modulo) 3", "[der] Rest von 10 (geteilt durch|durch|÷) 3"],
          fr: ["10 (mod|modulo) 3", "[le] reste de 10 (divisé par|÷) 3"],
          it: ["10 (mod|modulo) 3", "[il] resto di 10 (diviso|diviso per|÷) 3"],
          es: ["10 (mod|módulo) 3", "[el] resto de 10 (dividido por|entre|÷) 3"],
          ja: ["10 mod 3", "10÷3の余り"]
        },
        tree: {:mod, {:number, 10}, {:number, 3}}
      },
      %{
        name: :remainder_of_a_negative,
        means: "the remainder of a negative number, which has the sign of what it is divided by",
        slots: [],
        said: %{
          en: ["-7 mod 3"],
          de: ["-7 mod 3"],
          fr: ["-7 mod 3"],
          it: ["-7 mod 3"],
          es: ["-7 mod 3"],
          ja: ["-7 mod 3"]
        },
        tree: {:mod, {:number, -7}, {:number, 3}}
      },
      %{
        name: :remainder_in_a_sum,
        means: "a remainder is taken before a sum is made",
        slots: [],
        said: %{
          en: ["20 + 10 mod 3"],
          de: ["20 + 10 mod 3"],
          fr: ["20 + 10 mod 3"],
          it: ["20 + 10 mod 3"],
          es: ["20 + 10 mod 3"],
          ja: ["20 + 10 mod 3"]
        },
        tree: {:add, {:number, 20}, {:mod, {:number, 10}, {:number, 3}}}
      },
      %{
        name: :factorial,
        means: "the product of the numbers up to one",
        slots: [],
        said: %{
          en: ["5!", "5 factorial", "[the] factorial of 5"],
          de: ["5!", "5 Fakultät", "[die] Fakultät von 5"],
          fr: ["5!", "[la] factorielle de 5", "factorielle 5"],
          it: ["5!", "5 fattoriale", "[il] fattoriale di 5"],
          es: ["5!", "5 factorial", "[el] factorial de 5"],
          ja: ["5!", "5の階乗"]
        },
        tree: {:factorial, {:number, 5}}
      },
      %{
        name: :factorials_divided,
        means: "a sum of factorials",
        slots: [],
        said: %{
          en: ["5! / 3!", "5!/3!"],
          de: ["5! / 3!", "5!/3!"],
          fr: ["5! / 3!", "5!/3!"],
          it: ["5! / 3!", "5!/3!"],
          es: ["5! / 3!", "5!/3!"],
          ja: ["5! / 3!", "5!/3!"]
        },
        tree: {:div, {:factorial, {:number, 5}}, {:factorial, {:number, 3}}}
      },
      %{
        name: :factorial_of_a_sum,
        means: "the factorial of what is in brackets",
        slots: [],
        said: %{
          en: ["\\(2 + 1\\)!"],
          de: ["\\(2 + 1\\)!"],
          fr: ["\\(2 + 1\\)!"],
          it: ["\\(2 + 1\\)!"],
          es: ["\\(2 + 1\\)!"],
          ja: ["\\(2 + 1\\)!"]
        },
        tree: {:factorial, {:add, {:number, 2}, {:number, 1}}}
      },
      %{
        name: :factorial_and_power,
        means: "a factorial is worked out before a power, and before a sign",
        slots: [],
        said: %{
          en: ["2^3!"],
          de: ["2^3!"],
          fr: ["2^3!"],
          it: ["2^3!"],
          es: ["2^3!"],
          ja: ["2^3!"]
        },
        tree: {:pow, {:number, 2}, {:factorial, {:number, 3}}}
      },
      %{
        name: :sign_of_factorial,
        means: "the sign is of the factorial",
        slots: [],
        said: %{
          en: ["-3!"],
          de: ["-3!"],
          fr: ["-3!"],
          it: ["-3!"],
          es: ["-3!"],
          ja: ["-3!"]
        },
        tree: {:neg, {:factorial, {:number, 3}}}
      },
      %{
        name: :number_beside_brackets,
        means: "a product whose sign is left out",
        slots: [],
        said: %{
          en: ["2\\(3 + 4\\)", "2 \\(3 + 4\\)"],
          de: ["2\\(3 + 4\\)", "2 \\(3 + 4\\)"],
          fr: ["2\\(3 + 4\\)", "2 \\(3 + 4\\)"],
          it: ["2\\(3 + 4\\)", "2 \\(3 + 4\\)"],
          es: ["2\\(3 + 4\\)", "2 \\(3 + 4\\)"],
          ja: ["2\\(3 + 4\\)", "2（3＋4）"]
        },
        tree: {:mul, {:number, 2}, {:add, {:number, 3}, {:number, 4}}}
      },
      %{
        name: :brackets_beside_brackets,
        means: "two sums in brackets with no sign between",
        slots: [],
        said: %{
          en: ["\\(2 + 3\\)\\(4 + 5\\)", "\\(2 + 3\\) \\(4 + 5\\)"],
          de: ["\\(2 + 3\\)\\(4 + 5\\)", "\\(2 + 3\\) \\(4 + 5\\)"],
          fr: ["\\(2 + 3\\)\\(4 + 5\\)", "\\(2 + 3\\) \\(4 + 5\\)"],
          it: ["\\(2 + 3\\)\\(4 + 5\\)", "\\(2 + 3\\) \\(4 + 5\\)"],
          es: ["\\(2 + 3\\)\\(4 + 5\\)", "\\(2 + 3\\) \\(4 + 5\\)"],
          ja: ["\\(2 + 3\\)\\(4 + 5\\)", "\\(2 + 3\\) \\(4 + 5\\)"]
        },
        tree: {:mul, {:add, {:number, 2}, {:number, 3}}, {:add, {:number, 4}, {:number, 5}}}
      },
      %{
        name: :out_of,
        means: "how large a part one number is of another",
        slots: [],
        said: %{
          en: ["30 (out of|of) 120", "30 out of 120 people", "score 30 out of 120"],
          de: ["30 von 120 [Personen]"],
          fr: ["30 sur 120 [personnes]"],
          it: ["30 su 120 [persone]"],
          es: ["30 de 120 [personas]"],
          ja: ["120(のうち|中)30", "120人(のうち|中)30人"]
        },
        tree: {:what_percent, :percent_of, {:number, 30}, {:number, 120}}
      },
      %{
        name: :money_out_of_money,
        means: "how large a part one amount is of another",
        slots: [],
        said: %{
          en: ["€30 out of €120"],
          de: ["30 € von 120 €"],
          fr: ["30 € sur 120 €"],
          it: ["30 € su 120 €"],
          es: ["30 € de 120 €"],
          ja: ["120ユーロ(のうち|中)30ユーロ"]
        },
        tree: {:what_percent, :percent_of, {:money, :EUR, 30}, {:money, :EUR, 120}}
      },
      %{
        name: :sum_of_numbers_through,
        means: "the sum of the whole numbers from one to another",
        slots: [],
        said: %{
          en: [
            "[the] sum of 1 to 10",
            "sum of the [whole] numbers [from] 1 to 10",
            "sum from 1 to 10"
          ],
          de: ["[die] Summe von 1 bis 10", "Summe der Zahlen von 1 bis 10"],
          fr: ["[la] somme de 1 à 10", "somme des [nombres] entiers de 1 à 10"],
          it: ["[la] somma da 1 a 10", "somma dei numeri [interi] da 1 a 10"],
          es: ["[la] suma de 1 a 10", "suma de los números [enteros] del 1 al 10"],
          ja: ["1から10[まで]の合計"]
        },
        tree: {:aggregate, :sum, {:through, 1, 10}}
      },
      %{
        name: :average_of_numbers_through,
        means: "the average of the whole numbers from one to another",
        slots: [],
        said: %{
          en: ["average of 1 to 10"],
          de: ["Durchschnitt von 1 bis 10"],
          fr: ["moyenne de 1 à 10"],
          it: ["media da 1 a 10"],
          es: ["promedio de 1 a 10"],
          ja: ["1から10[まで]の平均"]
        },
        tree: {:aggregate, :average, {:through, 1, 10}}
      }
    ]
  end
end
