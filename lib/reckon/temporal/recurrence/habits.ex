defmodule Reckon.Temporal.Recurrence.Habits do
  @moduledoc false

  # A weekday in the plural is every one of them: `on Mondays in June`,
  # `montags um 9 Uhr`, `les week-ends`, `los lunes`. The line is given the word
  # for `every` that the rest of the matcher looks for.
  #
  # `Mondays are busy` is prose, so nothing may be in the line but the days, a
  # time, and what bounds them.

  alias Almanac.Weekdays
  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.{Lasting, LeftOut}

  @every %{en: "every", de: "jeden", fr: "chaque", es: "cada"}

  # `quarterly from June 1` is every three months from it. `monthly rent` is prose.
  @on_day %{de: "am", fr: "le", es: "el"}

  @adverbs %{
    en: %{
      "daily" => {1, "day"},
      "weekly" => {1, "week"},
      "biweekly" => {2, "week"},
      "bi-weekly" => {2, "week"},
      "fortnightly" => {2, "week"},
      "monthly" => {1, "month"},
      "bimonthly" => {2, "month"},
      "quarterly" => {3, "month"},
      "annually" => {1, "year"},
      "yearly" => {1, "year"}
    },
    de: %{
      "täglich" => {1, "day"},
      "wöchentlich" => {1, "week"},
      "zweiwöchentlich" => {2, "week"},
      "vierzehntägig" => {2, "week"},
      "monatlich" => {1, "month"},
      "vierteljährlich" => {3, "month"},
      "jährlich" => {1, "year"}
    },
    fr: %{
      "quotidiennement" => {1, "day"},
      "hebdomadairement" => {1, "week"},
      "mensuellement" => {1, "month"},
      "trimestriellement" => {3, "month"},
      "annuellement" => {1, "year"}
    },
    es: %{
      "diariamente" => {1, "day"},
      "semanalmente" => {1, "week"},
      "quincenalmente" => {2, "week"},
      "mensualmente" => {1, "month"},
      "trimestralmente" => {3, "month"},
      "anualmente" => {1, "year"}
    }
  }

  # The days of work, and how a repeat of them is written.
  @workdays %{
    en: [["on", "weekdays"], ["weekdays"]],
    de: [["werktags"], ["wochentags"], ["an", "werktagen"]],
    fr: [["en", "semaine"], ["les", "jours", "ouvrés"], ["les", "jours", "de", "semaine"]],
    es: [["entre", "semana"], ["los", "días", "laborables"]]
  }
  @every_workday %{
    en: ["weekday"],
    de: ["Werktag"],
    fr: ["jour", "ouvré"],
    es: ["día", "laborable"]
  }

  # These may be counted as well as repeated, `weekdays until June`.
  @counted_days [["weekdays"], ["les", "jours", "ouvrés"], ["los", "días", "laborables"]]

  @every_part %{
    en: [["every", "morning"], ["every", "afternoon"], ["every", "evening"], ["every", "night"]],
    de: [
      ["jeden", "morgen"],
      ["jeden", "vormittag"],
      ["jeden", "mittag"],
      ["jeden", "nachmittag"],
      ["jeden", "abend"],
      ["jede", "nacht"]
    ],
    fr: [
      ["chaque", "matin"],
      ["chaque", "soir"],
      ["chaque", "nuit"],
      ["tous", "les", "matins"],
      ["tous", "les", "soirs"],
      ["toutes", "les", "nuits"]
    ],
    es: [
      ["a", "diario"],
      ["cada", "mañana"],
      ["cada", "tarde"],
      ["cada", "noche"],
      ["todas", "las", "mañanas"],
      ["todas", "las", "tardes"],
      ["todas", "las", "noches"]
    ]
  }
  @day %{en: "day", de: "Tag", fr: "jour", es: "día"}

  # Before the number of an hour: `daily at 8`.
  @at ~w(at um à las la)

  # What may come before the days, and what has to where the days are the same in
  # the plural.
  @opening %{en: ["on"], de: ["an"], fr: ["les"], es: ["los"]}
  @needs_opening [:fr, :es]

  # `the next 3 Mondays`, and `the last 3 Mondays`.
  @articles ~w(the die les los)
  @coming %{
    en: ["next", "coming", "following"],
    de: ["nächsten", "kommenden"],
    fr: ["prochains"],
    es: ["próximos", "siguientes"]
  }
  @over %{
    en: ["last", "past", "previous"],
    de: ["letzten", "vergangenen", "vorigen"],
    fr: ["derniers"],
    es: ["últimos", "pasados"]
  }
  @times %{en: "times", de: "mal", fr: "fois", es: "veces"}

  @plural %{
    en: ~r/s$/u,
    de: ~r/(?<=tag|woch|abend)(s|e|en)$/u,
    fr: ~r/s$/u,
    es: ~r/(?<=o)s$/u
  }

  @weekends %{
    en: ["weekends"],
    de: ["wochenenden", "wochenends"],
    fr: ["week-ends", "weekends"],
    es: ["fines de semana"]
  }

  @weekend_days %{
    en: ["Saturday", "and", "Sunday"],
    de: ["Samstag", "und", "Sonntag"],
    fr: ["samedi", "et", "dimanche"],
    es: ["sábado", "y", "domingo"]
  }

  @on ~w(on the am ab le dès el)

  @links ~w(and und et y ,)
  @month_links ~w(and or und oder et ou y o ,)

  @between ~w(between zwischen entre)

  # Beside the words that bound a repeat.
  @around ~w(at in of during the from um im in von de du des en à a las del dans pendant durante)

  @doc false
  # `monthly on the 15th` is a repeat, and `monthly rent due on the 1st` is a day.
  @spec adverb_on_a_day?([Token.t()], Locales.tag()) :: boolean()
  def adverb_on_a_day?(tokens, locale) do
    language = Locales.language(locale)
    adverbs = Map.get(@adverbs, language, %{})
    on = Map.get(@on_day, language, "on")

    tokens
    |> Enum.map(&String.downcase(&1.source))
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.any?(fn [adverb, next] -> is_map_key(adverbs, adverb) and next == on end)
  end

  @doc false
  @spec arrange([Token.t()], Locales.tag()) :: [Token.t()]
  def arrange(tokens, locale) do
    language = Locales.language(locale)

    if is_map_key(@every, language) do
      context = %{language: language, locale: locale}

      tokens
      |> parts_of_days(context)
      |> upcoming(context)
      |> workdays(context)
      |> adverb(context)
      |> arranged(context)
    else
      japanese_workdays(tokens, language)
    end
  end

  # `jeden Morgen um 7` and `cada mañana a las 7`, whose morning is written as
  # tomorrow is.
  defp parts_of_days(
         [%Token{} = every, %Token{value: {:at, {:deictic, :tomorrow}, time}} = morning | rest] =
           tokens,
         context
       ) do
    if Lexicon.every?(spoken(every), context.locale) do
      day = Token.new(:unit, "day", Map.fetch!(@day, context.language))

      [every, day, %{morning | value: time} | rest]
    else
      tokens
    end
  end

  # `el día 1 de cada mes`
  defp parts_of_days([%Token{} = the, %Token{value: "day"} = day, number | rest], %{language: :es})
       when number.kind == :number do
    if spoken(day) == "día" and spoken(the) in ["el", "cada"] do
      [the, number | rest]
    else
      [the, day, number | rest]
    end
  end

  # `every morning at 7`, `tous les soirs` and `a diario` are every day.
  defp parts_of_days(tokens, context) do
    phrase =
      @every_part
      |> Map.fetch!(context.language)
      |> Enum.find(&begins?(tokens, &1))

    rest = Enum.drop(tokens, length(phrase || []))

    if not is_nil(phrase) and bounds?(rest, context) do
      [
        word(Map.fetch!(@every, context.language)),
        Token.new(:unit, "day", Map.fetch!(@day, context.language)) | rest
      ]
    else
      tokens
    end
  end

  # `毎朝7時`
  defp japanese_workdays([%Token{source: every} = part | rest], :ja)
       when every in ["毎朝", "毎晩", "毎夕"] do
    [%{part | source: "毎日", value: "毎日"} | rest]
  end

  # `平日8時`
  defp japanese_workdays(
         [%Token{source: "平日"} = days, %Token{value: %{hour: _hour}} = time | rest],
         :ja
       ) do
    [word("毎"), days, time | rest]
  end

  defp japanese_workdays(tokens, _language) do
    tokens
  end

  @doc false
  # Whether a line is the days of work as a repeat. `weekdays until June` counts
  # them, and is not.
  @spec workdays?([Token.t()], Locales.tag()) :: boolean()
  def workdays?(tokens, locale) do
    language = Locales.language(locale)

    if is_map_key(@every, language) do
      context = %{language: language, locale: locale}

      workdays(tokens, context) != tokens
    else
      japanese_workdays(tokens, language) != tokens
    end
  end

  # `weekdays at 8`, `werktags um 8 Uhr`
  defp workdays(tokens, context) do
    phrase =
      @workdays
      |> Map.fetch!(context.language)
      |> Enum.find(&begins?(tokens, &1))

    rest = Enum.drop(tokens, length(phrase || []))

    if not is_nil(phrase) and repeated?(phrase, rest, context) and bounds?(rest, context) do
      [Map.fetch!(@every, context.language) | Map.fetch!(@every_workday, context.language)]
      |> Enum.map(&day_word/1)
      |> Enum.concat(rest)
    else
      tokens
    end
  end

  defp begins?(tokens, phrase) do
    said =
      tokens
      |> Enum.take(length(phrase))
      |> Enum.map(&spoken/1)

    said == phrase
  end

  defp repeated?(phrase, rest, context) do
    phrase not in @counted_days or Enum.empty?(rest) or excepted?(rest, context) or
      Enum.any?(rest, &is_map_key(fields(&1), :hour)) or without_hour(rest) != :error
  end

  # `weekdays except December 25`
  defp excepted?(rest, context) do
    match?({_rest, [_ | _]}, LeftOut.split(rest, context.locale))
  end

  defp fields(%Token{value: %{} = fields}) do
    fields
  end

  defp fields(_token) do
    %{}
  end

  defp day_word(word) when word in ["jour", "día"] do
    Token.new(:unit, "day", word)
  end

  defp day_word(word) do
    word(word)
  end

  # `the next 3 Mondays` and `les 3 prochains lundis` are Mondays that come round
  # three times.
  defp upcoming(tokens, context) do
    case several(tokens, @coming, context) do
      {:ok, weekday, count, rest} ->
        every = word(Map.fetch!(@every, context.language))

        [every, weekday, count, word(Map.fetch!(@times, context.language)) | rest]

      _no_weekday ->
        tokens
    end
  end

  @doc false
  # `the last 3 Mondays`, which are over, and `the next 3 weekends`, which are
  # two days each, are no repeat.
  @spec no_repeat?([Token.t()], Locales.tag()) :: boolean()
  def no_repeat?(tokens, locale) do
    language = Locales.language(locale)
    context = %{language: language, locale: locale}

    is_map_key(@every, language) and
      (several(tokens, @over, context) != :error or
         several(tokens, @coming, context) == :weekends)
  end

  defp several(tokens, words, context) do
    words = Map.fetch!(words, context.language)

    case Enum.drop_while(tokens, &(spoken(&1) in @articles)) do
      [%Token{} = one, %Token{} = other, %Token{} = day | rest] ->
        cond do
          spoken(one) in words -> of_weekday(count(other, context), plural(day, context), rest)
          spoken(other) in words -> of_weekday(count(one, context), plural(day, context), rest)
          true -> :error
        end

      _too_short ->
        :error
    end
  end

  defp of_weekday({:ok, count}, {:ok, [weekday]}, rest) do
    {:ok, weekday, Token.new(:number, count, Integer.to_string(count)), rest}
  end

  defp of_weekday({:ok, _count}, {:ok, [_, _ | _]}, _rest) do
    :weekends
  end

  defp of_weekday(_count, _weekday, _rest) do
    :error
  end

  defp count(%Token{kind: :number, value: value}, _context) do
    if is_integer(value) and value > 0 do
      {:ok, value}
    else
      :error
    end
  end

  defp count(token, context) do
    Lexicon.interval(spoken(token), context.locale)
  end

  defp adverb([%Token{} = first | rest] = tokens, context) do
    how_often = get_in(@adverbs, [context.language, spoken(first)])

    if not is_nil(how_often) and match?([_ | _], rest) and dated?(rest, context) do
      {count, unit} = how_often

      [
        %{first | kind: :word, value: Map.fetch!(@every, context.language)}
        |> Map.put(:source, Map.fetch!(@every, context.language)),
        Token.new(:number, count, Integer.to_string(count)),
        Token.new(:unit, unit, unit) | rest
      ]
    else
      tokens
    end
  end

  defp adverb([], _context) do
    []
  end

  defp dated?(rest, context) do
    bounds?(Enum.reject(rest, &(&1.kind == :ordinal or spoken(&1) in @on)), context) or
      Enum.any?(rest, &(&1.kind == :ordinal)) or numbered_day?(rest, context)
  end

  # `monatlich am 15.`
  defp numbered_day?([%Token{} = on, %Token{kind: :number, value: day} | _rest], context) do
    is_integer(day) and day in 1..31 and spoken(on) == Map.get(@on_day, context.language)
  end

  defp numbered_day?(_rest, _context) do
    false
  end

  defp arranged(tokens, context) do
    {opening, rest} = opening(tokens, context)
    {days, rest} = days(rest, [], context)

    if match?([_ | _], days) and (opening or context.language not in @needs_opening) and
         bounds?(rest, context) do
      [word(Map.fetch!(@every, context.language)) | days] ++ rest
    else
      tokens
    end
  end

  defp opening([%Token{} = first | rest] = tokens, context) do
    if spoken(first) in Map.fetch!(@opening, context.language) do
      {true, rest}
    else
      {false, tokens}
    end
  end

  defp opening([], _context) do
    {false, []}
  end

  defp days([%Token{} = link, %Token{} = day | rest] = tokens, [_ | _] = found, context) do
    next = plural(day, context)

    if spoken(link) in @links and next != :error do
      {:ok, words} = next
      days(rest, found ++ [link | words], context)
    else
      {found, tokens}
    end
  end

  defp days([%Token{} = day | rest] = tokens, [], context) do
    case plural(day, context) do
      {:ok, words} -> days(rest, words, context)
      :error -> {[], tokens}
    end
  end

  defp days(tokens, found, _context) do
    {found, tokens}
  end

  defp plural(%Token{} = token, context) do
    spoken = spoken(token)

    if spoken in Map.fetch!(@weekends, context.language) do
      {:ok, Enum.map(Map.fetch!(@weekend_days, context.language), &word/1)}
    else
      one_day(token, spoken, context)
    end
  end

  # `los lunes` is a weekday of its own already.
  defp one_day(%Token{kind: :temporal, value: %{day_of_week: _day}}, spoken, %{language: :es}) do
    if String.ends_with?(spoken, "es") do
      {:ok, [word(spoken)]}
    else
      :error
    end
  end

  defp one_day(%Token{kind: :word}, spoken, context) do
    singular = String.replace(spoken, Map.fetch!(@plural, context.language), "")

    if singular != spoken and match?({:ok, _day}, Weekdays.resolve(singular, context.locale)) do
      {:ok, [word(singular)]}
    else
      :error
    end
  end

  defp one_day(_token, _spoken, _context) do
    :error
  end

  # `Mondays for 3 weeks` has a length and no day, and `at 8` is an hour.
  defp bounds?(rest, context) do
    {rest, _except} = LeftOut.split(rest, context.locale)
    rest = months_in_one(rest)

    case without_hour(rest) do
      {:ok, rest} -> bounding?(rest, context) or bounds_alone?(rest, context)
      :error -> bounds_alone?(rest, context)
    end
  end

  # `Mondays in June and July`
  defp months_in_one([%Token{} = month, %Token{} = link, %Token{} = next | rest]) do
    if month?(month) and month?(next) and spoken(link) in @month_links do
      months_in_one([next | rest])
    else
      [month | months_in_one([link, next | rest])]
    end
  end

  defp months_in_one(tokens) do
    tokens
  end

  defp month?(%Token{kind: :temporal, value: %{month: _month} = fields}) do
    not is_map_key(fields, :day)
  end

  defp month?(_token) do
    false
  end

  defp without_hour([%Token{} = at, %Token{kind: :number, value: hour} | rest]) do
    if spoken(at) in @at and is_integer(hour) and hour in 0..23 and
         not match?([%Token{kind: kind} | _] when kind in [:unit, :operator], rest) do
      {:ok, rest}
    else
      with {:ok, rest} <- without_hour([Token.new(:number, hour, "") | rest]) do
        {:ok, [at | rest]}
      end
    end
  end

  defp without_hour([token | rest]) do
    with {:ok, rest} <- without_hour(rest) do
      {:ok, [token | rest]}
    end
  end

  defp without_hour([]) do
    :error
  end

  defp bounds_alone?(rest, context) do
    case Lasting.split(rest, context.locale) do
      {:ok, rest, [_ | _]} -> bounding?(Enum.reject(rest, &(&1.source == "")), context)
      _no_length -> bounding?(rest, context) and dated_or_alone?(rest)
    end
  end

  defp dated_or_alone?(rest) do
    Enum.empty?(rest) or Enum.any?(rest, &(&1.kind == :temporal))
  end

  defp bounding?(rest, context) do
    bounding =
      for {phrase, _kind} <- Lexicon.bounds(context.locale).words, word <- phrase, do: word

    # `Mondays between June 1 and June 20`
    bounding =
      if Enum.any?(rest, &(spoken(&1) in @between)) do
        @links ++ Lexicon.date_articles(context.locale) ++ bounding
      else
        bounding
      end

    Enum.all?(rest, &(&1.kind == :temporal or spoken(&1) in bounding or spoken(&1) in @around))
  end

  defp spoken(%Token{source: source}) do
    String.downcase(source)
  end

  defp word(source) do
    Token.new(:word, source, source)
  end
end
