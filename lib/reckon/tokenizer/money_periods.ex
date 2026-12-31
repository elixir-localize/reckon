defmodule Reckon.Tokenizer.MoneyPeriods do
  @moduledoc false

  # The length of time an amount is for, and what it comes to over another: `1000
  # € im Monat`, `1000 € al mes`, `$1,000 a month for a year`, `$60,000 a year per
  # month`, `$60,000 a year in monthly`.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token}

  @dividing [:divide, :per]
  @lengths ~w(minute hour day week month quarter year)

  # A length of time on a day of the month is when it is, `2 Wochen im Juni`.
  @longer ~w(day week month quarter year)

  @adverbs Language.entries(:money_periods_adverbs)

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    joined(tokens, %{language: Locales.language(locale), locale: locale})
  end

  # `€30/日は月にいくら`, where `月` might have been a Monday.
  @doc false
  @spec asked([Token.t()], Locales.tag()) :: [Token.t()]
  def asked(tokens, locale) do
    if trait?(Locales.language(locale), :particles) do
      asked_month(tokens)
    else
      tokens
    end
  end

  defp asked_month([
         %Token{kind: :unit} = unit,
         %Token{value: :to} = to,
         %Token{said: :month, kind: :word} = month,
         %Token{said: asked} = question | rest
       ])
       when asked in [:at, :by, :how_much] do
    [unit, to, %{month | kind: :unit, value: "month", alternatives: []}, question | rest]
  end

  defp asked_month([token | rest]) do
    [token | asked_month(rest)]
  end

  defp asked_month([]) do
    []
  end

  # `$60,000 a year per month`, and the rates that a length of time follows.
  defp joined(
         [
           %Token{kind: :money} = money,
           %Token{value: role} = per,
           %Token{kind: :unit, value: length} = unit | rest
         ],
         context
       )
       when role in @dividing and length in @lengths do
    [money, per, unit | after_rate(rest, money, context)]
  end

  # `60k a year per month`
  defp joined(
         [
           %Token{kind: :number} = number,
           %Token{value: per_first} = per,
           %Token{kind: :unit, value: first} = unit,
           %Token{value: per_second} = to,
           %Token{kind: :unit, value: second} = other | rest
         ],
         context
       )
       when per_first in @dividing and per_second in [:to | @dividing] and first in @longer and
              second in @longer do
    [number, per, unit | target(to, other, number)] ++ joined(rest, context)
  end

  # `8 hours a day for a week`
  defp joined(
         [
           %Token{kind: :unit} = amount,
           %Token{value: :per} = per,
           %Token{kind: :unit} = unit | rest
         ],
         context
       ) do
    [amount, per, unit | one_length(rest, context)]
  end

  # `8 Stunden am Tag für eine Woche`
  defp joined([%Token{kind: :unit, value: unit} = amount | rest], context)
       when unit not in @longer do
    each_length(amount, rest, context)
  end

  # `3 veces a la semana`, `3 Mal im Monat`
  defp joined(
         [%Token{kind: :number} = number, %Token{source: source} = times | rest],
         %{language: language} = context
       )
       when is_binary(source) do
    if String.downcase(source) in Language.get(:money_periods_times, language, []) do
      [number | each_length(times, rest, context)]
    else
      [number | joined([times | rest], context)]
    end
  end

  defp joined([%Token{kind: :money} = money | rest], context) do
    each_length(money, rest, context)
  end

  defp joined([token | rest], context) do
    [token | joined(rest, context)]
  end

  defp joined([], _context) do
    []
  end

  defp each_length(money, rest, context) do
    phrase = Enum.find(Language.get(:money_periods_each, context.language, []), &each?(rest, &1))

    if is_nil(phrase) do
      [money | joined(rest, context)]
    else
      {words, rest} = Enum.split(rest, length(phrase))
      per = Token.new(:keyword, :per, Enum.map_join(words, " ", & &1.source))

      joined([money, Token.covering(per, words) | rest], context)
    end
  end

  defp each?(rest, phrase) do
    {words, rest} = Enum.split(rest, length(phrase))

    Enum.map(words, &String.downcase(&1.source)) == phrase and
      match?([%Token{kind: :unit, value: unit} | _] when unit in @lengths, rest)
  end

  defp after_rate([%Token{value: role} = per, %Token{kind: :unit} = unit | rest], money, context)
       when role in @dividing do
    if unit.value in @lengths do
      target(per, unit, money) ++ rest
    else
      [per | joined([unit | rest], context)]
    end
  end

  defp after_rate([%Token{value: :to} = to, %Token{source: source} = adverb], money, _context)
       when is_map_key(@adverbs, source) do
    target(to, %{adverb | kind: :unit, value: Map.fetch!(@adverbs, source)}, money)
  end

  # `20 €/día al mes`
  defp after_rate(rest, money, context) do
    phrase = Enum.find(Language.get(:money_periods_each, context.language, []), &each?(rest, &1))

    if is_nil(phrase) do
      one_length(rest, context)
    else
      {[first | _] = words, [unit | rest]} = Enum.split(rest, length(phrase))

      first
      |> Token.covering(words)
      |> target(unit, money)
      |> Kernel.++(rest)
    end
  end

  # In the same currency, for the other length of time.
  defp target(to, unit, amount) do
    [
      %{to | kind: :keyword, value: :to, alternatives: []},
      one_of(amount),
      Token.new(:operator, :divide, ""),
      unit
    ]
  end

  defp one_of(%Token{kind: :money, value: money}) do
    Token.new(:currency, money.currency, "")
  end

  defp one_of(_number) do
    Token.new(:number, 1, "")
  end

  # `for a year` is for one of them, and no rate by the year.
  defp one_length(
         [%Token{} = word, %Token{} = article, %Token{kind: :unit} = unit | rest],
         context
       ) do
    articles = Language.get(:money_periods_articles, context.language, [])

    if Lexicon.after_rate?(word.source, context.locale) and
         String.downcase(article.source) in articles do
      [word, %{article | kind: :number, value: 1, alternatives: []}, unit | joined(rest, context)]
    else
      [word | joined([article, unit | rest], context)]
    end
  end

  defp one_length(rest, context) do
    joined(rest, context)
  end
end
