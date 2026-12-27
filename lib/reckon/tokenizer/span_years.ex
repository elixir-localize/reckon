defmodule Reckon.Tokenizer.SpanYears do
  @moduledoc false

  # `June 1 to June 5, 2026`, whose year is said once and is that of both ends.
  # Read on its own the first would be in the year nearest today.
  #
  # `December 20 to January 5, 2027` begins the year before. `June 5 - June 1,
  # 2026` may be a difference with the later day first, so there the nearer of
  # the two years is taken.

  alias Reckon.Token

  @joining [:to, :minus, :intersect]

  # `zwischen dem 1. Juni und dem 5. Juni 2027`
  @articles ~w(the dem den der zum le el)

  @doc false
  @spec join([Token.t()]) :: [Token.t()]
  def join([%Token{} = near, %Token{value: joiner} = joining | rest]) when joiner in @joining do
    {articles, after_articles} = Enum.split_while(rest, &(&1.source in @articles))

    case after_articles do
      [%Token{} = far | more] ->
        {near, far} = share(near, far, joiner)
        [near, joining | articles] ++ join([far | more])

      [] ->
        [near, joining | rest]
    end
  end

  def join([token | rest]) do
    [token | join(rest)]
  end

  def join([]) do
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
