defmodule Reckon.Temporal.Recurrence.PeriodEnds do
  @moduledoc false

  # The edges of a period that comes round, put into the words the rest of the
  # matcher reads: `end of every month` is the last day of it, `jedes Monatsende`
  # too, and `毎月の初日` is its first.
  #
  # And the weekend, which is its two days: `every weekend`.

  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.{Bounds, Lasting, WeekdayList}
  alias Reckon.Tokenizer.PeriodParts

  @a_monday ~D[2024-01-01]

  @first_and_last %{
    en: %{1 => "first", -1 => "last"},
    de: %{1 => "erster", -1 => "letzter"},
    fr: %{1 => "premier", -1 => "dernier"},
    es: %{1 => "primer", -1 => "último"},
    ja: %{1 => "最初", -1 => "最後"}
  }

  @day %{en: "day", de: "Tag", fr: "jour", es: "día"}

  @edges %{
    en: %{"start" => 1, "beginning" => 1, "end" => -1, "ends" => -1},
    de: %{"anfang" => 1, "beginn" => 1, "ende" => -1},
    fr: %{"début" => 1, "débuts" => 1, "fin" => -1, "fins" => -1},
    es: %{
      "inicio" => 1,
      "comienzo" => 1,
      "principio" => 1,
      "fin" => -1,
      "final" => -1,
      "fines" => -1,
      "finales" => -1
    }
  }

  # A stretch of a period is no one day of it.
  @stretches %{
    en: ~w(middle mid),
    de: ~w(mitte),
    fr: ~w(milieu mi),
    es: ~w(principios comienzos mediados),
    ja: ~w(初め 始め はじめ 上旬 中旬 半ば 下旬)
  }

  # The words for the first and the last day of a period that is named.
  @of %{en: "of", de: "von", fr: "de", es: "de"}

  @one_word %{
    "monatsanfang" => {"month", "Monat", 1},
    "monatsbeginn" => {"month", "Monat", 1},
    "monatsende" => {"month", "Monat", -1},
    "quartalsanfang" => {"quarter", "Quartal", 1},
    "quartalsbeginn" => {"quarter", "Quartal", 1},
    "quartalsende" => {"quarter", "Quartal", -1},
    "jahresanfang" => {"year", "Jahr", 1},
    "jahresbeginn" => {"year", "Jahr", 1},
    "jahresende" => {"year", "Jahr", -1}
  }

  @periods ~w(month quarter year)

  @japanese_edges %{
    "week" => [
      {["初日"], 1},
      {["最初", "の", "日"], 1},
      {["終", "わり"], -1},
      {["最終", "日"], -1},
      {["最終日"], -1},
      {["最後", "の", "日"], -1}
    ],
    "month" => [
      {["初日"], 1},
      {["最初", "の", "日"], 1},
      {["末日"], -1},
      {["月末"], -1},
      {["最終日"], -1},
      {["最後", "の", "日"], -1}
    ],
    "year" => [
      {["初日"], 1},
      {["最初", "の", "日"], 1},
      {["末日"], -1},
      {["年末"], -1},
      {["最終日"], -1},
      {["最後", "の", "日"], -1}
    ]
  }

  @japanese_periods %{
    "毎週" => "week",
    "隔週" => "week",
    "毎月" => "month",
    "隔月" => "month",
    "毎年" => "year",
    "隔年" => "year"
  }

  @bridges %{en: ~w(of the in), de: ~w(von), fr: ~w(de), es: ~w(de), ja: ~w(の)}

  @weekend_days %{
    en: ["Saturday", "and", "Sunday"],
    de: ["Samstag", "und", "Sonntag"],
    fr: ["samedi", "et", "dimanche"],
    es: ["sábado", "y", "domingo"],
    ja: ["土曜日", "と", "日曜日"]
  }

  @doc false
  @spec arrange([Token.t()], Locales.tag()) :: [Token.t()]
  def arrange(tokens, locale) do
    language = Locales.language(locale)

    if Enum.any?(tokens, &every?(&1, locale)) do
      context = %{language: language, locale: locale}

      tokens
      |> weekends([], context)
      |> before_the_period(context)
      |> arranged(context)
    else
      tokens
    end
  end

  @doc false
  @spec saturday(Locales.tag()) :: Token.t()
  def saturday(locale) do
    @weekend_days
    |> Map.fetch!(Locales.language(locale))
    |> hd()
    |> word()
  end

  @doc false
  # The first day of a period that comes round, or its last, which days before it and
  # after it are counted from: `3 days before every month`. Another day is as it was.
  @spec from_edge([Token.t()], 1 | -1, Locales.tag()) :: [Token.t()]
  def from_edge(tokens, side, locale) do
    context = %{language: Locales.language(locale), locale: locale}

    if context.language != :ja and whole_period?(tokens, context) do
      day(-side, context) ++ [word(Map.fetch!(@of, context.language)) | tokens]
    else
      tokens
    end
  end

  defp whole_period?(tokens, context) do
    {every, rest} = Enum.split_while(tokens, &(&1.value not in ["week" | @periods]))

    case {every, rest} do
      {[_ | _], [period | rest]} ->
        ended?(rest, context) and
          every_period(every ++ [period], context) in ["week" | @periods]

      {[every, month | rest], []} ->
        every?(every, context.locale) and named_month?(month) and ended?(rest, context)

      _a_day ->
        false
    end
  end

  # Nothing comes after the period but how often it does, or from when until when.
  defp ended?([], _context) do
    true
  end

  defp ended?([next | rest] = tokens, context) do
    times? = next.kind == :number and match?([_ | _], rest)

    Lasting.ahead?(next, context.locale) or
      match?({:ok, _taken}, Bounds.opening(tokens, context.locale)) or
      (times? and Lasting.counting?(hd(rest).source, context.locale))
  end

  # `the end of the month, every month` is `the end of every month`, and `every
  # month at the end` is as well.
  defp before_the_period(tokens, context) do
    {before, every} = Enum.split_while(tokens, &(not every?(&1, context.locale)))
    {words, period} = Enum.split_while(every, &(&1.value not in @periods))

    case period do
      [%Token{value: unit} = period | rest] when length(words) < 3 ->
        around = before ++ rest

        case Enum.find_value(0..length(around), &edge_at(around, &1, unit, context)) do
          nil -> tokens
          {position, others} -> words ++ [period | day(position, context)] ++ others
        end

      _no_period ->
        tokens
    end
  end

  # The position of an edge that has no period, or the one that comes round, and
  # what is in the line beside it.
  defp edge_at(tokens, index, unit, context) do
    {before, rest} = Enum.split(tokens, index)

    case lone_edge(rest, context) do
      {:ok, position, ^unit, rest} -> {position, before ++ rest}
      {:ok, position, nil, []} -> {position, before}
      _no_edge -> nil
    end
  end

  defp lone_edge([%Token{kind: :temporal, value: {:period_day, {unit, 0}, day}} | rest], _context)
       when unit in [:month, :quarter, :year] and day in [1, -1] do
    {:ok, day, Atom.to_string(unit), rest}
  end

  defp lone_edge([%Token{} = edge | rest], context) do
    with {:ok, position} <- position(edge, context) do
      case Enum.drop_while(rest, &(bridge?(&1, context) or contracted?(&1))) do
        [%Token{value: unit} | rest] when unit in @periods -> {:ok, position, unit, rest}
        [] when rest == [] -> {:ok, position, nil, []}
        _another -> :error
      end
    end
  end

  defp lone_edge([], _context) do
    :error
  end

  # `Ende des Monats`, `fin du mois`
  defp contracted?(%Token{source: source}) do
    String.downcase(source) in ~w(des du del)
  end

  @doc false
  # Whether a line has an edge that nothing in it has read: `every Monday at the
  # end of the month`.
  @spec left_over?([Token.t()], Locales.tag()) :: boolean()
  def left_over?(tokens, locale) do
    language = Locales.language(locale)
    context = %{language: language, locale: locale}

    language != :ja and
      Enum.any?(0..length(tokens), fn index ->
        case lone_edge(Enum.drop(tokens, index), context) do
          {:ok, _day, unit, _rest} -> is_binary(unit)
          :error -> false
        end
      end)
  end

  @doc false
  # Whether a line has the edge of a month that is named: `every Monday at the
  # end of March`.
  @spec of_a_month?([Token.t()], Locales.tag()) :: boolean()
  def of_a_month?(tokens, locale) do
    context = %{language: Locales.language(locale), locale: locale}

    Enum.any?(0..length(tokens), fn index ->
      rest = Enum.drop(tokens, index)

      match?({:ok, _position, _rest}, month_edge(rest, context)) or japanese_month_end?(rest)
    end)
  end

  @doc false
  # `every year at the end of March` is its last day, as `the last day of March
  # every year` is.
  @spec in_months([Token.t()], Locales.tag()) :: [Token.t()]
  def in_months(tokens, locale) do
    month_days(tokens, %{language: Locales.language(locale), locale: locale})
  end

  # `毎年3月末`, which is read as `3月末毎年` is.
  defp month_days(
         [%Token{source: "毎年"} = every, month, %Token{source: "末"} = edge | rest],
         _context
       ) do
    [month, edge, every | rest]
  end

  # `毎年6月の末日`
  defp month_days(
         [
           %Token{source: "毎年"} = every,
           month,
           %Token{source: "の"},
           %Token{source: "末日"} = edge | rest
         ],
         _context
       ) do
    [month, %{edge | value: "末", source: "末"}, every | rest]
  end

  defp month_days([token | rest] = tokens, context) do
    case month_edge(tokens, context) do
      {:ok, position, rest} -> day(position, context) ++ rest
      :error -> [token | month_days(rest, context)]
    end
  end

  defp month_days([], _context) do
    []
  end

  defp month_edge([%Token{} = edge | rest], %{language: language} = context)
       when language != :ja do
    with {:ok, position} <- position(edge, context) do
      {_bridge, month} =
        Enum.split_while(
          rest,
          &(bridge?(&1, context) or contracted?(&1) or every?(&1, context.locale))
        )

      if named_month?(List.first(month)) do
        {:ok, position, rest}
      else
        :error
      end
    end
  end

  defp month_edge(_tokens, _context) do
    :error
  end

  defp japanese_month_end?([month, %Token{source: "末"} | _rest]) do
    named_month?(month)
  end

  defp japanese_month_end?([month, %Token{source: "の"}, %Token{source: "末日"} | _rest]) do
    named_month?(month)
  end

  defp japanese_month_end?(_tokens) do
    false
  end

  defp named_month?(%Token{kind: :temporal, value: %{month: _month} = fields}) do
    not is_map_key(fields, :day) and not is_map_key(fields, :relative)
  end

  defp named_month?(_token) do
    false
  end

  defp arranged([], _context) do
    []
  end

  defp arranged([token | rest] = tokens, context) do
    case edge(tokens, context) do
      {:ok, arranged, rest} -> arranged ++ arranged(rest, context)
      :error -> [token | arranged(rest, context)]
    end
  end

  # `毎週末` and `隔週末` are cut after the `週`.
  defp edge([%Token{source: source} = every, %Token{source: "末"} | rest], %{language: :ja})
       when source in ["毎週", "隔週"] do
    {:ok, [every | Enum.map(@weekend_days.ja, &word/1)], rest}
  end

  # `毎月の初日`, `隔月の初日` and, put in order before this, `2ヶ月ごとの初日`.
  defp edge([%Token{source: every} = token | rest], %{language: :ja} = context)
       when is_map_key(@japanese_periods, every) do
    japanese_edge([token], Map.fetch!(@japanese_periods, every), rest, context)
  end

  defp edge(
         [
           %Token{source: "毎"} = every,
           %Token{kind: :number} = count,
           %Token{value: unit} = period | rest
         ],
         %{language: :ja} = context
       )
       when unit in ["month", "year"] do
    japanese_edge([every, count, period], unit, rest, context)
  end

  defp edge(_tokens, %{language: :ja}) do
    :error
  end

  # `jedes Monatsende`
  defp edge([%Token{kind: :word, source: source} | rest] = tokens, %{language: :de} = context) do
    case Map.fetch(@one_word, String.downcase(source)) do
      {:ok, {unit, name, position}} ->
        {:ok, [Token.new(:unit, unit, name) | day(position, context)], rest}

      :error ->
        across(tokens, context)
    end
  end

  defp edge(tokens, context) do
    across(tokens, context)
  end

  # `the first day of every week`
  defp across([%Token{} = place, %Token{value: "day"} | rest] = tokens, context) do
    {_bridge, every} = Enum.split_while(rest, &bridge?(&1, context))

    case {place(place, context.locale), every_period(every, context)} do
      {{:ok, position}, "week"} when position in [1, -1] ->
        {:ok, on_weekday(every, position, context), after_week(every)}

      _another_day ->
        beside_every(tokens, context)
    end
  end

  defp across(tokens, context) do
    beside_every(tokens, context)
  end

  # `every month end`, and `chaque fin de mois`, whose period comes after it.
  defp beside_every([%Token{} = every, %Token{} = second, %Token{} = third | rest], context) do
    if every?(every, context.locale) do
      after_every(every, [second, third | rest], context)
    else
      before_every([every, second, third | rest], context)
    end
  end

  defp beside_every(tokens, context) do
    before_every(tokens, context)
  end

  defp after_every(
         every,
         [%Token{value: unit} = period, %Token{} = edge | rest],
         %{language: :en} = context
       )
       when unit in @periods do
    with {:ok, position} <- position(edge, context) do
      {:ok, [every, period | day(position, context)], rest}
    end
  end

  defp after_every(every, tokens, context) do
    # `tous les` and `todos los` have an article.
    {article, tokens} = Enum.split_while(tokens, &(&1.source in ["les", "los"]))

    with {:ok, position} <- position(List.first(tokens), context),
         {:ok, period, rest} <- period(Enum.drop(tokens, 1), context) do
      {:ok, [every | article] ++ [period | day(position, context)], rest}
    end
  end

  # `end of every month`, and `end of every other month`
  defp before_every([%Token{} = edge | rest], context) do
    {bridge, every} = Enum.split_while(rest, &bridge?(&1, context))

    case every_period(every, context) do
      unit when unit in @periods -> day_of(edge, bridge, every, context)
      "week" -> of_a_week(edge, every, context)
      _no_period -> :error
    end
  end

  # The end of a week is the last day of the reader's own, as `the end of the week` is.
  # `first day of every week` has a word for the day as well, which is left to stand.
  defp of_a_week(edge, every, context) do
    with {:ok, position} <- position(edge, context) do
      {:ok, on_weekday(every, position, context), after_week(every)}
    end
  end

  defp on_weekday(every, position, context) do
    {words, [week | _rest]} = Enum.split_while(every, &(&1.value != "week"))

    words ++ [week, weekday(position, context.locale)]
  end

  defp after_week(every) do
    every
    |> Enum.drop_while(&(&1.value != "week"))
    |> Enum.drop(1)
  end

  defp weekday(position, locale) do
    first = PeriodParts.first_day(locale)

    day =
      if position == 1 do
        first
      else
        Integer.mod(first - 2, 7) + 1
      end

    {:ok, name} =
      @a_monday
      |> Date.add(day - 1)
      |> Localize.Calendar.localize(:day_of_week, locale: locale, format: :wide)

    word(name)
  end

  # The unit that a line counts by, `month` of `every other month`.
  defp every_period([word | rest], context) do
    case Enum.drop_while(rest, &spacing?(&1, context.locale)) do
      [%Token{value: unit} | _rest] -> every?(word, context.locale) && unit
      [] -> nil
    end
  end

  defp every_period([], _context) do
    nil
  end

  # The `other` of `every other month`, and the `les deux` of `tous les deux mois`.
  defp spacing?(%Token{kind: kind, source: source}, locale) do
    kind in [:number, :ordinal] or source in ["les", "los"] or
      match?({:ok, _interval}, Lexicon.interval(String.downcase(source), locale))
  end

  # `毎月の初日` and `毎月最初の日`. The `日` of the second is no Sunday.
  defp japanese_edge(every, unit, rest, context) do
    rest = Enum.drop_while(rest, &(&1.source == "の"))
    sources = Enum.map(rest, & &1.source)

    edge =
      Enum.find(Map.fetch!(@japanese_edges, unit), fn {words, _position} ->
        List.starts_with?(sources, words)
      end)

    case {edge, rest} do
      {{words, position}, _rest} when unit == "week" ->
        {:ok, every ++ [weekday(position, context.locale)], Enum.drop(rest, length(words))}

      {{words, 1}, _rest} ->
        {:ok, every ++ first_day(unit), Enum.drop(rest, length(words))}

      {{words, -1}, _rest} ->
        {:ok, every ++ [word("末")], Enum.drop(rest, length(words))}

      {nil, [_ | _]} ->
        in_no_day(every, rest, context)

      {nil, []} ->
        :error
    end
  end

  defp in_no_day(every, [stretch | rest], context) do
    with {:ok, refused, rest} <- no_day(stretch, rest, context) do
      {:ok, every ++ refused, rest}
    end
  end

  defp day_of(edge, bridge, rest, context) do
    case position(edge, context) do
      {:ok, position} -> {:ok, day(position, context) ++ bridge, rest}
      :error -> no_day(edge, bridge ++ rest, context)
    end
  end

  # The line is refused, since no day is meant.
  defp no_day(%Token{source: source} = token, rest, context) do
    if String.downcase(source) in Map.fetch!(@stretches, context.language) do
      {:ok, [%{token | kind: :malformed}], rest}
    else
      :error
    end
  end

  defp period(tokens, context) do
    case Enum.drop_while(tokens, &bridge?(&1, context)) do
      [%Token{value: unit} = period | rest] when unit in @periods -> {:ok, period, rest}
      _no_period -> :error
    end
  end

  defp position(nil, _context) do
    :error
  end

  defp position(%Token{source: source}, context) do
    @edges |> Map.get(context.language, %{}) |> Map.fetch(String.downcase(source))
  end

  defp bridge?(%Token{source: source}, context) do
    String.downcase(source) in Map.fetch!(@bridges, context.language)
  end

  defp day(position, %{language: language}) do
    [
      word(@first_and_last[language][position]),
      Token.new(:unit, "day", Map.fetch!(@day, language))
    ]
  end

  defp first_day("month") do
    [Token.new(:number, 1, "1"), Token.new(:unit, "day", "日")]
  end

  defp first_day("year") do
    fields = %{calendar: Calendar.ISO, month: 1, day: 1}

    [Token.new(:temporal, fields, "1月1日")]
  end

  defp weekends([], _before, _context) do
    []
  end

  # `last weekend`, which is the one that has been in `every day of last weekend`.
  defp weekends([%Token{value: {:weekend, -1, _days}} = weekend | rest], before, context) do
    if Enum.any?(before ++ rest, &day?(&1, context.locale)) do
      [weekend | weekends(rest, [weekend | before], context)]
    else
      [saturday | _more] = Map.fetch!(@weekend_days, context.language)
      last = Map.fetch!(@first_and_last, context.language)[-1]

      [word(last), word(saturday) | weekends(rest, [], context)]
    end
  end

  defp weekends([token | rest] = tokens, before, context) do
    words = Enum.map(tokens, &String.downcase(&1.source))
    taken = Lexicon.weekend(words, context.locale)

    if is_nil(taken) do
      [token | weekends(rest, [token | before], context)]
    else
      Enum.map(days_of_weekend(before, context), &word/1) ++
        weekends(Enum.drop(tokens, taken), [], context)
    end
  end

  defp day?(%Token{value: "day"}, _locale) do
    true
  end

  defp day?(token, locale) do
    token.source in ["毎日", "毎週"] or weekday?(token, locale)
  end

  defp weekday?(token, locale) do
    match?({[_ | _], _index}, WeekdayList.find([String.downcase(token.source)], locale))
  end

  # `the first weekend of every month` is given by the day it begins on, since the
  # first Sunday of a month may be the day before its first Saturday's week. `every
  # second weekend` is one in two.
  defp days_of_weekend(before, context) do
    days = Map.fetch!(@weekend_days, context.language)

    if placed?(before, context.locale) do
      Enum.take(days, 1)
    else
      days
    end
  end

  defp placed?([%Token{source: "の"}, position | _rest], locale) do
    match?({:ok, _position}, place(position, locale))
  end

  defp placed?([position, before | _rest], locale) do
    case place(position, locale) do
      {:ok, 1} -> true
      {:ok, -1} -> true
      {:ok, _interval} -> not every?(before, locale)
      :error -> false
    end
  end

  defp placed?([position], locale) do
    match?({:ok, _position}, place(position, locale))
  end

  defp placed?([], _locale) do
    false
  end

  defp place(%Token{kind: :ordinal, value: position}, _locale) do
    {:ok, position}
  end

  defp place(%Token{source: source}, locale) do
    source
    |> String.downcase()
    |> Lexicon.ordinal(locale)
  end

  defp word(source) do
    Token.new(:word, source, source)
  end

  defp every?(%Token{source: source}, locale) do
    Lexicon.every?(String.downcase(source), locale)
  end
end
