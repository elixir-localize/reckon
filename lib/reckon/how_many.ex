defmodule Reckon.HowMany do
  @moduledoc false

  # How many of one unit there are in another, or in a period: `how many hours in
  # a week`, `days in June`, `wie viele Tage hat ein Jahr`, `1週間は何時間`.
  #
  # The smaller unit comes first, where a conversion has it last, so a line read
  # in order answered with the share of a week that an hour is.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.Bounds
  alias Reckon.Temporal.Within
  alias Reckon.Tree.Build

  @numbers_of Language.entries(:how_many_numbers_of)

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
  defp asked([period, %Token{value: :of_reversed}, %Token{source: number}], language, context)
       when is_map_key(@numbers_of, number) and trait?(language, :particles) do
    held([period], Map.fetch!(@numbers_of, number), context)
  end

  # `1週間は何時間`, `6月は何日`
  defp asked(tokens, language, context) when trait?(language, :particles) do
    {held, rest} = Enum.split_while(tokens, &(&1.said not in [:topic, :at]))

    case rest do
      [_particle, %Token{said: :what}, %Token{kind: :unit, value: unit} | rest] ->
        if Enum.all?(rest, &(&1.source in Language.fetch!(:how_many_trailing, language))) do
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
    String.downcase(holding.source) in Language.get(:how_many_holding, language, []) and
      String.downcase(one.source) in Language.get(:how_many_one, language, [])
  end

  defp in_one?(_tokens, _language) do
    false
  end

  defp without_trailing(tokens, language) do
    trailing = Language.get(:how_many_trailing, language, [])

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
    if String.downcase(verb) in Language.get(:how_many_equal, language, []) do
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
    phrases = Language.fetch!(:how_many_holding, language)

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
  defp held([%Token{kind: :number, value: year} = token, %Token{said: :year}], unit, context)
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
    {:convert, Build.quantity(count, large), {:unit, unit}}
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

  defp days_of({:ok, _days, 1}, [%Token{kind: :number, value: year}], unit) do
    {:ok, {:convert, {:year, year}, {:unit, unit}}}
  end

  defp days_of({:ok, _days, 1}, [%Token{kind: :temporal, value: period}], unit) do
    {:ok, {:convert, Build.moment(period), {:unit, unit}}}
  end

  defp days_of(_no_period, _tokens, _unit) do
    :error
  end
end
