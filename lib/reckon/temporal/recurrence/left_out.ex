defmodule Reckon.Temporal.Recurrence.LeftOut do
  @moduledoc false

  # The dates a repeat leaves out: `every Monday except June 7 and June 14`, `every
  # day except in August`, `every Friday except Good Friday`, `6月7日を除く毎週月曜日`.
  #
  # A date with no year is left out in every year. Weekdays on their own are
  # `Reckon.Temporal.Recurrence.Excluded`'s, since a rule can say those itself.

  alias Almanac.Weekdays
  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Temporal.Holidays
  alias Reckon.Temporal.Recurrence.{SharedMonth, TimesOfDay}

  # What may stand before a date or a month that is left out.
  @opening ~w(on in the during am den dem der im vom le la les en au el los del de)
  # What a number is a year of, where it is left out: `every June 5 except 2028`.
  @years 1000..2999

  @links ~w(and or und oder et ou y o e , と や)

  @type day ::
          Date.t()
          | {:date, :every, month :: 1..12, day :: 1..31}
          | {:month, :every, 1..12}
          | {:month, year :: integer(), 1..12}
          | {:holiday, :every, Holidays.holiday()}
          | {:weekday, 1..7}
          | {:year, integer()}

  @doc false
  # The line without its exception, and the days that names. A line that leaves out
  # something else is returned as it is.
  @spec split([Token.t()], Locales.tag()) :: {[Token.t()], [day()]}
  def split(tokens, locale) do
    phrases = Lexicon.exceptions(locale)

    Enum.find_value(0..(length(tokens) - 1)//1, {tokens, []}, fn index ->
      {before, rest} = Enum.split(tokens, index)

      case phrase(rest, phrases) do
        {:after, count} -> before |> preceding(locale) |> without(Enum.drop(rest, count))
        {_before, count} -> following(before, Enum.drop(rest, count), locale)
        nil -> nil
      end
    end)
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
    {days, rest} =
      rest
      |> SharedMonth.dates()
      |> taken([], &opening?/1, locale)

    if dated?(days) and not linked?(rest) do
      {before, rest} = out_of_brackets(before, rest)

      {before ++ time_of(days) ++ rest, left_out(days, locale)}
    end
  end

  # `6月7日と6月14日を除く`, whose dates come first.
  defp preceding(before, locale) do
    {days, rest} =
      before
      |> SharedMonth.dates()
      |> Enum.reverse()
      |> taken([], fn _token -> false end, locale)

    if dated?(days) and not linked?(rest) do
      {Enum.reverse(rest), left_out(Enum.reverse(days), locale)}
    end
  end

  defp without({before, days}, [%Token{source: "の"} | rest]) do
    {before ++ rest, days}
  end

  defp without({before, days}, rest) do
    {before ++ rest, days}
  end

  defp without(nil, _rest) do
    nil
  end

  defp dated?(days) do
    Enum.any?(days, &match?([_ | _], day(&1)))
  end

  defp linked?([%Token{} = link | _rest]) do
    spoken(link) in @links and spoken(link) != ","
  end

  defp linked?([]) do
    false
  end

  defp left_out(days, locale) do
    Enum.flat_map(days, fn token ->
      case day(token) do
        [_ | _] = days -> days
        [] -> [{:weekday, weekday(token, locale)}]
      end
    end)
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

  # A run of days, with the words between them.
  defp taken(tokens, found, opening?, locale) do
    case Enum.drop_while(tokens, opening?) do
      [%Token{} = token | rest] ->
        if match?([_ | _], day(token)) or not is_nil(weekday(token, locale)) do
          linked(rest, found ++ [token], opening?, locale)
        else
          {found, tokens}
        end

      [] ->
        {found, tokens}
    end
  end

  defp linked([%Token{} = link | rest] = tokens, found, opening?, locale) do
    if spoken(link) in @links do
      case taken(rest, found, opening?, locale) do
        {^found, _rest} -> {found, tokens}
        more -> more
      end
    else
      {found, tokens}
    end
  end

  defp linked([], found, _opening?, _locale) do
    {found, []}
  end

  defp opening?(%Token{kind: kind} = token) do
    kind != :temporal and spoken(token) in @opening
  end

  # The hour of `except June 7 at 6pm` is that of the repeat.
  defp time_of(days) do
    last = List.last(days)

    case TimesOfDay.apart(last) do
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
  @spec left_out?(Date.t(), [day()]) :: boolean()
  def left_out?(date, days) do
    Enum.any?(days, &on?(date, &1))
  end

  defp on?(date, %Date{} = day) do
    Date.compare(date, day) == :eq
  end

  defp on?(date, {:date, :every, month, day}) do
    date.month == month and date.day == day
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

  defp on?(date, {:holiday, :every, holiday}) do
    match?({:ok, ^date}, Holidays.day(holiday, date.year, date))
  end

  defp spoken(%Token{source: source}) do
    source
    |> String.downcase()
    |> String.replace("’", "'")
  end
end
