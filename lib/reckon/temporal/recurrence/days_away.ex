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

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Said, Token}
  alias Reckon.Temporal.Recurrence.{Bounds, Distance, Moved, PeriodEnds}
  alias Reckon.Tokenizer.BesideDays

  # Every month has this many days.
  @shortest_month 28

  # `the` of `the day before`
  @the Language.words(:days_away_the)

  # A year without a leap day and one with it.
  @years [2027, 2028]

  @signs %{minus: :before, plus: :after}

  @minutes_a_day 24 * 60
  @days_of_a_weekend 2

  @type away :: Moved.away() | {:minute, integer()} | {:clock, integer()}

  @doc false
  @spec split([Token.t()], Locales.tag()) ::
          {:ok, [Token.t()], away() | nil} | {:error, :not_a_day}
  def split(tokens, locale) do
    tokens = counted_first(tokens, locale)

    if Enum.any?(tokens, &(every?(&1, locale) or &1.value == :per_reversed)) do
      find([], tokens, locale)
    else
      {:ok, tokens, nil}
    end
  end

  # `every Christmas - 3 days`, `jeden 5. Juni plus 3 Tage`
  defp counted_first(tokens, locale) do
    case Enum.split(tokens, -3) do
      {[_ | _] = day, [%Token{value: sign}, %Token{kind: :number} = count, %Token{} = unit]}
      when is_map_key(@signs, sign) and unit.kind == :unit ->
        in_order([count, unit | side_said(Map.fetch!(@signs, sign), locale)], day, locale)

      _another_line ->
        tokens
    end
  end

  # Japanese has the count last, `毎年6月5日の3日前`.
  defp in_order(counted, day, locale) do
    language = Locales.language(locale)

    if trait?(language, :particles) do
      day ++ [%{Said.token(:of, language) | kind: :keyword, value: :of_reversed} | counted]
    else
      counted ++ day
    end
  end

  defp side_said(side, locale) do
    for said <- BesideDays.side_words(side, locale), do: Token.new(:keyword, side, said)
  end

  defp find(before, [], _locale) do
    {:ok, Enum.reverse(before), nil}
  end

  defp find(before, [token | rest] = tokens, locale) do
    case counted(before, tokens, locale) do
      {:ok, line, away} -> {:ok, line, away}
      {:error, _reason} = error -> error
      :error -> find([token | before], rest, locale)
    end
  end

  defp counted(before, tokens, locale) do
    if counts?(List.first(before), locale) or spaced?(before, locale) or
         period_of_a_day?(before, tokens, locale) do
      :error
    else
      with {:ok, distance, rest} <- distance(tokens, before, locale),
           :ok <- whole(before, locale) do
        {line, away} =
          before
          |> without_of()
          |> without_the()
          |> Enum.reverse()
          |> from_edge(rest, distance, locale)

        {:ok, line, away}
      end
    end
  end

  # The day of `half a day before every Monday` is not all that is counted, where the
  # year of `every year 3 days before Christmas` is what comes round.
  defp whole([before | rest], locale) do
    part? = before.kind in [:number, :unit] or Lexicon.half?(word(before), locale)

    if part? and not Enum.any?(rest, &every?(&1, locale)) do
      {:error, :not_a_day}
    else
      :ok
    end
  end

  defp whole([], _locale) do
    :ok
  end

  # What is counted, unless that is a day that is left out, `every Monday except 3 days
  # before Christmas`, which is `LeftOut`'s.
  defp distance(tokens, before, locale) do
    case Distance.read(tokens, locale) do
      {:ok, distance, rest} -> beside(distance, rest, before, locale)
      {:error, _reason} = error -> refused(error, tokens, before, locale)
      :error -> uncounted(tokens, before, locale)
    end
  end

  # `anderthalb Stunden vor jedem Montag`, of which only the unit is known.
  defp uncounted([%Token{value: unit} | _rest] = tokens, before, locale)
       when unit in ["hour", "minute", "second"] do
    refused({:error, :not_a_day}, [hd(tokens) | tokens], before, locale)
  end

  # `2.5 days before every Monday`
  defp uncounted([%Token{kind: :number}, %Token{kind: :unit} | rest], before, locale) do
    unless_excepted(rest, before, locale)
  end

  # `days before every Monday`, or a count of them in words that are not known, but not
  # the days of `tous les 3 jours à partir du 1er juin`.
  defp uncounted([%Token{kind: :unit} | rest], before, locale) do
    if counts?(Enum.at(before, 1), locale) do
      :error
    else
      unless_excepted(rest, before, locale)
    end
  end

  defp uncounted(_tokens, _before, _locale) do
    :error
  end

  defp unless_excepted(rest, before, locale) do
    with {:ok, _sign, day} <- side(rest, before, locale) do
      if excepted?(before, day, locale) do
        :error
      else
        {:error, :not_a_day}
      end
    end
  end

  defp beside(distance, rest, before, locale) do
    with {:ok, sign, day} <- side(rest, before, locale) do
      if excepted?(before, day, locale) do
        :error
      else
        {:ok, {distance, sign}, day}
      end
    end
  end

  defp refused(error, tokens, before, locale) do
    case side(Enum.drop(tokens, 2), before, locale) do
      {:ok, _sign, _day} -> error
      :error -> :error
    end
  end

  # Three days before a weekend are before its Saturday, and three after it are after
  # its Sunday. A month and a year have a first and a last day as well.
  defp from_edge(before, day, {distance, sign}, locale) do
    away = Distance.away(distance, sign, locale)

    # `3 hours before every weekend at 9am` is before nine on each of its days.
    timed? = Enum.any?(day, &(is_map(&1.value) and is_map_key(&1.value, :hour)))

    case not timed? and weekend(before ++ day, locale) do
      {:ok, line} -> {line, beyond_weekend(away, sign)}
      _no_weekend -> {before ++ PeriodEnds.from_edge(day, sign, locale), away}
    end
  end

  defp weekend(tokens, locale) do
    words = words(tokens)

    0..(length(tokens) - 1)//1
    |> Enum.find_value(:error, fn index ->
      taken =
        Lexicon.weekend(Enum.drop(words, index), locale) || weekend_by_particles(tokens, index)

      if not is_nil(taken) do
        {before, rest} = Enum.split(tokens, index)

        {:ok, before ++ [PeriodEnds.saturday(locale) | Enum.drop(rest, taken)]}
      end
    end)
  end

  # `毎週末` is cut after the `週`.
  defp weekend_by_particles(tokens, index) when index > 0 do
    before = Enum.at(tokens, index - 1)

    if Enum.at(tokens, index).said == :end and before.said in [:every_week, :every_other_week] do
      1
    end
  end

  defp weekend_by_particles(_tokens, _first) do
    nil
  end

  defp beyond_weekend(away, -1) do
    away
  end

  defp beyond_weekend(days, 1) when is_integer(days) do
    days + 1
  end

  defp beyond_weekend({:minute, minutes}, 1) do
    {:minute, minutes + @days_of_a_weekend * @minutes_a_day}
  end

  # The first working day after a Saturday is the first after its Sunday.
  defp beyond_weekend(away, 1) do
    away
  end

  # Japanese has what is left out first, `クリスマスの3日前を除く`, with a particle.
  defp excepted?(before, rest, locale) do
    Enum.any?(Lexicon.exceptions(locale), fn {phrase, side} ->
      count = length(phrase)

      (side != :after and said?(before |> Enum.reverse(), phrase, count)) or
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

  # `every 3 days after June 5` is a spacing, and `for 3 days` a length.
  defp counts?(nil, _locale) do
    false
  end

  defp counts?(token, locale) do
    not trait?(Locales.language(locale), :particles) and
      (every?(token, locale) or Language.word?(:days_away_articles, word(token), locale) or
         Language.word?(:days_away_lengths, word(token), locale))
  end

  # The year of `every last Friday of the year from June 5`, `jeden letzten Freitag im Monat ab
  # dem 5. Juni`
  defp period_of_a_day?([%Token{} = said, _day | _more] = before, [unit | _rest], locale)
       when unit.kind == :unit do
    of = List.first(without_the(before), said)

    of.value in [:of, :to] or Lexicon.genitive?(word(of), locale) or
      Language.word?(:placed_in_period_opens, word(of), locale)
  end

  defp period_of_a_day?(_before, _tokens, _locale) do
    false
  end

  # `every other day after June 5`, and the week of `for a week from June 5`
  defp spaced?([count, before | _rest], locale) do
    not trait?(Locales.language(locale), :particles) and
      ((every?(before, locale) and interval?(count, locale)) or
         Language.word?(:days_away_lengths, word(before), locale))
  end

  defp spaced?(_before, _locale) do
    false
  end

  defp interval?(count, locale) do
    count.kind in [:number, :ordinal] or
      match?({:ok, _interval}, Lexicon.interval(word(count), locale))
  end

  defp without_the([token | rest] = before) do
    if word(token) in @the do
      rest
    else
      before
    end
  end

  defp without_the([]) do
    []
  end

  # Japanese has the day first, `毎月10日の3日前`, and what it runs from or to after that.
  defp side(rest, before, locale) do
    if trait?(Locales.language(locale), :particles) do
      side_by_particles(rest, before)
    else
      case Bounds.side(rest, locale) do
        {:ok, sign, _with_article} -> {:ok, sign, without_side(rest, locale)}
        :error -> :error
      end
    end
  end

  defp side_by_particles([%Token{value: side} | rest], [%Token{said: :of} | _day])
       when side in [:before, :after] do
    {:ok, sign(side), rest}
  end

  # `Reckon.Tokenizer.MovedDates` has put the 6月5日 of `毎年6月5日の3日前` last.
  defp side_by_particles([%Token{value: side} | [%Token{kind: :temporal} | _] = rest], _before)
       when side in [:before, :after] do
    {:ok, sign(side), rest}
  end

  defp side_by_particles(_rest, _before) do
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
      {:ok, taken} -> after_side(Enum.drop(tokens, taken - 1), Locales.language(locale))
      :error -> tokens
    end
  end

  # The `el` of `después del 15` says that the 15 is a day.
  defp after_side([%Token{} = side | day], language) do
    article = Language.get(:days_away_contracted, language, %{})[word(side)]

    if is_nil(article) do
      day
    else
      [%{side | kind: :word, value: article, source: article} | day]
    end
  end

  defp without_of([%Token{said: :of} | before]) do
    before
  end

  defp without_of(before) do
    before
  end

  @doc false
  # Hours before a day, or before a time in it, are a time of their own, on that day
  # or on another: 3 hours before Christmas is 9 pm the day before.
  @spec clock(away() | nil, keyword()) ::
          {:ok, Moved.away() | {:clock, integer()} | nil, keyword()} | {:error, :not_a_day}
  def clock({:minute, minutes}, stated) do
    case Keyword.take(stated, [:at, :during, :part]) do
      [] -> on_days([{0, 0, 0}], minutes, stated)
      [at: times] -> on_days(times, minutes, stated)
      _hours -> {:error, :not_a_day}
    end
  end

  def clock(away, stated) do
    {:ok, away, stated}
  end

  defp on_days(times, minutes, stated) do
    moved = Enum.map(times, &moved_time(&1, minutes))

    case moved |> Enum.map(&elem(&1, 0)) |> Enum.uniq() do
      [days] -> {:ok, {:clock, days}, Keyword.put(stated, :at, Enum.map(moved, &elem(&1, 1)))}
      _several_days -> {:error, :not_a_day}
    end
  end

  defp moved_time({hour, minute, second}, minutes) do
    total = hour * 60 + minute + minutes
    of_day = Integer.mod(total, @minutes_a_day)

    {Integer.floor_div(total, @minutes_a_day), {div(of_day, 60), rem(of_day, 60), second}}
  end

  @doc false
  # The frequency and the parts of the rule whose days are so far on, `:moved` where no
  # rule says that, and an error where there is no day to count from.
  @spec moved({atom(), map()}, Moved.away() | {:clock, integer()} | nil, pos_integer()) ::
          {:ok, {atom(), map()}} | :moved | {:error, :not_a_day}
  def moved(rule, away, _interval) when away in [nil, 0, {:clock, 0}] do
    {:ok, rule}
  end

  def moved({:day, parts} = rule, {:clock, _days}, 1) when parts == %{} do
    {:ok, rule}
  end

  def moved(rule, {:clock, days}, interval) do
    moved(rule, days, interval)
  end

  def moved({_frequency, parts} = rule, away, interval) do
    cond do
      not (is_map_key(parts, :byday) or is_map_key(parts, :bymonthday)) -> {:error, :not_a_day}
      is_integer(away) -> in_a_rule(rule, away, interval)
      true -> :moved
    end
  end

  defp in_a_rule({:week, %{byday: days} = parts}, away, 1) when map_size(parts) == 1 do
    {:ok, {:week, %{byday: Enum.map(days, &weekday(&1, away))}}}
  end

  defp in_a_rule({frequency, %{bymonth: months, bymonthday: [day]} = parts}, away, _interval)
       when map_size(parts) == 2 do
    in_months(frequency, months, day, away)
  end

  defp in_a_rule({frequency, %{bymonthday: [day]} = parts}, away, interval)
       when map_size(parts) == 1 do
    monthly(frequency, day, away, interval)
  end

  defp in_a_rule(_rule, _away, _interval) do
    :moved
  end

  defp weekday({nil, day}, away) do
    {nil, Integer.mod(day - 1 + away, 7) + 1}
  end

  # Past either end of a month the days are counted from that end, in the month
  # beside it, which is one that a rule of every month has.
  defp monthly(frequency, day, away, interval) do
    {moved, crossed?} = month_day(day, away)

    if reached?(day, moved) and (not crossed? or interval == 1) do
      {:ok, {frequency, %{bymonthday: [moved]}}}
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
      match?([_, _ | _], months) -> :moved
      true -> on_date(frequency, hd(months), day, away)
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
      [{month, day}, {month, day}] -> {:ok, {frequency, month_days([month], day)}}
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
    %{bymonth: months, bymonthday: [day]}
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
