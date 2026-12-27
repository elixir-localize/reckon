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

    if language == :ja or Enum.any?(tokens, &repeats?(&1, locale)) do
      japanese(tokens)
    else
      beside(tokens, %{
        beside: Map.fetch!(@beside, language),
        counted_from: Map.fetch!(@counted_from, language),
        article: Map.get(@articles, language)
      })
    end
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
        {count, role} = Map.fetch!(words.beside, spoken(taken))

        [Token.new(:number, count, ""), Token.new(:unit, "day", ""), side(taken, role) | rest]

      :error ->
        [token | beside(rest, words)]
    end
  end

  defp other_day([], _words) do
    []
  end

  defp hour_on([%Token{value: hour} | _rest] = taken, date) do
    fields = Map.merge(date, %{hour: hour, minute: 0})

    :temporal
    |> Token.new(fields, Enum.map_join(taken, " ", & &1.source))
    |> Token.covering(taken)
  end

  defp said(tokens, phrases) do
    Enum.find_value(@longest..1//-1, :error, fn length ->
      {taken, rest} = Enum.split(tokens, length)

      if spoken(taken) in phrases and match?([%Token{kind: :temporal} | _rest], rest) do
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
