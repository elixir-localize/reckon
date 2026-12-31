defmodule Reckon.Temporal.Recurrence.Kinds do
  @moduledoc false

  # Days of more than one kind in one repeat: `every June 5 and Monday`, `every other
  # Monday and the last day of every month`, `毎週月曜日と毎月15日`. Each kind comes round
  # apart, so it has a line of its own, with what the line says of all of them. A day that
  # is of both comes once.
  #
  # Weekdays that have a name are of one kind, and so are the days of a month that have a
  # number, `every Monday and Friday`, and are left together. A kind is said with its own
  # `every`, with that of the line, or inside its place, `the first Monday of every month`.
  #
  # A bare weekday is of the weeks of the one before it: `every other Monday and Friday`
  # has both of them every other week, and `every other Monday and every Friday` has not.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.Weekdays
  alias Reckon.{Language, Lexicon, Locales, Said, Token}
  alias Reckon.Temporal.Recurrence.Lasting
  alias Reckon.Tokenizer.WeekdayOnDay

  @links Language.words(:link_any) ++ ~w(& , 、)
  @before_a_day Language.words(:kinds_before_a_day)
  @weekday_articles Language.words(:kinds_weekday_articles)
  @of Language.words(:kinds_of)
  @period ["month", "week", "year"]

  @periods %{"month" => :month, "week" => :week, "year" => :year}

  # The most words in `the last day of the month`.
  @most_words 7

  # `every` where a kind has none of its own.
  @every_in_one_word %{
    year: :every_year,
    week: :every_week,
    workdays: :every_week,
    weekend: :every_week
  }
  @every_other Language.entries(:kinds_every_other_in_one_word)
  @last Language.words(:kinds_last)

  # `Monday, June 5`, which `every` makes two days where another comes after them.
  @weekday_and_date ~r/^(\p{L}+\.?),\s*(.+)$/u

  @typep item :: %{kind: atom() | tuple(), every: Token.t() | nil, day: [Token.t()]}

  @doc false
  @spec split([Token.t()], Locales.tag()) :: {:ok, [[Token.t()]]} | {:error, :not_a_day} | :error
  def split(tokens, locale) do
    {tokens, left_out} =
      tokens
      |> weekdays_apart()
      |> before_left_out(locale)

    Enum.find_value(0..(length(tokens) - 1)//1, :error, fn index ->
      {before, rest} = Enum.split(tokens, index)

      case items(rest, [], locale) do
        {[%{every: %Token{}} | _more] = items, rest} ->
          kinds(before, items, rest ++ left_out, locale)

        _no_repeat ->
          nil
      end
    end)
  end

  # `毎日、1月1日を除く`, whose last day is what is left out, and is said before that.
  defp before_left_out(tokens, locale) do
    words = Enum.map(tokens, &word/1)
    by_particles? = trait?(Locales.language(locale), :particles)
    comma = Enum.find_index(Enum.reverse(tokens), &(&1.source == "、"))

    if by_particles? and is_integer(comma) and left_out?(Enum.take(words, -comma), locale) do
      Enum.split(tokens, -comma - 1)
    else
      {tokens, []}
    end
  end

  defp left_out?(words, locale) do
    Enum.any?(Lexicon.exceptions(locale), fn {phrase, _side} ->
      phrase in Enum.chunk_every(words, length(phrase), 1, :discard)
    end)
  end

  # The dictionary has a word `と金`, which is in `火曜日と金曜日`.
  defp weekdays_apart([
         %Token{source: <<link::binary-size(3), day::binary>>} = joined,
         next | rest
       ])
       when next.said == :weekday and link in @links and day != "" do
    day = day <> next.source

    [%{joined | source: link, said: nil}, Token.new(:word, day, day) | weekdays_apart(rest)]
  end

  defp weekdays_apart([token | rest]) do
    [token | weekdays_apart(rest)]
  end

  defp weekdays_apart([]) do
    []
  end

  @doc false
  # The two days of `every Monday, June 5 and July 10`, apart.
  @spec apart([Token.t()], Locales.tag()) :: [Token.t()]
  def apart(tokens, locale) do
    {before, rest} = Enum.split_while(tokens, &(not every?(&1, locale)))

    before ++ days_apart(rest, locale)
  end

  defp days_apart(
         [%Token{value: %{day_of_week: weekday, day: number} = fields} = day, link | rest],
         locale
       ) do
    parts = Regex.run(@weekday_and_date, day.source)
    another? = word(link) in @links and match?({%{}, _after_it}, item(rest, locale))

    if another? and is_list(parts) do
      [_all, name, date] = parts
      calendar = Map.take(day.value, [:calendar])

      [
        %{day | source: name, value: Map.put(calendar, :day_of_week, weekday)},
        Token.new(:operator, :comma, ","),
        date(day, date, number, fields),
        link | days_apart(rest, locale)
      ]
    else
      [day, link | days_apart(rest, locale)]
    end
  end

  defp days_apart([token | rest], locale) do
    [token | days_apart(rest, locale)]
  end

  defp days_apart([], _locale) do
    []
  end

  defp date(day, source, _number, %{month: _month} = fields) do
    %{day | source: source, value: Map.delete(fields, :day_of_week)}
  end

  # `every Monday, the 1st and the 15th`
  defp date(_day, source, number, _fields) do
    Token.new(:ordinal, number, source)
  end

  defp kinds(before, items, rest, locale) do
    groups =
      items
      |> Enum.group_by(& &1.kind)
      |> Enum.sort_by(fn {kind, _items} -> Enum.find_index(items, &(&1.kind == kind)) end)

    cond do
      Enum.any?(items, &(&1.kind == :either)) or of_a_month?(rest, items) ->
        {:error, :not_a_day}

      match?([_, _ | _], groups) ->
        every = items |> Enum.map(& &1.every) |> Enum.find(& &1)

        {:ok, Enum.map(groups, &(before ++ line(&1, every, locale) ++ rest))}

      true ->
        :error
    end
  end

  # `every Monday and June`, where `chaque 5 juin et juillet` is of both months.
  defp of_a_month?([link, %Token{value: %{month: _month} = fields} | _], items) do
    word(link) in @links and not is_map_key(fields, :day) and List.last(items).kind != :year
  end

  defp of_a_month?(_rest, _items) do
    false
  end

  # The days that are next to each other with a link between them, and what comes after
  # them.
  @spec items([Token.t()], [item()], Locales.tag()) :: {[item()], [Token.t()]}
  defp items(tokens, found, locale) do
    {links, rest} = Enum.split_while(tokens, &(word(&1) in @links))
    next = Enum.empty?(found) != match?([_ | _], links) and item(rest, locale)

    case next do
      {%{} = item, after_it} ->
        if one_day?(found, links, item) and not another_day?(after_it, locale) do
          {Enum.reverse(found), tokens}
        else
          items(after_it, with_item(item, links, found, hd(rest)), locale)
        end

      _no_day ->
        {Enum.reverse(found), tokens}
    end
  end

  # The 20th of `every Friday the 13th and 20th` is a Friday too, and that of `every Friday
  # the 13th and the 20th` is not.
  defp with_item(
         %{kind: :month, every: nil} = item,
         links,
         [%{kind: {:named, _weekday, _day}} = named | found],
         %Token{kind: kind}
       )
       when kind in [:ordinal, :number] do
    if Enum.any?(item.day, &(&1.said == :day)) do
      [item, named | found]
    else
      [%{named | day: named.day ++ links ++ item.day} | found]
    end
  end

  # The 1st of `every 1st and third Monday of the month` is a Monday as well.
  defp with_item(
         %{kind: {:placed, _words} = kind} = item,
         links,
         [%{kind: :month, day: [%Token{value: place}]} = first | found],
         _begins
       )
       when place in 1..5 do
    [%{kind: kind, every: first.every, day: first.day ++ links ++ item.day} | found]
  end

  # `jeden 1. und 3. Mittwoch`
  defp with_item(
         %{every: nil, day: [%Token{kind: :ordinal, value: next}, weekday]} = item,
         links,
         [%{kind: :month, day: [%Token{kind: :ordinal, value: place}]} = first | found],
         _begins
       )
       when place in 1..5 and next in 1..5 and is_map_key(weekday.value, :day_of_week) do
    [
      %{kind: {:placed, :weekdays}, every: first.every, day: first.day ++ links ++ item.day}
      | found
    ]
  end

  defp with_item(item, _links, found, _begins) do
    [beside(item, found) | found]
  end

  # `every Monday, the 1st and the 15th` is a list.
  defp another_day?(tokens, locale) do
    {links, rest} = Enum.split_while(tokens, &(word(&1) in @links))

    match?([_ | _], links) and match?({%{}, _after_it}, item(rest, locale))
  end

  # `jeden Freitag, den 13.` is each that is both.
  defp one_day?([%{kind: :week} | _found], [%Token{source: ","}], item) do
    item.kind == :month and is_nil(item.every)
  end

  defp one_day?(_found, _links, _item) do
    false
  end

  # The 15th of `every June 5 and the 15th` may be of June or of every month.
  defp beside(%{kind: :month, every: nil} = item, [%{kind: :year, day: day} | _found]) do
    if is_map_key(List.last(day).value, :holiday) do
      item
    else
      %{item | kind: :either}
    end
  end

  defp beside(%{kind: :week, every: nil} = item, [%{kind: {:week, _apart} = kind} | _found]) do
    %{item | kind: kind}
  end

  # `jeden 1. und 3. Montag und Mittwoch`
  defp beside(%{kind: :week, every: nil} = item, [%{kind: {:placed, :weekdays} = kind} | _]) do
    %{item | kind: kind}
  end

  defp beside(item, _found) do
    item
  end

  # One kind of day, with its own `every` where it has one.
  defp item([%Token{said: :every_day} = every | rest], _locale) do
    {%{kind: :day, every: every, day: []}, rest}
  end

  defp item(tokens, locale) do
    after_every(tokens, locale)
  end

  defp after_every(tokens, locale) do
    {said, rest} = Enum.split_while(tokens, &(every?(&1, locale) or word(&1) in @before_a_day))
    every = Enum.find(said, &every?(&1, locale))

    case day(rest, locale) do
      {kind, day, rest} ->
        every = every || Enum.find(day, &every?(&1, locale))
        {%{kind: apart_by(kind, every), every: every, day: day}, rest}

      nil ->
        nil
    end
  end

  defp apart_by(kind, %Token{source: source}) do
    case @every_other do
      %{^source => {^kind, _two} = apart} -> apart
      _every_one -> kind
    end
  end

  defp apart_by(kind, nil) do
    kind
  end

  # `every month on the 15th`
  defp day([%Token{kind: :unit, value: period} = unit, on | rest], locale)
       when is_map_key(@periods, period) do
    wanted = Map.fetch!(@periods, period)

    case word(on) in @before_a_day && day(without_articles(rest), locale) do
      {^wanted, day, rest} -> {wanted, [unit, on | day], rest}
      _another -> nil
    end
  end

  defp day([%Token{kind: :temporal, value: %{} = fields} = day | rest] = tokens, locale) do
    case kind(fields) do
      nil -> nil
      :week -> placed(tokens, locale) || on_day(day, rest, locale) || {:week, [day], rest}
      kind -> {kind, [day], rest}
    end
  end

  defp day(tokens, locale) do
    Enum.find_value(
      [&placed/2, &numbered/2, &weekend/2, &workdays/2, &weekday/2, &spaced/2, &each_day/2],
      & &1.(tokens, locale)
    )
  end

  # `Friday the 13th for 2 weeks`, where the tokenizer has left the 13th apart. The comma
  # of `Freitag, den 13.` is always written, and any other is that of a list.
  defp on_day(%Token{value: %{day_of_week: weekday}} = named, rest, locale) do
    {between, rest} =
      Enum.split_while(rest, &(word(&1) in @before_a_day or &1.source == ","))

    listed? =
      Enum.any?(between, &(&1.source == ",")) and
        not Enum.any?(between, &(word(&1) in @weekday_articles))

    case not listed? && numbered(rest, locale) do
      {:month, [number], rest} when number.kind == :ordinal ->
        value = Map.put(named.value, :day, number.value)

        if not in_month?(rest) do
          {{:named, weekday, number.value}, [%{named | value: value}], rest}
        end

      _no_day ->
        nil
    end
  end

  # `Friday the 13th of August`
  defp in_month?([%Token{value: :of} | _rest]) do
    true
  end

  defp in_month?([%Token{value: %{month: _month}} | _rest]) do
    true
  end

  defp in_month?(_tokens) do
    false
  end

  # `every Friday the 13th and Christmas`
  defp kind(%{day_of_week: weekday, day: day} = fields)
       when not is_map_key(fields, :month) and not is_map_key(fields, :hour) and
              not is_map_key(fields, :repeats) do
    {:named, weekday, day}
  end

  defp kind(fields) do
    dated? = is_map_key(fields, :month) and is_map_key(fields, :day)

    cond do
      Enum.any?([:year, :hour, :relative], &is_map_key(fields, &1)) -> nil
      dated? and not is_map_key(fields, :day_of_week) -> :year
      is_map_key(fields, :month) or is_map_key(fields, :day) -> nil
      is_map_key(fields, :day_of_week) -> :week
      true -> nil
    end
  end

  # `last day of the month`, `first Monday of every month`, `第1月曜日`, `最終日`
  defp placed([%Token{said: :ordinal} = ordinal, number, weekday | rest], locale) do
    if number.kind == :number and named?(weekday, locale) do
      {{:placed, [number.value, weekday.source]}, [ordinal, number, weekday], rest}
    end
  end

  defp placed([%Token{source: last} = place, %Token{} = day | rest], locale) when last in @last do
    if day.said == :day or named?(day, locale) do
      {{:placed, [last, day.source]}, [place, day], rest}
    end
  end

  defp placed([first | _rest] = tokens, locale) do
    index =
      tokens
      |> Enum.take(@most_words)
      |> Enum.find_index(&(&1.kind == :unit and &1.value in @period))

    if is_integer(index) and place?(first, locale) do
      {day, rest} = Enum.split(tokens, index + 1)

      if List.last(day).value == "month" and not Enum.any?(tl(day), &beyond?(&1, locale)) do
        {place_kind(day, locale), day, rest}
      end
    end
  end

  defp placed([], _locale) do
    nil
  end

  # `15th of the month` is a day with a number, as `15th` is.
  defp place_kind([place | rest] = day, locale) do
    said = Enum.drop(rest, -1)
    of_month? = Enum.all?(said, &(&1.kind == :keyword or every?(&1, locale) or word(&1) in @of))

    if place.kind == :ordinal and match?([_ | _], said) and of_month? do
      :month
    else
      {:placed, Enum.map(day, &word/1)}
    end
  end

  # The month of `the 15th for 2 months` is that of a length.
  defp beyond?(token, locale) do
    word(token) in @links or token.kind in [:number, :ordinal] or Lasting.ahead?(token, locale)
  end

  defp place?(token, locale) do
    token.kind == :ordinal or match?({:ok, _place}, Lexicon.ordinal(word(token), locale))
  end

  # `15th`, `le 15`, `15日`, `den 15. für 2 Wochen`
  defp numbered(
         [%Token{kind: :number, value: day} = number, %Token{said: :day} = mark | rest],
         _
       )
       when day in 1..31 do
    {:month, [number, mark], rest}
  end

  defp numbered([%Token{kind: :number, value: day} = number, %Token{source: "."} | rest], _)
       when day in 1..31 do
    {:month, [%{number | kind: :ordinal}], rest}
  end

  # The 2nd of `every 2nd Monday` counts the Mondays.
  defp numbered([%Token{kind: :ordinal, value: day} = number | rest], _) when day in 1..31 do
    if not match?([%Token{value: %{day_of_week: _}} | _], rest) and not unit_next?(rest) do
      {:month, [number], rest}
    end
  end

  defp numbered([%Token{kind: :number, value: day} = number | rest], locale) when day in 1..31 do
    if not counts?(rest, locale) do
      {:month, [%{number | kind: :ordinal}], rest}
    end
  end

  defp numbered(_tokens, _locale) do
    nil
  end

  defp unit_next?(tokens) do
    match?([%Token{kind: :unit} | _rest], tokens)
  end

  # The 3 of `every Monday and 3 times` counts, and is no day, where the 15 of `le 15
  # pendant 2 semaines` is one.
  defp counts?([next | _rest], locale) do
    next.kind == :unit or (next.kind == :word and Lasting.counting?(next.source, locale))
  end

  defp counts?([], _locale) do
    false
  end

  # `every weekend and Christmas`, and the `fin de semana` that is one word already.
  defp weekend([%Token{value: {:weekend, 0, _days}} = weekend | rest], _locale) do
    {:weekend, [weekend], rest}
  end

  defp weekend([%Token{said: :end} = weekend | rest], _locale) do
    {:weekend, [weekend], rest}
  end

  defp weekend(tokens, locale) do
    count = Lexicon.weekend(Enum.map(tokens, &word/1), locale)

    if not is_nil(count) do
      {weekend, rest} = Enum.split(tokens, count)

      {:weekend, weekend, rest}
    end
  end

  # `weekday`, `working day`, `jour ouvrable`
  defp workdays([%Token{} = first, %Token{} = second | rest], locale) do
    working? = Enum.any?([first, second], &working?(&1, locale))
    day? = Enum.any?([first, second], &(&1.kind == :unit and &1.value == "day"))

    if working? and day? do
      {:workdays, [first, second], rest}
    else
      workday(first, [second | rest], locale)
    end
  end

  defp workdays([first], locale) do
    workday(first, [], locale)
  end

  defp workdays([], _locale) do
    nil
  end

  defp workday(token, rest, locale) do
    if working?(token, locale) do
      {:workdays, [token], rest}
    end
  end

  defp working?(token, locale) do
    token.kind == :word and Lexicon.weekday?(word(token), locale)
  end

  defp weekday([token | rest], locale) do
    if token.kind == :word and named?(token, locale) do
      {:week, [token], rest}
    end
  end

  defp weekday([], _locale) do
    nil
  end

  defp named?(token, locale) do
    String.length(token.source) > 1 and
      match?({:ok, _weekday}, Weekdays.resolve(word(token), locale))
  end

  # `every other Monday`, `every 2nd Monday`, `every other day`, `every 3 days`
  defp spaced([%Token{} = apart, %Token{} = day | rest], locale) do
    spaced? =
      apart.kind in [:ordinal, :number] or
        match?({:ok, _interval}, Lexicon.interval(word(apart), locale))

    cond do
      not spaced? -> nil
      match?(%{day_of_week: _}, day.value) -> {{:week, word(apart)}, [apart, day], rest}
      match?(%{month: _, day: _}, day.value) -> {{:year, word(apart)}, [apart, day], rest}
      day.kind == :unit and day.value == "day" -> {{:day, word(apart)}, [apart, day], rest}
      true -> nil
    end
  end

  defp spaced(_tokens, _locale) do
    nil
  end

  # `every day and Christmas`
  defp each_day([%Token{kind: :unit, value: "day"} = day | rest], _locale) do
    {:day, [day], rest}
  end

  defp each_day(_tokens, _locale) do
    nil
  end

  # What a kind says of its own is kept, and else it has the `every` of the line.
  defp line({kind, [%{every: own} = first | _more] = items}, every, locale) do
    language = Locales.language(locale)
    link = link(language)

    days =
      items
      |> Enum.map(&apart_from_time/1)
      |> Enum.intersperse([link])
      |> Enum.concat()

    cond do
      own in first.day -> days
      not is_nil(own) -> [own | days]
      trait?(language, :particles) -> [every_of(kind, language) | days]
      true -> [every | days]
    end
  end

  # The 13 of `chaque vendredi 13 et chaque jour à 9h` is no hour before `à 9h`.
  defp apart_from_time(%{kind: {:named, _weekday, _day}, day: day}) do
    Enum.flat_map(day, &WeekdayOnDay.apart/1)
  end

  defp apart_from_time(%{day: day}) do
    day
  end

  defp every_of(kind, language) do
    @every_in_one_word
    |> Map.get(kind, :every_month)
    |> Said.token(language)
  end

  defp link(language) when trait?(language, :particles) do
    %{Said.token(:and, language) | kind: :operator, value: :comma}
  end

  defp link(_language) do
    Token.new(:operator, :comma, ",")
  end

  defp without_articles(tokens) do
    Enum.drop_while(tokens, &(word(&1) in @before_a_day))
  end

  defp every?(token, locale) do
    Lexicon.every?(word(token), locale)
  end

  defp word(%Token{source: source}) do
    String.downcase(source)
  end
end
