defmodule Reckon.RuleText do
  @moduledoc """
  The rule of a repeat as the text of an RFC 5545 `RRULE`, and back.

  The engine holds a rule as data. A test says which one it expects as text, since that is
  short and is written by none of the code it checks.

  """

  @frequencies [day: "DAILY", week: "WEEKLY", month: "MONTHLY", year: "YEARLY"]
  @weekdays ~w(MO TU WE TH FR SA SU)

  @parts [
    freq: "FREQ",
    interval: "INTERVAL",
    bymonth: "BYMONTH",
    bymonthday: "BYMONTHDAY",
    byday: "BYDAY",
    bysetpos: "BYSETPOS",
    count: "COUNT",
    until: "UNTIL"
  ]

  @doc """
  A rule as text, with its parts in one order.

  ### Arguments

  * `rule` is a rule, or anything else, which is returned as it is.

  ### Returns

  * The text of the rule.

  ### Example

      iex> Reckon.RuleText.text(%{freq: :month, byday: [{2, 2}], count: 5})
      "FREQ=MONTHLY;BYDAY=2TU;COUNT=5"

  """
  @spec text(term()) :: term()
  def text(%{freq: _frequency} = rule) do
    [] = Map.keys(rule) -- Keyword.keys(@parts)

    Enum.map_join(
      Enum.filter(@parts, fn {key, _name} -> is_map_key(rule, key) end),
      ";",
      fn {key, name} -> "#{name}=#{written(key, Map.fetch!(rule, key))}" end
    )
  end

  def text(other) do
    other
  end

  @doc """
  The rule that a text says.

  ### Arguments

  * `text` is the text of a rule, as `text/1` writes it.

  ### Returns

  * The rule.

  ### Example

      iex> Reckon.RuleText.rule("FREQ=WEEKLY;BYDAY=MO;UNTIL=2027-01-01")
      %{freq: :week, byday: [{nil, 1}], until: ~D[2027-01-01]}

  """
  @spec rule(String.t()) :: map()
  def rule(text) do
    for part <- String.split(text, ";"), into: %{} do
      [name, value] = String.split(part, "=")
      {key, ^name} = List.keyfind(@parts, name, 1)

      {key, read(key, value)}
    end
  end

  defp written(:freq, frequency) do
    Keyword.fetch!(@frequencies, frequency)
  end

  defp written(:byday, days) do
    Enum.map_join(days, ",", fn {position, day} -> "#{position}#{Enum.at(@weekdays, day - 1)}" end)
  end

  defp written(key, numbers) when key in [:bymonth, :bymonthday, :bysetpos] do
    Enum.join(numbers, ",")
  end

  defp written(_key, value) do
    to_string(value)
  end

  defp read(:freq, name) do
    {frequency, ^name} = List.keyfind(@frequencies, name, 1)
    frequency
  end

  defp read(:byday, days) do
    for day <- String.split(days, ",") do
      {position, name} = String.split_at(day, -2)

      {position(position), Enum.find_index(@weekdays, &(&1 == name)) + 1}
    end
  end

  defp read(key, numbers) when key in [:bymonth, :bymonthday, :bysetpos] do
    numbers
    |> String.split(",")
    |> Enum.map(&String.to_integer/1)
  end

  defp read(:until, date) do
    Date.from_iso8601!(date)
  end

  defp read(_key, number) do
    String.to_integer(number)
  end

  defp position("") do
    nil
  end

  defp position(number) do
    String.to_integer(number)
  end
end
