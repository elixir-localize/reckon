defmodule Reckon.Grammar.Refused do
  @moduledoc """
  Lines that have a number in them and no answer.

  A number that is read out of one of these is a wrong answer, so the grammar
  has them as it has what is read.

  """

  @doc false
  def rules do
    [
      %{
        name: :other_functions,
        means: "a function that is not worked out here",
        slots: [],
        said: %{
          en: [
            "cube root of 27",
            "0x1F",
            "2 pi",
            "sine of 30",
            "sin 30",
            "absolute value of -5"
          ],
          de: [
            "Kubikwurzel aus 27",
            "Sinus von 30",
            "Betrag von -5"
          ],
          fr: [
            "racine cubique de 27",
            "sinus de 30",
            "valeur absolue de -5"
          ],
          it: ["radice cubica di 27", "seno di 30", "valore assoluto di -5"],
          es: [
            "raíz cúbica de 27",
            "seno de 30",
            "valor absoluto de -5"
          ],
          ja: ["27の立方根", "sin 30", "-5の絶対値"]
        },
        tree: :refused
      },
      %{
        name: :sums_not_made,
        means: "a number that is to be rounded, halved or written another way",
        slots: [],
        said: %{
          en: [
            "round 3.7",
            "3.7 rounded",
            "half 9",
            "half $9",
            "10 over 2",
            "3 by 4",
            "31 in hex",
            "31 in binary"
          ],
          de: ["runde 3,7", "3,7 gerundet", "Hälfte 9", "10 über 2", "31 in hex"],
          fr: ["arrondir 3,7", "3,7 arrondi", "moitié 9", "3 par 4"],
          it: ["arrotondare 3,7", "3,7 arrotondato", "metà 9"],
          es: ["redondear 3,7", "3,7 redondeado", "mitad 9", "10 sobre 2"],
          ja: ["四捨五入 3.7", "半分 9"]
        },
        tree: :refused
      },
      %{
        name: :days_after_a_stretch,
        means: "days counted from a part of a period, which is no one day",
        slots: [],
        said: %{
          en: [
            "10 days after mid-March",
            "3 days before early June",
            "middle of every month",
            "every Monday until mid-June",
            "every Monday at the end of the month"
          ],
          de: [
            "10 Tage nach Mitte März",
            "Mitte jedes Monats",
            "jeden Montag bis Mitte Juni",
            "jeden Montag am Ende des Monats"
          ],
          fr: [
            "10 jours après mi-mars",
            "chaque lundi jusqu'à mi-juin",
            "chaque lundi à la fin du mois"
          ],
          it: [
            "10 giorni dopo metà marzo",
            "a metà di ogni mese",
            "ogni lunedì fino a metà giugno"
          ],
          es: [
            "10 días después de mediados de marzo",
            "a mediados de cada mes",
            "cada lunes hasta mediados de junio"
          ],
          ja: ["3月中旬の10日後", "毎月初め", "6月中旬まで毎週月曜日"]
        },
        tree: :refused
      },
      %{
        name: :how_many_people,
        means: "a range of how many there may be",
        slots: [],
        said: %{
          en: ["10(-|–)12 people"],
          de: ["10(-|–)12 Personen"],
          fr: ["10(-|–)12 personnes"],
          it: ["10(-|–)12 persone"],
          es: ["10(-|–)12 personas"],
          ja: ["10(-|–)12人"]
        },
        tree: :refused
      },
      %{
        name: :unlike_units,
        means: "a sum or a conversion of two things that are not alike",
        slots: [],
        said: %{
          en: ["3 meters + 2 kilograms", "3 meters in kilograms", "$5 + 3 meters"],
          de: ["3 Meter + 2 Kilogramm", "3 Meter in Kilogramm", "5 € + 3 Meter"],
          fr: ["3 mètres + 2 kilogrammes", "3 mètres en kilogrammes", "5 € + 3 mètres"],
          it: ["3 metri + 2 chilogrammi", "3 metri in chilogrammi", "5 € + 3 metri"],
          es: ["3 metros + 2 kilogramos", "3 metros en kilogramos", "5 € + 3 metros"],
          ja: ["3メートル + 2キログラム", "3メートルをキログラムで", "5ユーロ + 3メートル"]
        },
        tree: :refused
      },
      %{
        name: :by_nothing,
        means: "a division by nought",
        slots: [],
        said: %{
          en: ["1 / 0"],
          de: ["1 / 0"],
          fr: ["1 / 0"],
          it: ["1 / 0"],
          es: ["1 / 0"],
          ja: ["1 / 0"]
        },
        tree: :refused
      },
      %{
        name: :unknown_currency,
        means: "an amount in a currency that is not known",
        slots: [],
        said: %{
          en: ["1 btc in usd"],
          de: ["1 btc in usd"],
          fr: ["1 btc en usd"],
          it: ["1 btc in usd"],
          es: ["1 btc en usd"],
          ja: ["1 btc を usd で"]
        },
        tree: :refused
      },
      %{
        name: :prose,
        means: "words with no sum in them",
        slots: [],
        said: %{
          en: ["buy milk and eggs", "call the dentist", "thinking about the weekend"],
          de: ["Milch und Eier kaufen", "den Zahnarzt anrufen"],
          fr: ["acheter du lait et des œufs", "appeler le dentiste"],
          it: ["comprare latte e uova", "chiamare il dentista"],
          es: ["comprar leche y huevos", "llamar al dentista"],
          ja: ["牛乳と卵を買う", "歯医者に電話する"]
        },
        tree: :refused
      },
      %{
        name: :days_of_work,
        means: "hours as days of work, whose length nobody has said",
        slots: [],
        said: %{
          en: ["500 hours in (work|business|working) days"],
          de: ["500 Stunden in Arbeitstagen"],
          fr: ["500 heures en jours ouvrés"],
          it: ["500 ore in giorni lavorativi"],
          es: ["500 horas en días laborables"],
          ja: ["500時間を営業日で"]
        },
        tree: :refused
      },
      %{
        name: :unknown_unit,
        means: "a unit that is not of one size, or whose size is not known",
        slots: [],
        said: %{
          en: {:not_said, "has no such unit in common use"},
          de: {:not_said, "has no such unit in common use"},
          fr: ["8 CV en kW"],
          it: {:not_said, "has no such unit in common use"},
          es: {:not_said, "has no such unit in common use"},
          ja: ["6畳を平方メートルで", "3尺をメートルで", "10里をkmで"]
        },
        tree: :refused
      },
      %{
        name: :days_in_years,
        means: "days as years, which are not all of one length",
        slots: [],
        said: %{
          en: ["100 days in years", "2 years in days"],
          de: ["100 Tage in Jahren"],
          fr: ["100 jours en années"],
          it: ["100 giorni in anni"],
          es: ["100 días en años"],
          ja: ["100日を年で"]
        },
        tree: :refused
      },
      %{
        name: :place_of_many_clocks,
        means: "the time in a place with several",
        slots: [],
        said: %{
          en: ["time in Texas"],
          de: ["Uhrzeit in Texas"],
          fr: ["heure au Texas"],
          it: ["ora in Texas"],
          es: ["hora en Texas"],
          ja: ["テキサスの時刻"]
        },
        tree: :refused
      },
      %{
        name: :how_often,
        means: "how often something is done, with no day it is done on",
        slots: [],
        said: %{
          en: ["twice a week"],
          de: ["zweimal pro Woche"],
          fr: {:not_said, "as a rate, `deux fois par semaine`"},
          it: {:not_said, "as a rate, `due volte a settimana`"},
          es: {:not_said, "as a rate, `dos veces por semana`"},
          ja: ["週に2回"]
        },
        tree: :refused
      },
      %{
        name: :numbers_apart,
        means: "two numbers with a word for how far one goes",
        slots: [],
        said: %{
          en: ["9 (to|till|until) 5"],
          de: ["9 bis 5"],
          fr: ["9 jusqu'à 5"],
          it: ["9 fino a 5"],
          es: ["9 hasta 5"],
          ja: ["9から5まで"]
        },
        tree: :refused
      },
      %{
        name: :times_in_each,
        means: "how often something is done in each length of time",
        slots: [],
        said: %{
          en: ["every (week|day) (3 times|twice)", "(3 times|twice) every Monday"],
          de: ["jede Woche 3 Mal", "(3 Mal|dreimal) jeden Montag"],
          fr: ["chaque semaine 3 fois", "3 fois chaque lundi"],
          it: ["ogni settimana 3 volte", "3 volte ogni lunedì"],
          es: ["cada semana 3 veces", "3 veces cada lunes"],
          ja: ["毎週3回"]
        },
        tree: :refused
      },
      %{
        name: :times_in_each_hour,
        means: "how often something is done in each hour",
        slots: [],
        said: %{
          en: ["every hour (3 times|twice)"],
          de: ["jede Stunde 3 Mal"],
          fr: ["chaque heure 3 fois"],
          it: ["ogni ora 3 volte"],
          es: ["cada hora 3 veces"],
          ja: ["毎時3回"]
        },
        tree: :refused
      },
      %{
        name: :hours_of_some_days,
        means: "what comes round within a day, on some days alone",
        slots: [],
        said: %{
          en: ["every hour on Monday", "every 2 hours except Sunday"],
          de: ["jede Stunde am Montag"],
          fr: ["toutes les heures le lundi"],
          it: ["ogni ora il lunedì"],
          es: ["cada hora el lunes"],
          ja: ["月曜日に1時間ごと"]
        },
        tree: :refused
      },
      %{
        name: :days_with_one_end,
        means: "days that come round until, before or after a time, with no other end",
        slots: [],
        said: %{
          en: ["every Monday (until|before|after) 6pm"],
          de: ["jeden Montag (bis|vor|nach) 18 Uhr"],
          fr: ["chaque lundi (jusqu'à|avant|après) 18h"],
          it: ["ogni lunedì fino alle 18:00", "ogni lunedì (prima delle|dopo le) 18:00"],
          es: ["cada lunes hasta las 18:00", "cada lunes (antes|después) de las 18:00"],
          ja: ["毎週月曜日18時(まで|前|以降)"]
        },
        tree: :refused
      },
      %{
        name: :several_places_left_out,
        means: "so many of the first of a repeat left out, which names no place",
        slots: [],
        said: %{
          en: ["every Monday except the first (two|2)"],
          de: ["jeden Montag außer den ersten zwei"],
          fr: ["chaque lundi sauf les deux premiers"],
          it: ["ogni lunedì tranne i primi due"],
          es: ["cada lunes excepto los dos primeros"],
          ja: ["最初の2回を除く毎週月曜日"]
        },
        tree: :refused
      },
      %{
        name: :length_beside_repeat,
        means: "a length of time that no word ties to a repeat",
        slots: [],
        said: %{
          en: ["every Monday 3 weeks"],
          de: ["jeden Montag 3 Wochen"],
          fr: ["chaque lundi 3 semaines"],
          it: ["ogni lunedì 3 settimane"],
          es: ["cada lunes 3 semanas"],
          ja: {:not_said, "a length says 間, as in the rule weekday_for_length"}
        },
        tree: :refused
      },
      %{
        name: :time_by_time,
        means: "one length of time by another",
        slots: [],
        said: %{
          en: ["5 days * 8 hours"],
          de: ["5 Tage * 8 Stunden"],
          fr: ["5 jours * 8 heures"],
          it: ["5 giorni * 8 ore"],
          es: ["5 días * 8 horas"],
          ja: ["5日 * 8時間"]
        },
        tree: :refused
      },
      %{
        name: :days_left_told,
        means: "so many days left, which says how many and asks nothing",
        slots: [],
        said: %{
          en: ["5 days left until June"],
          de: ["noch 5 Tage bis Juni", "5 Tage übrig bis Juni"],
          fr: ["5 jours restants avant juin", "il reste 5 jours avant juin"],
          it: ["restano 5 giorni a giugno"],
          es: ["quedan 5 días hasta junio"],
          ja: ["6月まであと5日"]
        },
        tree: :refused
      },
      %{
        name: :age_by_year,
        means: "the age of someone whose year of birth is all that is known",
        slots: [],
        said: %{
          en: ["how old is someone born in 1980"],
          de: ["wie alt ist jemand geboren 1980"],
          fr: ["quel âge a quelqu'un né en 1980"],
          it: ["quanti anni ha chi è nato nel 1980"],
          es: ["qué edad tiene alguien nacido en 1980"],
          ja: ["1980年生まれは何歳"]
        },
        tree: :refused
      },
      %{
        name: :other_bases,
        means: "a number of another base",
        slots: [],
        said: %{
          en: ["0xff", "0x10", "0b101"],
          de: ["0xff"],
          fr: ["0xff"],
          it: ["0xff"],
          es: ["0xff"],
          ja: ["0xff"]
        },
        tree: :refused
      },
      %{
        name: :telephone_number,
        means: "a telephone number",
        slots: [],
        said: %{
          en: ["phone 555-123-4567", "call 555-1234", "555-123-4567"],
          de: ["Tel. 030-1234567"],
          fr: ["01 23 45 67 89"],
          it: ["06 123 456 78"],
          es: ["912 345 678"],
          ja: ["電話03-1234-5678", "090-1234-5678"]
        },
        tree: :refused
      },
      %{
        name: :dotted_range,
        means: "two numbers with points between them",
        slots: [],
        said: %{
          en: ["1..5"],
          de: ["1..5"],
          fr: ["1..5"],
          it: ["1..5"],
          es: ["1..5"],
          ja: ["1..5"]
        },
        tree: :refused
      },
      %{
        name: :last_weekdays,
        means: "so many of a weekday that are over",
        slots: [],
        said: %{
          en: ["[the ]last 3 Mondays"],
          de: ["die letzten 3 Montage"],
          fr: ["les 3 derniers lundis"],
          it: ["gli ultimi 3 lunedì"],
          es: ["los últimos 3 lunes"],
          ja: ["過去3回の月曜日"]
        },
        tree: :refused
      },
      %{
        name: :bare_plus_minus,
        means: "a margin of nothing",
        slots: [],
        said: %{
          en: ["plus minus 5"],
          de: ["plus minus 5"],
          fr: ["plus moins 5"],
          it: ["più meno 5"],
          es: ["más menos 5"],
          ja: {:not_said, "written as a sign, `±5`"}
        },
        tree: :refused
      },
      %{
        name: :two_counts,
        means: "two counts with only words between them",
        slots: [],
        said: %{
          en: ["5 apples 3 pears", "buy 2 get 1 free", "2 adults 3 kids"],
          de: ["5 Äpfel 3 Birnen", "2 Erwachsene 3 Kinder"],
          fr: ["5 pommes 3 poires", "2 adultes 3 enfants"],
          it: ["5 mele 3 pere", "2 adulti 3 bambini"],
          es: ["5 manzanas 3 peras", "2 adultos 3 niños"],
          ja: ["りんご5個みかん3個"]
        },
        tree: :refused
      },
      %{
        name: :reference_number,
        means: "a number that is a name",
        slots: [],
        said: %{
          en: ["invoice 2027-001", "WD-40", "gate B12"],
          de: ["Rechnung 2027-001", "WD-40"],
          fr: ["facture 2027-001", "WD-40"],
          it: ["fattura 2027-001", "WD-40"],
          es: ["factura 2027-001", "WD-40"],
          ja: ["請求書2027-001", "WD-40"]
        },
        tree: :refused
      },
      %{
        name: :short_decade,
        means: "ten years by their first",
        slots: [],
        said: %{
          en: ["the 80s"],
          de: {:not_said, "read as eighty, `die 80er`"},
          fr: {:not_said, "read as eighty, `les années 80`"},
          it: ["gli anni 80"],
          es: ["los años 80"],
          ja: {:not_said, "read as eighty, `80年代`"}
        },
        tree: :refused
      },
      %{
        name: :range_of_prices,
        means: "from one price to another",
        slots: [],
        said: %{
          en: ["10 to €20", "€10-20"],
          de: ["10 bis 20 €", "10-20 €"],
          fr: ["10 à 20 €", "10-20 €"],
          it: ["10 a 20 €", "10-20 €"],
          es: ["10 a 20 €", "10-20 €"],
          ja: ["10～20ユーロ"]
        },
        tree: :refused
      },
      %{
        name: :sum_after_a_repeat,
        means: "a sum done to a repeat",
        slots: [],
        said: %{
          en: ["every Monday * 2", "every day + 10%"],
          de: ["jeden Montag * 2"],
          fr: ["chaque lundi * 2"],
          it: ["ogni lunedì * 2"],
          es: ["cada lunes * 2"],
          ja: ["毎週月曜日×2"]
        },
        tree: :refused
      },
      %{
        name: :sum_after_interest,
        means: "more than a question about interest asks",
        slots: [],
        said: %{
          en: ["interest on €1,000 for 3 years at 7% * 2"],
          de: ["Zinsen auf 1.000 € für 3 Jahre bei 7 % * 2"],
          fr: ["intérêts sur 1 000 € pendant 3 ans à 7 % * 2"],
          it: ["interessi su 1.000 € per 3 anni al 7% * 2"],
          es: ["intereses sobre 1.000 € durante 3 años al 7 % * 2"],
          ja: {:not_said, "asked in words that end the line"}
        },
        tree: :refused
      },
      %{
        name: :sum_after_workdays,
        means: "a sum done to a count of working days",
        slots: [],
        said: %{
          en: ["how many workdays from June 1, 2027 to June 5, 2027 * 2"],
          de: ["wie viele Arbeitstage vom 1. Juni 2027 bis 5. Juni 2027 * 2"],
          fr: ["combien de jours ouvrables du 1er juin 2027 au 5 juin 2027 * 2"],
          it: ["quanti giorni lavorativi dal 1 giugno 2027 al 5 giugno 2027 * 2"],
          es: ["cuántos días laborables del 1 de junio de 2027 al 5 de junio de 2027 * 2"],
          ja: {:not_said, "asked in words that end the line"}
        },
        tree: :refused
      },
      %{
        name: :converted_to_so_many,
        means: "a value converted to a number of a unit",
        slots: [],
        said: %{
          en: ["3 hours in 10 weeks", "5 km in 3 miles"],
          de: {:not_said, "has other words for it"},
          fr: {:not_said, "has other words for it"},
          it: {:not_said, "has other words for it"},
          es: {:not_said, "has other words for it"},
          ja: ["3時間を10週間に"]
        },
        tree: :refused
      },
      %{
        name: :tax_in_the_price,
        means: "a price with a tax to be taken out of it, in words that say only which",
        slots: [],
        said: %{
          en: {:not_said, "states it with `including`"},
          de: {:not_said, "states it with `inklusive`"},
          fr: {:not_said, "states it with `dont`"},
          it: {:not_said, "states it with `inclusa`"},
          es: {:not_said, "states it with `incluido`"},
          ja: ["1100円の10%税抜き", "1000円の税込み10%"]
        },
        tree: :refused
      },
      %{
        name: :thing_that_divides,
        means: "a price for each of something with another sum after it",
        slots: [],
        said: %{
          en: [
            "€10 per ticket + €2 fee",
            "€10 for a taxi and 3 coffees",
            "€80 less a voucher of €15"
          ],
          de: ["10 € pro Karte + 2 € Gebühr"],
          fr: ["10 € par billet + 2 € de frais"],
          it: ["10 € per biglietto + 2 €"],
          es: ["10 € por entrada + 2 €"],
          ja: ["10ユーロ/枚 + 2ユーロ"]
        },
        tree: :refused
      },
      %{
        name: :amount_on_some_days,
        means: "an amount on days that repeat, which a list of dates would leave out",
        slots: [],
        said: %{
          en: [
            "€50 every Monday",
            "rent €800 on the 1st of every month",
            "€30 every 2 weeks",
            "5 km every Monday"
          ],
          de: ["50 € jeden Montag", "30 € alle 2 Wochen"],
          fr: ["50 € chaque lundi", "30 € toutes les 2 semaines"],
          it: ["50 € ogni lunedì", "30 € ogni 2 settimane"],
          es: ["50 € cada lunes", "30 € cada 2 semanas"],
          ja: ["毎週月曜日50ユーロ", "50ユーロ毎週月曜日"]
        },
        tree: :refused
      },
      %{
        name: :money_in_a_measure,
        means: "an amount of money converted to what is no money",
        slots: [],
        said: %{
          en: ["how much is €20 in km", "€20 in kg"],
          de: ["wie viel sind 20 € in km"],
          fr: ["combien font 20 € en km"],
          it: ["quanto sono 20 € in km"],
          es: ["cuánto son 20 € en km"],
          ja: ["20ユーロをkmで"]
        },
        tree: :refused
      },
      %{
        name: :ratio,
        means: "a ratio, which is no time",
        slots: [],
        said: %{
          en: ["(3:1|16:9)"],
          de: ["(3:1|16:9)"],
          fr: ["(3:1|16:9)"],
          it: ["(3:1|16:9)"],
          es: ["(3:1|16:9)"],
          ja: ["(3:1|16:9)"]
        },
        tree: :refused
      },
      %{
        name: :percentage_rewritten,
        means: "a percentage to be written another way",
        slots: [],
        said: %{
          en: ["15% as a (decimal|fraction)"],
          de: ["15 % als (Dezimalzahl|Bruch)"],
          fr: ["15 % en (décimal|fraction)"],
          it: ["15% (in decimale|come frazione)"],
          es: ["15 % (en decimal|como fracción)"],
          ja: ["15%を(小数で|分数で)"]
        },
        tree: :refused
      },
      %{
        name: :part_of_a_month,
        means: "a part of a month that no value here is",
        slots: [],
        said: %{
          en: ["the (first|second) half of June", "the first third of June"],
          de: ["erste Hälfte Juni"],
          fr: ["(première moitié|première quinzaine) de juin"],
          it: ["prima metà di giugno"],
          es: ["primera (mitad|quincena) de junio"],
          ja: ["6月(前半|後半)"]
        },
        tree: :refused
      },
      %{
        name: :unclear_product,
        means: "a product with no sign after a division or a power, which may be of either",
        slots: [],
        said: %{
          en: ["6/2\\(1 + 2\\)", "2^3\\(4 + 5\\)"],
          de: ["6/2\\(1 + 2\\)", "2^3\\(4 + 5\\)"],
          fr: ["6/2\\(1 + 2\\)", "2^3\\(4 + 5\\)"],
          it: ["6/2\\(1 + 2\\)", "2^3\\(4 + 5\\)"],
          es: ["6/2\\(1 + 2\\)", "2^3\\(4 + 5\\)"],
          ja: ["6/2\\(1 + 2\\)", "2^3\\(4 + 5\\)"]
        },
        tree: :refused
      },
      %{
        name: :factorial_of_no_number,
        means: "a factorial or a remainder of what is no whole number",
        slots: [],
        said: %{
          en: ["2.5!", "70!", "10 km mod 3", "factorial of 5 km"],
          de: ["2,5!", "70!", "10 km mod 3"],
          fr: ["2,5!", "70!", "10 km mod 3"],
          it: ["2,5!", "70!", "10 km mod 3"],
          es: ["2,5!", "70!", "10 km mod 3"],
          ja: ["2.5!", "70!", "10km mod 3"]
        },
        tree: :refused
      },
      %{
        name: :exclaimed_number,
        means: "a number that ends a sentence and an exclamation",
        slots: [],
        said: %{
          en: ["dinner for 3!"],
          de: ["Abendessen für 3!"],
          fr: ["dîner pour 3!"],
          it: ["cena per 3!"],
          es: ["cena para 3!"],
          ja: {:not_said, "the mark ends the sentence, and is no part of the number"}
        },
        tree: :refused
      },
      %{
        name: :prices_not_added,
        means: "two amounts that are no parts of one sum",
        slots: [],
        said: %{
          en: [
            "was €100, now €80",
            "salary €3000, rent €1200",
            "€5 or €10",
            "between €5 and €10",
            "€5 and €10 each",
            "€100, deposit €20"
          ],
          de: [
            "war 100 €, jetzt 80 €",
            "Gehalt 3000 €, Miete 1200 €",
            "5 € oder 10 €",
            "zwischen 5 € und 10 €"
          ],
          fr: [
            "était 100 €, maintenant 80 €",
            "salaire 3000 €, loyer 1200 €",
            "5 € ou 10 €",
            "entre 5 € et 10 €"
          ],
          it: [
            "era 100 €, adesso 80 €",
            "stipendio 3000 €, affitto 1200 €",
            "5 € o 10 €",
            "tra 5 € e 10 €"
          ],
          es: [
            "era 100 €, ahora 80 €",
            "salario 3000 €, alquiler 1200 €",
            "5 € o 10 €",
            "entre 5 € y 10 €"
          ],
          ja: ["前100ユーロ、今80ユーロ", "給料3000ユーロ、家賃1200ユーロ", "5ユーロまたは10ユーロ"]
        },
        tree: :refused
      },
      %{
        name: :rate_between_days,
        means: "a rate from one day to another, whose last day may be paid or not",
        slots: [],
        said: %{
          en: ["€20 per day from June 1 to June 5", "€20 per day from Monday to Friday"],
          de: ["20 € pro Tag vom 1. bis 5. Juni"],
          fr: ["20 € par jour du 1er au 5 juin"],
          it: ["20 € al giorno dal 1 al 5 giugno"],
          es: ["20 € al día del 1 al 5 de junio"],
          ja: ["6月1日から6月5日まで1日20ユーロ"]
        },
        tree: :refused
      },
      %{
        name: :rate_for_part_of_a_month,
        means: "a rate by the month until a day in the middle of one",
        slots: [],
        said: %{
          en: ["€900 per month until June 5"],
          de: ["900 € pro Monat bis 5. Juni"],
          fr: ["900 € par mois jusqu'au 5 juin"],
          it: ["900 € al mese fino al 5 giugno"],
          es: ["900 € al mes hasta el 5 de junio"],
          ja: ["6月5日まで月900ユーロ"]
        },
        tree: :refused
      },
      %{
        name: :several_or_times,
        means: "a price for so many, or so many times a price",
        slots: [],
        said: %{
          en: {:not_said, "said the way that a product is in Spanish alone"},
          de: {:not_said, "said the way that a product is in Spanish alone"},
          fr: {:not_said, "said the way that a product is in Spanish alone"},
          it: ["12 per 5 €"],
          es: ["12 por 5 €"],
          ja: {:not_said, "said the way that a product is in Spanish alone"}
        },
        tree: :refused
      },
      %{
        name: :price_with_tax_in_it,
        means: "a price that has its tax in it already",
        slots: [],
        said: %{
          en: ["€120 incl. 20% VAT"],
          de: ["120 € inkl. 20 % MwSt"],
          fr: ["120 € TVA 20 % incluse"],
          it: ["120 € IVA 22% inclusa"],
          es: ["120 € IVA 21 % incluido"],
          ja: ["消費税10%込みで1100円"]
        },
        tree: :refused
      }
    ]
  end
end
