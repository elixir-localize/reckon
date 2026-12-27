defmodule Reckon.HowMany do
  @moduledoc false

  # How many of one unit there are in another, or in a period: `how many hours in
  # a week`, `days in June`, `wie viele Tage hat ein Jahr`, `1週間は何時間`.
  #
  # The smaller unit comes first, where a conversion has it last, so a line read
  # in order answered with the share of a week that an hour is.

  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.Bounds
  alias Reckon.Temporal.Within

  # What stands between the two, after the articles are taken out.
  @holding %{
    en: ["in", "are in", "are there in", "does", "of"],
    de: ["in", "im", "hat", "haben", "sind", "ist", "sind in", "sind es in", "gibt es in"],
    fr: ["dans", "en", "par", "y a-t-il dans", "il y a dans", "a", "compte"],
    es: ["en", "hay en", "tiene", "son"],
    ja: ["は"]
  }

  # The same quantity in another unit, `how many miles is 5 km`. Only before a
  # number, since `how many days are left` asks something else.
  @equal %{en: ~w(is are), de: ~w(ist sind), fr: ~w(font fait), es: ~w(son es)}

  @one %{
    en: ~w(a an one),
    de: ~w(einem einer ein eine),
    fr: ~w(un une),
    es: ~w(un una)
  }

  @trailing %{en: ["have"], ja: ["は", "です", "か", "ありますか"]}

  @numbers_of %{"日数" => "day", "週数" => "week"}

  @day_long ~w(day week)

  @maximum_words 3

  @years 1000..2999

  @doc false
  @spec match([Token.t()], keyword()) :: {:ok, tuple()} | :error
  def match(tokens, options) do
    locale = Keyword.fetch!(options, :locale)
    reference = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)
    language = Locales.language(locale)
    tokens = Enum.reject(tokens, &(&1.source in ["?", "？"]))

    asked(tokens, language, {locale, reference})
  end

  # `6月の日数`
  defp asked([period, %Token{value: :of_reversed}, %Token{source: number}], :ja, context)
       when is_map_key(@numbers_of, number) do
    held([period], Map.fetch!(@numbers_of, number), context)
  end

  # `1週間は何時間`, `6月は何日`
  defp asked(tokens, :ja, context) do
    {held, rest} = Enum.split_while(tokens, &(&1.source not in ["は", "に"]))

    case rest do
      [_particle, %Token{source: "何"}, %Token{kind: :unit, value: unit} | rest] ->
        if Enum.all?(rest, &(&1.source in @trailing.ja)) do
          held(held, unit, context)
        else
          :error
        end

      _no_question ->
        :error
    end
  end

  defp asked(tokens, language, {locale, _reference} = context) do
    rest = Within.asked(tokens, locale)
    asked? = rest != tokens

    case rest do
      [%Token{kind: :unit, value: unit} = word | rest] ->
        if asked? or in_one?(rest, language) or
             Lexicon.plural_unit?(String.downcase(word.source), locale) do
          rest
          |> without_trailing(language)
          |> after_words(unit, language, context)
        else
          :error
        end

      _no_unit ->
        :error
    end
  end

  # `inches in a foot`, whose one foot is no number to convert to.
  defp in_one?([%Token{} = holding, %Token{} = one, %Token{kind: :unit}], language) do
    String.downcase(holding.source) in Map.get(@holding, language, []) and
      String.downcase(one.source) in Map.get(@one, language, [])
  end

  defp in_one?(_tokens, _language) do
    false
  end

  defp without_trailing(tokens, language) do
    trailing = Map.get(@trailing, language, [])

    tokens
    |> Enum.reverse()
    |> Enum.drop_while(&(&1.source in trailing))
    |> Enum.reverse()
  end

  defp after_words(
         [%Token{source: verb}, %Token{kind: :number}, %Token{kind: :unit}] = tokens,
         unit,
         language,
         context
       ) do
    if String.downcase(verb) in Map.get(@equal, language, []) do
      held(tl(tokens), unit, context)
    else
      after_phrases(tokens, unit, language, context)
    end
  end

  defp after_words(tokens, unit, language, context) do
    after_phrases(tokens, unit, language, context)
  end

  # The longest phrase first, since `are there in` ends with `in`.
  defp after_phrases(tokens, unit, language, context) do
    phrases = Map.get(@holding, language, @holding.en)

    @maximum_words..1//-1
    |> Enum.find(&(phrase(tokens, &1) in phrases))
    |> after_phrase(tokens, unit, context)
  end

  defp after_phrase(nil, _tokens, _unit, _context) do
    :error
  end

  defp after_phrase(count, tokens, unit, context) do
    tokens
    |> Enum.drop(count)
    |> held(unit, context)
  end

  defp phrase(tokens, count) do
    tokens
    |> Enum.take(count)
    |> Enum.map_join(" ", &String.downcase(&1.source))
  end

  # `2027年`, which is the year, `2 weeks`, `a week`, and `June`.
  defp held([%Token{kind: :number, value: year} = token, %Token{source: "年"}], unit, context)
       when year in @years do
    period([token], unit, context)
  end

  defp held([%Token{kind: :number, value: count}, %Token{kind: :unit, value: large}], unit, _)
       when is_number(count) and is_binary(large) do
    {:ok, converted(count, large, unit)}
  end

  defp held([%Token{kind: :unit, value: large}], unit, _context) when is_binary(large) do
    {:ok, converted(1, large, unit)}
  end

  defp held([%Token{} = article, %Token{kind: :unit, value: large}] = tokens, unit, context)
       when is_binary(large) do
    if Lexicon.article?(String.downcase(article.source), elem(context, 0)) do
      {:ok, converted(1, large, unit)}
    else
      period(tokens, unit, context)
    end
  end

  defp held(tokens, unit, context) do
    period(tokens, unit, context)
  end

  defp converted(count, large, unit) do
    {:convert, {:binary, :mul, {:number, count}, {:unit, large}}, {:unit, unit}}
  end

  # `days in June`, and `weeks in 2028`.
  defp period(tokens, unit, {locale, reference}) when unit in @day_long do
    tokens = Enum.drop_while(tokens, &(&1.kind == :word))

    tokens
    |> Bounds.nearest(locale, reference)
    |> days_of(tokens, unit)
  end

  defp period(_tokens, _unit, _context) do
    :error
  end

  defp days_of({:ok, {day, day}, _length}, _tokens, _unit) do
    :error
  end

  defp days_of({:ok, {first, last}, 1}, [%Token{kind: kind, value: value}], unit)
       when kind in [:temporal, :number] do
    {:ok, {:countdown, :within, %{unit: unit, period: value, first: first, last: last}}}
  end

  defp days_of(_no_period, _tokens, _unit) do
    :error
  end
end
