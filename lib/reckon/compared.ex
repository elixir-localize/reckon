defmodule Reckon.Compared do
  @moduledoc false

  # A line that asks how two values compare, with no hole in it: `50 out of 200 as
  # a percentage`, `0.25 in %`, `percent change from 50 to 60`, `50から60への変化率`,
  # `the difference between 50 and 60`.
  # The answers are those of `Reckon.Inversion`, which reads the questions that
  # say `what`.

  alias Localize.Unit
  alias Reckon.{Inversion, Lexicon, Locales, Token}

  @targets %{
    en: [
      "as a percentage",
      "as a percent",
      "as percentage",
      "as percent",
      "as a %",
      "as %",
      "in percent",
      "in %",
      "to percent",
      "to a percentage",
      "to %"
    ],
    de: ["in prozent", "in %", "als prozent", "als prozentsatz", "als %"],
    fr: ["en pourcentage", "en pour cent", "en %"],
    es: ["en porcentaje", "como porcentaje", "en por ciento", "en %", "como %"],
    ja: ["をパーセントで", "をパーセントに", "を%で", "を%に", "は何%", "は何パーセント"]
  }

  # Before a part and its whole, `what percent is 50 of 200`.
  @questions %{
    en: ["what percent is", "what percentage is", "what % is"],
    de: [
      "wie viel prozent sind",
      "wie viel prozent ist",
      "wieviel prozent sind",
      "wie viel % sind"
    ],
    fr: ["quel pourcentage est", "quel pourcentage représente", "quel pourcentage représentent"],
    es: ["qué porcentaje es", "qué porcentaje son", "qué porcentaje representa"],
    ja: []
  }

  # Between a part and its whole. Japanese has the whole first.
  @parts %{
    en: ["/", "out of", "of", "over", "divided by"],
    de: ["/", "von", "aus", "durch", "geteilt durch"],
    fr: ["/", "sur", "de", "divisé par"],
    es: ["/", "de", "sobre", "entre", "dividido por", "dividido entre"],
    ja: ["/", "÷"]
  }

  @of_whole ["のうち", "の中の"]

  @rises %{
    en: ~w(change changed increase increased rise growth gain difference),
    de: ~w(änderung veränderung anstieg zunahme steigerung wachstum erhöhung),
    fr: ~w(variation changement évolution augmentation hausse),
    es: ~w(cambio variación aumento incremento subida),
    ja: ~w(変化率 増加率 増減率 上昇率)
  }

  @falls %{
    en: ~w(decrease decreased drop fall reduction loss decline),
    de: ~w(rückgang abnahme senkung verringerung reduzierung),
    fr: ~w(baisse diminution réduction),
    es: ~w(disminución reducción bajada descenso),
    ja: ~w(減少率 下落率)
  }

  @adjectives ~w(prozentuale prozentualer prozentual porcentual)

  # Before two values with `and` between them, and what may come before that.
  @differences %{
    en: ["difference between", "the difference between"],
    de: ["differenz zwischen", "unterschied zwischen", "differenz von"],
    fr: ["différence entre", "l'écart entre", "écart entre"],
    es: ["diferencia entre"],
    ja: ["の差", "の差は", "の違い"]
  }

  # The words that may stand around the two values of a change.
  @around ~w(from to the of in as a is % von auf zu bis die der eine einer
    de à du la le une d' en desde hasta el un por l'
    から へ への の は に まで)

  @doc false
  @spec match([Token.t()], keyword()) :: {:ok, Inversion.node_type()} | :error
  def match(tokens, options) do
    locale = Keyword.fetch!(options, :locale)
    language = Locales.language(locale)
    context = %{locale: locale, language: language}

    if Enum.any?(tokens, &(&1.kind == :percentage)) do
      :error
    else
      tokens = Enum.reject(tokens, &(&1.source in ["?", "？"]))

      with :error <- difference(tokens, context),
           :error <- change(tokens, context) do
        share(tokens, context)
      end
    end
  end

  # ── How far apart two values are ──

  defp difference(tokens, %{language: language} = context) do
    index = Enum.find_index(tokens, &(&1.value == :intersect))

    if is_nil(index) do
      :error
    else
      {before, [_and | rest]} = Enum.split(tokens, index)
      said = Map.fetch!(@differences, language)

      apart(ends(before, rest, said, context), context)
    end
  end

  # `50と60の差` has the word last.
  defp ends(first, rest, said, %{language: :ja}) do
    {second, last} = Enum.split_while(rest, &(&1.kind != :keyword))

    if Enum.map_join(last, & &1.source) in said do
      {first, second}
    end
  end

  defp ends(before, second, said, context) do
    {words, first} = Enum.split_while(before, &(not value?(&1)))

    if Enum.any?(said, &String.ends_with?(spoken(words, context), &1)) do
      {first, second}
    end
  end

  defp apart({first, second}, context) do
    with {:ok, a} <- one_value(first),
         {:ok, b} <- one_value(second) do
      {:ok, {:inversion, :difference, %{part: a, whole: b, locale: context.locale}}}
    end
  end

  defp apart(nil, _context) do
    :error
  end

  defp one_value([%Token{kind: kind, value: value}]) when kind in [:number, :money] do
    {:ok, value}
  end

  defp one_value([%Token{kind: :number, value: value}, %Token{kind: :unit, value: unit}]) do
    with {:error, _reason} <- Unit.new(value, unit) do
      :error
    end
  end

  defp one_value(_tokens) do
    :error
  end

  # ── A change from one value to another ──

  defp change(tokens, %{language: language} = context) do
    {values, words} =
      tokens
      |> measured()
      |> Enum.split_with(&value?/1)

    said = Enum.map(words, &String.downcase(&1.source))

    joined =
      if language == :ja do
        [Enum.join(said)]
      else
        Enum.flat_map(said, &elided/1)
      end

    kind =
      cond do
        names?(joined, Map.fetch!(@falls, language), language) -> :percent_off
        names?(joined, Map.fetch!(@rises, language), language) -> :percent_more
        true -> nil
      end

    if not is_nil(kind) and in_percent?(joined, context) and only?(joined, context) do
      changed(kind, values, context)
    else
      :error
    end
  end

  defp changed(kind, [from, to], context) do
    {:ok, {:inversion, kind, %{part: to.value, whole: from.value, locale: context.locale}}}
  end

  defp changed(_kind, _values, _context) do
    :error
  end

  defp names?([said], names, :ja) do
    Enum.any?(names, &String.contains?(said, &1))
  end

  defp names?(said, names, _language) do
    Enum.any?(said, &(&1 in names))
  end

  # The Japanese words for a rate of change have the percentage in them.
  defp in_percent?(_said, %{language: :ja}) do
    true
  end

  defp in_percent?(said, %{locale: locale}) do
    Enum.any?(said, &(percent?(&1, locale) or &1 in @adjectives))
  end

  defp percent?(word, locale) do
    word in ["%", "percent", "prozent"] or Lexicon.percent?(word, locale)
  end

  # `the price change from 50 to 60 percent` is about something else.
  defp only?(_said, %{language: :ja}) do
    true
  end

  defp only?(said, %{language: language, locale: locale}) do
    known = Map.fetch!(@rises, language) ++ Map.fetch!(@falls, language) ++ @adjectives

    Enum.all?(said, &(&1 in @around or &1 in known or percent?(&1, locale)))
  end

  # `d'augmentation`
  defp elided(word) do
    case String.split(word, ~r/(?<=^[dl]['’])/u, parts: 2) do
      [article, rest] -> [String.replace(article, "’", "'"), rest]
      [word] -> [word]
    end
  end

  # ── A share, or a fraction, in percent ──

  defp share(tokens, context) do
    case target(tokens, context) do
      nil -> asked(tokens, context)
      before -> part_of_whole(before, context)
    end
  end

  defp asked(tokens, context) do
    questions = Map.fetch!(@questions, context.language)

    Enum.find_value(4..3//-1, :error, fn length ->
      {question, values} = Enum.split(tokens, length)

      if spoken(question, context) in questions do
        part_of_whole(values, context)
      end
    end)
  end

  defp target(tokens, %{language: language} = context) do
    targets = Map.fetch!(@targets, language)

    Enum.find_value(3..2//-1, fn length ->
      {before, last} = Enum.split(tokens, -length)

      if length(last) == length and spoken(last, context) in targets do
        before
      end
    end)
  end

  defp part_of_whole([%Token{} = value], context) do
    if value.kind == :number do
      percent_of(value.value, 1, context)
    else
      :error
    end
  end

  defp part_of_whole([%Token{} = first | rest], context) do
    {between, last} = Enum.split(rest, -1)
    second = hd(last)
    said = spoken(between, context)

    cond do
      not (value?(first) and value?(second)) ->
        :error

      said in Map.fetch!(@parts, context.language) ->
        percent_of(first.value, second.value, context)

      said in @of_whole ->
        percent_of(second.value, first.value, context)

      true ->
        :error
    end
  end

  defp part_of_whole([], _context) do
    :error
  end

  defp percent_of(part, whole, context) do
    {:ok, {:inversion, :percent_of, %{part: part, whole: whole, locale: context.locale}}}
  end

  # `50 km` as one value.
  defp measured([%Token{kind: :number} = number, %Token{kind: :unit} = unit | rest]) do
    case Unit.new(number.value, unit.value) do
      {:ok, quantity} -> [%{number | value: quantity} | measured(rest)]
      {:error, _reason} -> [number, unit | measured(rest)]
    end
  end

  defp measured([token | rest]) do
    [token | measured(rest)]
  end

  defp measured([]) do
    []
  end

  defp value?(%Token{kind: kind}) do
    kind in [:number, :money]
  end

  defp spoken(tokens, %{language: :ja}) do
    Enum.map_join(tokens, &String.downcase(&1.source))
  end

  defp spoken(tokens, _context) do
    Enum.map_join(tokens, " ", &String.downcase(&1.source))
  end
end
