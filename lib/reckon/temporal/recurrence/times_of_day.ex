defmodule Reckon.Temporal.Recurrence.TimesOfDay do
  @moduledoc false

  # When on its days a repeat comes: `every Monday at 6pm`, `jeden Montag 9-17 Uhr`,
  # `every day at 9am and 5pm`, `every Friday morning`. A rule has days and no times,
  # so the times are taken out of the line before the rule is made, and put on each
  # day after.
  #
  # Two times with `to` between them are the hours from one to the other, and any
  # others are times of their own. `before noon` is from midnight until then, and `after
  # 5pm` is from then until midnight: a day has a beginning and an end of its own. A time
  # on another clock has its days there too.

  alias Reckon.{Language, Locales, Token}
  alias Reckon.Temporal.Recurrence.{DayParts, Lasting}

  @from_hour Language.words(:times_of_day_from_hour)

  @at Language.words(:times_of_day_at)
  @from Language.words(:times_of_day_from)
  @dashes ~w(- – — ~ 〜 ～)

  @at_or_to Language.words(:times_of_day_at_or_to)

  # `between 9 and 5`, where `at 9 and 5` is two times.
  @between Language.words(:link_between)
  @ands Language.words(:link_and)
  @until Language.words(:times_of_day_until_after)

  # What joins one time to the next.
  @links Language.words(:distance_joining) ++ ~w(, & 、)

  # A time with one of these has one end, `every Monday until 6pm`.
  @one_end Language.words(:times_of_day_one_end)
  @one_end_after Language.words(:times_of_day_one_end_after)

  # The first and the last moment of a day, as `midnight` is written on either side.
  @midnight {0, 0, 0}

  @morning ~r/a\.?\s?m\.?$/iu
  @afternoon ~r/p\.?\s?m\.?$/iu

  @time [:hour, :minute, :second, :end_of_day]

  # Kept as they are by a day that loses its time.
  @on_its_own [:calendar]

  # The 4 of `June 1, 2027 4 times`, which is not said to be an hour.
  @two_numbers ~r/\d\s\d{1,2}$/u

  # The 9 of `Montag 9 bis 12 und 14 bis 17 Uhr`.
  @day_and_hour ~r/^(.*\p{L})\s(\d{1,2})$/u

  # Between a time and the place whose clock it is on, `18h heure de Sydney`.
  @of_place Language.words(:times_of_day_of_place)

  @type time :: {0..29, 0..59, 0..59}
  @type said :: [
          at: [time()],
          during: [{time(), time()}],
          part: [DayParts.part()],
          zone: String.t()
        ]

  @doc false
  # The line without its times. A time that joins no other is refused, and so is one
  # with a single end unless `ends` allows it. The end of the day is the other one but where
  # both are to be `:stated`.
  @spec split([Token.t()], Locales.tag(), :both_ends | :stated | :one_end) ::
          {:ok, [Token.t()], said()} | {:error, term()}
  def split(tokens, locale, ends \\ :both_ends) do
    case Enum.find(tokens, &two_numbers?/1) do
      %Token{source: source} -> {:error, {:unexpected, source}}
      nil -> split_apart(tokens, locale, ends)
    end
  end

  defp split_apart(tokens, locale, ends) do
    tokens =
      tokens
      |> day_and_hour(locale)
      |> hours_from()
      |> Enum.flat_map(&parted/1)

    {parts, tokens} = Enum.split_with(tokens, &(not is_nil(DayParts.part(&1))))
    context = %{locale: locale, part?: match?([_ | _], parts), ends: ends}
    {before, items, rest} = listed(tokens, [], context)

    with {:ok, items, before, rest} <- one_side(items, before, rest, context),
         :ok <- all_read(before, rest),
         :ok <- both_ends(items, before, rest, ends),
         {:ok, zone, before, rest} <- zone(items, before, rest),
         {:ok, said} <- said(items, Enum.map(parts, &DayParts.part/1)) do
      {:ok, before ++ rest, said ++ zone}
    end
  end

  # `every Monday before noon`, `毎週月曜日の正午前`. How long before is not said by `shortly
  # before noon`, and where a morning begins is not said by `every morning before 9am`.
  defp one_side([%Token{} = time] = items, before, rest, %{ends: ends} = context)
       when ends != :one_end do
    case side(before, rest, context.locale) do
      {side, before, rest} ->
        if ends == :stated or context.part? or nearly?(before, context.locale) do
          {:error, {:unexpected, time.source}}
        else
          {:ok, [{side, time}], before, rest}
        end

      nil ->
        {:ok, items, before, rest}
    end
  end

  defp one_side(items, before, rest, _context) do
    {:ok, items, before, rest}
  end

  defp side(before, rest, locale) do
    with nil <- side_before(Enum.reverse(before), rest, locale) do
      side_after(before, rest, locale)
    end
  end

  # `antes de las 9:00`, `prima di mezzogiorno`
  defp side_before(reversed, rest, locale) do
    case Enum.drop_while(reversed, &of?(&1, locale)) do
      [word | others] ->
        side = side_of(word, :times_of_day_sides, locale)

        side && {side, Enum.reverse(others), rest}

      [] ->
        nil
    end
  end

  defp side_after(before, [word | rest], locale) do
    case side_of(word, :times_of_day_sides_after, locale) do
      nil -> nil
      side -> {side, before, rest}
    end
  end

  defp side_after(_before, [], _locale) do
    nil
  end

  defp side_of(token, table, locale) do
    word = spoken(token)

    table
    |> Language.fetch!(Locales.language(locale))
    |> Enum.find_value(fn {side, words} -> word in words && side end)
  end

  defp of?(token, locale) do
    Language.word?(:times_of_day_side_of, spoken(token), locale)
  end

  defp nearly?(before, locale) do
    case List.last(before) do
      nil -> false
      token -> Language.word?(:times_of_day_nearly, spoken(token), locale)
    end
  end

  # What comes round within a day may have one end, `every hour until 5pm`.
  defp both_ends(_items, _before, _rest, :one_end) do
    :ok
  end

  defp both_ends([%Token{source: time}], before, rest, _ends) do
    leading = before |> Enum.take(-1) |> Enum.map(&spoken/1)
    trailing = rest |> Enum.take(1) |> Enum.map(&spoken/1)

    if Enum.any?(leading, &(&1 in @one_end)) or Enum.any?(trailing, &(&1 in @one_end_after)) do
      {:error, {:unexpected, time}}
    else
      :ok
    end
  end

  defp both_ends(_items, _before, _rest, _ends) do
    :ok
  end

  defp two_numbers?(%Token{kind: :temporal, value: %{hour: _hour, day: _day}, source: source}) do
    Regex.match?(@two_numbers, source)
  end

  defp two_numbers?(_token) do
    false
  end

  @doc false
  # A day and the time written with it, apart.
  @spec apart(Token.t()) :: {Token.t(), Token.t()} | Token.t()
  def apart(%Token{kind: :temporal, value: %{hour: _hour} = fields} = token) do
    {time, day} = Map.split(fields, [:time_zone | @time])

    if Enum.empty?(Map.keys(day) -- @on_its_own) do
      token
    else
      {%{token | value: day}, %{token | value: time}}
    end
  end

  def apart(token) do
    token
  end

  # `from today at 9am`
  defp parted(%Token{value: {:at, day, %{hour: _hour} = time}} = token) do
    [%{token | value: day}, %{token | value: time}]
  end

  defp parted(token) do
    case apart(token) do
      {day, time} -> [day, time]
      token -> [token]
    end
  end

  # `Montag 9` is a Monday at nine only where a time comes after the 9.
  defp day_and_hour([%Token{value: %{day_of_week: weekday, day: hour}} = token | rest], locale)
       when hour in 0..23 do
    case leads_to_time?(rest, locale) and Regex.run(@day_and_hour, token.source) do
      [_all, day, _hour] ->
        fields = %{calendar: Calendar.ISO, day_of_week: weekday}

        [
          %{token | value: fields, source: day},
          Token.new(:number, hour, Integer.to_string(hour)) | day_and_hour(rest, locale)
        ]

      _a_day_of_the_month ->
        [token | day_and_hour(rest, locale)]
    end
  end

  defp day_and_hour([token | rest], locale) do
    [token | day_and_hour(rest, locale)]
  end

  defp day_and_hour([], _locale) do
    []
  end

  # `cada viernes 13 al mediodía` is a day, and at noon on it.
  defp leads_to_time?([%Token{} = link, %Token{kind: :temporal} | _], _locale)
       when link.source in @at_or_to do
    false
  end

  defp leads_to_time?([%Token{} = link | rest], locale) do
    (to?(link, locale) or spoken(link) in @links) and
      rest
      |> Enum.drop_while(&opening?(&1, locale))
      |> time_ahead?(locale)
  end

  defp leads_to_time?([], _locale) do
    false
  end

  defp time_ahead?([%Token{} = next | rest], locale) do
    time?(next) or (hour?(next) and leads_to_time?(rest, locale))
  end

  defp time_ahead?([], _locale) do
    false
  end

  defp to?(link, locale) do
    spoken(link) in @dashes or Language.word?(:times_of_day_to, spoken(link), locale)
  end

  defp opening?(token, locale) do
    spoken(token) in @from or hour_follows?(token, locale)
  end

  # `a las 18:00`, whose article says nothing of its own.
  defp hour_follows?(token, locale) do
    spoken(token) in @at or article?(token, locale)
  end

  defp article?(token, locale) do
    Language.word?(:day_numbers_articles, spoken(token), locale)
  end

  @doc false
  # `à partir de 9h`, whose `9h` is nine hours after `de` anywhere else.
  @spec hours_from([Token.t()]) :: [Token.t()]
  def hours_from([
        %Token{} = from,
        %Token{value: hour} = number,
        %Token{source: "h"} = unit | rest
      ])
      when hour in 0..23 do
    if number.kind == :number and spoken(from) in @from_hour do
      [from, %{number | kind: :temporal, value: %{hour: hour}} | hours_from(rest)]
    else
      [from, number, unit | hours_from(rest)]
    end
  end

  def hours_from([token | rest]) do
    [token | hours_from(rest)]
  end

  def hours_from([]) do
    []
  end

  # ── The run of times ──

  # What is before the times, the times, and what is after.
  defp listed(tokens, before, context) do
    case run(tokens, Map.put(context, :side?, side?(before, tokens, context))) do
      {:ok, items, rest} -> {Enum.reverse(before), items, rest}
      :error -> next_listed(tokens, before, context)
    end
  end

  # `every Monday before 9`, whose 9 is an hour, and that of `before 9 people` is not.
  defp side?(before, tokens, %{ends: :both_ends, locale: locale}) do
    not match?([_, %Token{kind: :word} | _], tokens) and
      not is_nil(side_before(before, [], locale))
  end

  defp side?(_before, _tokens, _context) do
    false
  end

  defp next_listed([token | rest], before, context) do
    listed(rest, [token | before], context)
  end

  defp next_listed([], before, _context) do
    {Enum.reverse(before), [], []}
  end

  # A run is one only where something in it is a time, or `at` or a part of the day
  # says that it is one, as in `every evening from 7 to 9`.
  defp run(tokens, context) do
    {opening, rest} = Enum.split_while(tokens, &opening?(&1, context.locale))
    between? = Enum.any?(opening, &(spoken(&1) in @between))

    at? =
      match?([_ | _], opening) and
        (context.part? or hour_follows?(List.last(opening), context.locale))

    with {:ok, items, rest} <- items(rest, between?, context.locale) do
      if at? or context.side? or Enum.any?(clocks(items), &time?/1) do
        {:ok, items, rest}
      else
        :error
      end
    end
  end

  defp items(tokens, between?, locale) do
    with {:ok, item, rest} <- item(tokens, between?, locale) do
      more(rest, [item], locale)
    end
  end

  # `9am, 1pm and 5pm`, `a las 9 y a las 17:00`
  defp more([%Token{} = link | tokens] = all, found, locale) do
    {opening, rest} = Enum.split_while(tokens, &(opening?(&1, locale) or spoken(&1) in @links))
    between? = Enum.any?(opening, &(spoken(&1) in @between))

    case spoken(link) in @links and item(rest, between?, locale) do
      {:ok, item, rest} -> more(rest, [item | found], locale)
      _no_more -> {:ok, Enum.reverse(found), all}
    end
  end

  defp more([], found, _locale) do
    {:ok, Enum.reverse(found), []}
  end

  defp item([%Token{} = from | rest], between?, locale) do
    if clock?(from, rest, locale) do
      ending(from, rest, between?, locale)
    else
      :error
    end
  end

  defp item([], _between?, _locale) do
    :error
  end

  defp ending(from, [%Token{} = link | rest] = tokens, between?, locale) do
    joined? = to?(link, locale) or (between? and spoken(link) in @ands)

    case joined? and finish(rest, locale) do
      {:ok, to, rest} -> {:ok, {from, to}, rest}
      _one_time -> {:ok, from, tokens}
    end
  end

  defp ending(from, [], _between?, _locale) do
    {:ok, from, []}
  end

  defp finish(tokens, locale) do
    case Enum.drop_while(tokens, &article?(&1, locale)) do
      [%Token{} = to | rest] ->
        if clock?(to, rest, locale) do
          {:ok, to, Enum.drop_while(rest, &(spoken(&1) in @until))}
        else
          :error
        end

      [] ->
        :error
    end
  end

  # A number is an hour unless it counts what is after it.
  defp clock?(token, rest, locale) do
    time?(token) or (hour?(token) and not counts?(rest, locale))
  end

  defp counts?([%Token{kind: kind} = next | _rest], locale) do
    kind not in [:word, :keyword, :operator, :zone] or Lasting.counting?(next.source, locale)
  end

  defp counts?([], _locale) do
    false
  end

  defp hour?(%Token{kind: kind, value: value}) do
    kind == :number and is_integer(value) and value in 0..23
  end

  defp time?(%Token{kind: :temporal, value: %{hour: _hour} = fields}) do
    Enum.empty?(Map.keys(fields) -- [:calendar, :time_zone | @time])
  end

  defp time?(_token) do
    false
  end

  defp clocks(items) do
    Enum.flat_map(items, fn
      {side, time} when is_atom(side) -> [time]
      {from, to} -> [from, to]
      time -> [time]
    end)
  end

  defp all_read(before, rest) do
    case Enum.find(before ++ rest, &time?/1) do
      nil -> :ok
      time -> {:error, {:unexpected, time.source}}
    end
  end

  # ── Whose clock ──

  # The place is with the last of the times, `9am to 5pm Sydney`, or beside them:
  # `18h heure de Sydney`, `シドニー時間午後6時` and `6pm in Sydney`.
  defp zone([], before, rest) do
    {:ok, [], before, rest}
  end

  defp zone(items, before, rest) do
    zones = Enum.map(clocks(items), &Map.get(fields(&1), :time_zone))
    {last, others} = List.pop_at(zones, -1)

    cond do
      Enum.any?(others, &(not is_nil(&1) and &1 != last)) -> not_one_clock(items)
      is_nil(last) -> beside(before, rest)
      true -> no_other([zone: last], before, rest)
    end
  end

  defp not_one_clock(items) do
    zoned = Enum.find(clocks(items), &is_map_key(fields(&1), :time_zone))

    {:error, {:unexpected, zoned.source}}
  end

  defp beside(before, rest) do
    {words, after_words} = Enum.split_while(rest, &(&1.source in @of_place))

    case {Enum.reverse(before), words, after_words} do
      {[%Token{said: :hours}, %Token{kind: :zone, value: place} | before], _words, _rest} ->
        no_other([zone: place.name], Enum.reverse(before), rest)

      {_before, [_ | _], [%Token{kind: :zone, value: place} | rest]} ->
        no_other([zone: place.name], before, rest)

      _no_place ->
        within(before, rest)
    end
  end

  # `every Monday at 9am in Berlin`, `every Monday in Berlin at 9am`, `東京の毎週月曜日9時`
  defp within(before, rest) do
    case {without_place(before), without_place(rest)} do
      {{zone, before}, _rest} -> no_other([zone: zone], before, rest)
      {nil, {zone, rest}} -> no_other([zone: zone], before, rest)
      {nil, nil} -> no_other([], before, rest)
    end
  end

  defp without_place(tokens) do
    without_place(tokens, [])
  end

  defp without_place([%Token{value: :to}, %Token{kind: :zone, value: place} | rest], before) do
    {place.name, Enum.reverse(before, rest)}
  end

  defp without_place(
         [%Token{kind: :zone, value: place}, %Token{value: :of_reversed} | rest],
         before
       ) do
    {place.name, Enum.reverse(before, rest)}
  end

  defp without_place([token | rest], before) do
    without_place(rest, [token | before])
  end

  defp without_place([], _before) do
    nil
  end

  defp no_other(zone, before, rest) do
    case Enum.find(before ++ rest, &(&1.kind == :zone)) do
      nil -> {:ok, zone, before, rest}
      %Token{source: source} -> {:error, {:unexpected, source}}
    end
  end

  # ── The times ──

  defp said([], []) do
    {:ok, []}
  end

  defp said([], parts) do
    {:ok, [part: Enum.uniq(parts)]}
  end

  defp said(items, parts) when length(parts) < 2 do
    part = List.first(parts)

    case Enum.find(items, &(not fits?(&1, part))) do
      nil -> resolved(items, part)
      item -> {:error, {:unexpected, hd(clocks([item])).source}}
    end
  end

  defp said(items, _parts) do
    {:error, {:unexpected, hd(clocks(items)).source}}
  end

  # `every evening at 9am` is at no time. The hours that begin in the evening may end
  # at any.
  defp fits?(_item, nil) do
    true
  end

  defp fits?({from, _to}, part) do
    fits?(from, part)
  end

  defp fits?(token, part) do
    %{time: {hour, _minute, _second}} = clock(token, part)

    DayParts.fits?(part, hour)
  end

  defp resolved(items, part) do
    {spans, times} =
      items
      |> on_the_clock(part)
      |> Enum.split_with(&match?({{_, _, _}, {_, _, _}}, &1))

    cond do
      Enum.empty?(spans) -> {:ok, [at: times |> Enum.uniq() |> Enum.sort()]}
      match?([_ | _], times) or Enum.any?(spans, &empty?/1) -> {:error, :not_a_span}
      true -> {:ok, [during: spans |> Enum.uniq() |> Enum.sort()]}
    end
  end

  defp empty?({from, to}) do
    from == to
  end

  # Each time with its half of the day. The 9 of `at 9 and 5pm` is in the morning, and
  # the 2 of `between 2 and 5pm` is not.
  defp on_the_clock(items, part) do
    hours =
      items
      |> Enum.flat_map(&clocks_of(&1, part))
      |> from_after()
      |> from_before(nil)

    shaped(items, hours)
  end

  # The far end is after the near one, on whichever day that is.
  defp clocks_of({side, time}, part) when is_atom(side) do
    [clock(time, part)]
  end

  defp clocks_of({from, to}, part) do
    [clock(from, part), clock(to, far(part))]
  end

  defp clocks_of(time, part) do
    [clock(time, part)]
  end

  defp far(nil) do
    nil
  end

  defp far(part) do
    {:far_end, part}
  end

  defp shaped([{:before, _time} | items], [to | hours]) do
    [{@midnight, to.time} | shaped(items, hours)]
  end

  defp shaped([{:after, _time} | items], [from | hours]) do
    [{from.time, @midnight} | shaped(items, hours)]
  end

  defp shaped([{_from, _to} | items], [from, to | hours]) do
    [{from.time, to.time} | shaped(items, hours)]
  end

  defp shaped([_time | items], [at | hours]) do
    [at.time | shaped(items, hours)]
  end

  defp shaped([], []) do
    []
  end

  defp clock(%Token{kind: :number, value: hour}, part) do
    in_part(%{time: {hour, 0, 0}, half: nil, settled?: hour > 12}, part)
  end

  defp clock(%Token{value: %{end_of_day: true}}, _part) do
    %{time: {24, 0, 0}, half: nil, settled?: true}
  end

  defp clock(%Token{value: %{hour: hour} = fields, source: source}, part) do
    half = half(source)
    time = {hour, whole(Map.get(fields, :minute, 0)), whole(Map.get(fields, :second, 0))}

    in_part(%{time: time, half: half, settled?: true}, part)
  end

  # `every evening at 7`
  defp in_part(clock, nil) do
    clock
  end

  defp in_part(%{time: {hour, minute, second}, half: nil}, {:far_end, part}) do
    %{time: {DayParts.hour(part, hour), minute, second}, half: nil, settled?: true}
  end

  defp in_part(clock, {:far_end, _part}) do
    clock
  end

  defp in_part(%{time: {hour, minute, second}, half: half}, part) do
    hour = DayParts.hour(part, hour, not is_nil(half))

    %{time: {hour, minute, second}, half: half, settled?: true}
  end

  defp half(source) do
    cond do
      Regex.match?(@afternoon, source) -> :afternoon
      Regex.match?(@morning, source) -> :morning
      true -> nil
    end
  end

  # Last first, each number against the time after it.
  defp from_after(clocks) do
    clocks
    |> Enum.reverse()
    |> Enum.map_reduce(nil, fn clock, next ->
      clock = before(clock, next)

      {clock, clock}
    end)
    |> elem(0)
    |> Enum.reverse()
  end

  defp before(%{settled?: false, time: {hour, _, _}} = clock, %{half: half, time: {finish, _, _}})
       when not is_nil(half) do
    if (half == :afternoon and hour < 12 and hour + 12 < finish) or
         (half == :morning and hour > finish and hour < 12) do
      %{clock | time: {hour + 12, 0, 0}, half: half, settled?: true}
    else
      %{clock | half: half, settled?: true}
    end
  end

  defp before(clock, _next) do
    clock
  end

  # `at 9 and 5`, `at 9am and 5`
  defp from_before([%{settled?: false, time: {hour, _, _}} = clock | rest], {last, _, _})
       when hour <= last and hour < 12 and hour + 12 > last do
    time = {hour + 12, 0, 0}

    [%{clock | time: time} | from_before(rest, time)]
  end

  defp from_before([clock | rest], _last) do
    [clock | from_before(rest, clock.time)]
  end

  defp from_before([], _last) do
    []
  end

  @doc false
  # The two moments of the hours that begin on a day. `10pm to 2am` ends on the next.
  @spec hours(Date.t(), {time(), time()}) :: {NaiveDateTime.t(), NaiveDateTime.t()}
  def hours(date, {start, finish}) do
    from = moment(date, start)
    to = moment(date, finish)

    if NaiveDateTime.after?(to, from) do
      {from, to}
    else
      {from, NaiveDateTime.add(to, 1, :day)}
    end
  end

  @doc false
  # An hour of 24 is the next midnight, and one of 25 an hour after it.
  @spec moment(Date.t(), time()) :: NaiveDateTime.t()
  def moment(date, {hour, minute, second}) do
    date
    |> NaiveDateTime.new!(~T[00:00:00])
    |> NaiveDateTime.add(hour * 3600 + minute * 60 + second)
  end

  defp fields(%Token{value: %{} = fields}) do
    fields
  end

  defp fields(_token) do
    %{}
  end

  defp whole(value) do
    trunc(value)
  end

  defp spoken(%Token{source: source}) do
    String.downcase(source)
  end
end
