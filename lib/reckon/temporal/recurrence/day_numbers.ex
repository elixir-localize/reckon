defmodule Reckon.Temporal.Recurrence.DayNumbers do
  @moduledoc false

  # The day of every month that French and Spanish write as a bare number: `chaque 15`,
  # `tous les 15 du mois`, `cada 15 hasta marzo`. The other languages mark it, `every
  # 15th` and `jeden 15.`.
  #
  # A number is one only where nothing after it is counted by it, as the days of `chaque
  # 15 jours` are. `every 15` alone says nothing of what it counts, and is refused.

  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.Lasting

  @links ~w(et ou y o e u ,)
  @articles_of_day ~w(le el)
  @plurals_and_articles ~w(les los le el)
  @of_the ~w(du del)

  # What may follow the day.
  @follows %{
    fr: ~w(du de et ou à a jusqu'à jusqu'au jusqu'en pendant durant dès depuis sauf pour entre ,),
    es: ~w(entre del de y o e a al hasta durante desde salvo excepto menos por ,)
  }

  # Before a time, which is one of the day and not the end of a count.
  @to ~w(à a)
  @articles ~w(la las)

  @doc false
  @spec arrange([Token.t()], Locales.tag()) :: {:ok, [Token.t()]} | {:error, :not_a_day}
  def arrange(tokens, locale) do
    if Enum.any?(tokens, &every?(&1, locale)) do
      numbered(tokens, nil, Locales.language(locale), locale)
    else
      {:ok, tokens}
    end
  end

  # A number is a day after `every`, and after the article of another day, `chaque lundi
  # et le 15`. Those of `el 1 y el 15 de cada mes` are read together, as they stand.
  defp numbered([%Token{} = first, %Token{} = second | rest], before, language, locale) do
    after_every? = every?(first, locale)

    after_day? =
      word(first) in @links and word(second) in @articles_of_day and match?([_ | _], rest) and
        not match?(%Token{kind: :number}, before)

    # The 20 of `chaque vendredi 13 et 20`
    after_named? =
      word(first) in @links and second.kind == :number and
        match?(%Token{value: %{day_of_week: _, day: _}}, before)

    with {:ok, [first | rest]} <-
           day_if(
             after_every? or after_day? or after_named?,
             [first, second | rest],
             language,
             locale
           ),
         {:ok, rest} <- numbered(rest, first, language, locale) do
      {:ok, [first | rest]}
    end
  end

  defp numbered(tokens, _before, _language, _locale) do
    {:ok, tokens}
  end

  defp day_if(false, tokens, _language, _locale) do
    {:ok, tokens}
  end

  defp day_if(true, [first, %Token{} = next | rest] = tokens, language, locale) do
    {article, [number | rest]} =
      if word(next) in @plurals_and_articles and match?([_ | _], rest) do
        {[next], rest}
      else
        {[], [next | rest]}
      end

    case day(number, language) do
      {:ok, day} ->
        if day?(rest, language, locale) do
          {:ok, [first | article] ++ [day | without_month(rest)]}
        else
          alone(number, rest, tokens)
        end

      :error ->
        alone(number, rest, tokens)
    end
  end

  defp alone(%Token{kind: :number}, [], _tokens) do
    {:error, :not_a_day}
  end

  defp alone(_number, _rest, tokens) do
    {:ok, tokens}
  end

  defp day(%Token{kind: :number, value: day} = number, language)
       when day in 1..31 and is_map_key(@follows, language) do
    {:ok, %{number | kind: :ordinal}}
  end

  # The 15 of `chaque 15 à 9h`, which the scanner has as the hour that `9h` is, and
  # that of `cada 15 a las 9:00`.
  defp day(%Token{source: source} = token, language) when is_map_key(@follows, language) do
    case Integer.parse(source) do
      {day, ""} when day in 1..31 -> {:ok, %{token | kind: :ordinal, value: day}}
      _no_day -> :error
    end
  end

  defp day(_token, _language) do
    :error
  end

  defp day?([], _language, _locale) do
    true
  end

  defp day?([%Token{kind: :number}, times | _rest], _language, locale) do
    Lasting.counting?(times.source, locale)
  end

  defp day?([next | rest], language, _locale) do
    said = word(next)

    cond do
      said in @to -> time?(rest)
      said in @of_the -> match?([%Token{kind: :unit, value: "month"} | _], rest) or time?(rest)
      true -> said in Map.fetch!(@follows, language)
    end
  end

  defp time?([next | _rest]) do
    word(next) in @articles or match?(%Token{value: %{hour: _hour}}, next)
  end

  defp time?([]) do
    false
  end

  # `chaque 15 du mois`
  defp without_month([of, %Token{kind: :unit, value: "month"} | rest] = tokens) do
    if word(of) in @of_the do
      rest
    else
      tokens
    end
  end

  defp without_month(tokens) do
    tokens
  end

  defp every?(token, locale) do
    Lexicon.every?(word(token), locale)
  end

  defp word(%Token{source: source}) do
    String.downcase(source)
  end
end
