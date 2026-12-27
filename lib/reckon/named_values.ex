defmodule Reckon.NamedValues do
  @moduledoc false

  # A name a sheet has declared reads as its value does: `rent split 3 ways` is
  # what `€1,200 split 3 ways` is, and `days until launch` what `days until June
  # 5` is. The phrases look for an amount or a date and would pass over a word,
  # so the name is given the token of its value.

  alias Reckon.Token

  @type tokens :: %{String.t() => {atom(), term()}}

  @doc false
  # The token each name has, for the values that one token holds.
  @spec tokens(map()) :: tokens()
  def tokens(variables) do
    for {name, value} <- variables, {:ok, token} <- [token(value)], into: %{} do
      {name, token}
    end
  end

  defp token(%Money{} = money) do
    {:ok, {:money, money}}
  end

  defp token(number) when is_number(number) do
    {:ok, {:number, number}}
  end

  defp token(%Tempo{} = value) do
    with {:ok, %Date{} = date} <- Tempo.to_date(value) do
      day = %{calendar: Calendar.ISO, year: date.year, month: date.month, day: date.day}

      {:ok, {:temporal, with_time(day, Tempo.hour(value), Tempo.minute(value))}}
    end
  end

  defp token(_value) do
    :error
  end

  defp with_time(day, nil, _minute) do
    day
  end

  defp with_time(day, hour, minute) do
    Map.merge(day, %{hour: hour, minute: minute || 0})
  end

  @doc false
  # The tokens with the names in them read as their values. A name that is a word
  # of the calculation language as well is left, since only the parser can tell
  # which it is.
  @spec put([Token.t()], tokens()) :: [Token.t()]
  def put(tokens, values) when map_size(values) == 0 do
    tokens
  end

  def put(tokens, values) do
    if Enum.any?(tokens, &(&1.kind != :word and is_map_key(values, &1.source))) do
      tokens
    else
      put(tokens, values, values |> Map.keys() |> MapSet.new())
    end
  end

  defp put([], _values, _names) do
    []
  end

  defp put([token | rest] = tokens, values, names) do
    case Token.take_name(tokens, names) do
      {:ok, name, after_name} ->
        {kind, value} = Map.fetch!(values, name)
        covered = Enum.take(tokens, length(tokens) - length(after_name))
        named = Token.covering(Token.new(kind, value, name), covered)

        [named | put(after_name, values, names)]

      :error ->
        [token | put(rest, values, names)]
    end
  end
end
