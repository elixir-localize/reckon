defmodule Reckon.Tokenizer.MixedUnits do
  @moduledoc false

  # One quantity in two or more units: `2 hours 30 minutes`, `5 ft 3 in`,
  # `1 kg and 200 g`, `2時間30分`. It becomes one number of one unit, so that
  # everything that reads a quantity reads this one.
  #
  # Each unit has to be smaller than the one before it, of the same kind, and
  # short of a whole one of it. `2 kg 3 hours` is not one quantity, and what
  # `5 km 3000 m` means is not plain enough to answer.
  #
  # The quantity is in its first unit, as the sum of its parts would be. In a
  # line with a date it is in its last, because a date moves by whole units:
  # `2 weeks 3 days after June 1` is 17 days after it.
  #
  # A month is no fixed number of days, so `1 month 3 days` is in neither unit.
  # It is a duration, which moves a date by its months and then by its days.
  #
  # The highlighter shows the parts as they are written, so only the parser asks
  # for this.

  alias Localize.Unit
  alias Reckon.{Lexicon, Locales, Token}

  # `2 hours and 30 minutes`, `2 hours, 30 minutes`.
  @joining [:intersect, :comma]

  # Units of no fixed length, with the most days each has, and those of one that
  # may come after them.
  @calendar_units %{"year" => 366, "quarter" => 92, "month" => 31}
  @clock_units %{
    "week" => :week,
    "day" => :day,
    "hour" => :hour,
    "minute" => :minute,
    "second" => :second
  }

  # How far from a whole number a converted one may be and still be it.
  @rounding 1.0e-6

  @doc false
  @spec join([Token.t()], MapSet.t(String.t()), Locales.tag()) :: [Token.t()]
  def join(tokens, variables, locale) do
    tokens
    |> with_ones(locale)
    |> join_parts(dated?(tokens, locale), {variables, @joining})
    |> Enum.map(&as_written/1)
  end

  # The article of `a month and 3 days` counts one, where it opens the line or a word such
  # as `in` is before it. `€20 a month and 3 days` is a rate.
  defp with_ones([article, %Token{kind: :unit} = unit | rest], locale) do
    [one(article, locale), unit | with_ones(rest, locale)]
  end

  defp with_ones([%Token{kind: :keyword, value: value} = before, article | rest], locale)
       when value in [:to, :after] do
    case with_ones([article | rest], locale) do
      [%Token{kind: :one} | _more] = counted -> [before | counted]
      others -> [before | others]
    end
  end

  defp with_ones(tokens, _locale) do
    tokens
  end

  defp one(%Token{kind: kind, source: source} = token, locale) when kind in [:word, :keyword] do
    if Lexicon.article?(String.downcase(source), locale) do
      %{token | kind: :one, alternatives: [{kind, token.value}]}
    else
      token
    end
  end

  defp one(token, _locale) do
    token
  end

  # One that was the first of nothing is the word that it was.
  defp as_written(%Token{kind: :one, alternatives: [{kind, value}]} = token) do
    %{token | kind: kind, value: value, alternatives: []}
  end

  defp as_written(token) do
    token
  end

  # The same in a list, `the sum of 1h 30m and 45m`, where what stands between
  # two values keeps them apart.
  @doc false
  @spec join_adjacent([Token.t()], MapSet.t(String.t()), Locales.tag()) :: [Token.t()]
  def join_adjacent(tokens, variables, locale) do
    join_parts(tokens, dated?(tokens, locale), {variables, []})
  end

  defp join_parts([], _dated?, _variables) do
    []
  end

  defp join_parts([token | rest] = tokens, dated?, variables) do
    {sign, unsigned} = unsigned(tokens)

    case parts(unsigned, nil, variables) do
      {[_first, _second | _more] = parts, more} ->
        written = Enum.take(tokens, length(tokens) - length(more))

        joined(parts, sign, written, dated?) ++ join_parts(more, dated?, variables)

      {_one_or_none, _more} ->
        [token | join_parts(rest, dated?, variables)]
    end
  end

  # `-2 hours 30 minutes` is all of it below nought.
  defp unsigned([%Token{kind: :number, value: amount} = number | rest])
       when is_number(amount) and amount < 0 do
    {-1, [%{number | value: -amount} | rest]}
  end

  defp unsigned(tokens) do
    {1, tokens}
  end

  # The parts from here on, each an amount and a unit, and what is after them.
  # Every part but the last is a whole number.
  defp parts(tokens, larger, variables) do
    case part(tokens, larger, variables) do
      {:ok, {amount, _unit} = part, rest} when is_integer(amount) ->
        {parts, rest} = more_parts(rest, part, variables)
        {[part | parts], rest}

      {:ok, part, rest} ->
        {[part], rest}

      :error ->
        {[], tokens}
    end
  end

  defp more_parts(
         [%Token{value: value} | after_joining] = rest,
         part,
         {_variables, joining} = known
       ) do
    if value in joining do
      case parts(after_joining, part, known) do
        {[], _more} -> {[], rest}
        more -> more
      end
    else
      parts(rest, part, known)
    end
  end

  defp more_parts([], _part, _known) do
    {[], []}
  end

  defp part([%Token{kind: :number, value: amount}, %Token{} = unit | rest], larger, variables)
       when is_number(amount) and amount >= 0 do
    with {:ok, name} <- own_unit(unit, larger, rest, variables) do
      fitting({amount, name}, larger, rest)
    end
  end

  # `a month and 3 days`: only the first of them can be one with an article.
  defp part([%Token{kind: :one}, %Token{} = unit | rest], nil, variables) do
    with {:ok, name} <- own_unit(unit, nil, rest, variables) do
      {:ok, {1, name}, rest}
    end
  end

  defp part(_tokens, _larger, _variables) do
    :error
  end

  defp own_unit(unit, larger, rest, {variables, _joining}) do
    if MapSet.member?(variables, unit.source) do
      :error
    else
      unit_name(unit, larger, rest)
    end
  end

  # The `m` of `2h 30m` is minutes, though it is metres anywhere else.
  defp unit_name(%Token{kind: :unit, source: "m"}, {_amount, "hour"}, _rest) do
    {:ok, "minute"}
  end

  defp unit_name(%Token{kind: :unit, value: name}, _larger, _rest) do
    {:ok, name}
  end

  # `5 ft 3 in to cm`, where `in` has nothing after it to convert to.
  defp unit_name(%Token{kind: :keyword} = token, _larger, rest) do
    if ends?(rest) do
      Token.as(token, :unit)
    else
      :error
    end
  end

  defp unit_name(_token, _larger, _rest) do
    :error
  end

  defp ends?([]) do
    true
  end

  defp ends?([%Token{kind: kind, value: value} | _rest]) do
    kind == :keyword or (kind == :operator and value != :lparen)
  end

  defp fitting(part, nil, rest) do
    {:ok, part, rest}
  end

  defp fitting({_amount, name} = part, {_larger_amount, larger}, rest) do
    if calendar?(larger) and clock?(name) do
      short_of(part, larger, rest)
    else
      smaller_unit(part, larger, rest)
    end
  end

  # `1 month 40 days` is not how anyone writes a length of time.
  defp short_of({amount, name} = part, larger, rest) do
    {:ok, days} = convert(amount, name, "day")

    if is_integer(amount) and days < Map.fetch!(@calendar_units, larger) do
      {:ok, part, rest}
    else
      :error
    end
  end

  defp smaller_unit({amount, name} = part, larger, rest) do
    case convert(1, name, larger) do
      {:ok, ratio} when ratio < 1 and amount * ratio < 1 -> {:ok, part, rest}
      _another_kind_or_too_large -> :error
    end
  end

  defp calendar?(unit) do
    is_map_key(@calendar_units, unit)
  end

  defp clock?(unit) do
    is_map_key(@clock_units, unit)
  end

  defp joined(parts, sign, written, dated?) do
    if Enum.any?(parts, fn {_amount, unit} -> calendar?(unit) end) and
         Enum.any?(parts, fn {_amount, unit} -> clock?(unit) end) do
      [duration(parts, sign, written)]
    else
      quantity(parts, sign, written, dated?)
    end
  end

  defp duration(parts, sign, written) do
    lengths =
      parts
      |> Enum.map(fn {amount, unit} -> length_of(sign * amount, unit) end)
      |> Enum.reduce([], fn {unit, amount}, lengths ->
        Keyword.update(lengths, unit, amount, &(&1 + amount))
      end)

    :duration
    |> Token.new(lengths, Enum.map_join(written, " ", & &1.source))
    |> Token.covering(written)
  end

  defp length_of(amount, "year") do
    {:year, amount}
  end

  defp length_of(amount, "quarter") do
    {:month, 3 * amount}
  end

  defp length_of(amount, "month") do
    {:month, amount}
  end

  defp length_of(amount, unit) do
    {Map.fetch!(@clock_units, unit), amount}
  end

  defp quantity([{_amount, first} | _smaller] = parts, sign, written, dated?) do
    {_amount, last} = List.last(parts)

    {amount, unit} =
      if dated? do
        whole(total(parts, last), last) || {total(parts, first), first}
      else
        {total(parts, first), first}
      end

    source = Enum.map_join(written, " ", & &1.source)

    [
      :number
      |> Token.new(sign * amount, source)
      |> Token.covering(written),
      Token.new(:unit, unit, source)
    ]
  end

  defp whole(amount, unit) do
    if abs(amount - round(amount)) < @rounding do
      {round(amount), unit}
    end
  end

  # Each part fits the one before it, so every one of them converts.
  defp total(parts, unit) do
    parts
    |> Enum.map(fn {amount, name} ->
      {:ok, converted} = convert(amount, name, unit)
      converted
    end)
    |> Enum.sum()
  end

  defp convert(amount, unit, unit) do
    {:ok, amount}
  end

  defp convert(amount, from, to) do
    with {:ok, quantity} <- Unit.new(amount, from),
         {:ok, %Unit{value: value}} <- Unit.convert(quantity, to) do
      {:ok, to_number(value)}
    end
  end

  defp to_number(%Decimal{} = value) do
    Decimal.to_float(value)
  end

  defp to_number(value) do
    value
  end

  # A date to move, or a duration that is counted from today: `in 2 weeks 3
  # days`, `2 weeks 3 days ago`, `il y a 2 heures 30 minutes`.
  defp dated?(tokens, locale) do
    Enum.any?(tokens, &(&1.kind == :temporal or &1.value in [:after, :before])) or
      Enum.any?(1..3, &counted_from_today?(Enum.take(tokens, &1), locale))
  end

  defp counted_from_today?(tokens, locale) do
    phrase = Enum.map_join(tokens, " ", &String.downcase(&1.source))

    Lexicon.role(phrase, locale) in [{:ok, :to}, {:ok, :after}, {:ok, :before}]
  end
end
