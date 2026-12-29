defmodule Reckon.Grammar.Words do
  @moduledoc """
  What each language calls the things a phrase is about, in the forms its
  grammar puts them in.

  These are the terminals of `Reckon.Grammar`. They are written by hand and read
  neither the CLDR nor `Reckon.Lexicon`, so that a word missing or wrong in
  either is found and not repeated.

  `said/4` gives the ways to write a slot, and `tree/2` its tree. The kinds of
  slot are:

  * `:number` — a number, in digits and in a word where there is one.

  * `:measure` — a pair of a number and a unit that is no length of time.

  * `:conversion` — a quantity and the unit it is to be in, with the forms `from`
    and `to`.

  * `:length` — a pair of a number and a unit of time.

  * `:money` — a pair of a currency and an amount.

  * `:percent` — a percentage.

  * `:unit` and `:period` — a unit of time, alone and as a period.

  * `:month` and `:weekday` — a month from 1 to 12, and a weekday from 1 to 7.

  * `:position` — a place in an order, where the last is -1.

  * `:year` — a year.

  * `:date` — a year or `:nearest`, a month and a day.

  * `:time` — an hour and a minute.

  * `:place` — a city, by its time zone.

  * `:name` — what a sheet calls a value of its own.

  * `:choice` — nothing that is written, but what the rule's phrases differ by.

  """

  @months %{
    en: ~w(January February March April May June July August September October November December),
    de: ~w(Januar Februar März April Mai Juni Juli August September Oktober November Dezember),
    fr: ~w(janvier février mars avril mai juin juillet août septembre octobre novembre décembre),
    es:
      ~w(enero febrero marzo abril mayo junio julio agosto septiembre octubre noviembre diciembre),
    it:
      ~w(gennaio febbraio marzo aprile maggio giugno luglio agosto settembre ottobre novembre dicembre),
    ja: ~w(1月 2月 3月 4月 5月 6月 7月 8月 9月 10月 11月 12月)
  }

  @weekdays %{
    en: ~w(Monday Tuesday Wednesday Thursday Friday Saturday Sunday),
    de: ~w(Montag Dienstag Mittwoch Donnerstag Freitag Samstag Sonntag),
    fr: ~w(lundi mardi mercredi jeudi vendredi samedi dimanche),
    es: ~w(lunes martes miércoles jueves viernes sábado domingo),
    it: ~w(lunedì martedì mercoledì giovedì venerdì sabato domenica),
    ja: ~w(月曜日 火曜日 水曜日 木曜日 金曜日 土曜日 日曜日)
  }

  # One, several, and what German has after `in`, `vor`, `nach` and `seit`.
  @units %{
    en: %{
      minute: {"minute", "minutes"},
      hour: {"hour", "hours"},
      day: {"day", "days"},
      week: {"week", "weeks"},
      month: {"month", "months"},
      year: {"year", "years"}
    },
    de: %{
      minute: {"Minute", "Minuten"},
      hour: {"Stunde", "Stunden"},
      day: {"Tag", "Tage"},
      week: {"Woche", "Wochen"},
      month: {"Monat", "Monate"},
      year: {"Jahr", "Jahre"}
    },
    fr: %{
      minute: {"minute", "minutes"},
      hour: {"heure", "heures"},
      day: {"jour", "jours"},
      week: {"semaine", "semaines"},
      month: {"mois", "mois"},
      year: {"an", "ans"}
    },
    es: %{
      minute: {"minuto", "minutos"},
      hour: {"hora", "horas"},
      day: {"día", "días"},
      week: {"semana", "semanas"},
      month: {"mes", "meses"},
      year: {"año", "años"}
    },
    it: %{
      minute: {"minuto", "minuti"},
      hour: {"ora", "ore"},
      day: {"giorno", "giorni"},
      week: {"settimana", "settimane"},
      month: {"mese", "mesi"},
      year: {"anno", "anni"}
    },
    ja: %{
      minute: {"分", "分"},
      hour: {"時間", "時間"},
      day: {"日", "日"},
      week: {"週間", "週間"},
      month: {"か月", "か月"},
      year: {"年", "年"}
    }
  }

  @dative_plurals %{day: "Tagen", month: "Monaten", year: "Jahren"}

  @numbers %{
    en: %{
      1 => "one",
      2 => "two",
      3 => "three",
      5 => "five",
      10 => "ten",
      12 => "twelve",
      21 => "twenty-one",
      100 => "one hundred",
      250 => "two hundred and fifty",
      1000 => "one thousand"
    },
    de: %{
      2 => "zwei",
      3 => "drei",
      5 => "fünf",
      10 => "zehn",
      12 => "zwölf",
      21 => "einundzwanzig",
      100 => "hundert",
      250 => "zweihundertfünfzig",
      1000 => "tausend"
    },
    fr: %{
      2 => "deux",
      3 => "trois",
      5 => "cinq",
      10 => "dix",
      12 => "douze",
      21 => "vingt et un",
      100 => "cent",
      250 => "deux cent cinquante",
      1000 => "mille"
    },
    es: %{
      2 => "dos",
      3 => "tres",
      5 => "cinco",
      10 => "diez",
      12 => "doce",
      21 => "veintiuno",
      100 => "cien",
      250 => "doscientos cincuenta",
      1000 => "mil"
    },
    it: %{
      2 => "due",
      3 => "tre",
      5 => "cinque",
      10 => "dieci",
      12 => "dodici",
      21 => "ventuno",
      100 => "cento",
      250 => "duecentocinquanta",
      1000 => "mille"
    },
    ja: %{
      1 => "一",
      2 => "二",
      3 => "三",
      5 => "五",
      10 => "十",
      12 => "十二",
      21 => "二十一",
      100 => "百",
      250 => "二百五十",
      1000 => "千"
    }
  }

  # The first to the fifth and the last, as they stand before a feminine noun
  # and a masculine or neuter one.
  @ordinals %{
    en: %{1 => "first", 2 => "second", 3 => "third", 4 => "fourth", 5 => "fifth", -1 => "last"},
    fr: %{
      "f" => %{
        1 => "première",
        2 => "deuxième",
        3 => "troisième",
        4 => "quatrième",
        5 => "cinquième",
        -1 => "dernière"
      },
      "m" => %{
        1 => "premier",
        2 => "deuxième",
        3 => "troisième",
        4 => "quatrième",
        5 => "cinquième",
        -1 => "dernier"
      }
    },
    es: %{
      "f" => %{
        1 => "primera",
        2 => "segunda",
        3 => "tercera",
        4 => "cuarta",
        5 => "quinta",
        -1 => "última"
      },
      "m" => %{
        1 => "primer",
        2 => "segundo",
        3 => "tercer",
        4 => "cuarto",
        5 => "quinto",
        -1 => "último"
      }
    },
    it: %{
      "f" => %{
        1 => "prima",
        2 => "seconda",
        3 => "terza",
        4 => "quarta",
        5 => "quinta",
        -1 => "ultima"
      },
      "m" => %{
        1 => "primo",
        2 => "secondo",
        3 => "terzo",
        4 => "quarto",
        5 => "quinto",
        -1 => "ultimo"
      }
    },
    de: %{1 => "erst", 2 => "zweit", 3 => "dritt", 4 => "viert", 5 => "fünft", -1 => "letzt"},
    ja: %{1 => "第1", 2 => "第2", 3 => "第3", 4 => "第4", 5 => "第5", -1 => "最終"}
  }

  # One, several and the symbol.
  @measures %{
    "meter" => %{
      en: ["meter", "meters", "m"],
      de: ["Meter", "Meter", "m"],
      fr: ["mètre", "mètres", "m"],
      es: ["metro", "metros", "m"],
      it: ["metro", "metri", "m"],
      ja: ["メートル", "メートル", "m"]
    },
    "kilometer" => %{
      en: ["kilometer", "kilometers", "km"],
      de: ["Kilometer", "Kilometer", "km"],
      fr: ["kilomètre", "kilomètres", "km"],
      es: ["kilómetro", "kilómetros", "km"],
      it: ["chilometro", "chilometri", "km"],
      ja: ["キロメートル", "キロメートル", "km"]
    },
    "centimeter" => %{
      en: ["centimeter", "centimeters", "cm"],
      de: ["Zentimeter", "Zentimeter", "cm"],
      fr: ["centimètre", "centimètres", "cm"],
      es: ["centímetro", "centímetros", "cm"],
      it: ["centimetro", "centimetri", "cm"],
      ja: ["センチメートル", "センチメートル", "cm"]
    },
    "mile" => %{
      en: ["mile", "miles", "mi"],
      de: ["Meile", "Meilen", "mi"],
      fr: ["mile", "miles", "mi"],
      es: ["milla", "millas", "mi"],
      it: ["miglio", "miglia", "mi"],
      ja: ["マイル", "マイル", "mi"]
    },
    "foot" => %{
      en: ["foot", "feet", "ft"],
      de: ["Fuß", "Fuß", "ft"],
      fr: ["pied", "pieds", "ft"],
      es: ["pie", "pies", "ft"],
      it: ["piede", "piedi", "ft"],
      ja: ["フィート", "フィート", "ft"]
    },
    "inch" => %{
      en: ["inch", "inches"],
      de: ["Zoll", "Zoll"],
      fr: ["pouce", "pouces"],
      es: ["pulgada", "pulgadas"],
      it: ["pollice", "pollici"],
      ja: ["インチ", "インチ"]
    },
    "kilogram" => %{
      en: ["kilogram", "kilograms", "kg"],
      de: ["Kilogramm", "Kilogramm", "kg"],
      fr: ["kilogramme", "kilogrammes", "kg"],
      es: ["kilogramo", "kilogramos", "kg"],
      it: ["chilogrammo", "chilogrammi", "kg"],
      ja: ["キログラム", "キログラム", "kg"]
    },
    "gram" => %{
      en: ["gram", "grams", "g"],
      de: ["Gramm", "Gramm", "g"],
      fr: ["gramme", "grammes", "g"],
      es: ["gramo", "gramos", "g"],
      it: ["grammo", "grammi", "g"],
      ja: ["グラム", "グラム", "g"]
    },
    "pound" => %{
      en: ["pound", "pounds", "lb"],
      de: ["Pfund", "Pfund", "lb"],
      fr: ["livre", "livres", "lb"],
      es: ["libra", "libras", "lb"],
      it: ["libbra", "libbre", "lb"],
      ja: ["ポンド", "ポンド", "lb"]
    },
    "ounce" => %{
      en: ["ounce", "ounces", "oz"],
      de: ["Unze", "Unzen", "oz"],
      fr: ["once", "onces", "oz"],
      es: ["onza", "onzas", "oz"],
      it: ["oncia", "once", "oz"],
      ja: ["オンス", "オンス", "oz"]
    },
    "liter" => %{
      en: ["liter", "liters", "l"],
      de: ["Liter", "Liter", "l"],
      fr: ["litre", "litres", "l"],
      es: ["litro", "litros", "l"],
      it: ["litro", "litri", "l"],
      ja: ["リットル", "リットル", "l"]
    },
    "milliliter" => %{
      en: ["milliliter", "milliliters", "ml"],
      de: ["Milliliter", "Milliliter", "ml"],
      fr: ["millilitre", "millilitres", "ml"],
      es: ["mililitro", "mililitros", "ml"],
      it: ["millilitro", "millilitri", "ml"],
      ja: ["ミリリットル", "ミリリットル", "ml"]
    },
    "celsius" => %{
      en: ["degree Celsius", "degrees Celsius", "°C"],
      de: ["Grad Celsius", "Grad Celsius", "°C"],
      fr: ["degré Celsius", "degrés Celsius", "°C"],
      es: ["grado Celsius", "grados Celsius", "°C"],
      it: ["grado Celsius", "gradi Celsius", "°C"],
      ja: ["°C", "°C"]
    },
    "fahrenheit" => %{
      en: ["degree Fahrenheit", "degrees Fahrenheit", "°F"],
      de: ["Grad Fahrenheit", "Grad Fahrenheit", "°F"],
      fr: ["degré Fahrenheit", "degrés Fahrenheit", "°F"],
      es: ["grado Fahrenheit", "grados Fahrenheit", "°F"],
      it: ["grado Fahrenheit", "gradi Fahrenheit", "°F"],
      ja: ["°F", "°F"]
    },
    "gigabyte" => %{
      en: ["gigabyte", "gigabytes", "GB"],
      de: ["Gigabyte", "Gigabyte", "GB"],
      fr: ["gigaoctet", "gigaoctets", "Go"],
      es: ["gigabyte", "gigabytes", "GB"],
      it: ["gigabyte", "gigabyte", "GB"],
      ja: ["ギガバイト", "ギガバイト", "GB"]
    },
    "megabyte" => %{
      en: ["megabyte", "megabytes", "MB"],
      de: ["Megabyte", "Megabyte", "MB"],
      fr: ["mégaoctet", "mégaoctets", "Mo"],
      es: ["megabyte", "megabytes", "MB"],
      it: ["megabyte", "megabyte", "MB"],
      ja: ["メガバイト", "メガバイト", "MB"]
    },
    "square-meter" => %{
      en: ["square meter", "square meters", "m²"],
      de: ["Quadratmeter", "Quadratmeter", "m²"],
      fr: ["mètre carré", "mètres carrés", "m²"],
      es: ["metro cuadrado", "metros cuadrados", "m²"],
      it: ["metro quadrato", "metri quadrati", "m²"],
      ja: ["平方メートル", "平方メートル", "m²"]
    },
    "square-foot" => %{
      en: ["square foot", "square feet"],
      de: ["Quadratfuß", "Quadratfuß"],
      fr: ["pied carré", "pieds carrés"],
      es: ["pie cuadrado", "pies cuadrados"],
      it: ["piede quadrato", "piedi quadrati"],
      ja: ["平方フィート", "平方フィート"]
    }
  }

  # A symbol before the amount, one after it, and the plural name.
  @currencies %{
    EUR: %{
      en: {["€"], [], "euros"},
      de: {[], ["€"], "Euro"},
      fr: {[], ["€"], "euros"},
      es: {[], ["€"], "euros"},
      it: {[], ["€"], "euro"},
      ja: {["€"], [], "ユーロ"}
    },
    JPY: %{
      en: {["¥"], [], "yen"},
      de: {[], ["¥"], "Yen"},
      fr: {[], [], "yens"},
      es: {[], [], "yenes"},
      it: {[], [], "yen"},
      ja: {["¥", "￥"], ["円"], nil}
    },
    USD: %{
      en: {["$"], [], "dollars"},
      de: {[], ["$"], "Dollar"},
      fr: {[], ["$"], "dollars"},
      es: {[], [], "dólares"},
      it: {[], [], "dollari"},
      ja: {["$"], [], "ドル"}
    }
  }

  @places %{
    "Asia/Tokyo" => %{en: "Tokyo", de: "Tokio", fr: "Tokyo", es: "Tokio", it: "Tokyo", ja: "東京"},
    "Europe/London" => %{
      en: "London",
      de: "London",
      fr: "Londres",
      es: "Londres",
      it: "Londra",
      ja: "ロンドン"
    },
    "America/New_York" => %{
      en: "New York",
      de: "New York",
      fr: "New York",
      es: "Nueva York",
      it: "New York",
      ja: "ニューヨーク"
    },
    "Australia/Sydney" => %{
      en: "Sydney",
      de: "Sydney",
      fr: "Sydney",
      es: "Sídney",
      it: "Sydney",
      ja: "シドニー"
    }
  }

  @names %{
    price: %{en: "price", de: "Preis", fr: "prix", es: "precio", it: "prezzo", ja: "価格"},
    total: %{en: "total", de: "Summe", fr: "total", es: "total", it: "totale", ja: "合計"},
    budget: %{en: "budget", de: "Budget", fr: "budget", es: "presupuesto", it: "budget", ja: "予算"},
    launch: %{en: "launch", de: "Start", fr: "départ", es: "salida", it: "partenza", ja: "開始"},
    meeting: %{
      en: "meeting",
      de: "Treffen",
      fr: "réunion",
      es: "reunión",
      it: "riunione",
      ja: "会議"
    },
    arrival: %{en: "arrival", de: "Ankunft", fr: "arrivée", es: "llegada", it: "arrivo", ja: "到着"},
    tax: %{en: "VAT", de: "MwSt", fr: "TVA", es: "IVA", it: "IVA", ja: "消費税"}
  }

  # What groups the thousands and what stands before a fraction.
  @marks %{
    en: {",", "."},
    de: {".", ","},
    fr: {" ", ","},
    es: {".", ","},
    it: {".", ","},
    ja: {",", "."}
  }

  @feminine [:minute, :hour, :week]

  # An article as it is before a consonant and before a vowel.
  @articles %{
    "il" => {"il ", "l'"},
    "del" => {"del ", "dell'"},
    "al" => {"al ", "all'"},
    "dal" => {"dal ", "dall'"},
    "le" => {"le ", "l'"},
    "alle" => {"alle ", "all'"},
    "dalle" => {"dalle ", "dall'"},
    "delle" => {"delle ", "dell'"}
  }

  @doc """
  The ways a language writes a slot.

  ### Arguments

  * `kind` is the kind of slot.

  * `value` is its value.

  * `language` is one of `Reckon.Grammar.languages/0`.

  * `form` is what the grammar of the language asks of it, or `nil`.

  ### Returns

  * A list of strings, with the most usual first.

  ### Examples

      iex> Reckon.Grammar.Words.said(:length, {1, :day}, :en, nil)
      ["1 day", "a day"]

      iex> Reckon.Grammar.Words.said(:month, 4, :fr, "of")
      ["d'avril"]

  """
  @spec said(atom(), term(), atom(), String.t() | nil) :: [String.t()]
  def said(kind, value, language, "main") do
    kind
    |> said(value, language, nil)
    |> Enum.take(1)
  end

  def said(:month, month, :fr, "of") do
    name = name(@months.fr, month)

    if String.first(name) in ["a", "o"] do
      ["d'" <> name]
    else
      ["de " <> name]
    end
  end

  def said(:month, month, language, _form) do
    [name(@months[language], month)]
  end

  def said(:weekday, day, language, nil) do
    [name(@weekdays[language], day)]
  end

  def said(:weekday, day, :ja, "short") do
    [String.first(name(@weekdays.ja, day))]
  end

  def said(:weekday, day, :es, "many") do
    [String.replace(name(@weekdays.es, day), ~r/o$/u, "os")]
  end

  # Only Sunday has a gender and a plural of its own.
  def said(:weekday, 7, :it, "many") do
    ["tutte le domeniche"]
  end

  def said(:weekday, day, :it, "many") do
    ["tutti i #{name(@weekdays.it, day)}"]
  end

  def said(:weekday, day, language, "many") when language in [:en, :fr] do
    [name(@weekdays[language], day) <> "s"]
  end

  def said(:position, position, language, "digits") do
    ordinal_digits(language, position)
  end

  def said(:position, position, _language, "number") do
    [Integer.to_string(position)]
  end

  def said(:position, position, :de, ending) do
    [@ordinals.de[position] <> ending]
  end

  def said(:position, position, language, gender) when language in [:fr, :es, :it] do
    [@ordinals[language][gender][position]]
  end

  def said(:position, position, language, _form) do
    [@ordinals[language][position]]
  end

  def said(:year, year, _language, _form) do
    [Integer.to_string(year)]
  end

  def said(:number, number, language, "digits") do
    digits(language, number)
  end

  def said(:number, number, language, _form) do
    digits(language, number) ++ word(language, number)
  end

  def said(:percent, number, language, _form) do
    [figure | _others] = digits(language, number)

    if language in [:en, :it, :ja] do
      ["#{figure}%"]
    else
      ["#{figure} %", "#{figure}%"]
    end
  end

  # Alone, an English article asks nothing, `a week`, and Japanese says that it is
  # a length and no day of the month.
  def said(:length, {count, unit}, :en, "alone") do
    said(:length, {count, unit}, :en, nil) -- ["a #{unit}", "an #{unit}"]
  end

  def said(:length, {count, :day}, :ja, "alone") do
    :length
    |> said({count, :day}, :ja, nil)
    |> Enum.map(&String.replace_suffix(&1, "日", "日間"))
    |> Enum.map(&String.replace(&1, "日間間", "日間"))
  end

  def said(:length, length, language, "alone") do
    said(:length, length, language, nil)
  end

  def said(:length, {count, unit}, language, form) do
    name = unit_name(language, unit, count, form)

    counted(language, digits(language, count), name) ++
      counted(language, count_word(language, count, unit, form), name)
  end

  def said(:unit, unit, language, "many") do
    [unit_name(language, unit, 2, nil)]
  end

  def said(:unit, unit, language, form) do
    [unit_name(language, unit, 1, form)]
  end

  def said(:period, unit, language, form) do
    said(:unit, unit, language, form)
  end

  def said(:measure, {count, unit}, language, _form) do
    [one, many | symbol] = @measures[unit][language]

    name =
      if count == 1 do
        one
      else
        many
      end

    counted(language, digits(language, count), name) ++
      Enum.map(symbol, &(hd(digits(language, count)) <> " " <> &1))
  end

  def said(:conversion, {measure, _unit}, language, "from") do
    said(:measure, measure, language, nil)
  end

  def said(:conversion, {_measure, unit}, language, "to") do
    [_one, many | symbol] = @measures[unit][language]
    [many | symbol]
  end

  def said(:money, {code, amount}, language, _form) do
    {before, behind, name} = @currencies[code][language]
    [figure | _others] = digits(language, amount)

    Enum.map(before, &(&1 <> figure)) ++
      Enum.map(behind, &with_symbol(language, figure, &1)) ++
      ["#{figure} #{code}"] ++ named_money(language, figure, name)
  end

  # `il`, `del`, `al` and `dal` lose their vowel before one, `dell'8 marzo`.
  def said(:date, date, :it, article) when is_map_key(@articles, article) do
    [said | _others] = said(:date, date, :it, nil)

    [elided(article, elem(date, 2) in [8, 11]) <> said]
  end

  def said(:date, {:nearest, month, day}, language, _form) do
    date(language, month, day)
  end

  def said(:date, {year, month, day}, language, _form) do
    date(language, month, day, year)
  end

  # `alle 9:00`, and `all'1:00` for the one hour that is one.
  def said(:time, {hour, minute} = time, :it, article) when is_map_key(@articles, article) do
    [said | _others] = said(:time, time, :it, nil)
    before = elided(article, hour == 1)

    if minute == 0 do
      [before <> said, "#{before}#{hour}"]
    else
      [before <> said]
    end
  end

  # As the clock has it, which no language takes for a length of time.
  def said(:time, {hour, minute}, :en, "clock") do
    [_twenty_four, twelve | _short] = Enum.reverse(time(:en, hour, minute))
    [twelve]
  end

  def said(:time, {hour, minute}, :fr, "clock") do
    ["#{hour}:#{pad(minute)}", "#{hour}h#{pad(minute)}"]
  end

  def said(:time, {hour, minute}, _language, "clock") do
    ["#{hour}:#{pad(minute)}"]
  end

  def said(:time, {hour, minute}, language, _form) do
    time(language, hour, minute)
  end

  def said(:place, zone, language, _form) do
    [@places[zone][language]]
  end

  def said(:name, name, language, _form) do
    [@names[name][language]]
  end

  defp elided(article, vowel?) do
    {whole, short} = @articles[article]

    if vowel? do
      short
    else
      whole
    end
  end

  defp month(language, month) do
    name(@months[language], month)
  end

  defp name(names, number) do
    Enum.at(names, number - 1)
  end

  defp with_symbol(:ja, figure, symbol) do
    figure <> symbol
  end

  defp with_symbol(_language, figure, symbol) do
    figure <> " " <> symbol
  end

  defp named_money(_language, _figure, nil) do
    []
  end

  defp named_money(:ja, figure, name) do
    [figure <> name]
  end

  defp named_money(_language, figure, name) do
    [figure <> " " <> name]
  end

  defp counted(:ja, figures, name) do
    Enum.map(figures, &(&1 <> name))
  end

  defp counted(:it, ["un'"], name) do
    ["un'" <> name]
  end

  defp counted(_language, figures, name) do
    Enum.map(figures, &(&1 <> " " <> name))
  end

  defp unit_name(:de, unit, count, "dative") when count != 1 do
    Map.get(@dative_plurals, unit) || elem(@units.de[unit], 1)
  end

  defp unit_name(language, unit, 1, _form) do
    elem(@units[language][unit], 0)
  end

  defp unit_name(language, unit, _several, _form) do
    elem(@units[language][unit], 1)
  end

  # `one day` is said as `a day`, in the gender and the case of the unit.
  defp count_word(:ja, count, _unit, _form) do
    word(:ja, count)
  end

  defp count_word(:en, 1, :hour, _form) do
    ["an"]
  end

  defp count_word(:en, 1, _unit, _form) do
    ["a"]
  end

  defp count_word(:de, 1, unit, form) do
    case {unit in @feminine, form} do
      {true, "dative"} -> ["einer"]
      {true, _nominative} -> ["eine"]
      {false, "dative"} -> ["einem"]
      {false, _nominative} -> ["ein"]
    end
  end

  defp count_word(:fr, 1, unit, _form) do
    if unit in @feminine do
      ["une"]
    else
      ["un"]
    end
  end

  defp count_word(:es, 1, unit, _form) do
    if unit in [:hour, :week] do
      ["una"]
    else
      ["un"]
    end
  end

  # `un'ora` is one word to the clock and two to the eye.
  defp count_word(:it, 1, unit, _form) do
    case unit do
      :hour -> ["un'"]
      :week -> ["una"]
      _masculine -> ["un"]
    end
  end

  defp count_word(language, count, _unit, _form) do
    word(language, count)
  end

  defp word(language, number) do
    List.wrap(@numbers[language][number])
  end

  # With and without a mark between the thousands, where there are any.
  defp digits(language, number) when is_float(number) do
    {_group, point} = @marks[language]
    [whole, fraction] = String.split(Float.to_string(number), ".")

    Enum.map(digits(language, String.to_integer(whole)), &(&1 <> point <> fraction))
  end

  defp digits(language, number) when number >= 1000 do
    {group, _point} = @marks[language]
    plain = Integer.to_string(number)
    grouped = String.replace(plain, ~r/(?<=\d)(?=(\d{3})+$)/, group)

    [grouped, plain]
  end

  defp digits(_language, number) do
    [Integer.to_string(number)]
  end

  defp ordinal_digits(_language, position) when position < 0 do
    []
  end

  defp ordinal_digits(:en, position) do
    ["#{position}#{suffix(position)}"]
  end

  defp ordinal_digits(:de, position) do
    ["#{position}."]
  end

  defp ordinal_digits(:fr, 1) do
    ["1er"]
  end

  defp ordinal_digits(:fr, position) do
    ["#{position}e"]
  end

  defp ordinal_digits(:es, position) when position in [1, 3] do
    ["#{position}.er"]
  end

  defp ordinal_digits(:es, position) do
    ["#{position}.º"]
  end

  defp ordinal_digits(:it, position) do
    ["#{position}º"]
  end

  defp ordinal_digits(:ja, position) do
    ["第#{position}"]
  end

  @doc """
  The tree of a slot.

  ### Arguments

  * `kind` is the kind of slot.

  * `value` is its value.

  ### Returns

  * A `t:Reckon.Tree.t/0`, or the value itself for what is only part of one.

  ### Examples

      iex> Reckon.Grammar.Words.tree(:length, {3, :day})
      {:quantity, 3, "day"}

  """
  @spec tree(atom(), term()) :: term()
  def tree(:number, number) do
    {:number, number}
  end

  def tree(:percent, number) do
    {:percent, number}
  end

  def tree(:length, {count, unit}) do
    {:quantity, count, Atom.to_string(unit)}
  end

  def tree(:measure, {count, unit}) do
    {:quantity, count, unit}
  end

  def tree(:money, {code, amount}) when is_float(amount) do
    {:money, code, Decimal.normalize(Decimal.from_float(amount))}
  end

  def tree(:money, {code, amount}) do
    {:money, code, amount}
  end

  def tree(:conversion, {measure, unit}) do
    {:convert, tree(:measure, measure), {:unit, unit}}
  end

  def tree(:unit, unit) do
    Atom.to_string(unit)
  end

  def tree(:date, {year, month, day}) do
    {:date, year, month, day}
  end

  def tree(:time, {hour, minute}) do
    {:time, hour, minute, 0}
  end

  def tree(_kind, value) do
    value
  end

  # ── Dates and times ──

  defp date(:en, month, day) do
    name = month(:en, month)

    [
      "#{name} #{day}",
      "#{day} #{name}",
      "#{name} #{day}#{suffix(day)}",
      "#{day}#{suffix(day)} #{name}",
      "#{day}#{suffix(day)} of #{name}",
      "the #{day}#{suffix(day)} of #{name}"
    ]
  end

  defp date(:de, month, day) do
    ["#{day}. #{month(:de, month)}"]
  end

  defp date(:fr, month, 1) do
    ["1er #{month(:fr, month)}", "1 #{month(:fr, month)}"]
  end

  defp date(:fr, month, day) do
    ["#{day} #{month(:fr, month)}"]
  end

  defp date(:es, month, day) do
    ["#{day} de #{month(:es, month)}"]
  end

  defp date(:it, month, day) do
    ["#{day} #{month(:it, month)}"]
  end

  defp date(:ja, month, day) do
    ["#{month}月#{day}日"]
  end

  defp date(:en, month, day, year) do
    name = month(:en, month)

    [
      "#{name} #{day}, #{year}",
      "#{day} #{name} #{year}",
      "#{name} #{day}#{suffix(day)}, #{year}",
      "#{day}#{suffix(day)} #{name} #{year}",
      "#{day}#{suffix(day)} of #{name} #{year}",
      "the #{day}#{suffix(day)} of #{name} #{year}",
      iso(year, month, day)
    ]
  end

  defp date(:de, month, day, year) do
    [
      "#{day}. #{month(:de, month)} #{year}",
      "#{pad(day)}.#{pad(month)}.#{year}",
      iso(year, month, day)
    ]
  end

  defp date(:fr, month, day, year) do
    [
      "#{hd(date(:fr, month, day))} #{year}",
      "#{pad(day)}/#{pad(month)}/#{year}",
      iso(year, month, day)
    ]
  end

  defp date(:es, month, day, year) do
    [
      "#{day} de #{month(:es, month)} de #{year}",
      "#{pad(day)}/#{pad(month)}/#{year}",
      iso(year, month, day)
    ]
  end

  defp date(:it, month, day, year) do
    [
      "#{day} #{month(:it, month)} #{year}",
      "#{pad(day)}/#{pad(month)}/#{year}",
      iso(year, month, day)
    ]
  end

  defp date(:ja, month, day, year) do
    ["#{year}年#{month}月#{day}日", "#{year}/#{pad(month)}/#{pad(day)}", iso(year, month, day)]
  end

  defp time(:en, hour, minute) do
    half =
      if hour < 12 do
        "am"
      else
        "pm"
      end

    twelve = Integer.mod(hour - 1, 12) + 1

    short =
      if minute == 0 do
        ["#{twelve} #{half}", "#{twelve}#{half}"]
      else
        []
      end

    short ++ ["#{twelve}:#{pad(minute)} #{half}", "#{hour}:#{pad(minute)}"]
  end

  defp time(:de, hour, 0) do
    ["#{hour} Uhr", "#{hour}:00", "#{hour}:00 Uhr", "#{hour}.00 Uhr"]
  end

  defp time(:de, hour, minute) do
    [
      "#{hour}:#{pad(minute)}",
      "#{hour}:#{pad(minute)} Uhr",
      "#{hour}.#{pad(minute)} Uhr",
      "#{hour} Uhr #{pad(minute)}"
    ]
  end

  defp time(:fr, hour, minute) do
    [
      "#{hour}:#{pad(minute)}",
      "#{hour}h#{pad(minute)}",
      "#{hour} h #{pad(minute)}",
      "#{hour} heures#{french_minutes(minute)}"
    ] ++ french_hour(hour, minute)
  end

  defp time(:es, hour, minute) do
    ["#{hour}:#{pad(minute)}", "#{hour}:#{pad(minute)} h", spanish_half(hour, minute)]
  end

  defp time(:it, hour, minute) do
    ["#{hour}:#{pad(minute)}"]
  end

  defp time(:ja, hour, 0) do
    ["#{hour}時", "#{hour}:00", japanese_half(hour) <> "時"]
  end

  defp time(:ja, hour, 30) do
    ["#{hour}時30分", "#{hour}時半", "#{hour}:30", japanese_half(hour) <> "時半"]
  end

  defp time(:ja, hour, minute) do
    ["#{hour}時#{minute}分", "#{hour}:#{pad(minute)}", japanese_half(hour) <> "時#{minute}分"]
  end

  defp french_minutes(0) do
    ""
  end

  defp french_minutes(minute) do
    " #{pad(minute)}"
  end

  defp french_hour(hour, 0) do
    ["#{hour}h", "#{hour} h"]
  end

  defp french_hour(_hour, _minute) do
    []
  end

  defp spanish_half(hour, minute) when hour < 12 do
    "#{hour}:#{pad(minute)} a. m."
  end

  defp spanish_half(hour, minute) do
    "#{Integer.mod(hour - 1, 12) + 1}:#{pad(minute)} p. m."
  end

  defp japanese_half(hour) when hour < 12 do
    "午前#{hour}"
  end

  defp japanese_half(hour) do
    "午後#{hour - 12}"
  end

  defp iso(year, month, day) do
    "#{year}-#{pad(month)}-#{pad(day)}"
  end

  defp pad(number) do
    number
    |> Integer.to_string()
    |> String.pad_leading(2, "0")
  end

  defp suffix(day) when day in [11, 12, 13] do
    "th"
  end

  defp suffix(day) do
    case rem(day, 10) do
      1 -> "st"
      2 -> "nd"
      3 -> "rd"
      _other -> "th"
    end
  end
end
