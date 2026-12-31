defmodule Reckon.Temporal.Recurrence.Bounds do
  @moduledoc false

  # When a recurrence begins and ends: `every Monday until June`, `jeden Montag
  # von März bis Juni`, `every 2 weeks from June 1`, `6月まで毎週月曜日`.
  #
  # The words are `Reckon.Lexicon.bounds/1`. A bound is taken out of the line
  # before anything else is read in it, since a month that a line runs up to is
  # not the month it keeps to.
  #
  # `until June` stops before June begins, and `until June 15` has the 15th in
  # it. An end after a beginning, `from March to June`, has all of June in it,
  # as `through June` and `6月まで` do.
  #
  # A weekday is an end only where it is not one of a span of them: `every day
  # until Friday`, and not `every Monday to Friday`.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.{Months, Weekdays}
  alias Reckon.{Language, Lexicon, Locales, Temporal, Token, Tokenizer}
  alias Reckon.Temporal.Recurrence.WeekdayList
  alias Reckon.Temporal.Week

  @starts [:from, :after, :pair]
  @ends [:until, :before, :through, :to, :by]

  # What puts one weekday beside a date.
  @beside [:from, :after, :before, :by]
  @links Language.words(:bounds_links)
  @between Language.words(:link_between)
  @dashes ["-", "–", "—", "~", "〜", "～"]

  # A leap day is eight years from the next one at the most.
  @years_ahead 8

  # `the first Monday of the second quarter of 2027`
  @longest_day 9

  # What `every day of the first week of March` keeps to.
  @parts [:week_of, :week_with, :weekend_of, :weekend]

  @type t :: %{start: Date.t() | nil, finish: Date.t() | nil}

  @doc false
  # The line with its bounds blanked out, so that every other token keeps its
  # place, and the first and last days they allow.
  @spec split([Token.t()], Locales.tag(), Date.t()) ::
          {:ok, [Token.t()], t()} | {:error, term()}
  def split(tokens, locale, reference) do
    {start, finish} =
      tokens
      |> find(0, nil, Lexicon.bounds(locale), locale)
      |> chosen()
      |> within(tokens)

    rest = blank(tokens, Enum.reject([start, finish], &is_nil/1))

    with :ok <- all_read(rest, locale),
         {:ok, dates} <- dates(start, finish, reference) do
      {:ok, rest, dates}
    end
  end

  # What a word for a bound is said of has to have been read as one. A date left
  # behind would be taken for a part of the repeat: `every Monday until the first
  # Monday after June 2` is not the first of each month.
  defp all_read(tokens, locale) do
    phrases = Lexicon.bounds(locale)

    unread? =
      Enum.any?(0..(length(tokens) - 1)//1, fn index ->
        {kind, taken} = phrase(Enum.drop(tokens, index), false, phrases) || {nil, 0}

        kind in [:from, :after, :before, :until, :through] and
          not month_list?(kind, tokens, index, taken) and
          day_beside?(tokens, index, taken, phrases, locale)
      end)

    if unread? do
      {:error, :not_a_day}
    else
      :ok
    end
  end

  # `im Juni bis August`
  defp month_list?(kind, tokens, index, taken) do
    kind == :until and
      Enum.all?([preceding(tokens, index), Enum.at(tokens, index + taken)], &month?/1)
  end

  defp month?(%Token{kind: :temporal, value: %{month: _month} = fields}) do
    not is_map_key(fields, :day)
  end

  defp month?(_token) do
    false
  end

  defp day_beside?(tokens, index, taken, %{side: :before} = phrases, locale) do
    {_skipped, rest} = skip(Enum.drop(tokens, index + taken), phrases.skip)

    # The 13th of `until the big 13th` is no day of the repeat either.
    case rest do
      [%Token{kind: :word}, %Token{kind: :ordinal} | _] -> true
      [token | _] -> day_said?(token, locale)
      [] -> false
    end
  end

  defp day_beside?(tokens, index, _taken, _after, _locale) do
    tokens
    |> Enum.take(index)
    |> Enum.reverse()
    |> Enum.drop_while(&(&1.said in [:of, :at, :until]))
    |> List.first()
    |> date_said?()
  end

  defp day_said?(%Token{kind: :ordinal}, _locale) do
    true
  end

  defp day_said?(%Token{kind: :temporal} = token, _locale) do
    date_said?(token)
  end

  defp day_said?(%Token{source: source}, locale) do
    match?({:ok, _position}, Lexicon.ordinal(String.downcase(source), locale))
  end

  # A time of day is a part of the repeat, and so is a weekday in a list of them.
  defp date_said?(%Token{kind: :temporal, value: %{} = fields}) do
    not is_map_key(fields, :hour) and
      Enum.any?([:year, :month, :day, :quarter, :half], &is_map_key(fields, &1))
  end

  defp date_said?(%Token{kind: :temporal}) do
    true
  end

  defp date_said?(_token) do
    false
  end

  # `every Monday this month` and `first Monday of next month` begin and end
  # with the month.
  defp within({nil, nil}, tokens) do
    index = Enum.find_index(tokens, &relative?/1)

    if is_nil(index) do
      {nil, nil}
    else
      %Token{value: period} = Enum.at(tokens, index)

      {{:from, period, index..index}, {:through, period, index..index}}
    end
  end

  defp within(bounds, _tokens) do
    bounds
  end

  defp relative?(%Token{kind: :temporal, value: {:week, _offset, _first_day}}) do
    true
  end

  defp relative?(%Token{kind: :temporal, value: {:deictic, {_period, _offset}}}) do
    true
  end

  # `last January`, where `last Friday` is one of each month.
  defp relative?(%Token{kind: :temporal, value: %{} = fields}) do
    is_map_key(fields, :quarter) or is_map_key(fields, :half) or near_month?(fields)
  end

  defp relative?(%Token{kind: :temporal, value: value}) do
    elem(value, 0) in @parts
  end

  defp relative?(_token) do
    false
  end

  defp near_month?(fields) do
    is_map_key(fields, :month) and is_map_key(fields, :relative) and
      not is_map_key(fields, :day) and not is_map_key(fields, :day_of_week)
  end

  @doc false
  # Whether the line has a weekday with a word for `before` or `after` beside
  # it, whatever comes after that.
  @spec beside?([Token.t()], Locales.tag()) :: boolean()
  def beside?(tokens, locale) do
    phrases = Lexicon.bounds(locale)

    0..(length(tokens) - 1)//1
    |> Enum.any?(fn index ->
      {kind, _taken} = phrase(Enum.drop(tokens, index), false, phrases) || {nil, 0}

      before = preceding(tokens, index)

      # The `から` of `第1月曜日の9時から17時まで` is of the hours.
      kind in @beside and
        if phrases.side == :after do
          not hour_token?(before)
        else
          weekday_token?(before)
        end
    end)
  end

  @doc false
  # The line without the date and the word beside it, which side of the date
  # the line asks about, and the first day on that side.
  @spec beside([Token.t()], Locales.tag(), Date.t()) ::
          {:ok, [Token.t()], :before | :after, Date.t()} | :error | {:error, term()}
  def beside(tokens, locale, reference) do
    tokens
    |> find(0, nil, Lexicon.bounds(locale), locale)
    |> Enum.filter(fn {kind, _target, _range} -> kind in @beside end)
    |> beside_date(tokens, reference)
  end

  defp beside_date([{kind, _target, _range} = bound], tokens, reference) when kind in @starts do
    with {:ok, date} <- start_date(bound, reference) do
      {:ok, blank(tokens, [bound]), :after, date}
    end
  end

  defp beside_date([bound], tokens, reference) do
    with {:ok, date} <- finish_date(bound, reference) do
      {:ok, blank(tokens, [bound]), :before, date}
    end
  end

  defp beside_date(_none_or_several, _tokens, _reference) do
    :error
  end

  @doc false
  # How many tokens the word takes that the tokens open with, where it begins or
  # ends a repeat.
  @spec opening([Token.t()], Locales.tag()) :: {:ok, pos_integer()} | :error
  def opening(tokens, locale) do
    case phrase(tokens, true, Lexicon.bounds(locale)) do
      {_kind, taken} -> {:ok, taken}
      nil -> :error
    end
  end

  @doc false
  # Which side of a day the tokens open by counting to, as `after June 5` and
  # `from now` do, and how many come before the day.
  @spec side([Token.t()], Locales.tag()) :: {:ok, 1 | -1, pos_integer()} | :error
  def side(tokens, locale) do
    phrases = Lexicon.bounds(locale)

    case phrase(tokens, false, phrases) do
      {kind, taken} when kind in [:after, :from, :before] ->
        {skipped, _day} = skip(Enum.drop(tokens, taken), phrases.skip)

        {:ok, sign(kind), taken + skipped}

      _no_side ->
        :error
    end
  end

  defp sign(:before) do
    -1
  end

  defp sign(_after) do
    1
  end

  defp hour_token?(%Token{kind: :temporal, value: %{hour: _hour}}) do
    true
  end

  defp hour_token?(_token) do
    false
  end

  defp weekday_token?(%Token{kind: :temporal, value: %{day_of_week: _weekday}}) do
    true
  end

  defp weekday_token?(_token) do
    false
  end

  @doc false
  # The first and last days of the month, quarter, year or day the tokens open
  # with, and how many tokens name it.
  @spec period([Token.t()], Locales.tag(), Date.t()) ::
          {:ok, {Date.t(), Date.t()}, pos_integer()} | :error
  def period(tokens, locale, reference) do
    case target(tokens, locale) do
      {{:weekday, _weekday}, _length} -> :error
      {target, length} -> period_of(target, length, reference)
      nil -> :error
    end
  end

  @doc false
  # The same, where a month with no year is the nearest one, as it is on a line
  # of its own.
  @spec nearest([Token.t()], Locales.tag(), Date.t()) ::
          {:ok, {Date.t(), Date.t()}, pos_integer()} | :error
  def nearest(tokens, locale, reference) do
    tokens
    |> in_year(reference)
    |> period(locale, reference)
  end

  @doc false
  # `period/3` of a moment that has been read already, in the fields that
  # `Reckon.Temporal.resolve/2` takes.
  @spec days_of(term(), Date.t()) :: {:ok, {Date.t(), Date.t()}} | :error
  def days_of(value, reference) do
    case target_of(value) do
      nil -> :error
      {:weekday, _weekday} -> :error
      target -> only_days(period_of(target, 1, reference))
    end
  end

  defp only_days({:ok, days, _length}) do
    {:ok, days}
  end

  defp only_days(:error) do
    :error
  end

  @doc false
  # `nearest/3` of the same.
  @spec nearest_of(term(), Date.t()) :: {:ok, {Date.t(), Date.t()}} | :error
  def nearest_of(value, today) do
    value
    |> near(today)
    |> days_of(today)
  end

  defp in_year([%Token{kind: :temporal, value: value} = token | rest], today) do
    [%{token | value: near(value, today)} | rest]
  end

  defp in_year(tokens, _today) do
    tokens
  end

  defp near(%{month: month} = fields, today)
       when not is_map_key(fields, :year) and not is_map_key(fields, :relative) do
    # A month is as near as its middle.
    day = max(Map.get(fields, :day, 15), 1)

    year =
      Enum.min_by((today.year - 1)..(today.year + 1), &distance(&1, month, day, today))

    Map.put(fields, :year, year)
  end

  defp near(value, _today) do
    value
  end

  defp distance(year, month, day, today) do
    case Date.new(year, month, day) do
      {:ok, date} -> abs(Date.diff(date, today))
      {:error, _reason} -> :infinity
    end
  end

  defp period_of(target, length, reference) do
    days =
      if yearless?(target) do
        first_year(target, reference, &not_over?(&1, reference))
      else
        days(target, reference)
      end

    case days do
      {:ok, days} -> {:ok, days, length}
      {:error, _reason} -> :error
    end
  end

  # Every bound in the line, each with the tokens it takes. `previous` is the
  # one that ends where the next might begin.
  defp find(tokens, index, previous, phrases, locale) do
    if index >= length(tokens) do
      []
    else
      case at(tokens, index, previous, phrases, locale) do
        {_kind, _target, range} = bound ->
          [bound | find(tokens, range.last + 1, bound, phrases, locale)]

        nil ->
          find(tokens, index + 1, nil, phrases, locale)
      end
    end
  end

  defp at(tokens, index, previous, %{side: :before} = phrases, locale) do
    rest = Enum.drop(tokens, index)

    case phrase(rest, begun(previous, tokens), phrases) do
      {kind, taken} ->
        {skipped, rest} = skip(Enum.drop(rest, taken), phrases.skip)

        rest
        |> target(locale)
        |> bound(kind, index, taken + skipped, {tokens, phrases}, locale)

      nil ->
        nil
    end
  end

  # Japanese writes the word after the date.
  defp at(tokens, index, previous, %{side: :after} = phrases, locale) do
    rest = Enum.drop(tokens, index)

    case target(rest, locale) do
      {target, length} ->
        rest
        |> Enum.drop(length)
        |> phrase(begun(previous, tokens), phrases)
        |> bound_after(target, index, length, {tokens, locale})

      nil ->
        nil
    end
  end

  defp bound(nil, _kind, _index, _taken, _line, _locale) do
    nil
  end

  defp bound({target, length}, kind, index, taken, {tokens, phrases}, locale) do
    last = index + taken + length - 1

    if allowed?(kind, target, preceding(tokens, index), locale) or
         begins?(kind, target, Enum.drop(tokens, last + 1), {tokens, phrases}, locale) do
      {kind, target, index..last}
    end
  end

  defp bound_after({kind, taken}, target, index, length, {tokens, locale}) do
    last = index + length + taken - 1

    if not length?(kind, target) and
         (not weekday_target?(target) or
            (daily?(tokens) and not listed?(kind, tokens, index, last, locale))) do
      {kind, target, index..last}
    end
  end

  defp bound_after(nil, _target, _index, _length, _line) do
    nil
  end

  # `金曜日の3日後` is three days after it, and not after the third.
  defp length?(kind, target) do
    kind in [:after, :before] and match?(%{day: _day}, target) and
      not is_map_key(target, :month)
  end

  # `every day from Monday`, where `every 2 weeks from Monday` is on Mondays and
  # `every day from Monday to Friday` is on five days of each week.
  defp begins?(kind, target, rest, {tokens, phrases}, locale) do
    kind in [:from, :after] and weekday_target?(target) and daily?(tokens) and
      not to_weekday?(rest, phrases, locale)
  end

  defp to_weekday?(rest, phrases, locale) do
    case phrase(rest, true, phrases) do
      {_kind, taken} ->
        {_skipped, rest} = skip(Enum.drop(rest, taken), phrases.skip)

        weekday?(List.first(rest), locale)

      nil ->
        false
    end
  end

  # `月曜日から金曜日まで`
  defp listed?(:from, tokens, _index, last, locale) do
    weekday?(Enum.at(tokens, last + 1), locale)
  end

  defp listed?(_ends, tokens, index, _last, _locale) do
    before = Enum.at(tokens, index - 1)

    index > 0 and (before.said == :from or before.source in @dashes)
  end

  defp weekday_target?(target) do
    match?({:weekday, _weekday}, target)
  end

  defp daily?(tokens) do
    Enum.any?(tokens, &((&1.kind == :unit and &1.value == "day") or &1.said == :every_day))
  end

  # What a bound begins, for the word that ends it.
  defp begun({kind, _target, range}, tokens) when kind in @starts do
    if word(Enum.at(tokens, range.first)) in @between do
      :between
    else
      true
    end
  end

  defp begun(_no_beginning, _tokens) do
    false
  end

  # The longest phrase the tokens open with. `to` and a dash end only what has
  # begun, and come first there: `bis` is `until` by itself.
  defp phrase([%Token{source: dash} | _rest], begun, _phrases)
       when begun != false and dash in @dashes do
    {:to, 1}
  end

  # `between June 1 and December 25`
  defp phrase(
         [%Token{kind: :keyword, value: joining, source: source} | _rest],
         :between,
         _phrases
       )
       when joining in [:to, :intersect] and source in @links do
    {:to, 1}
  end

  # `les lundis de juin et août` is in two months, and not from one to the other.
  defp phrase([%Token{kind: :keyword, source: source} | _rest], true, _phrases)
       when source in @links do
    nil
  end

  defp phrase(tokens, begun?, %{words: words}) do
    Enum.find_value(words, fn {phrase, kind} ->
      taken = Enum.take(tokens, length(phrase))

      if Enum.map(taken, &word/1) == phrase and (kind != :to or begun? != false) do
        {kind, length(phrase)}
      end
    end)
  end

  defp word(%Token{source: source}) do
    source
    |> String.trim()
    |> String.downcase()
    |> String.replace("’", "'")
  end

  defp skip(tokens, words) do
    {skipped, rest} = Enum.split_while(tokens, &(word(&1) in words))

    {length(skipped), rest}
  end

  defp preceding(_tokens, 0) do
    nil
  end

  defp preceding(tokens, index) do
    Enum.at(tokens, index - 1)
  end

  # What a bound names, and how many tokens it takes. A day in several words,
  # `the first Friday of 2027` or `Monday of next week`, is read as it is on any
  # other line.
  defp target(tokens, locale) do
    several =
      Enum.find_value(@longest_day..2//-1, fn count ->
        day = tokens |> Enum.take(count) |> Tokenizer.one_day(locale)

        if length(tokens) >= count and not is_nil(day) do
          named([day], locale)
          |> covering(count)
        end
      end)

    several || named(tokens, locale)
  end

  defp covering({target, 1}, count) do
    {target, count}
  end

  defp covering(nil, _count) do
    nil
  end

  defp named([%Token{kind: :temporal, value: value} | _rest], _locale) do
    value
    |> target_of()
    |> covering()
  end

  defp named([%Token{kind: :ordinal, value: day} | rest], _locale) when day in 1..31 do
    if day_ends?(rest) do
      {%{calendar: Calendar.ISO, day: day}, 1}
    end
  end

  defp named([%Token{kind: :number, value: day}, %Token{said: :day} | _rest], _locale)
       when day in 1..31 do
    {%{calendar: Calendar.ISO, day: day}, 2}
  end

  defp named([%Token{kind: :unit, value: "day"}, %Token{kind: :number} = day | rest], locale) do
    [day | rest]
    |> day_number(Locales.language(locale))
    |> covering(2)
  end

  defp named([%Token{kind: :word, source: source} | _rest], locale) do
    if trait?(Locales.language(locale), :unspaced) do
      case Weekdays.resolve(source, locale) do
        {:ok, weekday} -> {{:weekday, weekday}, 1}
        :error -> nil
      end
    end
  end

  # The date scanner leaves a Japanese month in two pieces, `6` and `月`.
  defp named([%Token{kind: :number, value: number} = first, second | _rest], locale)
       when is_integer(number) and number in 1..12 do
    case Months.resolve(word(first) <> word(second), locale) do
      {:ok, month} -> {%{calendar: Calendar.ISO, month: month}, 2}
      :error -> nil
    end
  end

  defp named([%Token{kind: :number, value: year} | _rest], _locale)
       when is_integer(year) and year in 1901..9999 do
    {{:year, year}, 1}
  end

  defp named([%Token{kind: :number} | _rest] = tokens, locale) do
    day_number(tokens, Locales.language(locale))
  end

  defp named(_tokens, _locale) do
    nil
  end

  # `hasta el 15` and `jusqu'au 15`, where `until 15` is no date in English.
  defp day_number([%Token{value: day} | rest], language)
       when day in 1..31 and trait?(language, :bare_day_numbers) do
    if day_ends?(rest) do
      {%{calendar: Calendar.ISO, day: day}, 1}
    end
  end

  defp day_number(_tokens, _language) do
    nil
  end

  defp covering(nil) do
    nil
  end

  defp covering(target) do
    {target, 1}
  end

  # What a moment is for a bound, and `nil` where it is none.
  defp target_of({:deictic, _moment} = day) do
    day
  end

  defp target_of({:week, _offset, _first} = week) do
    week
  end

  # `until the end of the month`
  defp target_of({:period_day, _period, _position} = day) do
    day
  end

  # `the first weekend of June`
  defp target_of(part) when is_tuple(part) do
    if elem(part, 0) in @parts do
      part
    end
  end

  defp target_of(%{hour: _hour}) do
    nil
  end

  # `Friday, June 5`, which has to be one, and `Friday the 13th`
  defp target_of(%{day_of_week: _, day: _} = fields) do
    fields
  end

  defp target_of(%{month: _month} = fields) do
    Map.delete(fields, :day_of_week)
  end

  # `last Friday`
  defp target_of(%{relative: side, day_of_week: _weekday} = fields) when side in [:last, :next] do
    fields
  end

  defp target_of(%{day_of_week: weekday}) do
    {:weekday, weekday}
  end

  # `the first half of 2027`, and `Q2`.
  defp target_of(fields) when is_map_key(fields, :quarter) or is_map_key(fields, :half) do
    fields
  end

  defp target_of(%{year: year}) do
    {:year, year}
  end

  # `until the 15th`, `hasta el 15`, `15日まで`
  defp target_of(%{day: _day} = fields) do
    fields
  end

  defp target_of(_value) do
    nil
  end

  # `the 15th` is a day where nothing it could count comes after it.
  defp day_ends?([%Token{kind: kind, value: value} | _rest]) do
    kind == :operator or (kind == :keyword and value != :of)
  end

  defp day_ends?([]) do
    true
  end

  defp allowed?(kind, {:weekday, _weekday}, preceding, locale) do
    kind in [:until, :before] and not weekday?(preceding, locale)
  end

  # `im Juni bis August` names the months between.
  defp allowed?(:until, %{month: _month} = target, preceding, _locale)
       when not is_map_key(target, :day) do
    not match?(%Token{kind: :temporal, value: %{month: _named}}, preceding) or
      is_map_key(preceding.value, :day)
  end

  defp allowed?(_kind, _target, _preceding, _locale) do
    true
  end

  defp weekday?(nil, _locale) do
    false
  end

  defp weekday?(%Token{} = token, locale) do
    WeekdayList.weekday?(word(token), locale)
  end

  # `de` and `von` begin something only where an end comes straight after, as
  # `chaque lundi de juin` is the Mondays in June.
  defp chosen(bounds) do
    begins =
      Enum.find(bounds, fn {kind, _target, range} ->
        kind in @starts and (kind != :pair or ended?(bounds, range.last + 1))
      end)

    {begins, Enum.find(bounds, fn {kind, _target, _range} -> kind in @ends end)}
  end

  defp ended?(bounds, index) do
    Enum.any?(bounds, fn {kind, _target, range} -> kind in @ends and range.first == index end)
  end

  defp blank(tokens, bounds) do
    tokens
    |> Enum.with_index()
    |> Enum.map(fn {token, index} ->
      if taken?(bounds, index) do
        %{token | kind: :word, value: "", source: "", said: nil}
      else
        token
      end
    end)
  end

  defp taken?(bounds, index) do
    Enum.any?(bounds, fn {_kind, _target, range} -> index in range end)
  end

  # A bound without a year is in the first year that makes sense of it. An end
  # comes after its beginning, and a beginning is not over: `from June` in
  # December is next June.
  defp dates(nil, nil, _reference) do
    {:ok, %{start: nil, finish: nil}}
  end

  defp dates(start, nil, reference) do
    with {:ok, date} <- start_date(start, reference) do
      {:ok, %{start: date, finish: nil}}
    end
  end

  defp dates(nil, finish, reference) do
    with {:ok, date} <- finish_date(finish, reference) do
      if Date.before?(date, reference) do
        {:error, {:interval, :past}}
      else
        {:ok, %{start: nil, finish: date}}
      end
    end
  end

  # `every month from the 1st to the 5th` is five days of each month, which no
  # first and last day of a repeat say.
  defp dates({_from, %{day: _first} = start, _}, {_to, %{day: _last} = finish, _}, _reference)
       when not is_map_key(start, :month) and not is_map_key(finish, :month) do
    {:error, :not_a_day}
  end

  defp dates({_kind, target, _range} = start, finish, reference) do
    if yearless?(target) and not yearless?(elem(finish, 1)) do
      with {:ok, finish} <- finish_date(finish, reference),
           {:ok, start} <- start_before(start, finish) do
        {:ok, %{start: start, finish: finish}}
      end
    else
      with {:ok, start} <- start_date(start, reference),
           {:ok, finish} <- finish_date(finish, counted_from(finish, start, reference)) do
        in_order(start, finish)
      end
    end
  end

  # `next year` is counted from today, wherever the repeat begins.
  defp counted_from({_kind, target, _range}, _start, reference)
       when elem(target, 0) in [:deictic, :week, :weekend] do
    reference
  end

  defp counted_from(
         {_kind, {:period_day, {{:week, _first}, _offset}, _day}, _range},
         _start,
         today
       ) do
    today
  end

  defp counted_from({_kind, %{relative: _side}, _range}, _start, reference) do
    reference
  end

  # `the first week of next month`
  defp counted_from({_kind, {_part, {_period, _offset}, _position, _days}, _range}, _start, today) do
    today
  end

  defp counted_from(_finish, start, _reference) do
    start
  end

  defp in_order(start, finish) do
    if Date.before?(finish, start) do
      {:error, {:interval, :order}}
    else
      {:ok, %{start: start, finish: finish}}
    end
  end

  defp yearless?(%{} = fields) do
    not is_map_key(fields, :year) and not is_map_key(fields, :relative) and
      (is_map_key(fields, :month) or not is_map_key(fields, :day))
  end

  defp yearless?(_target) do
    false
  end

  defp start_date({kind, target, _range}, reference) do
    if yearless?(target) do
      with {:ok, days} <- first_year(target, reference, &not_over?(&1, reference)) do
        {:ok, Enum.max([begins(kind, days), reference], Date)}
      end
    else
      with {:ok, days} <- days(target, reference) do
        {:ok, begins(kind, days)}
      end
    end
  end

  # `from June until July 1, 2027` begins in the June before that July.
  defp start_before({kind, target, _range}, finish) do
    years = finish.year..(finish.year - @years_ahead)//-1

    with {:ok, days} <-
           year_where(target, years, &(not Date.after?(begins(kind, &1), finish))) do
      {:ok, begins(kind, days)}
    end
  end

  defp finish_date({kind, target, _range}, start) do
    if yearless?(target) do
      with {:ok, days} <-
             first_year(target, start, &(not Date.before?(ends(kind, &1), start))) do
        {:ok, ends(kind, days)}
      end
    else
      with {:ok, days} <- days(target, start) do
        {:ok, ends(kind, days)}
      end
    end
  end

  defp not_over?({_first, last}, reference) do
    not Date.before?(last, reference)
  end

  defp begins(:after, {_first, last}) do
    Date.add(last, 1)
  end

  defp begins(_from, {first, _last}) do
    first
  end

  defp ends(:until, {day, day}) do
    day
  end

  defp ends(kind, {first, _last}) when kind in [:until, :before] do
    Date.add(first, -1)
  end

  defp ends(_through, {_first, last}) do
    last
  end

  defp first_year(fields, reference, suits?) do
    year_where(fields, reference.year..(reference.year + @years_ahead), suits?)
  end

  defp year_where(fields, years, suits?) do
    Enum.find_value(years, {:error, :no_expression}, fn year ->
      fields
      |> Map.put(:year, year)
      |> days(Date.new!(year, 1, 1))
      |> suited(suits?)
    end)
  end

  defp suited({:ok, days}, suits?) do
    if suits?.(days) do
      {:ok, days}
    end
  end

  # A year without a February 29.
  defp suited({:error, _reason}, _suits?) do
    nil
  end

  # The first and last days of what a bound names.
  defp days({:year, year}, _reference) do
    with {:ok, first} <- Date.new(year, 1, 1),
         {:ok, last} <- Date.new(year, 12, 31) do
      {:ok, {first, last}}
    end
  end

  defp days({:weekday, weekday}, reference) do
    day = Date.add(reference, Integer.mod(weekday - Date.day_of_week(reference), 7))

    {:ok, {day, day}}
  end

  defp days({:deictic, {_period, offset} = period}, reference) when is_integer(offset) do
    with {:ok, first} <- day({:period_day, period, 1}, reference),
         {:ok, last} <- day({:period_day, period, -1}, reference) do
      {:ok, {first, last}}
    end
  end

  defp days({:week, offset, first_day}, reference) do
    week = Week.new(reference, offset, first_day)

    {:ok, {week.first, Week.last(week)}}
  end

  defp days({:deictic, :now}, reference) do
    {:ok, {reference, reference}}
  end

  defp days(%{day: _day} = fields, reference) do
    one_day(fields, reference)
  end

  defp days(%{month: _month, relative: _side} = fields, reference) do
    with {:ok, first} <- day({:period_day, fields, 1}, reference),
         {:ok, last} <- day({:period_day, fields, -1}, reference) do
      {:ok, {first, last}}
    end
  end

  defp days(%{month: _month} = fields, reference) do
    with {:ok, first} <- day(Map.put(fields, :day, 1), reference) do
      {:ok, {first, Date.end_of_month(first)}}
    end
  end

  defp days(fields, reference)
       when is_map_key(fields, :quarter) or is_map_key(fields, :half) do
    with {:ok, first} <- day({:period_day, fields, 1}, reference),
         {:ok, last} <- day({:period_day, fields, -1}, reference) do
      {:ok, {first, last}}
    end
  end

  defp days(part, reference) when elem(part, 0) in @parts do
    with {:ok, first} <- day({:period_day, part, 1}, reference),
         {:ok, last} <- day({:period_day, part, -1}, reference) do
      {:ok, {first, last}}
    end
  end

  defp days(target, reference) do
    one_day(target, reference)
  end

  defp one_day(target, reference) do
    with {:ok, day} <- day(target, reference) do
      {:ok, {day, day}}
    end
  end

  # A repeat has no days on another clock than its own.
  defp day(%{time_zone: _zone}, _reference) do
    {:error, :not_a_day}
  end

  defp day({:at, _day, %{time_zone: _zone}}, _reference) do
    {:error, :not_a_day}
  end

  defp day(target, reference) do
    with {:ok, tempo} <- Temporal.resolve(target, reference_date: reference) do
      Tempo.to_date(tempo)
    end
  end
end
