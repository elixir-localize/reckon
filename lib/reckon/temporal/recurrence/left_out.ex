defmodule Reckon.Temporal.Recurrence.LeftOut do
  @moduledoc false

  # The dates a repeat leaves out: `every Monday except June 7 and June 14`, `every
  # day except in August`, `every Friday except Good Friday`, `6月7日を除く毎週月曜日`.
  #
  # A date with no year is left out in every year, and one with no month in every
  # month: `every Friday except the 13th`. Two with `to` between them are all that is
  # from one to the other. Weekdays on their own are
  # `Reckon.Temporal.Recurrence.Excluded`'s, since a rule can say those itself.
  #
  # A place, `every Monday except the first`, is among the dates of the repeat: in the
  # whole of it where the line says when it begins or ends, and otherwise in each
  # month, as `every first Monday` is.

  alias Almanac.Weekdays
  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Temporal.Holidays
  alias Reckon.Temporal.Recurrence.{Bounds, Distance, Lasting, Moved, SharedMonth, TimesOfDay}

  # What may stand before a date or a month that is left out.

  # The words before a number that is a day of the month and no other.
  @articles Language.words(:left_out_articles)

  # What a number is a year of, where it is left out: `every June 5 except 2028`.
  @years 1000..2999

  @links Language.words(:left_out_links) ++ ~w(, 、)
  @to Language.words(:span_to) ++ ~w(- – — ~ 〜 ～)
  # These may be the end of the repeat, unless `from` is before the first day.
  @until Language.words(:left_out_until)
  @from Language.words(:left_out_from)
  @between Language.words(:link_between)
  @made Language.words(:left_out_until_after)

  # Between a place and the month it is in.
  @in_a_period Language.words(:left_out_in)
  @of Language.words(:left_out_of)

  # `except the first two`
  @several Language.words(:left_out_several)
  @at Language.words(:times_of_day_at)
  @both Language.words(:left_out_both)
  @times Language.words(:left_out_times)

  @every_day 1..7

  @type day ::
          Date.t()
          | {:date, :every, month :: 1..12 | :every, day :: 1..31 | -1}
          | {:month, :every, 1..12}
          | {:month, year :: integer(), 1..12}
          | {:holiday, :every, Holidays.holiday()}
          | {:weekday, 1..7}
          | {:weekday, position :: integer(), 1..7}
          | {:place, position :: integer(), :all | [1..7]}
          | {:through, day(), day()}
          | {:away, Moved.away(), day()}
          | {:year, integer()}

  @doc false
  # The line without its exception, and the days that names. A line that leaves out
  # something else is returned as it is.
  @spec split([Token.t()], Locales.tag()) :: {[Token.t()], [day() | tuple()]}
  def split(tokens, locale) do
    phrases = Lexicon.exceptions(locale)

    Enum.find_value(0..(length(tokens) - 1)//1, {tokens, []}, fn index ->
      {before, rest} = Enum.split(tokens, index)

      case phrase(rest, phrases) do
        {:after, count} -> before |> preceding(locale) |> without_particle(Enum.drop(rest, count))
        {_before, count} -> following(before, Enum.drop(rest, count), locale)
        nil -> nil
      end
    end)
  end

  @doc false
  # `sauf le week-end`, which is every one and not the one that is coming. Its two days are
  # written in its place. `except this weekend` is refused.
  @spec with_weekends([Token.t()], Locales.tag()) :: [Token.t()]
  def with_weekends(tokens, locale) do
    days_of_weekend(tokens, Lexicon.exceptions(locale), locale)
  end

  defp days_of_weekend([], _phrases, _locale) do
    []
  end

  defp days_of_weekend([token | rest] = tokens, phrases, locale) do
    case phrase(tokens, phrases) do
      {before, count} when before != :after ->
        {words, rest} = Enum.split(tokens, count)
        {opening, following} = Enum.split_while(rest, &(&1.kind in [:word, :keyword]))

        case each_day(following, locale) do
          ^following -> tokens
          days -> words ++ without_openings(opening, locale) ++ days
        end

      _no_exception ->
        [token | days_of_weekend(rest, phrases, locale)]
    end
  end

  defp each_day([%Token{kind: :temporal, value: value} = weekend | rest] = tokens, locale)
       when elem(value, 0) in [:weekend, :stretch] do
    language = Locales.language(locale)

    if without_article(spoken(weekend), locale) in Language.fetch!(:weekends, language) do
      names = Language.fetch!(:week_hours, language).names
      [saturday, sunday] = Enum.map([6, 7], &a_weekday(&1, Enum.at(names, &1 - 1), weekend))

      [saturday, %{weekend | kind: :operator, value: :comma, source: ","}, sunday | rest]
    else
      tokens
    end
  end

  defp each_day(tokens, _locale) do
    tokens
  end

  # `tranne nel fine settimana`
  defp without_openings(opening, locale) do
    Enum.reject(opening, &Language.word?(:left_out_opening, spoken(&1), locale))
  end

  defp a_weekday(day, name, weekend) do
    %{weekend | value: %{calendar: Calendar.ISO, day_of_week: day}, source: name}
  end

  defp without_article(source, locale) do
    case String.split(source, " ", parts: 2) do
      [article, rest] ->
        if Language.word?(:left_out_opening, article, locale) do
          rest
        else
          source
        end

      [_word] ->
        source
    end
  end

  @doc false
  # Whether a line still says that something is left out, `except the first two`, which
  # `split/2` has not read.
  @spec unread?([Token.t()], Locales.tag()) :: boolean()
  def unread?(tokens, locale) do
    phrases = Lexicon.exceptions(locale)

    Enum.any?(0..(length(tokens) - 1)//1, fn index ->
      not is_nil(phrase(Enum.drop(tokens, index), phrases))
    end)
  end

  @doc false
  # Whether a line begins with a word for what is left out, `except in August`.
  @spec opens?([Token.t()], Locales.tag()) :: boolean()
  def opens?(tokens, locale) do
    not is_nil(phrase(tokens, Lexicon.exceptions(locale)))
  end

  defp phrase(tokens, phrases) do
    Enum.find_value(phrases, fn {words, kind} ->
      count = length(words)
      said = Enum.map(Enum.take(tokens, count), &spoken/1)

      if said == words do
        {kind, count}
      end
    end)
  end

  # `every Monday (except June 7)`. A link that leads to something else says that
  # more is left out than was read.
  defp following(before, rest, locale) do
    case rest |> SharedMonth.dates(locale) |> taken(locale) do
      {:ok, days, spent, rest} ->
        rest = without_link(rest, locale)

        if dated?(days) and not linked?(rest, days) and not several_places?(rest, locale) do
          {before, rest} = out_of_brackets(before, rest)

          {before ++ time_of(spent) ++ rest, days}
        end

      :error ->
        nil
    end
  end

  # The `2` of `sauf les 2 premiers` is how many are left out and no day.
  defp several_places?([%Token{} = place | _rest], locale) do
    match?({:ok, _place}, Lexicon.ordinal(spoken(place), locale)) or
      Language.word?(:habits_over, spoken(place), locale)
  end

  defp several_places?([], _locale) do
    false
  end

  # `6月7日と6月14日を除く`, whose dates come first.
  defp preceding(before, locale) do
    tokens = SharedMonth.dates(before, locale)

    Enum.find_value(0..(length(tokens) - 1)//1, fn index ->
      {rest, days} = Enum.split(tokens, index)

      if not of_every?(List.last(rest), locale) do
        ending_in(rest, taken(days, locale))
      end
    end)
  end

  # The day of `3日前クリスマス` is one that another is counted from.
  defp ending_in(rest, {:ok, days, _spent, []}) do
    if dated?(days) and not linked?(Enum.reverse(rest), days) and
         not counted_from?(List.last(rest)) do
      {rest, days}
    end
  end

  defp ending_in(_rest, _more_or_no_days) do
    nil
  end

  defp counted_from?(nil) do
    false
  end

  defp counted_from?(%Token{value: value}) do
    value in [:before, :after]
  end

  # `毎週月曜日`, whose Monday is the repeat's own.
  defp of_every?(nil, _locale) do
    false
  end

  defp of_every?(token, locale) do
    Lexicon.every?(spoken(token), locale)
  end

  defp without_particle({before, days}, [%Token{said: :of} | rest]) do
    {before ++ rest, days}
  end

  defp without_particle({before, days}, rest) do
    {before ++ rest, days}
  end

  defp without_particle(nil, _rest) do
    nil
  end

  # `except June 7 and 3 times`
  defp without_link([%Token{} = link, %Token{} = next, %Token{} = times | rest], locale) do
    counted? = next.kind == :number and Lasting.counting?(times.source, locale)

    if spoken(link) in @links and (counted? or Lasting.ahead?(next, locale)) do
      [next, times | rest]
    else
      [link, next, times | rest]
    end
  end

  defp without_link(rest, _locale) do
    rest
  end

  defp dated?(days) do
    Enum.any?(days, &(not match?({:weekday, _weekday}, &1)))
  end

  # The `à` of `sauf le premier à 9h` is no end.
  defp linked?([%Token{} = link | rest], days) do
    time = Enum.find(rest, &(&1.kind != :word))
    at? = spoken(link) in @at and is_struct(time, Token) and timed?(time)

    # `außer den ersten zwei bis 24. Dezember`
    ends? =
      (spoken(link) in @until or (spoken(link) in @to and not Enum.any?(days, &date?/1))) and
        match?(%Token{value: %{month: _, day: _}}, time)

    not at? and not ends? and spoken(link) in (@links ++ @to) and
      spoken(link) not in [",", "、"]
  end

  defp linked?([], _days) do
    false
  end

  defp date?(%Date{}) do
    true
  end

  defp date?(day) do
    elem(day, 0) in [:date, :through]
  end

  defp out_of_brackets(before, [%Token{value: :rparen} | rest] = after_it) do
    if match?(%Token{value: :lparen}, List.last(before)) do
      {Enum.drop(before, -1), rest}
    else
      {before, after_it}
    end
  end

  defp out_of_brackets(before, rest) do
    {before, rest}
  end

  # A run of days, with the words between them: the days, the tokens they were read
  # from, and what is left.
  defp taken(tokens, locale) do
    with :error <- several_places(tokens, locale) do
      run(tokens, locale)
    end
  end

  # `the first two`, `les 2 premiers`, `最初の2回`
  defp several_places(tokens, locale) do
    tokens
    |> Enum.drop_while(&opening?(&1, locale))
    |> Enum.split_while(&(&1.value != :to and not timed?(&1)))
    |> places(tokens, locale)
  end

  defp places({[%Token{} = one, %Token{} = another | _] = said, _rest}, tokens, locale) do
    another =
      if another.value == :of_reversed do
        Enum.at(said, 2, another)
      else
        another
      end

    with {:ok, place, count} <- place_and_count(one, another, locale) do
      last = Enum.find_index(tokens, &(&1 in [one, another]))
      after_it = Enum.drop(tokens, last + Enum.find_index(said, &(&1 == another)) + 1)
      rest = Enum.drop_while(after_it, &Lasting.counting?(&1.source, locale))

      {:ok, Enum.map(1..count, &{:placed, place * &1}),
       Enum.take(tokens, length(tokens) - length(rest)), rest}
    end
  end

  defp places(_no_places, _tokens, _locale) do
    :error
  end

  defp place_and_count(one, another, locale) do
    case {edge(one, locale), several(another, locale)} do
      {{:ok, place}, {:ok, count}} ->
        {:ok, place, count}

      _the_count_first ->
        with {:ok, count} <- several(one, locale),
             {:ok, place} <- edge(another, locale) do
          {:ok, place, count}
        end
    end
  end

  defp edge(token, locale) do
    word = spoken(token)
    edges = Language.get(:left_out_edges, Locales.language(locale), %{})

    case {edges, Lexicon.ordinal(word, locale)} do
      {%{^word => place}, _ordinal} -> {:ok, place}
      {_edges, {:ok, place}} when place in [1, -1] -> {:ok, place}
      _no_edge -> :error
    end
  end

  defp several(%Token{kind: :number, value: count}, _locale) when count in 2..30 do
    {:ok, count}
  end

  defp several(token, locale) do
    word = spoken(token)

    case {Integer.parse(word), Lexicon.number(word, locale)} do
      {{count, ""}, _number} when count in 2..30 -> {:ok, count}
      {_word, {:ok, count}} when count in 2..30 -> {:ok, count}
      _no_count -> both(word)
    end
  end

  # `den ersten beiden`
  defp both(word) do
    if word in @both do
      {:ok, 2}
    else
      :error
    end
  end

  defp timed?(token) do
    match?(%{hour: _hour}, token.value)
  end

  defp run(tokens, locale) do
    with {:ok, day, rest} <- item(tokens, locale) do
      {days, rest} = more(rest, [day], locale)

      {:ok, days |> named() |> Enum.reverse(), Enum.drop(tokens, -length(rest)), rest}
    end
  end

  defp more([%Token{} = link | tokens] = all, found, locale) do
    next = Enum.drop_while(tokens, &(spoken(&1) in @links))

    case spoken(link) in @links and item(next, locale) do
      {:ok, day, rest} -> more(rest, [day | found], locale)
      _no_more -> {found, all}
    end
  end

  defp more([], found, _locale) do
    {found, []}
  end

  # The Monday of `the first and third Monday`, last first.
  defp named([{:weekday, position, weekday}, {:placed, other} | rest]) do
    [{:weekday, position, weekday} | named([{:weekday, other, weekday} | rest])]
  end

  defp named([day | rest]) do
    [day | named(rest)]
  end

  defp named([]) do
    []
  end

  # A day, or all from one to another.
  defp item(tokens, locale) do
    {opening, rest} = Enum.split_while(tokens, &opening?(&1, locale))

    with :error <- away(rest, locale),
         {:ok, day, rest} <- one(rest, opening, locale),
         {:ok, day, rest} <- away_by_particles(day, rest, locale) do
      through(day, rest, opening, locale)
    end
  end

  # `3 days before Christmas`, `the day after Easter`
  defp away(tokens, locale) do
    case Distance.read(tokens, locale) do
      {:ok, distance, rest} -> beside(distance, rest, locale)
      _no_distance -> :error
    end
  end

  # `3日前クリスマス`, as `Reckon.Tokenizer.MovedDates` has put `クリスマスの3日前`.
  defp beside(distance, [%Token{value: side}, %Token{kind: :temporal} = day | rest], locale)
       when side in [:before, :after] do
    sign =
      if side == :before do
        -1
      else
        1
      end

    with {:ok, day, rest} <- one([day | rest], [], locale) do
      moved(day, distance, sign, rest, locale)
    end
  end

  defp beside(distance, rest, locale) do
    with {:ok, sign, taken} <- Bounds.side(rest, locale) do
      {opening, day} = rest |> Enum.drop(taken) |> Enum.split_while(&opening?(&1, locale))
      {skipped, _day} = rest |> Enum.drop(1) |> Enum.split(taken - 1)

      with {:ok, day, rest} <- one(day, opening ++ skipped, locale) do
        moved(day, distance, sign, rest, locale)
      end
    end
  end

  # `クリスマスの3日前`
  defp away_by_particles(day, [%Token{said: :of} | counted] = rest, locale) do
    case Distance.read(counted, locale) do
      {:ok, distance, [%Token{value: :before} | after_it]} ->
        moved(day, distance, -1, after_it, locale)

      {:ok, distance, [%Token{value: :after} | after_it]} ->
        moved(day, distance, 1, after_it, locale)

      _not_counted ->
        {:ok, day, rest}
    end
  end

  defp away_by_particles(day, rest, _locale) do
    {:ok, day, rest}
  end

  # A place among the dates of the repeat is no day to count from, and an hour before a
  # day is a part of another.
  defp moved({place, _position}, _distance, _sign, _rest, _locale)
       when place in [:placed, :placed_in_month] do
    :error
  end

  defp moved(_day, {:minute, _minutes}, _sign, _rest, _locale) do
    :error
  end

  defp moved(day, distance, sign, rest, locale) do
    {:ok, {:away, Distance.away(distance, sign, locale), day}, rest}
  end

  defp through(day, [%Token{} = link | tokens] = rest, opening, locale) do
    joined? =
      spoken(link) in @to or
        (spoken(link) in @until and said?(opening, @from)) or
        (spoken(link) in @links and said?(opening, @between))

    case joined? and reaching(day, tokens, locale) do
      {:ok, through, rest} -> {:ok, through, rest}
      _one_day -> {:ok, day, rest}
    end
  end

  defp through(day, [], _opening, _locale) do
    {:ok, day, []}
  end

  defp reaching(day, tokens, locale) do
    {opening, tokens} = Enum.split_while(tokens, &opening?(&1, locale))

    with {:ok, last, rest} <- one(tokens, opening, locale),
         {:ok, through} <- from_to(day, last) do
      {:ok, through, Enum.drop_while(rest, &(spoken(&1) in @made))}
    end
  end

  defp said?(tokens, words) do
    Enum.any?(tokens, &(spoken(&1) in words))
  end

  defp opening?(%Token{kind: kind} = token, locale) do
    kind != :temporal and Language.word?(:left_out_opening, spoken(token), locale)
  end

  # ── From one day to another ──

  # The year of `June 7 to June 21, 2027` is that of both.
  defp from_to({:date, :every, month, day}, %Date{} = last) when month != :every do
    with {:ok, first} <- Date.new(last.year, month, day) do
      in_order(earlier(first, last), last)
    end
  end

  defp from_to(%Date{} = first, {:date, :every, month, day}) when month != :every do
    with {:ok, last} <- Date.new(first.year, month, day) do
      in_order(first, later(last, first))
    end
  end

  defp from_to({:month, :every, month}, {:month, year, last}) when is_integer(year) do
    if month > last do
      {:ok, {:through, {:month, year - 1, month}, {:month, year, last}}}
    else
      {:ok, {:through, {:month, year, month}, {:month, year, last}}}
    end
  end

  defp from_to(%Date{} = first, %Date{} = last) do
    in_order(first, last)
  end

  defp from_to({:month, year, _month} = first, {:month, other, _last} = last)
       when is_integer(year) and is_integer(other) do
    if first <= last do
      {:ok, {:through, first, last}}
    else
      :error
    end
  end

  defp from_to({:year, first}, {:year, last}) when first < last do
    {:ok, {:through, {:year, first}, {:year, last}}}
  end

  defp from_to({:date, :every, :every, first}, {:date, :every, :every, last}) when first < last do
    {:ok, {:through, {:date, :every, :every, first}, {:date, :every, :every, last}}}
  end

  # `außer im August bis 24. Dezember` ends then.
  defp from_to({:month, :every, _month}, {:date, :every, _other, _day}) do
    :error
  end

  defp from_to(first, last) do
    if yearly?(first) and yearly?(last) do
      {:ok, {:through, first, last}}
    else
      :error
    end
  end

  defp yearly?({:date, :every, month, _day}) do
    month != :every
  end

  defp yearly?({kind, :every, _of_a_year}) do
    kind in [:month, :holiday]
  end

  defp yearly?(_day) do
    false
  end

  defp in_order(first, last) do
    if Date.before?(first, last) do
      {:ok, {:through, first, last}}
    else
      :error
    end
  end

  defp earlier(first, last) do
    if Date.after?(first, last) do
      Date.shift(first, year: -1)
    else
      first
    end
  end

  defp later(last, first) do
    if Date.before?(last, first) do
      Date.shift(last, year: 1)
    else
      last
    end
  end

  # ── One day ──

  # `第1月曜日`
  defp one(
         [%Token{said: :ordinal}, %Token{kind: :number, value: position} | rest],
         _opening,
         locale
       )
       when position in 1..31 do
    placed(position, rest, locale)
  end

  # `毎月最後の月曜日`
  defp one([%Token{said: :every_month} | rest], opening, locale) do
    one(rest, opening, locale)
  end

  # `13日`
  defp one([%Token{kind: :number, value: day}, %Token{said: :day} | rest], _opening, _locale)
       when day in 1..31 do
    {:ok, {:date, :every, :every, day}, rest}
  end

  # `3. Montag`
  defp one([%Token{kind: :ordinal, value: position} | rest], _opening, locale) do
    numbered(position, rest, locale)
  end

  defp one([%Token{} = token | rest], opening, locale) do
    cond do
      match?([_ | _], day(token)) -> {:ok, hd(day(token)), rest}
      month_day?(token, opening) -> numbered(token.value, rest, locale)
      match?(%{day: _, repeats: true}, token.value) -> repeated(token.value, rest)
      true -> by_name(token, rest, locale)
    end
  end

  defp one([], _opening, _locale) do
    :error
  end

  # The 13 of `le 13`. Without its article it may be any number.
  defp month_day?(%Token{kind: :number, value: value}, opening) do
    is_integer(value) and value in 1..31 and said?(opening, @articles)
  end

  defp month_day?(_token, _opening) do
    false
  end

  # `1st Monday`
  defp repeated(%{day: position, day_of_week: weekday}, rest) when position in 1..5 do
    of_month({:weekday, position, weekday}, rest)
  end

  defp repeated(%{day: day} = fields, rest) when not is_map_key(fields, :day_of_week) do
    of_month({:date, :every, :every, day}, rest)
  end

  defp repeated(_fields, _rest) do
    :error
  end

  defp by_name(token, rest, locale) do
    weekday = weekday(token, locale)

    case Lexicon.ordinal(spoken(token), locale) do
      {:ok, position} -> placed(position, without_of_reversed(rest), locale)
      :error when not is_nil(weekday) -> {:ok, {:weekday, weekday}, rest}
      :error -> :error
    end
  end

  # `最後の月曜日`
  defp without_of_reversed([%Token{value: :of_reversed} | rest]) do
    rest
  end

  defp without_of_reversed(rest) do
    rest
  end

  # A number is the day of the month, unless a weekday says what it counts.
  defp numbered(position, [%Token{} = next | rest] = tokens, locale) do
    weekday = weekday(next, locale)

    cond do
      not is_nil(weekday) and position in 1..5 ->
        of_month({:weekday, position, weekday}, rest)

      position in 1..31 ->
        of_month({:date, :every, :every, position}, tokens)

      true ->
        :error
    end
  end

  defp numbered(position, [], _locale) when position in 1..31 do
    {:ok, {:date, :every, :every, position}, []}
  end

  defp numbered(_position, [], _locale) do
    :error
  end

  # A word is a place among the dates of the repeat.
  defp placed(position, [%Token{} = next | rest] = tokens, locale) do
    weekday = weekday(next, locale)

    cond do
      not is_nil(weekday) and position not in -5..5 -> :error
      not is_nil(weekday) -> of_month({:weekday, position, weekday}, rest)
      next.kind == :unit and next.value == "day" -> day_of_month(position, rest)
      next.kind in [:unit, :temporal] -> :error
      true -> of_month({:placed, position}, tokens)
    end
  end

  defp placed(position, [], _locale) do
    {:ok, {:placed, position}, []}
  end

  # `the last day of the month`
  defp day_of_month(position, rest) when position in [-1, 1] do
    of_month({:date, :every, :every, position}, rest)
  end

  defp day_of_month(_position, _rest) do
    :error
  end

  # `of the month` says that the place is in each month, whatever else the line has.
  # One of a year or of June is no place of these, and `the first two` are two.
  defp of_month(day, tokens) do
    {of, rest} = Enum.split_while(tokens, &(spoken(&1) in @of))

    case {of, rest} do
      {[_ | _], [%Token{kind: :unit, value: "month"} | rest]} -> {:ok, in_month(day), rest}
      {[_ | _], [%Token{kind: :unit} | _]} -> :error
      {[%Token{} = of | _], [%Token{kind: :temporal} | _]} -> of_period(day, spoken(of), tokens)
      _no_month -> alone(day, tokens)
    end
  end

  defp of_period(day, of, tokens) do
    if of in @in_a_period do
      {:ok, day, tokens}
    else
      :error
    end
  end

  defp alone({:placed, _position}, [%Token{kind: :number}]) do
    :error
  end

  defp alone({:placed, _position} = day, [%Token{} = next | rest] = tokens) do
    several? = next.kind == :number or spoken(next) in @several

    if several? and not match?([%Token{source: times} | _] when times in @times, rest) do
      :error
    else
      {:ok, day, tokens}
    end
  end

  defp alone(day, tokens) do
    {:ok, day, tokens}
  end

  defp in_month({:placed, position}) do
    {:placed_in_month, position}
  end

  defp in_month(day) do
    day
  end

  # ── The places of a repeat ──

  @doc false
  # Each place with the dates it is among, which the rule says.
  @spec with_places([day() | tuple()], map() | tuple(), keyword()) ::
          {:ok, [day()]} | {:error, term()}
  def with_places(days, rule, stated) do
    whole? =
      Enum.any?([:from, :until, :for, :times], &Keyword.has_key?(stated, &1)) or
        match?(%{until: _last}, rule)

    Enum.reduce_while(days, {:ok, []}, fn day, {:ok, found} ->
      case among(day, whole?, weekdays(rule), stated) do
        {:ok, day} -> {:cont, {:ok, found ++ [day]}}
        {:error, _reason} = error -> {:halt, error}
      end
    end)
  end

  # The last of three is not known until there are more than three.
  defp among({:placed, position}, true, _weekdays, stated) do
    if position < 0 and is_nil(stated[:until]) and is_nil(stated[:for]) and
         (Keyword.has_key?(stated, :times) or Keyword.has_key?(stated, :from)) do
      {:error, :not_a_day}
    else
      {:ok, {:place, position, :all}}
    end
  end

  defp among({kind, position}, _whole?, weekdays, _stated)
       when kind in [:placed, :placed_in_month] do
    case weekdays do
      [weekday] -> {:ok, {:weekday, position, weekday}}
      [_, _ | _] when length(weekdays) < 7 -> {:ok, {:place, position, weekdays}}
      [_ | _] -> {:ok, {:date, :every, :every, position}}
      [] -> {:error, :not_a_day}
    end
  end

  defp among(day, _whole?, _weekdays, _stated) do
    {:ok, day}
  end

  # The weekdays that a repeat is on in every week of its months, or none where it is
  # on fewer days than that.
  defp weekdays(%{freq: frequency} = rule)
       when frequency == :month or is_map_key(rule, :interval) or is_map_key(rule, :bysetpos) or
              is_map_key(rule, :bymonthday) do
    []
  end

  defp weekdays(%{byday: days}) do
    if Enum.all?(days, &match?({nil, _day}, &1)) do
      Enum.map(days, fn {nil, day} -> day end)
    else
      []
    end
  end

  defp weekdays(%{freq: :day}) do
    Enum.to_list(@every_day)
  end

  defp weekdays({:moved, rule, _days}) do
    weekdays(rule)
  end

  defp weekdays(_holiday) do
    []
  end

  # The hour of `except June 7 at 6pm` is that of the repeat.
  defp time_of(tokens) do
    case TimesOfDay.apart(List.last(tokens)) do
      {_day, %Token{} = time} -> [time]
      _no_time -> []
    end
  end

  defp weekday(%Token{kind: :temporal, value: %{day_of_week: weekday} = fields}, _locale)
       when not is_map_key(fields, :day) do
    weekday
  end

  defp weekday(%Token{kind: :word} = token, locale) do
    case Weekdays.resolve(spoken(token), locale) do
      {:ok, weekday} -> weekday
      :error -> nil
    end
  end

  defp weekday(_token, _locale) do
    nil
  end

  defp day(%Token{kind: :temporal, value: %{} = fields}) when not is_map_key(fields, :relative) do
    of_fields(fields)
  end

  defp day(%Token{kind: :number, value: year}) when is_integer(year) and year in @years do
    [{:year, year}]
  end

  defp day(_token) do
    []
  end

  defp of_fields(%{holiday: _holiday, year: year, month: month, day: day}) do
    dated(year, month, day)
  end

  defp of_fields(%{holiday: holiday}) do
    [{:holiday, :every, holiday}]
  end

  defp of_fields(%{year: year, month: month, day: day}) do
    dated(year, month, day)
  end

  # A year with a February 29 in it, for the days that there are.
  defp of_fields(%{month: month, day: day}) do
    if day in 1..Date.days_in_month(Date.new!(2028, month, 1)) do
      [{:date, :every, month, day}]
    else
      []
    end
  end

  defp of_fields(%{year: year, month: month}) do
    [{:month, year, month}]
  end

  defp of_fields(%{month: month}) do
    [{:month, :every, month}]
  end

  defp of_fields(%{year: year} = fields) when not is_map_key(fields, :quarter) do
    if Enum.empty?(Map.keys(fields) -- [:calendar, :year]) do
      [{:year, year}]
    else
      []
    end
  end

  defp of_fields(_fields) do
    []
  end

  defp dated(year, month, day) do
    case Date.new(year, month, day) do
      {:ok, date} -> [date]
      {:error, _reason} -> []
    end
  end

  @doc false
  # The dates that are not left out.
  @spec without([Date.t()], [day()]) :: [Date.t()]
  def without(dates, days) do
    placed = for {:place, position, :all} <- days, do: index(position)

    dates
    |> Enum.with_index()
    |> Enum.reject(fn {date, index} ->
      index in placed or (index - length(dates)) in placed or Enum.any?(days, &on?(date, &1))
    end)
    |> Enum.map(&elem(&1, 0))
  end

  defp index(position) when position > 0 do
    position - 1
  end

  defp index(position) do
    position
  end

  defp on?(date, %Date{} = day) do
    Date.compare(date, day) == :eq
  end

  defp on?(date, {:away, away, day}) do
    date
    |> Moved.sources(away)
    |> Enum.any?(&on?(&1, day))
  end

  defp on?(date, {:date, :every, :every, -1}) do
    date == Date.end_of_month(date)
  end

  defp on?(date, {:date, :every, month, day}) do
    month in [:every, date.month] and date.day == day
  end

  defp on?(date, {:month, year, month}) do
    date.month == month and year in [:every, date.year]
  end

  defp on?(date, {:year, year}) do
    date.year == year
  end

  defp on?(date, {:weekday, weekday}) do
    Date.day_of_week(date) == weekday
  end

  defp on?(date, {:weekday, position, weekday}) do
    on?(date, {:place, position, [weekday]})
  end

  defp on?(_date, {:place, _position, :all}) do
    false
  end

  defp on?(date, {:place, position, weekdays}) do
    of_month =
      date
      |> Date.beginning_of_month()
      |> Date.range(Date.end_of_month(date))
      |> Enum.filter(&(Date.day_of_week(&1) in weekdays))

    Enum.at(of_month, index(position)) == date
  end

  defp on?(date, {:holiday, :every, holiday}) do
    match?({:ok, ^date}, Holidays.day(holiday, date.year, date))
  end

  defp on?(date, {:through, {:date, :every, :every, first}, {:date, :every, :every, last}}) do
    date.day in first..last//1
  end

  defp on?(date, {:through, %Date{} = first, last}) do
    Date.compare(date, first) != :lt and Date.compare(date, last) != :gt
  end

  defp on?(date, {:through, {:year, first}, {:year, last}}) do
    date.year in first..last//1
  end

  defp on?(date, {:through, {:month, year, first}, {:month, other, last}})
       when is_integer(year) do
    {date.year, date.month} >= {year, first} and {date.year, date.month} <= {other, last}
  end

  # Every year, and over the new year where the last is before the first.
  defp on?(date, {:through, first, last}) do
    day = {date.month, date.day}

    case {edge(first, date, 1), edge(last, date, 31)} do
      {first, last} when is_nil(first) or is_nil(last) -> false
      {first, last} when first <= last -> day >= first and day <= last
      {first, last} -> day >= first or day <= last
    end
  end

  defp edge({:date, :every, month, day}, _date, _edge) do
    {month, day}
  end

  defp edge({:month, :every, month}, _date, edge) do
    {month, edge}
  end

  defp edge({:holiday, :every, holiday}, date, _edge) do
    case Holidays.day(holiday, date.year, date) do
      {:ok, day} -> {day.month, day.day}
      _no_day -> nil
    end
  end

  defp spoken(%Token{source: source}) do
    source
    |> String.downcase()
    |> String.replace("’", "'")
  end
end
