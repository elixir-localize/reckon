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

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.Weekdays
  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.Habits
  alias Reckon.Tokenizer.PeriodDays

  @until Language.words(:spans_until)

  @date_fields [:year, :month, :day]

  # Any week from a Monday, for the full name of each weekday.
  @monday ~D[2026-01-05]

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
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
    case named(tokens, before, locale) do
      {:ok, value, covered, rest} ->
        joined(rest, [day(value, covered) | before], locale)

      :error ->
        joined(rest, [alone(token, before, rest, locale) | before], locale)
    end
  end

  defp named(tokens, before, locale) do
    with {:ok, %{relative: :last}, [_last, _day], rest} = found <- named(tokens, locale) do
      if of_a_habit?(before, locale) or (ends?(rest) and article?(List.first(before), locale)) do
        :error
      else
        found
      end
    end
  end

  # `the last Friday until December 24` is one of each month, and `last Friday until December
  # 24` begins with the one that has been.
  defp ends?([%Token{source: until}, %Token{kind: :temporal} = day | _rest]) do
    until in @until and not time?(day)
  end

  defp ends?(_rest) do
    false
  end

  defp article?(%Token{} = token, locale) do
    String.downcase(token.source) in Lexicon.date_articles(locale)
  end

  defp article?(nil, _locale) do
    false
  end

  # `monthly on the last Friday` is the last of each month, and not the one that has been.
  defp of_a_habit?([%Token{} = article | before], locale) do
    language = Locales.language(locale)
    said = String.downcase(article.source)

    (said in Lexicon.date_articles(locale) or said == Language.get(:habits_on_day, language)) and
      Enum.any?(before, &Habits.word?(&1, locale))
  end

  defp of_a_habit?([], _locale) do
    false
  end

  defp named(tokens, locale) do
    with :error <- dated(tokens, locale),
         :error <- in_week(tokens, locale) do
      said(tokens, locale)
    end
  end

  # `Samstag, den 5. Juni 2027` and `2027年6月5日(土)`, whose date is read by the
  # scanner without its weekday. The two are checked against each other when the
  # line is read.
  defp dated([%Token{value: %{day: _} = date} = first, open, day, close | rest], locale)
       when open.value == :lparen and close.value == :rparen and
              not is_map_key(date, :day_of_week) do
    case weekday_in_brackets(day, locale) do
      {:ok, weekday} ->
        {:ok, Map.put(date, :day_of_week, weekday), [first, open, day, close], rest}

      :error ->
        :error
    end
  end

  # `2027年6月5日土曜日`
  defp dated(
         [%Token{value: %{day: _} = date} = first, %Token{kind: :word} = day | rest],
         locale
       )
       when not is_map_key(date, :day_of_week) do
    if trait?(Locales.language(locale), :unspaced) do
      with {:ok, weekday} <- Weekdays.resolve(day.source, locale) do
        {:ok, Map.put(date, :day_of_week, weekday), [first, day], rest}
      end
    else
      :error
    end
  end

  defp dated([%Token{value: %{day_of_week: weekday} = fields} = day | rest], locale) do
    if weekday_only?(fields) and not is_map_key(fields, :hour) do
      rest
      |> Enum.split_while(&beside_date?(&1, locale))
      |> date_of(day, weekday)
    else
      :error
    end
  end

  defp dated(_tokens, _locale) do
    :error
  end

  defp date_of(
         {[_ | _] = between, [%Token{value: %{month: _, day: _} = date} = dated | rest]},
         day,
         weekday
       )
       when not is_map_key(date, :day_of_week) do
    {:ok, Map.put(date, :day_of_week, weekday), [day | between] ++ [dated], rest}
  end

  defp date_of(_no_date, _day, _weekday) do
    :error
  end

  defp beside_date?(%Token{value: :comma}, _locale) do
    true
  end

  defp beside_date?(%Token{kind: :word, source: source}, locale) do
    String.downcase(source) in Lexicon.date_articles(locale)
  end

  defp beside_date?(_token, _locale) do
    false
  end

  defp weekday_in_brackets(%Token{value: %{day_of_week: weekday}}, _locale) do
    {:ok, weekday}
  end

  defp weekday_in_brackets(%Token{source: source}, locale) do
    Weekdays.resolve(source, locale)
  end

  # The words around the day are left out of its source, where `last` would be
  # read as a position by whatever looks at the words of the line.
  # `this` is no position, and is kept so that `next Monday and this Friday` has a side
  # for each.
  defp day(value, covered) do
    source =
      covered
      |> Enum.find(&match?(%{day_of_week: _weekday}, &1.value))
      |> source(covered)

    :temporal
    |> Token.new(value, this(value, covered) <> source)
    |> Token.covering(covered)
  end

  defp this(%{relative: :this}, [%Token{kind: kind, source: word} | _])
       when kind != :temporal do
    word <> " "
  end

  defp this(_value, _covered) do
    ""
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

  # `lunedì della settimana prossima`, whose `della` is a word.
  defp in_week(
         [%Token{} = day, %Token{} = of, %Token{value: {:week, _, _} = week} = last | rest],
         locale
       )
       when of.kind == :word do
    if Lexicon.genitive?(of.source, locale) do
      in_week(day, week, [day, of, last], rest, locale)
    else
      :error
    end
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
        day = {:period_day, {{:week, first}, offset}, {:weekday, weekday}}

        {:ok, on_day(day, time), covered, rest}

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

  # `el lunes que viene`
  defp said(
         [%Token{value: %{day_of_week: _}} = day, %Token{} = first, %Token{} = second | rest],
         locale
       ) do
    word = %{first | source: "#{first.source} #{second.source}"}

    with :error <- said(word, day, :after, [day, first, second], rest, locale) do
      said_beside([day, first, second | rest], locale)
    end
  end

  defp said(tokens, locale) do
    said_beside(tokens, locale)
  end

  # `next Friday`, `vendredi dernier`.
  defp said_beside([%Token{} = first, %Token{} = second | rest], locale) do
    with :error <- said(first, second, :before, [first, second], rest, locale) do
      said(second, first, :after, [first, second], rest, locale)
    end
  end

  defp said_beside(_tokens, _locale) do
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

  # `last Wednesday from 9am to 5pm`, `last Wednesday before 9am` and `last Wednesday until 5pm`
  defp counted?([%Token{value: from}, %Token{kind: :temporal, value: %{hour: _} = time} | _])
       when from in [:after, :of, :before] and not is_map_key(time, :day) and
              not is_map_key(time, :day_of_week) do
    false
  end

  defp counted?([%Token{source: until}, %Token{kind: :temporal, value: %{hour: _} = time} | _])
       when until in @until and not is_map_key(time, :day) and
              not is_map_key(time, :day_of_week) do
    false
  end

  defp counted?([%Token{value: value, source: source} | _rest])
       when value in [:of, :before, :after] and source not in @until do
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

  # The date scanner leaves the `月曜日` of `月曜日の9時` a word.
  defp alone(%Token{kind: :word} = token, _before, _rest, locale) do
    case trait?(Locales.language(locale), :unspaced) and weekday(token, locale) do
      {:ok, fields} -> %{token | kind: :temporal, value: Map.put(fields, :relative, :this)}
      _no_day -> token
    end
  end

  defp alone(token, _before, _rest, _locale) do
    token
  end

  # `Sat and Sun 10am`, `Mon to Fri`
  defp timed?([link, %Token{value: %{day_of_week: _weekday}} | _] = before, rest, locale) do
    listing?(link) or beside_time?(before, rest, locale)
  end

  defp timed?(before, [link, %Token{value: %{day_of_week: _weekday}} | _] = rest, locale) do
    listing?(link) or beside_time?(before, rest, locale)
  end

  defp timed?(before, rest, locale) do
    beside_time?(before, rest, locale)
  end

  defp listing?(%Token{value: value, source: source}) do
    value in [:intersect, :comma, :to] or source == "&"
  end

  # `6 PM on Fri`, `Fri 6 PM`
  defp beside_time?([%Token{} = word, %Token{} = time | _before], rest, locale) do
    time?(word) or time?(List.first(rest)) or
      (time?(time) and String.downcase(word.source) in Lexicon.on_day(locale))
  end

  # `lun alle 9`
  defp beside_time?(before, [%Token{kind: :word} = at, %Token{} = time | _rest], locale) do
    time?(List.first(before)) or
      (time?(time) and Language.word?(:times_of_day_at, String.downcase(at.source), locale))
  end

  defp beside_time?(before, rest, _locale) do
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
      {:error, _reason} -> false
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
