defmodule Reckon.Tokenizer.BesideDays do
  @moduledoc false

  # The words for the day beside another, `le lendemain du 1er juin`, `la víspera
  # del 1 de junio`, `der Vortag des 1. Juni`, and those that count a length of
  # time from a day where they are not the word for `after`: `6 Monate ab dem 1.
  # Juni`, `6 mois à partir du 1er juin`. Each is put as `the day after June 1`
  # and `6 months after June 1` are.

  alias Reckon.{Lexicon, Locales, Token}

  @beside %{
    en: %{
      "eve of" => {1, :before},
      "day following" => {1, :after},
      "day preceding" => {1, :before}
    },
    de: %{
      "vortag" => {1, :before},
      "folgetag" => {1, :after},
      "vortag des" => {1, :before},
      "vortag vom" => {1, :before},
      "folgetag des" => {1, :after},
      "folgetag vom" => {1, :after}
    },
    fr: %{
      "lendemain du" => {1, :after},
      "lendemain de" => {1, :after},
      "surlendemain du" => {2, :after},
      "surlendemain de" => {2, :after},
      "veille du" => {1, :before},
      "veille de" => {1, :before},
      "avant-veille du" => {2, :before}
    },
    es: %{
      "víspera del" => {1, :before},
      "víspera de" => {1, :before},
      "día siguiente al" => {1, :after},
      "día siguiente a" => {1, :after},
      "día siguiente del" => {1, :after},
      "día anterior al" => {1, :before},
      "día anterior a" => {1, :before}
    }
  }

  @sides %{
    en: %{before: ["before"], after: ["after"]},
    de: %{before: ["vor"], after: ["nach"]},
    fr: %{before: ["avant"], after: ["après"]},
    es: %{before: ["antes", "de"], after: ["después", "de"]},
    ja: %{before: ["前"], after: ["後"]}
  }

  # After a length of time.
  @counted_from %{
    en: ["starting", "starting on", "starting from", "beginning", "beginning on", "counting from"],
    de: ["ab", "ab dem", "ab der", "beginnend am"],
    fr: ["à partir de", "à partir du", "à compter de", "à compter du"],
    es: ["a partir de", "a partir del", "desde el", "desde", "a contar desde el"]
  }

  # `2027年6月1日の翌日`
  @japanese %{
    "翌日" => {1, "day", :after},
    "翌々日" => {2, "day", :after},
    "前日" => {1, "day", :before},
    "前々日" => {2, "day", :before},
    "翌週" => {1, "week", :after},
    "前週" => {1, "week", :before},
    "翌月" => {1, "month", :after},
    "翌年" => {1, "year", :after}
  }

  # Of a day, in the languages whose `18h` is a time or a length.
  @articles %{fr: "le", es: "el"}

  @lengths ~w(second minute hour day week month quarter year)
  @longest 4

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    language = Locales.language(locale)
    tokens = placed(tokens, locale)
    repeats? = Enum.any?(tokens, &repeats?(&1, locale))

    cond do
      language == :ja and repeats? ->
        tokens
        |> japanese()
        |> japanese_repeat()

      language == :ja ->
        japanese(tokens)

      repeats? ->
        in_repeat(tokens, Map.fetch!(@beside, language), locale)

      true ->
        beside(tokens, %{
          beside: Map.fetch!(@beside, language),
          counted_from: Map.fetch!(@counted_from, language),
          article: Map.get(@articles, language)
        })
    end
  end

  # `the third day after Easter` is three days after it. In `every third day after June
  # 5` the place is how far apart the days are, which a repeat reads.
  defp placed([%Token{} = place, %Token{value: "day"} = day, %Token{} = side | rest], locale) do
    count = place(place, locale)

    if side.value in [:before, :after] and is_integer(count) and count > 0 do
      [%{place | kind: :number, value: count, alternatives: []}, day, side | rest]
    else
      [place | placed([day, side | rest], locale)]
    end
  end

  defp placed([token | rest] = tokens, locale) do
    if repeats?(token, locale) do
      tokens
    else
      [token | placed(rest, locale)]
    end
  end

  defp placed([], _locale) do
    []
  end

  defp place(%Token{kind: :ordinal, value: count}, _locale) do
    count
  end

  defp place(%Token{kind: :number}, _locale) do
    nil
  end

  defp place(%Token{source: source}, locale) do
    case Lexicon.ordinal(String.downcase(source), locale) do
      {:ok, count} -> count
      :error -> nil
    end
  end

  # `la veille de chaque Noël`, `every Monday except the eve of June 5`
  defp in_repeat([token | rest] = tokens, words, locale) do
    case said(tokens, Map.keys(words), &(dated?(&1) or repeats?(&1, locale))) do
      {:ok, taken, after_it} ->
        beside_one(taken, words, locale) ++ in_repeat(after_it, words, locale)

      :error ->
        [token | in_repeat(rest, words, locale)]
    end
  end

  defp in_repeat([], _words, _locale) do
    []
  end

  # A repeat reads the side by its words.
  defp beside_one(taken, words, locale) do
    [count, unit, side] = beside_a_day(taken, words)

    [count, unit | Enum.map(side_words(side.value, locale), &%{side | source: &1})]
  end

  @doc false
  # The words that say which side of a day another is on.
  @spec side_words(:before | :after, Locales.tag()) :: [String.t()]
  def side_words(side, locale) do
    @sides
    |> Map.fetch!(Locales.language(locale))
    |> Map.fetch!(side)
  end

  # `毎月末の前日`, `毎年クリスマスの翌日`
  defp japanese_repeat([%Token{source: "の"} = of, %Token{} = side | rest]) do
    case Map.fetch(@japanese, side.source) do
      {:ok, {count, unit, role}} ->
        [
          of,
          Token.new(:number, count, ""),
          Token.new(:unit, unit, ""),
          %{side | kind: :keyword, value: role, alternatives: []} | japanese_repeat(rest)
        ]

      :error ->
        [of | japanese_repeat([side | rest])]
    end
  end

  defp japanese_repeat([token | rest]) do
    [token | japanese_repeat(rest)]
  end

  defp japanese_repeat([]) do
    []
  end

  defp repeats?(%Token{source: source}, locale) do
    source
    |> String.downcase()
    |> Lexicon.every?(locale)
  end

  defp japanese([%Token{kind: :temporal} = date, %Token{source: "の"} = of, %Token{} = side]) do
    case Map.fetch(@japanese, side.source) do
      {:ok, {count, unit, role}} ->
        [
          Token.new(:number, count, ""),
          Token.new(:unit, unit, ""),
          %{side | kind: :keyword, value: role, alternatives: []},
          date
        ]

      :error ->
        [date, of, side]
    end
  end

  defp japanese([token | rest]) do
    [token | japanese(rest)]
  end

  defp japanese([]) do
    []
  end

  defp beside(tokens, words) do
    with :error <- hour_of_day(tokens, words) do
      other_day(tokens, words)
    end
  end

  # `18h le 5 juin`, as `18h vendredi` is.
  defp hour_of_day(
         [%Token{kind: :number, value: hour} = number, %Token{value: "hour"} = unit | rest],
         %{article: article} = words
       )
       when is_binary(article) and hour in 0..23 do
    {the, dated} = Enum.split_while(rest, &(String.downcase(&1.source) == article))

    case dated do
      [%Token{kind: :temporal, value: %{day: _, month: _} = date} = day | rest]
      when not is_map_key(date, :hour) and length(the) < 2 ->
        [hour_on([number, unit] ++ the ++ [day], date) | beside(rest, words)]

      _no_date ->
        :error
    end
  end

  defp hour_of_day(_tokens, _words) do
    :error
  end

  # `6 months starting June 1`
  defp other_day(
         [%Token{kind: :number} = number, %Token{kind: :unit, value: length} = unit | rest],
         words
       )
       when length in @lengths do
    case said(rest, words.counted_from) do
      {:ok, taken, rest} -> [number, unit, side(taken, :after) | rest]
      :error -> [number, unit | beside(rest, words)]
    end
  end

  defp other_day([token | rest] = tokens, words) do
    case said(tokens, Map.keys(words.beside)) do
      {:ok, taken, rest} ->
        beside_a_day(taken, words.beside) ++ rest

      :error ->
        [token | beside(rest, words)]
    end
  end

  defp other_day([], _words) do
    []
  end

  defp beside_a_day(taken, words) do
    {count, role} = Map.fetch!(words, spoken(taken))

    [Token.new(:number, count, ""), Token.new(:unit, "day", ""), side(taken, role)]
  end

  defp hour_on([%Token{value: hour} | _rest] = taken, date) do
    fields = Map.merge(date, %{hour: hour, minute: 0})

    :temporal
    |> Token.new(fields, Enum.map_join(taken, " ", & &1.source))
    |> Token.covering(taken)
  end

  defp dated?(%Token{kind: kind}) do
    kind == :temporal
  end

  defp said(tokens, phrases, day? \\ &dated?/1) do
    Enum.find_value(@longest..1//-1, :error, fn length ->
      {taken, rest} = Enum.split(tokens, length)

      if spoken(taken) in phrases and Enum.any?(Enum.take(rest, 1), day?) do
        {:ok, taken, rest}
      end
    end)
  end

  defp spoken(tokens) do
    Enum.map_join(tokens, " ", &String.downcase(&1.source))
  end

  defp side(taken, role) do
    :keyword
    |> Token.new(role, Enum.map_join(taken, " ", & &1.source))
    |> Token.covering(taken)
  end
end
