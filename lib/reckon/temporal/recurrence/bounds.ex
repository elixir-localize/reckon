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

  alias Almanac.Months
  alias Reckon.{Lexicon, Locales, Temporal, Token}
  alias Reckon.Temporal.Recurrence.WeekdayList
  alias Reckon.Temporal.Week

  @starts [:from, :after, :pair]
  @ends [:until, :before, :through, :to, :by]

  # What puts one weekday beside a date.
  @beside [:from, :after, :before, :by]
  @dashes ["-", "–", "—", "~", "〜", "～"]

  # A leap day is eight years from the next one at the most.
  @years_ahead 8

  @type t :: %{start: Date.t() | nil, finish: Date.t() | nil}

  @doc false
  # The line with its bounds blanked out, so that every other token keeps its
  # place, and the first and last days they allow.
  @spec split([Token.t()], Locales.locale(), Date.t()) ::
          {:ok, [Token.t()], t()} | {:error, term()}
  def split(tokens, locale, reference) do
    {start, finish} =
      tokens
      |> find(0, nil, Lexicon.bounds(locale), locale)
      |> chosen()
      |> within(tokens)

    with {:ok, dates} <- dates(start, finish, reference) do
      {:ok, blank(tokens, Enum.reject([start, finish], &is_nil/1)), dates}
    end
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

  defp relative?(_token) do
    false
  end

  @doc false
  # Whether the line has a weekday with a word for `before` or `after` beside
  # it, whatever comes after that.
  @spec beside?([Token.t()], Locales.locale()) :: boolean()
  def beside?(tokens, locale) do
    phrases = Lexicon.bounds(locale)

    0..(length(tokens) - 1)//1
    |> Enum.any?(fn index ->
      {kind, _taken} = phrase(Enum.drop(tokens, index), false, phrases) || {nil, 0}

      kind in @beside and (phrases.side == :after or weekday_token?(preceding(tokens, index)))
    end)
  end

  @doc false
  # The line without the date and the word beside it, which side of the date
  # the line asks about, and the first day on that side.
  @spec beside([Token.t()], Locales.locale(), Date.t()) ::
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

  defp weekday_token?(%Token{kind: :temporal, value: %{day_of_week: _weekday}}) do
    true
  end

  defp weekday_token?(_token) do
    false
  end

  @doc false
  # The first and last days of the month, quarter, year or day the tokens open
  # with, and how many tokens name it.
  @spec period([Token.t()], Locales.locale(), Date.t()) ::
          {:ok, {Date.t(), Date.t()}, pos_integer()} | :error
  def period(tokens, locale, reference) do
    case target(tokens, locale) do
      {{:weekday, _weekday}, _length} -> :error
      {target, length} -> period_of(target, length, reference)
      nil -> :error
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

    case phrase(rest, starting?(previous), phrases) do
      {kind, taken} ->
        {skipped, rest} = skip(Enum.drop(rest, taken), phrases.skip)

        rest
        |> target(locale)
        |> bound(kind, index, taken + skipped, preceding(tokens, index), locale)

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
        |> phrase(starting?(previous), phrases)
        |> bound_after(target, index, length)

      nil ->
        nil
    end
  end

  defp bound(nil, _kind, _index, _taken, _preceding, _locale) do
    nil
  end

  defp bound({target, length}, kind, index, taken, preceding, locale) do
    if allowed?(kind, target, preceding, locale) do
      {kind, target, index..(index + taken + length - 1)}
    end
  end

  defp bound_after({kind, taken}, target, index, length) do
    {kind, target, index..(index + length + taken - 1)}
  end

  defp bound_after(nil, _target, _index, _length) do
    nil
  end

  defp starting?({kind, _target, _range}) do
    kind in @starts
  end

  defp starting?(nil) do
    false
  end

  # The longest phrase the tokens open with. `to` and a dash end only what has
  # begun, and come first there: `bis` is `until` by itself.
  defp phrase([%Token{source: dash} | _rest], true, _phrases) when dash in @dashes do
    {:to, 1}
  end

  defp phrase(tokens, begun?, %{words: words}) do
    Enum.find_value(words, fn {phrase, kind} ->
      taken = Enum.take(tokens, length(phrase))

      if Enum.map(taken, &word/1) == phrase and (kind != :to or begun?) do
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

  # What a bound names, and how many tokens it takes.
  defp target([%Token{kind: :temporal, value: {:deictic, moment}} | _rest], _locale) do
    {{:deictic, moment}, 1}
  end

  defp target([%Token{kind: :temporal, value: {:week, _, _} = week} | _rest], _locale) do
    {week, 1}
  end

  defp target([%Token{kind: :temporal, value: %{hour: _hour}} | _rest], _locale) do
    nil
  end

  defp target([%Token{kind: :temporal, value: %{month: _month} = fields} | _rest], _locale) do
    {Map.delete(fields, :day_of_week), 1}
  end

  defp target([%Token{kind: :temporal, value: %{day_of_week: weekday}} | _rest], _locale) do
    {{:weekday, weekday}, 1}
  end

  defp target([%Token{kind: :temporal, value: %{year: year}} | _rest], _locale) do
    {{:year, year}, 1}
  end

  # The date scanner leaves a Japanese month in two pieces, `6` and `月`.
  defp target([%Token{kind: :number, value: number} = first, second | _rest], locale)
       when is_integer(number) and number in 1..12 do
    case Months.resolve(word(first) <> word(second), locale) do
      {:ok, month} -> {%{calendar: Calendar.ISO, month: month}, 2}
      :error -> nil
    end
  end

  defp target([%Token{kind: :number, value: year} | _rest], _locale)
       when is_integer(year) and year in 1901..9999 do
    {{:year, year}, 1}
  end

  defp target(_tokens, _locale) do
    nil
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
        %{token | kind: :word, value: "", source: ""}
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
       when elem(target, 0) in [:deictic, :week] do
    reference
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
    not is_map_key(fields, :year) and not is_map_key(fields, :relative)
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
      |> days(nil)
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

  defp days(%{month: _month} = fields, reference) do
    with {:ok, first} <- day(Map.put(fields, :day, 1), reference) do
      {:ok, {first, Date.end_of_month(first)}}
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

  defp day(target, reference) do
    with {:ok, tempo} <- Temporal.resolve(target, resolving(reference)) do
      Tempo.to_date(tempo)
    end
  end

  defp resolving(nil) do
    []
  end

  defp resolving(reference) do
    [reference_date: reference]
  end
end
