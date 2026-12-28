defmodule Reckon.Temporal.Recurrence.DaysAway do
  @moduledoc false

  # So many days before or after a day that comes round: `3 days before the end of
  # every month`, `2 Tage nach dem 15. jedes Monats`, `毎月末の3日前`.
  #
  # The count is taken out of the line, which then says the day alone, and the rule
  # of that day is moved by it. RFC 5545 counts days back from the end of a month,
  # so three before the last is `BYMONTHDAY=-4`, and Tempo works out which day that
  # is in each. What no such rule says is `{:moved, rule, days}`, the days of a rule
  # each so many later: three before the last Friday of a month is in no fixed place
  # in it, and Easter in none in its year.

  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.{Bounds, CountedDay}

  @days %{day: 1, week: 7}

  # Every month has this many days.
  @shortest_month 28

  @articles ~w(les los las)
  @lengths ~w(for für während pendant durante)

  # A day is so many days from another, and not so many of these.
  @parts_of_a_day ~w(hour minute second)

  # What is a stretch of days, and no one day to count from.
  @weekend "SA,SU"
  @workdays 5

  @weekdays ~w(MO TU WE TH FR SA SU)

  # A year without a leap day and one with it.
  @years [2027, 2028]

  @doc false
  @spec split([Token.t()], Locales.tag()) ::
          {:ok, [Token.t()], integer() | nil} | {:error, :not_a_day}
  def split(tokens, locale) do
    if Enum.any?(tokens, &(every?(&1, locale) or &1.value == :per_reversed)) do
      find([], tokens, locale)
    else
      {:ok, tokens, nil}
    end
  end

  defp find(before, [], _locale) do
    {:ok, Enum.reverse(before), nil}
  end

  defp find(before, [token | rest] = tokens, locale) do
    case counted(before, tokens, locale) do
      {:ok, line, days} -> {:ok, line, days}
      {:error, _reason} = error -> error
      :error -> find([token | before], rest, locale)
    end
  end

  defp counted(before, tokens, locale) do
    if counts?(List.first(before), locale) do
      :error
    else
      with {:ok, count, rest} <- days(tokens, locale),
           {:ok, sign, day} <- side(rest, before, locale) do
        taken_out(count, Enum.reverse(without_of(before)), day, sign, locale)
      end
    end
  end

  defp taken_out(count, before, day, sign, locale) do
    if is_nil(count) or excepted?(before, day, locale) do
      {:error, :not_a_day}
    else
      {:ok, before ++ day, sign * count}
    end
  end

  # The days of `every Monday except 3 days before Christmas` are counted from no
  # day of the repeat. The Japanese `クリスマスの3日前を除く` has a particle first.
  defp excepted?(before, rest, locale) do
    Enum.any?(Lexicon.exceptions(locale), fn {phrase, side} ->
      count = length(phrase)

      (side != :after and said?(before, phrase, count)) or
        (side != :before and said?(Enum.take(rest, count + 1), phrase, count))
    end)
  end

  defp said?(tokens, phrase, count) do
    chunks =
      tokens
      |> words()
      |> Enum.chunk_every(count, 1, :discard)

    phrase in chunks
  end

  # A month or a year is no number of days, and an hour is not one day from another.
  defp days([%Token{kind: :number}, %Token{kind: :unit, value: unit} | rest], _locale)
       when unit in @parts_of_a_day do
    {:ok, nil, rest}
  end

  defp days(tokens, locale) do
    case CountedDay.amount(tokens, locale) do
      {:ok, {unit, count}, rest} when is_map_key(@days, unit) ->
        {:ok, count * Map.fetch!(@days, unit), rest}

      _no_days ->
        :error
    end
  end

  # `every 3 days after June 5` is a spacing, and `for 3 days` a length.
  defp counts?(nil, _locale) do
    false
  end

  defp counts?(token, locale) do
    Locales.language(locale) != :ja and
      (every?(token, locale) or word(token) in @articles or word(token) in @lengths)
  end

  # Japanese has the day first, `毎月10日の3日前`, and what it runs from or to after that.
  defp side(rest, before, locale) do
    if Locales.language(locale) == :ja do
      japanese_side(rest, before)
    else
      case Bounds.side(rest, locale) do
        {:ok, sign, _with_article} -> {:ok, sign, without_side(rest, locale)}
        :error -> :error
      end
    end
  end

  defp japanese_side([%Token{value: side} | rest], [%Token{source: "の"} | _day])
       when side in [:before, :after] do
    {:ok, sign(side), rest}
  end

  # `Reckon.Tokenizer.MovedDates` has put the 6月5日 of `毎年6月5日の3日前` last.
  defp japanese_side([%Token{value: side} | [%Token{kind: :temporal} | _] = rest], _before)
       when side in [:before, :after] do
    {:ok, sign(side), rest}
  end

  defp japanese_side(_rest, _before) do
    :error
  end

  defp sign(:before) do
    -1
  end

  defp sign(:after) do
    1
  end

  defp without_side(tokens, locale) do
    case Bounds.opening(tokens, locale) do
      {:ok, taken} -> after_side(Enum.drop(tokens, taken - 1))
      :error -> tokens
    end
  end

  # The `el` of `después del 15` says that the 15 is a day.
  defp after_side([%Token{source: "del"} = contracted | day]) do
    [%{contracted | kind: :word, value: "el", source: "el"} | day]
  end

  defp after_side([_side | day]) do
    day
  end

  defp without_of([%Token{source: "の"} | before]) do
    before
  end

  defp without_of(before) do
    before
  end

  @doc false
  # The frequency and the parts of the rule whose days are so many days later,
  # `:moved` where no rule says that, and an error where there is no day to count from.
  @spec moved({String.t(), String.t()}, integer() | nil, pos_integer()) ::
          {:ok, {String.t(), String.t()}} | :moved | {:error, :not_a_day}
  def moved(rule, nil, _interval) do
    {:ok, rule}
  end

  def moved({_frequency, parts} = rule, away, interval) do
    if one_day?(parts) do
      in_a_rule(rule, away, interval)
    else
      {:error, :not_a_day}
    end
  end

  defp one_day?(parts) do
    weekdays = Regex.run(~r/BYDAY=([^;]+)/, parts)

    cond do
      is_nil(weekdays) -> String.contains?(parts, "BYMONTHDAY=")
      List.last(weekdays) == @weekend -> false
      true -> length(String.split(List.last(weekdays), ",")) < @workdays
    end
  end

  defp in_a_rule({"WEEKLY", "BYDAY=" <> days}, away, 1) do
    codes = String.split(days, ",")

    {:ok, {"WEEKLY", "BYDAY=" <> Enum.map_join(codes, ",", &weekday(&1, away))}}
  end

  defp in_a_rule({frequency, parts}, away, interval) do
    case Regex.run(~r/^(?:BYMONTH=([\d,]+);)?BYMONTHDAY=(-?\d+)$/, parts) do
      [_all, "", day] ->
        monthly(frequency, String.to_integer(day), away, interval)

      [_all, months, day] ->
        in_months(frequency, months, String.to_integer(day), away)

      nil ->
        :moved
    end
  end

  defp weekday(code, away) do
    index = Enum.find_index(@weekdays, &(&1 == code))

    Enum.at(@weekdays, Integer.mod(index + away, 7))
  end

  # Past either end of a month the days are counted from that end, in the month
  # beside it, which is one that a rule of every month has.
  defp monthly(frequency, day, away, interval) do
    {moved, crossed?} = month_day(day, away)

    if reached?(day, moved) and (not crossed? or interval == 1) do
      {:ok, {frequency, "BYMONTHDAY=#{moved}"}}
    else
      :moved
    end
  end

  defp month_day(day, away) when day > 0 and day + away < 1 do
    {day + away - 1, true}
  end

  defp month_day(day, away) when day < 0 and day + away > -1 do
    {day + away + 1, true}
  end

  defp month_day(day, away) do
    {day + away, false}
  end

  defp reached?(day, moved) do
    abs(day) <= @shortest_month and abs(moved) <= @shortest_month
  end

  defp in_months(frequency, months, day, away) do
    {moved, crossed?} = month_day(day, away)

    cond do
      not crossed? and reached?(day, moved) -> {:ok, {frequency, month_days(months, moved)}}
      String.contains?(months, ",") -> :moved
      true -> on_date(frequency, String.to_integer(months), day, away)
    end
  end

  # `3 days before every June 1` is May 29, in a leap year too.
  defp on_date(frequency, month, day, away) do
    dates =
      for year <- @years, {:ok, date} <- [date(year, month, day)] do
        moved = Date.add(date, away)

        {moved.month, moved.day}
      end

    case dates do
      [{month, day}, {month, day}] -> {:ok, {frequency, month_days(month, day)}}
      _different -> :moved
    end
  end

  defp date(year, month, -1) do
    {:ok, Date.end_of_month(Date.new!(year, month, 1))}
  end

  defp date(year, month, day) do
    Date.new(year, month, day)
  end

  defp month_days(months, day) do
    "BYMONTH=#{months};BYMONTHDAY=#{day}"
  end

  defp every?(token, locale) do
    Lexicon.every?(word(token), locale)
  end

  defp words(tokens) do
    Enum.map(tokens, &word/1)
  end

  defp word(%Token{source: source}) do
    String.downcase(source)
  end
end
