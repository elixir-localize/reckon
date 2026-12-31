defmodule Reckon.ClockDays do
  @moduledoc false

  # Every way of saying an hour beside every way of saying a day and a part of it, with
  # either of them first: `half past 7 tomorrow evening` and `Friday morning at 9:20`. Each
  # is on that day and at that minute, or is refused.

  @trees %{
    today: {:relative, :day, 0},
    tomorrow: {:relative, :day, 1},
    saturday: {:weekday, :coming, 6},
    june_5: {:date, :nearest, 6, 5}
  }

  # What is said, with the hour and the minute by a clock of twelve hours. A line has one of
  # them after the day where a word is needed between, and it is in the second place.
  @clocks %{
    en: [
      {"7", "at 7", {7, 0}},
      {"at 7", "at 7", {7, 0}},
      {"seven", "at seven", {7, 0}},
      {"7:20", "at 7:20", {7, 20}},
      {"quarter past 7", "at quarter past 7", {7, 15}},
      {"at quarter past seven", "at a quarter past seven", {7, 15}},
      {"half past 7", "at half past 7", {7, 30}},
      {"half past seven", "at half past seven", {7, 30}},
      {"quarter to 8", "at quarter to 8", {7, 45}},
      {"quarter to eight", "at quarter to eight", {7, 45}},
      {"ten past 7", "at ten past 7", {7, 10}},
      {"twenty to eight", "at twenty to eight", {7, 40}},
      {"seven thirty", "at seven thirty", {7, 30}},
      {"at 5", "at 5", {5, 0}},
      {"twenty to six", "at twenty to six", {5, 40}},
      {"half past five", "at half past five", {5, 30}},
      {"5:20", "at 5:20", {5, 20}}
    ],
    de: [
      {"7 Uhr", "7 Uhr", {7, 0}},
      {"um 7", "um 7", {7, 0}},
      {"sieben Uhr", "um sieben", {7, 0}},
      {"7:20 Uhr", "um 7:20", {7, 20}},
      {"Viertel nach 7", "Viertel nach 7", {7, 15}},
      {"um Viertel nach sieben", "um Viertel nach sieben", {7, 15}},
      {"halb 8", "halb 8", {7, 30}},
      {"um halb acht", "um halb acht", {7, 30}},
      {"Viertel vor 8", "Viertel vor 8", {7, 45}},
      {"dreiviertel acht", "um dreiviertel acht", {7, 45}},
      {"zehn nach 7", "zehn nach 7", {7, 10}},
      {"zwanzig vor acht", "um zwanzig vor acht", {7, 40}},
      {"7 Uhr 30", "7 Uhr 30", {7, 30}}
    ],
    fr: [
      {"7h", "à 7h", {7, 0}},
      {"à 7 heures", "à 7 heures", {7, 0}},
      {"sept heures", "à sept heures", {7, 0}},
      {"7h20", "à 7h20", {7, 20}},
      {"7h et quart", "à 7h et quart", {7, 15}},
      {"sept heures et quart", "à sept heures et quart", {7, 15}},
      {"7 heures et demie", "à 7 heures et demie", {7, 30}},
      {"à sept heures et demie", "à sept heures et demie", {7, 30}},
      {"8h moins le quart", "à 8h moins le quart", {7, 45}},
      {"huit heures moins le quart", "à huit heures moins le quart", {7, 45}},
      {"sept heures dix", "à sept heures dix", {7, 10}},
      {"huit heures moins vingt", "à huit heures moins vingt", {7, 40}}
    ],
    es: [
      {"a las 7", "a las 7", {7, 0}},
      {"las 7", "a las 7", {7, 0}},
      {"a las siete", "a las siete", {7, 0}},
      {"a las 7:20", "a las 7:20", {7, 20}},
      {"a las 7 y cuarto", "a las 7 y cuarto", {7, 15}},
      {"las siete y cuarto", "a las siete y cuarto", {7, 15}},
      {"a las 7 y media", "a las 7 y media", {7, 30}},
      {"las siete y media", "a las siete y media", {7, 30}},
      {"a las 8 menos cuarto", "a las 8 menos cuarto", {7, 45}},
      {"las ocho menos cuarto", "a las ocho menos cuarto", {7, 45}},
      {"a las siete y diez", "a las siete y diez", {7, 10}},
      {"a las ocho menos veinte", "a las ocho menos veinte", {7, 40}}
    ],
    it: [
      {"alle 7", "alle 7", {7, 0}},
      {"le 7", "alle 7", {7, 0}},
      {"alle sette", "alle sette", {7, 0}},
      {"alle 7:20", "alle 7:20", {7, 20}},
      {"alle 7 e un quarto", "alle 7 e un quarto", {7, 15}},
      {"le sette e un quarto", "alle sette e un quarto", {7, 15}},
      {"alle 7 e mezza", "alle 7 e mezza", {7, 30}},
      {"le sette e mezza", "alle sette e mezza", {7, 30}},
      {"alle 8 meno un quarto", "alle 8 meno un quarto", {7, 45}},
      {"le otto meno un quarto", "alle otto meno un quarto", {7, 45}},
      {"alle sette e dieci", "alle sette e dieci", {7, 10}},
      {"alle otto meno venti", "alle otto meno venti", {7, 40}}
    ],
    ja: [
      {nil, "7時", {7, 0}},
      {nil, "七時", {7, 0}},
      {nil, "7時20分", {7, 20}},
      {nil, "7時半", {7, 30}},
      {nil, "七時半", {7, 30}},
      {nil, "7時10分過ぎ", {7, 10}},
      {nil, "8時15分前", {7, 45}},
      {nil, "8時20分前", {7, 40}}
    ]
  }

  # From half past nine to a quarter past eleven, before the day and after it.
  @ranges %{
    en: [
      "from half past nine to quarter past eleven",
      "from nine thirty to eleven fifteen",
      "half past 9 to quarter past 11",
      "between half past nine and quarter past eleven",
      "between nine thirty and eleven fifteen",
      "from 9:30 to quarter past eleven",
      "from half past nine to 11:15",
      "9:30-11:15"
    ],
    de: [
      "von halb zehn bis Viertel nach elf",
      "von halb 10 bis Viertel nach 11",
      "zwischen halb zehn und Viertel nach elf",
      "von 9:30 bis Viertel nach elf",
      "von halb zehn bis 11:15",
      "von 9 Uhr 30 bis 11 Uhr 15",
      "halb zehn bis Viertel nach elf"
    ],
    fr: [
      "de neuf heures et demie à onze heures et quart",
      "de 9h et demie à 11h et quart",
      "entre neuf heures et demie et onze heures et quart",
      "de 9h30 à onze heures et quart",
      "de neuf heures et demie à 11h15"
    ],
    es: [
      "de las nueve y media a las once y cuarto",
      "de 9 y media a 11 y cuarto",
      "de las 9 y media a las 11 y cuarto",
      "entre las nueve y media y las once y cuarto",
      "desde las nueve y media hasta las once y cuarto",
      "de las 9:30 a las once y cuarto",
      "de las nueve y media a las 11:15"
    ],
    it: [
      "dalle nove e mezza alle undici e un quarto",
      "dalle 9 e mezza alle 11 e un quarto",
      "tra le nove e mezza e le undici e un quarto",
      "dalle 9:30 alle undici e un quarto",
      "dalle nove e mezza alle 11:15"
    ],
    ja: ["9時半から11時15分", "9時30分から11時15分まで"]
  }

  # A day alone is by the clock of the language, and one with a part has that half of it.
  @days %{
    en: [
      {"tomorrow", :tomorrow, nil},
      {"Saturday", :saturday, nil},
      {"tomorrow morning", :tomorrow, :morning},
      {"tomorrow evening", :tomorrow, :evening},
      {"this evening", :today, :evening},
      {"Saturday morning", :saturday, :morning},
      {"Saturday evening", :saturday, :evening},
      {"on June 5", :june_5, nil}
    ],
    de: [
      {"morgen", :tomorrow, nil},
      {"am Samstag", :saturday, nil},
      {"morgen früh", :tomorrow, :morning},
      {"morgen Abend", :tomorrow, :evening},
      {"heute Abend", :today, :evening},
      {"Samstag Morgen", :saturday, :morning},
      {"Samstag Abend", :saturday, :evening},
      {"am Samstagabend", :saturday, :evening},
      {"am 5. Juni", :june_5, nil}
    ],
    fr: [
      {"demain", :tomorrow, nil},
      {"samedi", :saturday, nil},
      {"demain matin", :tomorrow, :morning},
      {"demain soir", :tomorrow, :evening},
      {"ce soir", :today, :evening},
      {"samedi matin", :saturday, :morning},
      {"samedi soir", :saturday, :evening},
      {"le 5 juin", :june_5, nil}
    ],
    es: [
      {"mañana", :tomorrow, nil},
      {"el sábado", :saturday, nil},
      {"mañana por la mañana", :tomorrow, :morning},
      {"mañana por la noche", :tomorrow, :evening},
      {"esta noche", :today, :evening},
      {"el sábado por la mañana", :saturday, :morning},
      {"el sábado por la noche", :saturday, :evening},
      {"el 5 de junio", :june_5, nil}
    ],
    it: [
      {"domani", :tomorrow, nil},
      {"sabato", :saturday, nil},
      {"domani mattina", :tomorrow, :morning},
      {"domani sera", :tomorrow, :evening},
      {"stasera", :today, :evening},
      {"sabato mattina", :saturday, :morning},
      {"sabato sera", :saturday, :evening},
      {"il 5 giugno", :june_5, nil}
    ],
    ja: [
      {"明日", :tomorrow, nil},
      {"土曜日の", :saturday, nil},
      {"明日の朝", :tomorrow, :morning},
      {"明日の夜", :tomorrow, :evening},
      {"今夜", :today, :evening},
      {"土曜日の朝", :saturday, :morning},
      {"土曜日の夜", :saturday, :evening},
      {"6月5日", :june_5, nil}
    ]
  }

  @doc false
  # The lines of a language that have another day or time than they say.
  @spec wrong(atom()) :: [{String.t(), term(), term()}]
  def wrong(language) do
    for {line, expected} <- lines(language),
        tree = tree(line, language),
        tree not in [:refused, expected] do
      {line, tree, expected}
    end
  end

  @doc false
  # The lines that are refused.
  @spec refused(atom()) :: [String.t()]
  def refused(language) do
    for {line, _expected} <- lines(language), tree(line, language) == :refused do
      line
    end
  end

  @doc false
  @spec lines(atom()) :: [{String.t(), Reckon.Tree.t()}]
  def lines(language) do
    of_an_hour(language) ++ of_a_range(language)
  end

  defp of_a_range(language) do
    for range <- Map.fetch!(@ranges, language),
        {day, day_named, nil} <- Map.fetch!(@days, language),
        line <- both_ways(of_language(range, language), range, day) do
      {line, {:span, expected({9, 30}, day_named, nil), {:time, 11, 15, 0}}}
    end
  end

  # Japanese has the day first.
  defp of_language(_range, :ja) do
    nil
  end

  defp of_language(range, _language) do
    range
  end

  defp of_an_hour(language) do
    for {first, last, clock} <- Map.fetch!(@clocks, language),
        {day, day_named, part} <- Map.fetch!(@days, language),
        line <- both_ways(first, last, day) do
      {line, expected(clock, day_named, half(clock, part, language))}
    end
  end

  defp both_ways(nil, last, day) do
    [day <> last]
  end

  defp both_ways(first, last, day) do
    [first <> " " <> day, day <> " " <> last]
  end

  # Five with nothing else said is in the afternoon in English.
  defp half({hour, _minute}, nil, :en) when hour < 7 do
    :evening
  end

  defp half(_clock, part, _language) do
    part
  end

  defp expected({hour, minute}, day, :evening) do
    {:at, Map.fetch!(@trees, day), {:time, hour + 12, minute, 0}}
  end

  defp expected({hour, minute}, day, _part) do
    {:at, Map.fetch!(@trees, day), {:time, hour, minute, 0}}
  end

  defp tree(line, language) do
    case Reckon.parse(line, locale: language, reference_datetime: ~U[2026-12-31 10:00:00Z]) do
      {:ok, tree} -> tree
      {:error, _reason} -> :refused
    end
  end
end
