defmodule Reckon.Tokenizer.Unanswered.Often do
  @moduledoc false

  # How often a line says that something is, where its days are of another rule. `monthly on
  # Friday` and `every month on Friday` are not every Friday, and do not say which of the month
  # is meant. `weekly on the last Friday` is no one thing.

  alias Almanac.Weekdays
  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.Habits
  alias Reckon.Tokenizer.PeriodDays

  @periods ~w(month quarter year)
  @every_period [:every_month, :every_year]

  @doc false
  @spec lost([Token.t()], Reckon.Tree.t(), Locales.tag()) :: String.t() | nil
  def lost(tokens, {:repeat, _every, _which, _bounds} = repeat, locale) do
    apart(tokens) || another_rule(tokens, repeat, locale)
  end

  # `quarterly on the first Monday in June` is no span.
  def lost(tokens, {:span, _from, _to}, locale) do
    if Habits.adverb_on_a_day?(tokens, locale) do
      hd(tokens).source
    end
  end

  def lost(tokens, _tree, _locale) do
    apart(tokens)
  end

  # `1か月おき` is each month to some and every second one to others.
  defp apart([%Token{kind: :unit, value: unit}, %Token{said: :apart} = apart | _rest])
       when unit in ["week" | @periods] do
    apart.source
  end

  defp apart([_token | rest]) do
    apart(rest)
  end

  defp apart([]) do
    nil
  end

  defp another_rule(tokens, {:repeat, {count, unit}, which, _bounds}, locale) do
    language = Locales.language(locale)

    if PeriodDays.recurring?(tokens, locale) do
      weekday_of_a_period(tokens, unit, which, locale)
    else
      unlike = Enum.find(tokens, &unlike?(Habits.often(&1, language), {count, unit}, which))

      unlike && unlike.source
    end
  end

  # `every Monday and every 15th` has a rule for each.
  defp another_rule(_tokens, _several, _locale) do
    nil
  end

  defp unlike?(nil, _every, _which) do
    false
  end

  defp unlike?({_often, said}, {_count, "week"}, which) when said in @periods do
    any_weekday?(which)
  end

  # `weekly meeting on Monday in June` is every Monday of June.
  defp unlike?({1, "week"}, {1, "year"}, which) do
    not (any_weekday?(which) and Keyword.has_key?(which, :months))
  end

  defp unlike?({often, said}, {count, unit}, _which) do
    (said == "week" and unit in @periods) or (said == unit and often != count)
  end

  # `every month on Friday`, and not `every Friday of the month`.
  defp weekday_of_a_period(tokens, "week", which, locale) do
    every_period? =
      tokens
      |> Enum.drop_while(&(not PeriodDays.recurring?([&1], locale)))
      |> period_and_weekday?(locale)

    if every_period? and any_weekday?(which) do
      hd(tokens).source
    end
  end

  defp weekday_of_a_period(_tokens, _unit, _which, _locale) do
    nil
  end

  defp period_and_weekday?([_every, %Token{kind: :unit, value: unit} | rest], locale)
       when unit in @periods do
    not PeriodDays.recurring?(rest, locale) and Enum.any?(rest, &weekday?(&1, locale))
  end

  # `tous les mois le vendredi`
  defp period_and_weekday?([every, %Token{kind: :word, said: nil} = article, unit | rest], locale)
       when unit.kind == :unit do
    Lexicon.every?(String.downcase("#{every.source} #{article.source}"), locale) and
      period_and_weekday?([every, unit | rest], locale)
  end

  # `毎月金曜日`
  defp period_and_weekday?([%Token{said: said} | rest], locale) when said in @every_period do
    Enum.any?(rest, &weekday?(&1, locale))
  end

  defp period_and_weekday?(_tokens, _locale) do
    false
  end

  defp any_weekday?(which) do
    which
    |> Keyword.get(:weekdays, [])
    |> Enum.any?(&match?({nil, _weekday}, &1))
  end

  defp weekday?(%Token{value: %{day_of_week: _weekday}}, _locale) do
    true
  end

  # `金曜日`
  defp weekday?(%Token{kind: kind, source: source}, locale) do
    kind == :word and match?({:ok, _weekday}, Weekdays.resolve(source, locale))
  end
end
