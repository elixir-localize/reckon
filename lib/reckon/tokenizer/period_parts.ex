defmodule Reckon.Tokenizer.PeriodParts do
  @moduledoc false

  # A week or a quarter by its place in a longer period: `the second week of
  # March`, `in der letzten Märzwoche`, `来月の第1週`, `second quarter of 2027`.
  # And the week a day is in, `week of March 8`.
  #
  # `last week` and `letzte Woche` are the week before this one by themselves,
  # and the last one of a period that comes after them.
  #
  # Which week is a month's first is the reader's own: see
  # `Reckon.Temporal.Week.within/4`.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.Months
  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.Lasting
  alias Reckon.Temporal.Week
  alias Reckon.Tokenizer.PeriodDays

  @periods %{"month" => :month, "year" => :year, "quarter" => :quarter}

  # How many of each a year has.
  @parts %{month: 12, quarter: 4}

  @maximum_bridge 2

  @years 1000..2999

  @the_year Language.words(:placed_weekdays_year)

  @middle ~r/(?<![\p{L}\p{N}-])(#{Language.pattern(:period_parts_middle)})-(\p{L}+|[12]\d{3}(?!\d))/iu

  @halves_by_particles Language.entries(:period_parts_halves_in_one_word)

  @weeks_by_particles Language.words(:period_parts_weeks_counted)
  @most_weeks_of_a_month 6

  @doc false
  # The week of a day that takes several tokens, which are one by now: `week of
  # the 15th`, `week of the 1st of June next year`.
  @spec weeks([Token.t()], Locales.tag()) :: [Token.t()]
  def weeks(tokens, locale) do
    if weekday_asked?(tokens, locale) or weeks_counted?(tokens, locale) do
      tokens
    else
      joined_weeks(tokens, locale)
    end
  end

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    cond do
      PeriodDays.recurring?(tokens, locale) -> bounding(tokens, nil, locale)
      weekday_asked?(tokens, locale) or weeks_counted?(tokens, locale) -> tokens
      true -> joined(tokens, locale)
    end
  end

  @doc false
  # `mid-March` and `mi-mars`, whose hyphen would hold the month back. A space in
  # its place keeps everything where it was.
  @spec middle_apart(String.t(), Locales.tag()) :: String.t()
  def middle_apart(text, locale) do
    Regex.replace(@middle, text, fn whole, middle, name ->
      if String.match?(name, ~r/^\d/) or match?({:ok, _month}, Months.resolve(name, locale)) do
        middle <> " " <> name
      else
        whole
      end
    end)
  end

  @doc false
  # Whether a word can stand between a position and the period it is in.
  @spec bridge?(String.t(), Locales.tag()) :: boolean()
  def bridge?(word, locale) do
    String.downcase(word) in Language.fetch!(:period_parts_bridges, Locales.language(locale))
  end

  # The one stretch that a repeat is in: `every Monday in the first half of 2028`
  # and `Q2 2029の毎週月曜日`. The position after `every` is the repeat's own, as in
  # `every second quarter of 2028`.
  defp bounding([], _before, _locale) do
    []
  end

  defp bounding([token | rest] = tokens, before, locale) do
    case stretch(tokens, before, locale) do
      {:ok, value, count} ->
        {taken, rest} = Enum.split(tokens, count)
        source = Enum.map_join(taken, " ", & &1.source)

        [
          Token.covering(Token.new(:temporal, value, source), taken)
          | bounding(rest, List.last(taken), locale)
        ]

      :error ->
        [token | bounding(rest, beside(token, before, locale), locale)]
    end
  end

  defp stretch(tokens, before, locale) do
    if repeats?(before, locale) do
      :error
    else
      with {:ok, value, count} <- part(tokens, Locales.language(locale), locale) do
        one_stretch(value, count)
      end
    end
  end

  # `tous les` and `todos los` have an article.
  defp beside(token, before, locale) do
    if Language.word?(:plural_articles_after_every, token.source, locale) do
      before
    else
      token
    end
  end

  defp repeats?(nil, _locale) do
    false
  end

  defp repeats?(%Token{source: source}, locale) do
    source
    |> String.downcase()
    |> Lexicon.every?(locale)
  end

  # `the first week of the month` is one of each month in a repeat.
  defp one_stretch({_part, {period, _offset}, _position, _days}, _count) when is_atom(period) do
    :error
  end

  # `the third month of 2028`, where the repeat reads `third` as a day.
  defp one_stretch(%{month: _month}, _count) do
    :error
  end

  defp one_stretch(value, count) do
    {:ok, value, count}
  end

  # `day of the week June 1` asks which it is, where `first day of the week` is
  # one.
  defp weekday_asked?(tokens, locale) do
    {before, rest} = Enum.split_while(tokens, &(&1.value != "day"))
    words = Enum.map(tokens, &String.downcase(&1.source))

    match?([_ | _], rest) and Lexicon.day_of_week?(words, locale) and
      not Enum.any?(before, &match?({:ok, _position}, position(&1, locale)))
  end

  # `weeks from June 1 to June 15` are how many there are between the two.
  defp weeks_counted?(tokens, locale) do
    Enum.any?(tokens, &Lexicon.plural_unit?(String.downcase(&1.source), locale)) and
      Enum.count(tokens, &match?({:ok, _day}, day(&1))) > 1
  end

  defp joined([], _locale) do
    []
  end

  defp joined([token | rest] = tokens, locale) do
    case part(tokens, Locales.language(locale), locale) do
      {:ok, value, count} ->
        {taken, rest} = Enum.split(tokens, count)
        source = Enum.map_join(taken, " ", & &1.source)

        [Token.covering(Token.new(:temporal, value, source), taken) | joined(rest, locale)]

      :error ->
        [token | joined(rest, locale)]
    end
  end

  # `2027年第10週`, which the date parser reads whole.
  defp part([%Token{kind: :temporal, value: %{week_of_year: week} = fields} | _], _, locale) do
    year = Map.get(fields, :week_based_year, fields.year)

    {:ok, week_of(%{calendar: Calendar.ISO, year: year}, week, locale), 1}
  end

  # `3月第2週` is one date to the date parser, whose week nothing else reads.
  defp part([%Token{kind: :temporal, value: %{week_of_month: week} = fields} | _], _, locale) do
    {:ok, week_of(Map.delete(fields, :week_of_month), week, locale), 1}
  end

  # `第1四半期`, and `2027年3月8日の週`.
  defp part(
         [
           %Token{said: :ordinal},
           %Token{kind: :number, value: quarter},
           %Token{kind: :unit, value: "quarter"} | _rest
         ],
         language,
         _locale
       )
       when quarter in 1..4 and trait?(language, :particles) do
    {:ok, %{calendar: Calendar.ISO, quarter: quarter}, 3}
  end

  defp part(
         [
           %Token{kind: :temporal} = day,
           %Token{value: :of_reversed},
           %Token{said: :week} | _rest
         ],
         language,
         locale
       )
       when trait?(language, :particles) do
    with {:ok, day} <- day(day) do
      {:ok, {:week_with, day, Week.first_day(locale)}, 3}
    end
  end

  # `第10週`, where `第2週の月曜日` is of each month.
  defp part([%Token{said: :ordinal}, %Token{kind: :number} | _] = tokens, language, locale)
       when trait?(language, :particles) do
    with {:ok, position, 3} <- week_by_particles(tokens, locale) do
      if length(tokens) == 3 or position > @most_weeks_of_a_month do
        {:ok, week_of(:year, position, locale), 3}
      else
        :error
      end
    end
  end

  defp part([%Token{kind: :temporal} = period | rest], language, locale)
       when trait?(language, :particles) do
    {possessive, rest} = Enum.split_while(rest, &(&1.value == :of_reversed))

    with {:ok, period} <- period(period),
         {:ok, part, count} <- part_in(period, rest, locale) do
      {:ok, part, 1 + length(possessive) + count}
    end
  end

  defp part([%Token{} = position, %Token{} = word | rest] = tokens, language, locale) do
    case month_of_week(word, language) do
      {:ok, month} -> compound(position, month, rest, locale)
      :error -> named(tokens, locale)
    end
  end

  defp part(tokens, _language, locale) do
    named(tokens, locale)
  end

  # The month of `Juniwoche`.
  defp month_of_week(%Token{source: source}, language) do
    with {:ok, compound} <- Language.fetch(:period_parts_week_of_month, language) do
      case Regex.run(compound, source) do
        [_whole, month] -> {:ok, month}
        nil -> :error
      end
    end
  end

  # `1999年第1四半期`, and `来年の第2四半期`.
  defp part_in(
         year,
         [
           %Token{said: :ordinal},
           %Token{kind: :number, value: quarter},
           %Token{kind: :unit, value: "quarter"} | _rest
         ],
         _locale
       )
       when quarter in 1..4 do
    if year?(year) do
      {:ok, part_of(year, :quarter, quarter), 3}
    else
      :error
    end
  end

  defp part_in(period, rest, locale) do
    week_in(period, rest, locale)
  end

  defp year?({:year, _offset}) do
    true
  end

  defp year?(%{year: _year} = fields) do
    not is_map_key(fields, :month) and not is_map_key(fields, :quarter)
  end

  defp year?(_period) do
    false
  end

  # `最初の週末`, and `第2週`.
  defp week_in(
         period,
         [%Token{} = position, %Token{value: :of_reversed}, %Token{said: :weekend} | _rest],
         locale
       ) do
    with {:ok, position} <- position(position, locale) do
      {:ok, {:weekend_of, period, position, Week.weekend(locale)}, 3}
    end
  end

  defp week_in(
         period,
         [
           %Token{said: :ordinal},
           %Token{kind: :number, value: position},
           %Token{said: :weekend} | _
         ],
         locale
       ) do
    {:ok, {:weekend_of, period, position, Week.weekend(locale)}, 3}
  end

  defp week_in(period, rest, locale) do
    with {:ok, position, count} <- week_by_particles(rest, locale) do
      {:ok, week_of(period, position, locale), count}
    end
  end

  defp named(tokens, locale) do
    with :error <- half_in_digits(tokens),
         :error <- numbered(tokens, locale) do
      counted(tokens, locale)
    end
  end

  # `week 10`, `week 10 of 2027`, `KW 10 2027` and `2027-W10`.
  defp numbered(
         [
           %Token{kind: :number, value: year},
           %Token{value: :minus},
           %Token{source: "W"} = letter,
           %Token{kind: :number, value: week} = number | _rest
         ],
         _locale
       )
       when year in @years and week in 1..53 do
    if Token.flush?(letter, number) do
      {:ok, {:week_of, %{calendar: Calendar.ISO, year: year}, week, :iso}, 4}
    else
      :error
    end
  end

  defp numbered([%Token{} = word, %Token{kind: :number, value: number} = digits | rest], locale)
       when number in 1..53 do
    cond do
      week?(word, locale) ->
        numbered_week(number, rest, locale)

      quarter?(word, digits, rest, locale) ->
        number |> quarter(rest, locale) |> quarter_alone(number)

      true ->
        :error
    end
  end

  defp numbered([%Token{kind: :number, value: year} | rest], locale) when year in @years do
    if trait?(Locales.language(locale), :particles) do
      half_by_particles(year, rest)
    else
      :error
    end
  end

  defp numbered(_tokens, _locale) do
    :error
  end

  # `2027年上半期`, which the dictionary cuts into `年上` and `半期`.
  defp half_by_particles(year, tokens) do
    1..4
    |> Enum.find_value(:error, fn count ->
      name =
        tokens
        |> Enum.take(count)
        |> Enum.map_join(& &1.source)

      with half when is_integer(half) <- Map.get(@halves_by_particles, name) do
        {:ok, %{calendar: Calendar.ISO, year: year, half: half}, count + 1}
      end
    end)
  end

  # `H1 2027`, and the French `S1 2027`.
  defp half_in_digits([
         %Token{source: letter} = first,
         %Token{kind: :number, value: half} = digits,
         %Token{kind: :number, value: year} | _rest
       ])
       when letter in ["H", "S"] and half in 1..2 and year in @years do
    if Token.flush?(first, digits) do
      {:ok, %{calendar: Calendar.ISO, year: year, half: half}, 3}
    else
      :error
    end
  end

  defp half_in_digits(_tokens) do
    :error
  end

  defp week?(%Token{kind: :unit, value: "week", source: source}, locale) do
    not Lexicon.plural_unit?(String.downcase(source), locale)
  end

  defp week?(%Token{source: source}, locale) do
    Language.word?(:period_parts_calendar_weeks, String.downcase(source), locale)
  end

  # `Q2`, and `T2` in French and Spanish, with nothing after it but what a date
  # may have: `Q2 to Q3`, `Q2 + 1 month`.
  defp quarter?(%Token{source: source} = letter, digits, rest, locale) do
    digits.value in 1..4 and Token.flush?(letter, digits) and
      source in Language.fetch!(:period_parts_quarters, Locales.language(locale)) and
      dated_next?(rest)
  end

  # `every Monday in Q2 last year`, `Q4 of next year`
  defp quarter(quarter, rest, locale) do
    with {:ok, bridge, year} <- bridged_year(rest, locale),
         {:ok, year} <- year(year) do
      {:ok, part_of(year, :quarter, quarter), bridge + 3}
    end
  end

  defp quarter_alone(:error, quarter) do
    {:ok, %{calendar: Calendar.ISO, quarter: quarter}, 2}
  end

  defp quarter_alone(dated, _quarter) do
    dated
  end

  defp dated_next?([%Token{kind: :number, value: year} | _rest]) when year in @years do
    true
  end

  # `Q1 last year`
  defp dated_next?([%Token{value: {:deictic, {:year, _offset}}} | _rest]) do
    true
  end

  defp dated_next?([%Token{kind: kind} | _rest]) do
    kind in [:keyword, :operator]
  end

  defp dated_next?([]) do
    true
  end

  defp numbered_week(week, rest, locale) do
    years = Enum.drop_while(rest, &(bridge?(&1.source, locale) or &1.source in ["/", ","]))

    case years do
      [%Token{kind: :number, value: year} | _] when year in @years ->
        fields = %{calendar: Calendar.ISO, year: year}

        {:ok, week_of(fields, week, locale), 3 + length(rest) - length(years)}

      [%Token{value: {:deictic, {:year, offset}}} | _] ->
        {:ok, week_of({:year, offset}, week, locale), 3 + length(rest) - length(years)}

      _no_year ->
        numbered_alone(week, rest, locale)
    end
  end

  # `week 10 budget` is a remark about it, and `los fines de semana 3 veces` has no week 3.
  defp numbered_alone(week, rest, locale) do
    if Enum.all?(rest, &(&1.kind in [:word, :keyword, :operator])) and
         not Enum.any?(Enum.take(rest, 1), &Lasting.counting?(&1.source, locale)) do
      {:ok, week_of(:year, week, locale), 2}
    else
      :error
    end
  end

  # `die zweite Märzwoche 2027`
  defp compound(position, month, rest, locale) do
    with {:ok, position} <- position(position, locale),
         {:ok, month} <- Months.resolve(month, locale) do
      fields = %{calendar: Calendar.ISO, month: month}

      case rest do
        [%Token{kind: :number, value: year} | _] when year in @years ->
          {:ok, week_of(Map.put(fields, :year, year), position, locale), 3}

        _no_year ->
          {:ok, week_of(fields, position, locale), 2}
      end
    end
  end

  # The scanner reads `第` and its number apart from each other.
  defp week_by_particles([%Token{said: :ordinal} | rest], locale) do
    with {:ok, position, count} <- week_by_particles(rest, locale) do
      {:ok, position, count + 1}
    end
  end

  defp week_by_particles([%Token{kind: :number, value: week}, %Token{source: name} | _], _locale)
       when name in @weeks_by_particles and is_integer(week) do
    {:ok, week, 2}
  end

  defp week_by_particles([%Token{} = position, %Token{source: name} | _], locale)
       when name in @weeks_by_particles do
    with {:ok, position} <- position(position, locale) do
      {:ok, position, 2}
    end
  end

  defp week_by_particles(_tokens, _locale) do
    :error
  end

  defp counted([%Token{kind: :unit, value: "week"} | rest], locale) do
    with {:ok, bridge, day} <- bridged(rest, locale),
         {:ok, day} <- day(day),
         :ok <- no_year(Enum.at(rest, bridge + 1)) do
      {:ok, {:week_with, day, Week.first_day(locale)}, bridge + 2}
    end
  end

  defp counted([%Token{kind: :temporal, value: {:deictic, {part, -1}}} | rest], locale)
       when is_map_key(@parts, part) do
    with {:ok, bridge, year} <- bridged(rest, locale),
         {:ok, year} <- year(year) do
      {:ok, part_of(year, part, Map.fetch!(@parts, part)), bridge + 2}
    end
  end

  # `au mois de janvier`, `im Monat Januar`
  defp counted([%Token{kind: :unit, value: "month"}, %Token{kind: :temporal} = month | _], _) do
    with {:ok, month} <- month(month) do
      {:ok, month, 2}
    end
  end

  defp counted([%Token{kind: :unit, value: "month"}, of, month | _rest], locale)
       when is_struct(month, Token) do
    with {:ok, month} <- month(month),
         :ok <- check(bridge?(of.source, locale)) do
      {:ok, month, 3}
    end
  end

  # `the first day of the week`
  defp counted([%Token{} = position, %Token{kind: :unit, value: "day"} | rest], locale) do
    with {:ok, position} <- position(position, locale),
         {:ok, bridge, %Token{} = week} <- bridged(rest, locale),
         :ok <- this_week(week),
         {:ok, week, count} <- week_named(Enum.drop(rest, bridge), locale) do
      {:ok, {:period_day, week, position}, 2 + bridge + count}
    end
  end

  defp counted([%Token{kind: :temporal, value: {:week, -1, _first}} | rest], locale) do
    with {:ok, bridge, period} <- bridged(rest, locale),
         {:ok, period} <- period(period) do
      {:ok, week_of(period, -1, locale), bridge + 2}
    end
  end

  defp counted([%Token{} = position, %Token{kind: :unit, value: "week"} | rest], locale) do
    with {:ok, position} <- position(position, locale),
         {:ok, bridge, period} <- bridged(rest, locale),
         {:ok, period} <- period(period) do
      {:ok, week_of(period, position, locale), bridge + 3}
    end
  end

  defp counted([%Token{} = position, %Token{kind: :unit, value: "quarter"} | rest], locale) do
    with {:ok, position} <- position(position, locale),
         {:ok, quarter} <- in_year(position, 4) do
      quarter_of(quarter, rest, locale)
    end
  end

  # `the last weekend of June`, whose `last weekend` is one that has been read.
  defp counted([%Token{kind: :temporal, value: {:weekend, -1, days}} | rest], locale) do
    with {:ok, bridge, period} <- bridged_year(rest, locale),
         {:ok, period} <- period(period) do
      {:ok, {:weekend_of, period, -1, days}, bridge + 2}
    end
  end

  # `the second month of the year`, and `the first half of 2027`, which is
  # refused where it is worked out: no value here is half a year.
  defp counted([%Token{} = position, %Token{} = part | rest], locale) do
    with :error <- weekend_of(position, [part | rest], locale) do
      part_of_year(position, part, rest, locale)
    end
  end

  defp counted(_tokens, _locale) do
    :error
  end

  # `first weekend in June`
  defp weekend_of(position, tokens, locale) do
    words = Enum.map(tokens, &String.downcase(&1.source))
    count = Lexicon.weekend(words, locale)

    if is_nil(count) do
      :error
    else
      in_period(position, Enum.drop(tokens, count), count, locale)
    end
  end

  defp in_period(position, rest, count, locale) do
    with {:ok, position} <- position(position, locale),
         {:ok, bridge, period} <- bridged_year(rest, locale),
         {:ok, period} <- period(period) do
      {:ok, {:weekend_of, period, position, Week.weekend(locale)}, count + bridge + 2}
    end
  end

  defp part_of_year(position, part, rest, locale) do
    with {:ok, name, last} <- year_part(part, locale),
         {:ok, position} <- position(position, locale),
         {:ok, position} <- in_year(position, last),
         {:ok, bridge, year} <- bridged_year(rest, locale),
         {:ok, year} <- year(year) do
      {:ok, part_of(year, name, position), bridge + 3}
    end
  end

  # `the first day of week 10`, and of `the week of March 8`
  defp week_named(tokens, locale) do
    with :error <- named(tokens, locale) do
      {:ok, {{:week, Week.first_day(locale)}, 0}, 1}
    end
  end

  defp this_week(%Token{kind: :unit, value: "week"}) do
    :ok
  end

  defp this_week(_token) do
    :error
  end

  defp month(%Token{kind: :temporal, value: %{month: _} = month})
       when not is_map_key(month, :day) and not is_map_key(month, :hour) do
    {:ok, month}
  end

  defp month(_token) do
    :error
  end

  defp joined_weeks([%Token{kind: :unit, value: "week"} = week | rest], locale) do
    case week_of_day(rest, locale) do
      {:ok, day, covered, after_it} ->
        covered = [week | covered]
        source = Enum.map_join(covered, " ", & &1.source)
        token = Token.new(:temporal, {:week_with, day, Week.first_day(locale)}, source)

        [Token.covering(token, covered) | joined_weeks(after_it, locale)]

      :error ->
        [week | joined_weeks(rest, locale)]
    end
  end

  defp joined_weeks([token | rest], locale) do
    [token | joined_weeks(rest, locale)]
  end

  defp joined_weeks([], _locale) do
    []
  end

  defp week_of_day(tokens, locale) do
    with {:ok, bridge, day} <- bridged(tokens, locale),
         {covered, after_it} = Enum.split(tokens, bridge + 1),
         {:ok, day} <- whole_day(day, after_it) do
      {:ok, day, covered, after_it}
    end
  end

  # `week of June 1 next year`, whose day is not whole yet.
  defp no_year(%Token{value: {:deictic, {:year, _offset}}}) do
    :error
  end

  defp no_year(_token) do
    :ok
  end

  # `week of the 15th`
  defp whole_day(%Token{kind: :ordinal, value: day, source: source}, []) when day in 1..31 do
    if source =~ ~r/^\d/ do
      {:ok, %{day: day, calendar: Calendar.ISO}}
    else
      :error
    end
  end

  defp whole_day(%Token{kind: :temporal, value: %{day: _day} = fields}, _rest)
       when not is_map_key(fields, :hour) do
    {:ok, fields}
  end

  defp whole_day(_token, _rest) do
    :error
  end

  defp day(%Token{kind: :temporal, value: %{day: _, month: _} = day})
       when not is_map_key(day, :hour) do
    {:ok, day}
  end

  defp day(_token) do
    :error
  end

  defp year_part(%Token{kind: :unit, value: "month"}, _locale) do
    {:ok, :month, 12}
  end

  defp year_part(%Token{source: source}, locale) do
    name = String.downcase(source)

    if Lexicon.half?(name, locale) or Lexicon.half_year?(name, locale) do
      {:ok, :half, 2}
    else
      :error
    end
  end

  defp in_year(-1, last) do
    {:ok, last}
  end

  defp in_year(position, last) when position in 1..last//1 do
    {:ok, position}
  end

  defp in_year(_position, _last) do
    :error
  end

  defp part_of({:year, offset}, name, position) do
    Map.put(%{calendar: Calendar.ISO, relative: {:year, offset}}, name, position)
  end

  defp part_of(fields, name, position) do
    Map.put(fields, name, position)
  end

  # `zweites Quartal 2027` has nothing between the two. A quarter with no year
  # is the nearest, where nothing comes after it.
  defp quarter_of(quarter, [%Token{kind: :number} = year | _rest], _locale) do
    with {:ok, year} <- year(year) do
      {:ok, Map.put(year, :quarter, quarter), 3}
    end
  end

  defp quarter_of(quarter, [], _locale) do
    {:ok, %{calendar: Calendar.ISO, quarter: quarter}, 2}
  end

  defp quarter_of(quarter, rest, locale) do
    with {:ok, bridge, year} <- bridged_year(rest, locale),
         {:ok, year} <- year(year) do
      {:ok, part_of(year, :quarter, quarter), bridge + 3}
    end
  end

  defp year(%Token{kind: :number, value: year}) when year in @years do
    {:ok, %{calendar: Calendar.ISO, year: year}}
  end

  # `in the first quarter in 3 days`
  defp year(%Token{kind: :number}) do
    :error
  end

  defp year(%Token{} = token) do
    case period(token) do
      {:ok, {:year, _offset} = year} -> {:ok, year}
      {:ok, %{year: _} = fields} when not is_map_key(fields, :month) -> {:ok, fields}
      _no_year -> :error
    end
  end

  defp position(%Token{kind: :ordinal, value: position}, _locale) do
    {:ok, position}
  end

  # `prima settimana`, whose `prima` is also `before`.
  defp position(%Token{kind: kind, source: source}, locale)
       when kind in [:word, :unit, :keyword] do
    source
    |> String.downcase()
    |> Lexicon.ordinal(locale)
  end

  defp position(_token, _locale) do
    :error
  end

  # How many words are between the week and its period, and the period.
  defp bridged(tokens, locale) do
    {bridge, rest} = Enum.split_while(tokens, &bridge?(&1.source, locale))

    case rest do
      [period | _] when length(bridge) in 1..@maximum_bridge ->
        {:ok, length(bridge), period}

      # The genitive of `erste Woche nächsten Monats` says it.
      [%Token{value: {:deictic, {_period, _offset}}} = period | _] when bridge == [] ->
        genitive(period, Locales.language(locale))

      _no_period ->
        :error
    end
  end

  # `erstes Halbjahr 2027` has the year beside it.
  defp bridged_year([%Token{kind: :number} = year | _rest], _locale) do
    {:ok, 0, year}
  end

  # `in the second half last year`
  defp bridged_year([%Token{value: {:deictic, {:year, _offset}}} = year | _rest], _locale) do
    {:ok, 0, year}
  end

  defp bridged_year(tokens, locale) do
    bridged(tokens, locale)
  end

  defp genitive(period, language) when trait?(language, :genitive_periods) do
    {:ok, 0, period}
  end

  defp genitive(_period, _language) do
    :error
  end

  defp period(%Token{kind: :temporal, value: {:deictic, {period, offset}}}) do
    {:ok, {period, offset}}
  end

  defp period(%Token{kind: :temporal, value: %{} = fields}) do
    smaller = Map.drop(fields, [:calendar, :year, :quarter, :month, :relative])

    if Enum.empty?(smaller) do
      {:ok, fields}
    else
      :error
    end
  end

  defp period(%Token{kind: :unit, value: name}) do
    with {:ok, period} <- Map.fetch(@periods, name) do
      {:ok, {period, 0}}
    end
  end

  defp period(%Token{kind: :number} = year) do
    year(year)
  end

  # `l'année` is one word.
  defp period(%Token{kind: :word, source: source}) do
    if String.downcase(source) in @the_year do
      {:ok, {:year, 0}}
    else
      :error
    end
  end

  defp period(_token) do
    :error
  end

  defp week_of(period, position, locale) do
    {:week_of, period, position, Week.week_rule(locale)}
  end

  defp check(true) do
    :ok
  end

  defp check(false) do
    :error
  end
end
