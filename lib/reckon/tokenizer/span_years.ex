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

  @doc false
  @spec join([Token.t()]) :: [Token.t()]
  def join([%Token{} = near, %Token{value: joiner} = joining, %Token{} = far | rest])
      when joiner in @joining do
    [with_year(near, far.value, joiner), joining | join([far | rest])]
  end

  def join([token | rest]) do
    [token | join(rest)]
  end

  def join([]) do
    []
  end

  defp with_year(
         %Token{kind: :temporal, value: %{month: _, day: _} = fields} = near,
         %{year: _, month: _, day: _} = far,
         joiner
       )
       when not is_map_key(fields, :year) and not is_map_key(fields, :relative) do
    %{near | value: Map.put(fields, :year, year(fields, far, joiner))}
  end

  defp with_year(near, _far, _joiner) do
    near
  end

  defp year(near, far, joiner) do
    cond do
      {near.month, near.day} <= {far.month, far.day} -> far.year
      joiner == :minus and near.month - far.month < 6 -> far.year
      true -> far.year - 1
    end
  end
end
