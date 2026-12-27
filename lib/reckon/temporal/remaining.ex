defmodule Reckon.Temporal.Remaining do
  @moduledoc false

  # What is left of the period it is now: `days left this month`, `wie viele Tage
  # noch dieses Jahr`, `combien de jours reste-t-il cette année`, `今年の残り日数`.
  #
  # Days are counted to the last day of the period, so none are left on it, and
  # hours to the moment that the period is over.

  alias Reckon.{Lexicon, Locales, Token}

  @marks ["?", "？"]

  @left %{
    en: ~w(left remaining remain),
    de: ~w(noch übrig bleiben verbleiben verbleibende verbleibenden),
    fr: ~w(reste-t-il restent restants restant restantes reste),
    es: ~w(quedan faltan restan restantes que queda)
  }

  @around %{
    en: ~w(are there is do we i have in of for the),
    de: ~w(gibt es sind hat haben wir in im der des),
    fr: ~w(il y a en dans de du le la l' l’ avant),
    es: ~w(hay en de del el la le al)
  }

  # What follows the period in Japanese.
  @asked %{
    "はあと何日" => "day",
    "あと何日" => "day",
    "の残り日数" => "day",
    "の残りの日数" => "day",
    "は残り何日" => "day",
    "はあと何週間" => "week",
    "はあと何か月" => "month",
    "はあと何ヶ月" => "month",
    "はあと何時間" => "hour",
    "の残り時間" => "hour",
    "はあと何分" => "minute"
  }

  @days ~w(day week month)
  @clock ~w(hour minute second)
  @periods %{
    "week" => :week,
    "month" => :month,
    "quarter" => :quarter,
    "year" => :year
  }

  @doc false
  @spec match([Token.t()], keyword()) :: {:ok, {:countdown, :between, map()}} | :error
  def match(tokens, options) do
    locale = Keyword.fetch!(options, :locale)
    tokens = Enum.reject(tokens, &(&1.source in @marks))

    case left(tokens, Locales.language(locale), locale) do
      {:ok, unit, period} -> counted(unit, period)
      :error -> :error
    end
  end

  @doc false
  # Whether a word says that what is left is asked for.
  @spec left?(String.t(), Locales.tag()) :: boolean()
  def left?(word, locale) do
    word in Map.get(@left, Locales.language(locale), ["残り"])
  end

  defp left([%Token{kind: :temporal} = period | rest], :ja, _locale) do
    asked =
      rest
      |> Enum.map_join(& &1.source)
      |> String.replace(~r/(ですか|です|ありますか|か)$/u, "")

    with {:ok, unit} <- Map.fetch(@asked, asked) do
      {:ok, unit, period}
    end
  end

  defp left(_tokens, :ja, _locale) do
    :error
  end

  defp left(tokens, language, locale) do
    words = Enum.map(tokens, &String.downcase(&1.source))
    said = Map.fetch!(@left, language) ++ Map.fetch!(@around, language)

    if Enum.any?(words, &left?(&1, locale)) do
      tokens
      |> Enum.drop_while(&Lexicon.how_many?(String.downcase(&1.source), locale))
      |> Enum.reject(&(String.downcase(&1.source) in said))
      |> unit_and_period()
    else
      :error
    end
  end

  defp unit_and_period([%Token{kind: :unit, value: unit}, %Token{} = period]) do
    {:ok, unit, period}
  end

  defp unit_and_period(_tokens) do
    :error
  end

  # `in the year`
  defp counted(unit, %Token{kind: :unit, value: period}) when is_map_key(@periods, period) do
    ends(unit, @periods[period])
  end

  defp counted(unit, %Token{kind: :temporal, value: {:deictic, :today}}) do
    ends(unit, :day)
  end

  defp counted(unit, %Token{kind: :temporal, value: {:deictic, {period, 0}}})
       when period != :weekend do
    ends(unit, period)
  end

  defp counted(unit, %Token{kind: :temporal, value: {:week, 0, first_day}}) when unit in @days do
    slots(unit, {:period_day, {:week, 0, first_day}, -1})
  end

  defp counted(unit, %Token{kind: :temporal, value: {:week, 0, first_day}}) when unit in @clock do
    slots(unit, {:week, 1, first_day})
  end

  defp counted(_unit, _period) do
    :error
  end

  defp ends(unit, :day) when unit in @clock do
    slots(unit, {:deictic, :tomorrow})
  end

  defp ends(unit, period) when unit in @clock and period != :week do
    slots(unit, {:deictic, {period, 1}})
  end

  defp ends(unit, period) when unit in @days and period not in [:day, :week] do
    slots(unit, {:period_day, {period, 0}, -1})
  end

  defp ends(_unit, _period) do
    :error
  end

  defp slots(unit, to) do
    {:ok, {:countdown, :between, %{unit: unit, from: nil, to: to, either?: false}}}
  end
end
