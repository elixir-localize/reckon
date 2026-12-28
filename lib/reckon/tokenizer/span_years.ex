defmodule Reckon.Tokenizer.SpanYears do
  @moduledoc false

  # `June 1 to June 5, 2026`, whose year is said once and is that of both ends.
  # Read on its own the first would be in the year nearest today.
  #
  # `December 20 to January 5, 2027` begins the year before. `June 5 - June 1,
  # 2026` may be a difference with the later day first, so there the nearer of
  # the two years is taken.
  #
  # The day of `every June 5 until December 30, 2028` is in no one year, and neither
  # is the second of `every Monday and June 5 until December 30, 2028`.

  alias Reckon.{Lexicon, Locales, Token}

  @joining [:to, :minus, :intersect]

  # `zwischen dem 1. Juni und dem 5. Juni 2027`
  @articles ~w(the dem den der zum le el)

  @links ~w(and or und oder et ou y o e , と や か 、)

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join([%Token{} = every, %Token{} = day | rest], locale) do
    if Lexicon.every?(String.downcase(every.source), locale) do
      {days, rest} = more_days(rest)
      [every, day | days] ++ join(rest, locale)
    else
      joined([every, day | rest], locale)
    end
  end

  def join(tokens, locale) do
    joined(tokens, locale)
  end

  # The days that are of the repeat too.
  defp more_days([%Token{} = link, %Token{} = day | rest] = tokens) do
    {articles, days} = Enum.split_while([day | rest], &(&1.source in @articles))

    case {String.downcase(link.source) in @links, days} do
      {true, [%Token{kind: kind} = day | rest]} when kind in [:temporal, :ordinal, :number] ->
        {more, rest} = more_days(rest)
        {[link | articles] ++ [day | more], rest}

      _no_day ->
        {[], tokens}
    end
  end

  defp more_days(tokens) do
    {[], tokens}
  end

  defp joined([%Token{} = near, %Token{value: joiner} = joining | rest], locale)
       when joiner in @joining do
    {articles, after_articles} = Enum.split_while(rest, &(&1.source in @articles))

    case after_articles do
      [%Token{} = far | more] ->
        {near, far} = share(near, far, joiner)
        [near, joining | articles] ++ join([far | more], locale)

      [] ->
        [near, joining | rest]
    end
  end

  defp joined([token | rest], locale) do
    [token | join(rest, locale)]
  end

  defp joined([], _locale) do
    []
  end

  defp share(%Token{kind: :temporal} = near, %Token{kind: :temporal} = far, joiner) do
    cond do
      yearless?(near.value) and dated?(far.value) ->
        {in_year(near, year(near.value, far.value, joiner)), far}

      dated?(near.value) and yearless?(far.value) ->
        {near, in_year(far, later_year(near.value, far.value, joiner))}

      true ->
        {near, far}
    end
  end

  defp share(near, far, _joiner) do
    {near, far}
  end

  defp yearless?(fields) do
    is_map(fields) and is_map_key(fields, :month) and is_map_key(fields, :day) and
      not is_map_key(fields, :year) and not is_map_key(fields, :relative)
  end

  defp dated?(fields) do
    is_map(fields) and is_map_key(fields, :month) and is_map_key(fields, :day) and
      is_map_key(fields, :year)
  end

  defp in_year(%Token{value: fields} = token, year) do
    %{token | value: Map.put(fields, :year, year)}
  end

  # `December 20, 2026 to January 5` ends the year after.
  defp later_year(near, far, joiner) do
    cond do
      {near.month, near.day} <= {far.month, far.day} -> near.year
      joiner == :minus and near.month - far.month < 6 -> near.year
      true -> near.year + 1
    end
  end

  defp year(near, far, joiner) do
    cond do
      {near.month, near.day} <= {far.month, far.day} -> far.year
      joiner == :minus and near.month - far.month < 6 -> far.year
      true -> far.year - 1
    end
  end
end
