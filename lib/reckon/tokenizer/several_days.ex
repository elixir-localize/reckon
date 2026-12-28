defmodule Reckon.Tokenizer.SeveralDays do
  @moduledoc false

  # Two days or more on one line, each of which is answered: `Christmas and Easter`,
  # `3 days before June 5 and July 10`, `クリスマスと復活祭の3日前`. What is counted before
  # them is counted from each, so each has a line of its own with that in it.
  #
  # A year after the last of them is that of all, `June 5 and July 10, 2027`.

  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.{Distance, SharedMonth}
  alias Reckon.Tokenizer.BesideDays

  @links ~w(and & or und oder et ou y o e u , と や か 、)
  @articles ~w(the am an dem den der le la les el los)
  @weekdays ~w(月 火 水 木 金 土 日)
  @another_weekday ~r/(と|や|か)([月火水木金土日])曜日?/u
  @more_weekdays ~r/^(?:(?:と|や|か)[月火水木金土日]曜日?)+$/u
  # `June 5th, 10th`, which is no year.
  @two_ordinals ~r/\d, \d{1,2}(?:st|nd|rd|th)$|(?:st|nd|rd|th), \d{1,2}(?:st|nd|rd|th)$/u
  @plurals ~w(les los)
  @days [:today, :tomorrow, :yesterday]

  @doc false
  @spec split([Token.t()], Locales.tag()) :: {:ok, [[Token.t()]]} | :error
  def split(tokens, locale) do
    tokens = weekdays_apart(tokens, Locales.language(locale))

    if Enum.any?(tokens, &links?/1) and not repeats?(tokens, locale) do
      {before, rest} = counted(tokens, locale)

      rest
      |> SharedMonth.dates(locale)
      |> days([])
      |> lines(before, locale)
    else
      :error
    end
  end

  defp links?(token) do
    word(token) in @links or (token.kind == :temporal and token.source =~ @two_ordinals)
  end

  # The dictionary has a word `と金`, which is in `月曜日と金曜日`.
  defp weekdays_apart([%Token{kind: :temporal} = day | rest], :ja) do
    {words, after_words} = Enum.split_while(rest, &(&1.kind == :word))
    written = Enum.map_join(words, & &1.source)

    if weekday?(day) and written =~ @more_weekdays do
      more =
        for [_whole, link, name] <- Regex.scan(@another_weekday, written),
            token <- [Token.new(:word, link, link), on_weekday(day, name)] do
          token
        end

      [day | more] ++ weekdays_apart(after_words, :ja)
    else
      [day | weekdays_apart(rest, :ja)]
    end
  end

  defp weekdays_apart([token | rest], :ja) do
    [token | weekdays_apart(rest, :ja)]
  end

  defp weekdays_apart(tokens, _language) do
    tokens
  end

  defp weekday?(%Token{value: {:period_day, _period, {:weekday, _weekday}}}) do
    true
  end

  defp weekday?(%Token{value: value}) do
    is_map(value) and is_map_key(value, :day_of_week)
  end

  defp on_weekday(%Token{} = day, name) do
    weekday = Enum.find_index(@weekdays, &(&1 == name)) + 1

    value =
      case day.value do
        {:period_day, period, _weekday} -> {:period_day, period, {:weekday, weekday}}
        fields -> %{fields | day_of_week: weekday}
      end

    %{day | source: name <> "曜日", value: value}
  end

  defp repeats?(tokens, locale) do
    Enum.any?(tokens, &Lexicon.every?(word(&1), locale)) or plural?(tokens)
  end

  # `los lunes y jueves` are those of every week.
  defp plural?(tokens) do
    tokens
    |> Enum.zip(Enum.drop(tokens, 1))
    |> Enum.any?(fn {article, day} -> word(article) in @plurals and weekday?(day) end)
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
    next = Enum.drop_while(rest, &(word(&1) in @articles))

    case {first? != match?([_ | _], links), next} do
      {true, [%Token{} = day | rest]} ->
        if day?(day) do
          days(rest, [day | found])
        else
          {Enum.reverse(found), tokens}
        end

      _no_day ->
        {Enum.reverse(found), tokens}
    end
  end

  # The 30 of `June 5, 2027 and 30` is no day.
  defp lines({[%Token{value: %{year: _, day: _}}, %Token{source: <<digit>>} | _], []}, _, _)
       when digit in ?0..?9 do
    :error
  end

  defp lines({[%Token{value: %{year: _, day: _}}, %Token{source: <<digit, _>>} | _], []}, _, _)
       when digit in ?0..?9 do
    :error
  end

  defp lines({[_, _ | _] = days, []}, before, _locale) do
    days = days |> of_one_month() |> of_one_year() |> of_one_period() |> on_one_side()

    {:ok, Enum.map(days, &(before ++ [&1]))}
  end

  # `クリスマスと復活祭の3日前`
  defp lines({[_, _ | _] = days, [%Token{source: "の"} | counted] = rest}, [], locale) do
    case Distance.read(counted, locale) do
      {:ok, _distance, [%Token{value: side}]} when side in [:before, :after] ->
        {:ok, days |> of_one_year() |> Enum.map(&[&1 | rest])}

      _more ->
        :error
    end
  end

  defp lines(_found, _before, _locale) do
    :error
  end

  # The 10th of `June 5th and 10th` is of June.
  defp of_one_month([%Token{value: %{month: _, day: _} = fields} = first, next | rest])
       when not is_map_key(fields, :holiday) do
    case next.value do
      %{day: day} = bare when not is_map_key(bare, :month) ->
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

  # `Monday and Friday next week`
  defp of_one_period(days) do
    case List.last(days).value do
      {:period_day, period, {:weekday, _weekday}} -> Enum.map(days, &in_period(&1, period))
      _another -> days
    end
  end

  # `last Monday and Friday`
  defp on_one_side([%Token{value: %{day_of_week: _weekday, relative: side}} = first | rest])
       when side in [:next, :last] do
    [first | Enum.map(rest, &on_side(&1, side))]
  end

  defp on_one_side(days) do
    days
  end

  defp on_side(%Token{value: %{day_of_week: _weekday, relative: :this} = fields} = day, side) do
    # `next Monday and this Friday` says its own.
    if day.length == String.length(day.source) do
      %{day | value: %{fields | relative: side}}
    else
      day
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

  defp day?(%Token{kind: :temporal, value: %{} = fields}) do
    (is_map_key(fields, :day) or is_map_key(fields, :day_of_week)) and
      not is_map_key(fields, :hour)
  end

  defp day?(%Token{kind: :temporal, value: {:period_day, _period, {:weekday, _weekday}}}) do
    true
  end

  defp day?(%Token{kind: :temporal, value: {:deictic, day}}) do
    day in @days
  end

  defp day?(_token) do
    false
  end

  defp word(%Token{source: source}) do
    String.downcase(source)
  end
end
