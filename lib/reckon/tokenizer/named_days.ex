defmodule Reckon.Tokenizer.NamedDays do
  @moduledoc false

  # Weekdays that name one day: `6 PM on Friday`, `next Friday`, `Monday of next
  # week`. A weekday alone is the coming one, and today where it is today's.
  #
  # A line that says `every` has its weekdays read by
  # `Reckon.Temporal.Recurrence`, as has `last Friday of June`.
  #
  # The short names are words of their own in most languages, `sun` and `sat`,
  # German `so` and Spanish `mar`. One is a day only beside a time, a week or a
  # word such as `next`.

  alias Almanac.Weekdays
  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Tokenizer.PeriodDays

  @date_fields [:year, :month, :day]

  # Any week from a Monday, for the full name of each weekday.
  @monday ~D[2026-01-05]

  @doc false
  @spec join([Token.t()], Locales.locale()) :: [Token.t()]
  def join(tokens, locale) do
    if PeriodDays.recurring?(tokens, locale) do
      tokens
    else
      joined(tokens, [], locale)
    end
  end

  # `before` holds the tokens already passed, the latest first.
  defp joined([], before, _locale) do
    Enum.reverse(before)
  end

  defp joined([token | rest] = tokens, before, locale) do
    case named(tokens, locale) do
      {:ok, value, covered, rest} ->
        joined(rest, [day(value, covered) | before], locale)

      :error ->
        joined(rest, [alone(token, before, rest, locale) | before], locale)
    end
  end

  defp named(tokens, locale) do
    with :error <- in_week(tokens, locale) do
      said(tokens, locale)
    end
  end

  # The words around the day are left out of its source, where `last` would be
  # read as a position by whatever looks at the words of the line.
  defp day(value, covered) do
    source =
      covered
      |> Enum.find(&match?(%{day_of_week: _weekday}, &1.value))
      |> source(covered)

    :temporal
    |> Token.new(value, source)
    |> Token.covering(covered)
  end

  defp source(%Token{source: source}, _covered) do
    source
  end

  defp source(nil, covered) do
    List.last(covered).source
  end

  # `Monday of next week`, `Friday next week`.
  defp in_week(
         [%Token{} = day, %Token{value: :of} = of, %Token{value: week} = last | rest],
         locale
       ) do
    in_week(day, week, [day, of, last], rest, locale)
  end

  defp in_week([%Token{value: {:week, _, _} = week} = first, %Token{} = of, day | rest], locale)
       when of.value == :of_reversed do
    in_week(day, week, [first, of, day], rest, locale)
  end

  defp in_week([%Token{value: {:week, _, _} = week} = first, %Token{} = day | rest], locale) do
    in_week(day, week, [first, day], rest, locale)
  end

  defp in_week([%Token{} = day, %Token{value: week} = last | rest], locale) do
    in_week(day, week, [day, last], rest, locale)
  end

  defp in_week(_tokens, _locale) do
    :error
  end

  defp in_week(day, {:week, offset, first}, covered, rest, locale) do
    case weekday(day, locale) do
      {:ok, fields} ->
        {weekday, time} = Map.pop!(fields, :day_of_week)
        position = Integer.mod(weekday - first, 7) + 1

        {:ok, on_day({:period_day, {{:week, first}, offset}, position}, time), covered, rest}

      :error ->
        :error
    end
  end

  defp in_week(_day, _no_week, _covered, _rest, _locale) do
    :error
  end

  defp on_day(day, %{hour: _hour} = time) do
    {:at, day, time}
  end

  defp on_day(day, _no_time) do
    day
  end

  # `次の金曜日`
  defp said([%Token{} = word, %Token{value: :of_reversed} = of, %Token{} = day | rest], locale) do
    with {:ok, fields} <- weekday(day, locale),
         {:ok, side} <- Lexicon.relative_month(word.source, :before, locale) do
      {:ok, Map.put(fields, :relative, side), [word, of, day], rest}
    end
  end

  # `next Friday`, `vendredi dernier`.
  defp said([%Token{} = first, %Token{} = second | rest], locale) do
    with :error <- said(first, second, :before, [first, second], rest, locale) do
      said(second, first, :after, [first, second], rest, locale)
    end
  end

  defp said(_tokens, _locale) do
    :error
  end

  defp said(word, %Token{value: %{day_of_week: _}} = day, position, covered, rest, locale) do
    with {:ok, fields} <- weekday(day, locale),
         {:ok, side} <- Lexicon.relative_month(String.downcase(word.source), position, locale) do
      if side != :last or position == :after or not counted?(rest) do
        {:ok, Map.put(fields, :relative, side), covered, rest}
      else
        :error
      end
    end
  end

  defp said(_word, _day, _position, _covered, _rest, _locale) do
    :error
  end

  # `last Friday of June`, `last Friday in the month` and `last Monday before June
  # 1` are counted in or from what follows, and are not the one that has been.
  defp counted?([%Token{kind: :operator} | _rest]) do
    false
  end

  defp counted?([%Token{value: value} | _rest]) when value in [:of, :before, :after] do
    true
  end

  defp counted?(rest) do
    Enum.any?(rest, &period?/1)
  end

  defp period?(%Token{kind: :unit, value: unit}) do
    unit in ["month", "quarter", "year"]
  end

  defp period?(%Token{kind: :temporal, value: {:deictic, {_period, _offset}}}) do
    true
  end

  defp period?(%Token{kind: :temporal, value: %{} = fields}) do
    not is_map_key(fields, :day) and
      (is_map_key(fields, :month) or is_map_key(fields, :quarter) or is_map_key(fields, :year))
  end

  defp period?(_token) do
    false
  end

  defp alone(%Token{value: %{day_of_week: weekday}} = token, before, rest, locale) do
    if weekday_only?(token.value) and one_day?(token.source, locale) and
         (is_map_key(token.value, :hour) or full?(token.source, weekday, locale) or
            timed?(before, rest, locale)) do
      %{token | value: Map.put(token.value, :relative, :this)}
    else
      token
    end
  end

  defp alone(token, _before, _rest, _locale) do
    token
  end

  # `6 PM on Fri`, `Fri 6 PM`, `Mon to Fri`.
  defp timed?([%Token{value: :to}, %Token{value: %{day_of_week: _weekday}} | _], _rest, _locale) do
    true
  end

  defp timed?(_before, [%Token{value: :to}, %Token{value: %{day_of_week: _weekday}} | _], _locale) do
    true
  end

  defp timed?([%Token{} = word, %Token{} = time | _before], rest, locale) do
    time?(word) or time?(List.first(rest)) or
      (time?(time) and String.downcase(word.source) in Lexicon.on_day(locale))
  end

  defp timed?(before, rest, _locale) do
    time?(List.first(before)) or time?(List.first(rest))
  end

  defp time?(%Token{kind: :temporal, value: %{hour: _hour} = fields}) do
    not Enum.any?(@date_fields, &is_map_key(fields, &1))
  end

  defp time?(_token) do
    false
  end

  # `Monday, Wednesday` is one token of the date parser's, and is no one day.
  defp one_day?(source, locale) do
    source
    |> String.split(~r/[^\p{L}\p{M}]+/u, trim: true)
    |> Enum.count(&match?({:ok, _weekday}, Weekdays.resolve(&1, locale)))
    |> Kernel.<(2)
  end

  defp full?(source, weekday, locale) do
    case Localize.Calendar.localize(Date.add(@monday, weekday - 1), :day_of_week, locale: locale) do
      {:ok, name} -> full_name?(name, source)
      name when is_binary(name) -> full_name?(name, source)
      _error -> false
    end
  end

  defp full_name?(name, source) do
    String.contains?(String.downcase(source), String.downcase(name))
  end

  defp weekday(%Token{kind: :temporal, value: %{day_of_week: _weekday} = fields}, _locale) do
    if weekday_only?(fields) do
      {:ok, fields}
    else
      :error
    end
  end

  # The date scanner leaves the `月曜日` of `来週の月曜日` a word.
  defp weekday(%Token{kind: :word, source: source}, locale) do
    with {:ok, weekday} <- Weekdays.resolve(source, locale) do
      if full?(source, weekday, locale) do
        {:ok, %{day_of_week: weekday}}
      else
        :error
      end
    end
  end

  defp weekday(_token, _locale) do
    :error
  end

  defp weekday_only?(fields) do
    not Enum.any?(@date_fields, &is_map_key(fields, &1))
  end
end
