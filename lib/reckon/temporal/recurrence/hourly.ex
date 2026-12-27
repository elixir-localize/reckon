defmodule Reckon.Temporal.Recurrence.Hourly do
  @moduledoc false

  # What comes round within a day: `every hour`, `alle 30 Minuten`, `toutes les 2
  # heures de 9h à 17h`, `hourly until 5pm`, `2時間ごと`.
  #
  # An RFC 5545 rule here has days, so these moments are counted instead. They begin
  # now, as `every 3 days` begins today, or at the time the line has for it. With
  # the hours from one time to another they are those of each day.

  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.{Lasting, TimesOfDay}

  @seconds %{"second" => 1, "minute" => 60, "hour" => 3600}

  @shifts %{
    "second" => :second,
    "minute" => :minute,
    "hour" => :hour,
    "day" => :day,
    "week" => :week,
    "month" => :month,
    "year" => :year
  }

  # One word for the whole of it, with how often it is.
  @in_a_word %{
    en: %{"hourly" => {1, "hour"}, "half-hourly" => {30, "minute"}},
    de: %{"stündlich" => {1, "hour"}, "halbstündlich" => {30, "minute"}},
    fr: %{},
    es: %{},
    ja: %{"毎時" => {1, "hour"}, "毎分" => {1, "minute"}}
  }

  # Half an hour, before the unit or in one word with it.
  @half ~w(half halbe demi demie media)
  @half_hours ~w(half-hour demi-heure demi-heures)
  @articles ~w(a an)

  @apart ~w(ごと ごとに 毎 毎に おき おきに)
  @particle ~w(に)

  # The words that only join a time to the one before them.
  @at ~w(at um à a las la)

  @most_moments 10_000
  @default_count 5

  @type stated :: [
          from: TimesOfDay.time(),
          until: TimesOfDay.time(),
          during: [{TimesOfDay.time(), TimesOfDay.time()}],
          for: {pos_integer(), String.t()},
          times: pos_integer(),
          zone: String.t()
        ]

  @doc false
  @spec match([Token.t()], keyword()) ::
          {:ok, {:recurrence, tuple(), Date.t(), stated()}} | {:error, term()} | :error
  def match(tokens, options) do
    locale = Keyword.fetch!(options, :locale)
    context = %{locale: locale, language: Locales.language(locale)}

    with {:ok, every, rest} <- found(tokens, context),
         {:ok, stated} <- stated(every, rest, context) do
      reference = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)

      {:ok, {:recurrence, {:clock, every}, reference, stated}}
    end
  end

  defp prose?(%Token{kind: kind}) do
    kind in [:word, :punctuation]
  end

  # ── How often ──

  # Only words may be before it, and `every second counts` is prose.
  defp found([], _context) do
    :error
  end

  defp found([token | rest] = tokens, context) do
    case every(tokens, context) do
      {:ok, {1, "second"}, _rest} ->
        :error

      {:ok, every, rest} ->
        {:ok, every, rest}

      :error ->
        if prose?(token) do
          found(rest, context)
        else
          :error
        end
    end
  end

  defp every([%Token{} = first | rest] = tokens, context) do
    in_a_word = get_in(@in_a_word, [context.language, spoken(first)])

    cond do
      not is_nil(in_a_word) -> {:ok, in_a_word, Enum.drop_while(rest, &(&1.source == "間"))}
      context.language == :ja -> apart(tokens)
      true -> tokens |> marked(context) |> length_of(context)
    end
  end

  # What is after `every` or `toutes les`.
  defp marked([%Token{} = first, %Token{} = second | rest], context) do
    cond do
      Lexicon.every?("#{spoken(first)} #{spoken(second)}", context.locale) -> rest
      Lexicon.every?(spoken(first), context.locale) -> [second | rest]
      true -> []
    end
  end

  defp marked(_tokens, _context) do
    []
  end

  defp length_of([%Token{kind: :unit, value: unit} | rest], _context)
       when is_map_key(@seconds, unit) do
    {:ok, {1, unit}, rest}
  end

  defp length_of([%Token{} = first | rest], context) do
    cond do
      spoken(first) in @half_hours -> {:ok, {30, "minute"}, rest}
      spoken(first) in @half -> half(Enum.drop_while(rest, &(spoken(&1) in @articles)))
      true -> several(count(first, context), rest)
    end
  end

  defp length_of([], _context) do
    :error
  end

  defp half([%Token{kind: :unit, value: "hour"} | rest]) do
    {:ok, {30, "minute"}, rest}
  end

  defp half(_tokens) do
    :error
  end

  defp several({:ok, count}, [%Token{kind: :unit, value: unit} | rest])
       when is_map_key(@seconds, unit) do
    with {:ok, every} <- whole(count, unit) do
      {:ok, every, rest}
    end
  end

  defp several(_count, _rest) do
    :error
  end

  # `every 1.5 hours` is every 90 minutes.
  defp whole(count, unit) when is_integer(count) and count > 0 do
    {:ok, {count, unit}}
  end

  defp whole(count, "hour") when is_float(count) and count > 0 do
    minutes = count * 60

    if minutes == trunc(minutes) do
      {:ok, {trunc(minutes), "minute"}}
    else
      :error
    end
  end

  defp whole(_count, _unit) do
    :error
  end

  defp count(%Token{} = token, context) do
    with :error <- count(token) do
      Lexicon.interval(spoken(token), context.locale)
    end
  end

  defp count(%Token{kind: :number, value: value}) when is_number(value) do
    {:ok, value}
  end

  defp count(_token) do
    :error
  end

  # `2時間ごと`
  defp apart([%Token{} = number, %Token{} = unit, %Token{source: apart} | rest])
       when apart in @apart do
    with {:ok, every, rest} <- several(count(number), [unit | rest]) do
      {:ok, every, Enum.drop_while(rest, &(&1.source in @particle))}
    end
  end

  defp apart(_tokens) do
    :error
  end

  # ── When it begins and ends ──

  defp stated(every, tokens, context) do
    {length, tokens} = tokens |> counted(every, context) |> clock_length(context)

    with :error <- ends(tokens, length, context) do
      prose(every, tokens, context)
    end
  end

  defp ends(tokens, length, context) do
    with {:ok, tokens, lasting} <- Lasting.split(tokens, context.locale),
         words = tokens |> Enum.reject(&(&1.source == "")) |> TimesOfDay.french_hours(),
         {:ok, rest, times} <- TimesOfDay.split(words, context.locale, :one_end),
         {zone, times} = Keyword.split(times, [:zone]),
         zone = zone_said(zone, words),
         {:ok, bounds} <- bounds(times, without_place(words), without_place(rest), context) do
      several_ends(bounds ++ length ++ lasting ++ zone)
    end
  end

  # `every 2 hours in Berlin` has no time for the place to be with.
  defp zone_said([], words) do
    case Enum.find(words, &(&1.kind == :zone)) do
      nil -> []
      %Token{value: place} -> [zone: place.name]
    end
  end

  defp zone_said(zone, _words) do
    zone
  end

  # The place has been read with the times: `until 5pm in Berlin`, `ベルリン時間9時から`.
  defp without_place([%Token{value: :to}, %Token{kind: :zone} | rest]) do
    without_place(rest)
  end

  defp without_place([%Token{kind: :zone}, %Token{value: joiner} | rest])
       when joiner in [:of_reversed, "hour"] do
    without_place(rest)
  end

  defp without_place([token | rest]) do
    [token | without_place(rest)]
  end

  defp without_place([]) do
    []
  end

  # `every minute counts` is prose, `every hour 3 times` does not say when in it, and
  # `every 2 hours except Sunday` is no 2 hours.
  defp prose({1, _unit}, [%Token{kind: :number} = count, %Token{} = times | _rest], context) do
    if Lasting.counting?(times.source, context.locale) do
      {:error, {:unexpected, count.source}}
    else
      :error
    end
  end

  defp prose({1, _unit}, _tokens, _context) do
    :error
  end

  defp prose(_every, [%Token{source: source} | _rest], _context) do
    {:error, {:unexpected, source}}
  end

  # `every 90 minutes 4 times`, where `every hour 3 times` may be how often in each.
  defp counted(
         [%Token{kind: :number, value: count}, %Token{} = times | rest],
         {apart, _},
         context
       )
       when apart > 1 and is_integer(count) and count > 0 do
    if Lasting.counting?(times.source, context.locale) do
      {[times: count], rest}
    else
      {[], [Token.new(:number, count, Integer.to_string(count)), times | rest]}
    end
  end

  defp counted(tokens, _every, _context) do
    {[], tokens}
  end

  # `for 3 hours`, which is no length that a day comes round in.
  defp clock_length({[times: _count] = times, tokens}, _context) do
    {times, tokens}
  end

  defp clock_length({[], tokens}, context) do
    {before, rest} = Enum.split_while(tokens, &(not Lasting.ahead?(&1, context.locale)))

    case rest do
      [_for, %Token{kind: :number, value: count}, %Token{kind: :unit, value: unit} | rest]
      when is_integer(count) and count > 0 and is_map_key(@seconds, unit) ->
        {[for: {count, unit}], before ++ rest}

      _no_length ->
        {[], tokens}
    end
  end

  defp several_ends(stated) do
    if Enum.count(stated, fn {name, _value} -> name in [:until, :for, :times] end) > 1 do
      {:error, :no_dates}
    else
      {:ok, stated}
    end
  end

  defp bounds([during: [_one]] = during, _words, rest, _context) do
    nothing_left(during, Enum.reject(rest, &(spoken(&1) in ["の"])))
  end

  defp bounds([at: [time]], words, _rest, context) do
    case words |> Enum.reject(&(&1.kind == :temporal)) |> kind(context) do
      kind when kind in [:from, :pair] -> {:ok, [from: time]}
      kind when kind in [:until, :to, :through] -> {:ok, [until: time]}
      _no_bound -> {:error, :not_a_span}
    end
  end

  defp bounds([], _words, rest, _context) do
    nothing_left([], rest)
  end

  defp bounds(_times, _words, _rest, _context) do
    {:error, :not_a_span}
  end

  defp nothing_left(stated, []) do
    {:ok, stated}
  end

  # `every hour on Monday` has its days left over.
  defp nothing_left(_stated, tokens) do
    if Enum.any?(tokens, &(&1.kind == :temporal)) do
      {:error, :not_a_day}
    else
      :error
    end
  end

  # What the words beside a time say of it, `starting at`, `à partir de`, `bis`.
  defp kind(tokens, context) do
    words = Enum.flat_map(tokens, &String.split(spoken(&1)))
    without_at = Enum.reverse(Enum.drop_while(Enum.reverse(words), &(&1 in @at)))
    phrases = Lexicon.bounds(context.locale).words

    Enum.find_value(phrases, fn {phrase, kind} ->
      if phrase in [words, without_at] do
        kind
      end
    end)
  end

  # ── The moments ──

  @doc false
  # From the moment a line is read at, on the reader's own clock.
  @spec moments({pos_integer(), String.t()}, NaiveDateTime.t(), stated()) ::
          {:ok, [NaiveDateTime.t()]} | {:error, term()}
  def moments({count, unit}, now, stated) do
    step = count * Map.fetch!(@seconds, unit)
    context = %{step: step, now: now, wanted: Keyword.get(stated, :times), unit: unit}

    case stated do
      [{:during, [{from, to}]} | rest] -> each_day(from, to, last(now, rest), context)
      _no_hours -> one_run(stated, context)
    end
  end

  defp one_run(stated, context) do
    start = start(Keyword.get(stated, :from), context)

    finish =
      case Keyword.get(stated, :until) do
        nil -> last(start, stated)
        time -> at(context.now, time)
      end

    enough(start, finish, context)
  end

  defp start(nil, %{now: now, unit: unit}) do
    if unit == "second" do
      NaiveDateTime.truncate(now, :second)
    else
      %{now | second: 0, microsecond: {0, 0}}
    end
  end

  # `from 9am`, of which those that are over are left out.
  defp start(time, %{now: now, step: step}) do
    start = at(now, time)
    behind = NaiveDateTime.diff(now, start)

    if behind > 0 do
      NaiveDateTime.add(start, step * div(behind + step - 1, step))
    else
      start
    end
  end

  # The end of a length is not in it.
  defp last(start, stated) do
    case Keyword.get(stated, :for) do
      nil -> nil
      {count, "quarter"} -> before(start, month: 3 * count)
      {count, unit} -> before(start, [{Map.fetch!(@shifts, unit), count}])
    end
  end

  defp before(start, length) do
    start
    |> NaiveDateTime.shift(length)
    |> NaiveDateTime.add(-1)
  end

  defp enough(start, nil, context) do
    count = context.wanted || @default_count

    {:ok, for(index <- 0..(count - 1), do: NaiveDateTime.add(start, index * context.step))}
  end

  defp enough(start, finish, context) do
    count = div(NaiveDateTime.diff(finish, start), context.step)

    cond do
      NaiveDateTime.after?(start, finish) -> {:error, :no_dates}
      count >= @most_moments -> {:error, :too_many_days}
      true -> enough(start, nil, %{context | wanted: count + 1})
    end
  end

  defp each_day(from, to, finish, context) do
    today = NaiveDateTime.to_date(context.now)

    # Hours that end tomorrow may have begun yesterday.
    moments =
      -1
      |> Stream.iterate(&(&1 + 1))
      |> Stream.flat_map(&within(Date.add(today, &1), from, to, context.step))
      |> Stream.reject(&NaiveDateTime.before?(&1, context.now))

    if is_nil(finish) do
      {:ok, Enum.take(moments, context.wanted || @default_count)}
    else
      moments
      |> Stream.take_while(&(not NaiveDateTime.after?(&1, finish)))
      |> Enum.take(@most_moments + 1)
      |> counted()
    end
  end

  defp counted([]) do
    {:error, :no_dates}
  end

  defp counted(moments) do
    if length(moments) > @most_moments do
      {:error, :too_many_days}
    else
      {:ok, moments}
    end
  end

  defp within(date, from, to, step) do
    {start, finish} = TimesOfDay.hours(date, {from, to})

    start
    |> Stream.iterate(&NaiveDateTime.add(&1, step))
    |> Enum.take_while(&(not NaiveDateTime.after?(&1, finish)))
  end

  defp at(now, time) do
    now
    |> NaiveDateTime.to_date()
    |> TimesOfDay.moment(time)
  end

  defp spoken(%Token{source: source}) do
    source
    |> String.downcase()
    |> String.replace("’", "'")
  end
end
