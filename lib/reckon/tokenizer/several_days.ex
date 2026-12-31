defmodule Reckon.Tokenizer.SeveralDays do
  @moduledoc false

  # Two days or more on one line, each of which is answered: `Christmas and Easter`,
  # `3 days before June 5 and July 10`, `クリスマスと復活祭の3日前`. What is counted before
  # them is counted from each, so each has a line of its own with that in it.
  #
  # So is what is asked of them, `days until Christmas and Easter`, and the time that is
  # said once, `Monday and Friday at 9am`. A year after the last of them is that of all,
  # `June 5 and July 10, 2027`.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Said, Token}
  alias Reckon.Temporal.Countdown
  alias Reckon.Temporal.Recurrence.{Distance, SharedMonth}
  alias Reckon.Tokenizer.BesideDays

  @links Language.words(:link_any) ++ ~w(& , 、)
  @said_links Language.words(:link_and_or) ++ ~w(& ,)
  @articles Language.words(:several_days_articles)
  # `June 5th, 10th`, which is no year.
  @two_ordinals ~r/\d, \d{1,2}(?:#{Language.pattern(:ordinal_suffixes)})$|(?:#{Language.pattern(:ordinal_suffixes)}), \d{1,2}(?:#{Language.pattern(:ordinal_suffixes)})$/u
  @time [:hour, :minute, :second, :time_zone]
  # `9am on Monday`, and neither `Monday at 9am` nor `5 juin à 9h`.
  @time_first ~r/^(?:(?:#{Language.pattern(:several_days_time_before)})\s+\d|\d{1,2}(?::\d\d|\s*(?:#{Language.pattern(:several_days_time_marks)})))/iu
  @this ~r/^(?:#{Language.pattern(:several_days_this)})\s/iu
  @days [:today, :tomorrow, :yesterday, :day_after_tomorrow, :day_before_yesterday]

  @doc false
  @spec split([Token.t()], Locales.tag()) :: {:ok, [[Token.t()]]} | :error
  def split(tokens, locale) do
    tokens =
      tokens
      |> without_on()
      |> weekdays_apart(Locales.language(locale))
      |> on_one_weekday()

    if Enum.any?(tokens, &links?/1) and not repeats?(tokens, locale) do
      {before, rest} = lead(tokens, locale)

      {days, after_days} =
        rest
        |> SharedMonth.dates(locale)
        |> days([])

      with {:ok, days, times, after_days} <- times_apart(days, after_days),
           {:ok, lines} <- lines({days, after_days}, before, locale) do
        {:ok, Enum.zip_with(lines, times, &at_time/2)}
      end
    else
      :error
    end
  end

  @doc false
  # What is asked of the days or counted from them, `hours until`, and the rest.
  @spec lead([Token.t()], Locales.tag()) :: {[Token.t()], [Token.t()]}
  def lead(tokens, locale) do
    case asked(tokens, locale) do
      {before, rest} -> {before, rest}
      nil -> counted(tokens, locale)
    end
  end

  # `on June 5 and June 7`
  defp without_on([%Token{value: :on}, %Token{kind: :temporal} = day | rest]) do
    [day | rest]
  end

  defp without_on(tokens) do
    tokens
  end

  # The 20th of `Friday the 13th and 20th` is a Friday, as in `every Friday the 13th and
  # 20th`, and that of `Friday the 13th and the 20th` is a day of its own.
  defp on_one_weekday([
         %Token{value: %{day_of_week: weekday, day: _} = fields} = named,
         link | rest
       ])
       when not is_map_key(fields, :month) do
    case {word(link) in @said_links, rest} do
      {true, [%Token{kind: :temporal, value: %{day: _} = day} = next | more]}
      when not is_map_key(day, :month) and not is_map_key(day, :day_of_week) ->
        side = Map.take(fields, [:relative])
        next = %{next | value: day |> Map.merge(side) |> Map.put(:day_of_week, weekday)}

        [named, link | on_one_weekday([next | more])]

      _another ->
        [named, link | on_one_weekday(rest)]
    end
  end

  defp on_one_weekday([token | rest]) do
    [token | on_one_weekday(rest)]
  end

  defp on_one_weekday([]) do
    []
  end

  defp links?(token) do
    word(token) in @links or (token.kind == :temporal and token.source =~ @two_ordinals)
  end

  @doc false
  # The dictionary has a word `と金`, which is in `月曜日と金曜日`.
  @spec weekdays_apart([Token.t()], atom()) :: [Token.t()]
  def weekdays_apart([%Token{kind: :temporal} = day | rest], language)
      when trait?(language, :particles) do
    {words, after_words} = Enum.split_while(rest, &(&1.kind == :word))
    written = Enum.map_join(words, & &1.source)

    if (weekday?(day) or match?(%{day: _day}, day.value)) and
         written =~ Language.fetch!(:several_days_more, language) do
      another = Language.fetch!(:several_days_another, language)

      more =
        for [_whole, link, name] <- Regex.scan(another, written),
            token <- [Token.new(:word, link, link), on_weekday(day, name, language)] do
          token
        end

      [day | more] ++ weekdays_apart(after_words, language)
    else
      [day | weekdays_apart(rest, language)]
    end
  end

  def weekdays_apart([token | rest], language) when trait?(language, :particles) do
    [token | weekdays_apart(rest, language)]
  end

  def weekdays_apart(tokens, _language) do
    tokens
  end

  defp weekday?(%Token{value: {:period_day, _period, {:weekday, _weekday}}}) do
    true
  end

  defp weekday?(%Token{value: value}) do
    is_map(value) and is_map_key(value, :day_of_week)
  end

  defp on_weekday(%Token{} = day, name, language) do
    weekdays = Language.fetch!(:several_days_weekdays, language)
    weekday = Enum.find_index(weekdays, &(&1 == name)) + 1

    value =
      case day.value do
        {:period_day, period, _weekday} -> {:period_day, period, {:weekday, weekday}}
        %{day: _day} -> %{calendar: Calendar.ISO, day_of_week: weekday, relative: :this}
        fields -> %{Map.drop(fields, [:hour, :minute]) | day_of_week: weekday}
      end

    %{day | source: name <> Said.word(:weekday, language), value: value}
  end

  @doc false
  # Whether the days are those of every week.
  @spec repeats?([Token.t()], Locales.tag()) :: boolean()
  def repeats?(tokens, locale) do
    Enum.any?(tokens, &Lexicon.every?(word(&1), locale)) or plural?(tokens, locale)
  end

  # `los lunes y jueves` are those of every week.
  defp plural?(tokens, locale) do
    tokens
    |> Enum.zip(Enum.drop(tokens, 1))
    |> Enum.any?(fn {article, day} ->
      Language.word?(:plural_articles, word(article), locale) and weekday?(day)
    end)
  end

  # `days until`, `how long since`. The words before the days ask it of one.
  defp asked(tokens, locale) do
    {before, rest} = Enum.split_while(tokens, &(not day_or_time?(&1)))

    if match?([_ | _], before) and match?([_ | _], rest) and
         match?({:ok, _asked}, Countdown.match(before ++ [whole_day(hd(rest))], locale: locale)) do
      {before, rest}
    end
  end

  defp day_or_time?(%Token{kind: :temporal, value: %{hour: _hour}}) do
    true
  end

  defp day_or_time?(token) do
    day?(whole_day(token))
  end

  # `3 days before`, `the day after`
  defp counted(tokens, locale) do
    {the, rest} = Enum.split_while(tokens, &(word(&1) in @articles))

    case Distance.read(rest, locale) do
      {:ok, _distance, [%Token{value: side} | _] = after_it} when side in [:before, :after] ->
        {side, days} = side(after_it, locale)

        {the ++ Enum.drop(rest, -length(after_it)) ++ side, days}

      _no_count ->
        {[], tokens}
    end
  end

  defp side(tokens, locale) do
    Enum.split(tokens, length(BesideDays.side_words(hd(tokens).value, locale)))
  end

  # The days with a link between them, and what is after them.
  defp days(tokens, found) do
    {links, rest} = Enum.split_while(tokens, &(word(&1) in @links))
    first? = Enum.empty?(found)
    {articles, next} = Enum.split_while(rest, &(word(&1) in @articles))

    case {first? != match?([_ | _], links), next} do
      {true, [%Token{} = day | rest]} ->
        if day?(whole_day(day)) do
          days(rest, [with_article(day, articles) | found])
        else
          {Enum.reverse(found), tokens}
        end

      _no_day ->
        {Enum.reverse(found), tokens}
    end
  end

  defp with_article(%Token{value: %{day: _day} = fields} = day, [article | _more])
       when not is_map_key(fields, :month) and not is_map_key(fields, :day_of_week) do
    %{day | source: article.source <> " " <> day.source}
  end

  defp with_article(day, _articles) do
    day
  end

  # The days with no time, the time of each, and what comes after them. A time that is
  # said once is that of all only where it is before the first or after the last.
  defp times_apart(days, after_days) do
    {after_last, after_days} = time_after(after_days)
    times = Enum.map(days, &time/1)
    count = length(days)

    case {Enum.reject(times, &is_nil/1), after_last} do
      {[], time} ->
        {:ok, days, List.duplicate(time, count), after_days}

      {[time], nil} ->
        if of_all?(days, times) do
          {:ok, Enum.map(days, &whole_day/1), List.duplicate(time, count), after_days}
        else
          :error
        end

      {[_, _ | _] = said, nil} when length(said) == count ->
        {:ok, Enum.map(days, &whole_day/1), times, after_days}

      _some_of_them ->
        :error
    end
  end

  defp of_all?([first | _more], times) do
    (is_nil(hd(times)) and not is_nil(List.last(times))) or
      (not is_nil(hd(times)) and first.source =~ @time_first)
  end

  # `月曜日と金曜日の9時`
  defp time_after([%Token{said: :of}, %Token{} = time | rest] = tokens) do
    if clock?(time) do
      {{:clock, time.value}, rest}
    else
      {nil, tokens}
    end
  end

  defp time_after([%Token{} = time | rest]) do
    if clock?(time) do
      {{:clock, time.value}, rest}
    else
      {nil, [time | rest]}
    end
  end

  defp time_after([]) do
    {nil, []}
  end

  defp clock?(%Token{kind: kind, value: value}) do
    kind == :temporal and is_map(value) and is_map_key(value, :hour) and
      not Enum.any?([:day, :month, :year, :day_of_week], &is_map_key(value, &1))
  end

  defp time(%Token{value: {:at, _day, time}}) do
    {:clock, time}
  end

  defp time(%Token{value: {:day_part, _day, part}}) do
    {:part, part}
  end

  defp time(%Token{kind: :temporal, value: %{hour: _hour} = fields}) do
    {:clock, Map.take(fields, @time)}
  end

  defp time(_token) do
    nil
  end

  defp whole_day(%Token{value: {:at, day, _time}} = token) do
    %{token | value: day}
  end

  defp whole_day(%Token{value: {:day_part, day, _part}} = token) do
    %{token | value: day}
  end

  defp whole_day(%Token{kind: :temporal, value: %{hour: _hour} = fields} = token) do
    %{token | value: Map.drop(fields, @time)}
  end

  defp whole_day(token) do
    token
  end

  defp at_time(line, nil) do
    line
  end

  defp at_time(line, time) do
    Enum.map(line, fn token ->
      if day?(token) do
        %{token | value: with_time(token.value, time)}
      else
        token
      end
    end)
  end

  @doc false
  # A day at a time or in a part of it.
  @spec with_time(term(), {:part, atom()} | {:clock, map()}) :: term()
  def with_time(day, {:part, part}) do
    {:day_part, day, part}
  end

  def with_time(%{} = day, {:clock, time}) do
    Map.merge(day, Map.take(time, @time))
  end

  def with_time(day, {:clock, time}) do
    {:at, day, time}
  end

  # The 30 of `June 5, 2027 and 30` is no day, and that of `5 juin 2027 et le 30` is one.
  defp lines({[%Token{value: %{year: _, day: _}}, %Token{source: <<digit>>} | _], []}, _, _)
       when digit in ?0..?9 do
    :error
  end

  defp lines({[%Token{value: %{year: _, day: _}}, %Token{source: <<digit, _>>} | _], []}, _, _)
       when digit in ?0..?9 do
    :error
  end

  defp lines({[_, _ | _] = days, []}, before, locale) do
    days = shared(days, locale)

    {:ok, Enum.map(days, &(before ++ [&1]))}
  end

  # `クリスマスと復活祭まで何日`
  defp lines({[first, _ | _] = days, [%Token{said: :until} | _] = rest}, [], locale) do
    if match?({:ok, _asked}, Countdown.match([first | rest], locale: locale)) do
      {:ok, Enum.map(shared(days, locale), &[&1 | rest])}
    else
      :error
    end
  end

  # `クリスマスと復活祭の3日前`
  defp lines({[_, _ | _] = days, [%Token{said: :of} | counted] = rest}, [], locale) do
    case Distance.read(counted, locale) do
      {:ok, _distance, [%Token{value: side}]} when side in [:before, :after] ->
        {:ok, Enum.map(shared(days, locale), &[&1 | rest])}

      _more ->
        :error
    end
  end

  defp lines(_found, _before, _locale) do
    :error
  end

  # What is said once is that of all.
  defp shared(days, locale) do
    days
    |> of_one_month()
    |> of_one_year()
    |> of_one_period(Locales.language(locale))
    |> on_one_side(Locales.language(locale))
  end

  # The 10th of `June 5th and 10th` is of June.
  defp of_one_month([%Token{value: %{month: _, day: _} = fields} = first, next | rest])
       when not is_map_key(fields, :holiday) do
    case next.value do
      %{day: day} = bare
      when not is_map_key(bare, :month) and not is_map_key(bare, :day_of_week) ->
        next = %{next | value: %{fields | day: day}}
        [first | of_one_month([next | rest])]

      _another ->
        [first | of_one_month([next | rest])]
    end
  end

  defp of_one_month([day | rest]) do
    [day | of_one_month(rest)]
  end

  defp of_one_month([]) do
    []
  end

  defp of_one_year(days) do
    years = days |> Enum.map(&year/1) |> Enum.uniq()

    case {years, List.last(years)} do
      {[nil, year], year} -> Enum.map(days, &in_year(&1, year))
      _as_said -> days
    end
  end

  # `来週の月曜日と水曜日`, which has the week first.
  defp of_one_period([%Token{value: {:period_day, period, {:weekday, _}}} | _] = days, language)
       when trait?(language, :particles) do
    Enum.map(days, &in_period(&1, period))
  end

  defp of_one_period(days, language) when trait?(language, :particles) do
    days
  end

  # `Monday and Friday next week`
  defp of_one_period(days, _language) do
    case List.last(days).value do
      {:period_day, period, {:weekday, _weekday}} -> Enum.map(days, &in_period(&1, period))
      _another -> days
    end
  end

  # `last Monday and Friday`
  defp on_one_side([%Token{value: %{day_of_week: _, relative: side}} = first | rest], language)
       when side in [:next, :last] and trait?(language, :side_before_day) do
    [first | Enum.map(rest, &on_side(&1, side))]
  end

  # `the last 13th and 15th`, where `and the 15th` is the coming one.
  defp on_one_side([%Token{value: %{day: _, relative: :last}} = first | rest], language)
       when trait?(language, :side_before_day) do
    [first | Enum.map(rest, &last_day/1)]
  end

  defp on_one_side(days, _language) do
    days
  end

  defp last_day(%Token{value: %{day: _day} = fields, source: <<digit, _more::binary>>} = day)
       when digit in ?0..?9 and not is_map_key(fields, :month) do
    %{day | value: Map.put(fields, :relative, :last)}
  end

  defp last_day(day) do
    day
  end

  defp on_side(%Token{value: %{day_of_week: _weekday, relative: :this} = fields} = day, side) do
    # `next Monday and this Friday` says its own.
    if day.source =~ @this do
      day
    else
      %{day | value: %{fields | relative: side}}
    end
  end

  defp on_side(day, _side) do
    day
  end

  defp in_period(%Token{value: %{day_of_week: weekday} = fields} = day, period)
       when not is_map_key(fields, :day) do
    if Map.get(fields, :relative, :coming) in [:next, :last] do
      day
    else
      %{day | value: {:period_day, period, {:weekday, weekday}}}
    end
  end

  defp in_period(day, _period) do
    day
  end

  defp year(%Token{value: %{year: year}}) do
    year
  end

  defp year(_day) do
    nil
  end

  defp in_year(%Token{value: %{month: _month} = fields} = day, year) do
    %{day | value: Map.put(fields, :year, year)}
  end

  defp in_year(day, _year) do
    day
  end

  @doc false
  # Whether a word is one day, with no time.
  @spec day?(Token.t()) :: boolean()
  def day?(%Token{kind: :temporal, value: %{} = fields}) do
    (is_map_key(fields, :day) or is_map_key(fields, :day_of_week)) and
      not is_map_key(fields, :hour)
  end

  def day?(%Token{kind: :temporal, value: {:period_day, _period, _day}}) do
    true
  end

  def day?(%Token{kind: :temporal, value: {:deictic, day}}) do
    day in @days
  end

  def day?(_token) do
    false
  end

  defp word(%Token{source: source}) do
    String.downcase(source)
  end
end
