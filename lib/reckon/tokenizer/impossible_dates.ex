defmodule Reckon.Tokenizer.ImpossibleDates do
  @moduledoc false

  # Days that no month has: `June 31`, `30. Februar 2026`, `2026-02-30`,
  # `6月31日`. The date scanner claims only dates there are, so one of these
  # arrives as its parts, and `2026-02-30` as a subtraction with an answer.
  #
  # Each is made the date it was written as, which is refused with the day in
  # the reason when the line is read.

  alias Reckon.Token

  @impossible 30..31
  @years 1000..9999

  @doc false
  @spec join([Token.t()]) :: [Token.t()]
  def join([]) do
    []
  end

  def join([token | rest] = tokens) do
    case written(tokens) do
      {:malformed, count} ->
        {covered, rest} = Enum.split(tokens, count)

        [malformed(covered) | join(rest)]

      {fields, count} ->
        {covered, rest} = Enum.split(tokens, count)
        source = Enum.map_join(covered, " ", & &1.source)
        date = Token.covering(Token.new(:temporal, fields, source), covered)

        [date | join(rest)]

      nil ->
        [token | join(rest)]
    end
  end

  defp malformed([year, _dash, month, _other_dash, day] = covered) do
    source = Enum.map_join([year, month, day], "-", &String.pad_leading(&1.source, 2, "0"))

    Token.covering(Token.new(:malformed, source, source), covered)
  end

  # `2026-02-30`. The scanner has had every such date that there is.
  defp written([
         %Token{kind: :number, value: year} = first,
         %Token{value: :minus} = dash,
         %Token{kind: :number, value: month} = second,
         %Token{value: :minus} = other_dash,
         %Token{kind: :number, value: day} = third | _rest
       ])
       when year in @years and month in 1..12 and day in 29..31 and second.length == 2 do
    if together?([first, dash, second, other_dash, third]) do
      {fields(%{month: month, year: year}, day), 5}
    end
  end

  # `2026-13-01`, which is no subtraction either: nobody writes a nought in
  # front of what is taken away.
  defp written([
         %Token{kind: :number, value: year} = first,
         %Token{value: :minus} = dash,
         %Token{kind: :number, value: month, length: 2} = second,
         %Token{value: :minus} = other_dash,
         %Token{kind: :number, value: day, length: 2} = third | _rest
       ])
       when year in @years and is_integer(month) and is_integer(day) and (month < 10 or day < 10) do
    if together?([first, dash, second, other_dash, third]) do
      {:malformed, 5}
    end
  end

  # `6月31日`
  defp written([
         %Token{kind: :number, value: month},
         %Token{source: "月"},
         %Token{kind: :number, value: day},
         %Token{source: "日"} | _rest
       ])
       when month in 1..12 and day in 29..31 do
    {fields(%{month: month}, day), 4}
  end

  # `Feb 29, 2027`
  defp written([
         %Token{kind: :temporal, value: %{month: 2, day: 29} = date},
         %Token{value: :comma},
         %Token{kind: :number, value: year} | _rest
       ])
       when year in @years and not is_map_key(date, :year) do
    {Map.put(date, :year, year), 3}
  end

  # `February 30, 2026`
  defp written([
         %Token{kind: :temporal, value: %{month: _month} = month},
         %Token{kind: :number, value: day},
         %Token{value: :comma},
         %Token{kind: :number, value: year} | _rest
       ])
       when day in @impossible and year in @years and not is_map_key(month, :day) and
              not is_map_key(month, :year) do
    {fields(Map.put(month, :year, year), day), 4}
  end

  # `June 31`
  defp written([
         %Token{kind: :temporal, value: %{month: _month} = month},
         %Token{kind: :number, value: day} | _rest
       ])
       when day in @impossible and not is_map_key(month, :day) and not is_map_key(month, :year) do
    {fields(month, day), 2}
  end

  # `31. Juni`, `31 de junio`
  defp written([
         %Token{kind: :number, value: day},
         %Token{} = between,
         %Token{kind: :temporal, value: %{month: _month} = month} | _rest
       ])
       when day in @impossible and not is_map_key(month, :day) do
    if between.source == "." or between.value == :of do
      {fields(month, day), 3}
    end
  end

  # `31 June 2026`
  defp written([
         %Token{kind: :number, value: day},
         %Token{kind: :temporal, value: %{month: _month} = month} | _rest
       ])
       when day in @impossible and not is_map_key(month, :day) do
    {fields(month, day), 2}
  end

  defp written(_tokens) do
    nil
  end

  defp fields(date, day) do
    date
    |> Map.put(:day, day)
    |> Map.put_new(:calendar, Calendar.ISO)
  end

  defp together?(tokens) do
    tokens
    |> Enum.zip(Enum.drop(tokens, 1))
    |> Enum.all?(fn {token, next} -> Token.flush?(token, next) end)
  end
end
