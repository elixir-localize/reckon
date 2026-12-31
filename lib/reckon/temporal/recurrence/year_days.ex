defmodule Reckon.Temporal.Recurrence.YearDays do
  @moduledoc false

  # Several days of the year in one repeat, `every June 5 and July 10`, `every year on
  # Christmas and Easter`, and the days from one to another in each: `every June 5 to
  # July 10`, `毎年6月5日から7月10日まで`.
  #
  # Of several, each has a line of its own with the others taken out of it, so that it
  # is read as one alone is. A stretch is the line of its first day, and the last day.

  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.{Kinds, SharedMonth, TimesOfDay}

  @links Language.words(:year_days_links) ++ ~w(& , 、)
  @to Language.words(:span_to) ++ ~w(- – — ~ 〜 ～)
  @between Language.words(:link_between)
  @month_mark Language.words(:year_days_month_mark)
  @made Language.words(:year_days_until_after)

  # What may stand between `every year` and its first day, or before any of the days.
  @opening Language.words(:year_days_opening)

  @type last_day :: {1..12, 1..31} | {name :: String.t(), territory :: atom()}

  @doc false
  @spec split([Token.t()], Locales.tag()) ::
          {:one, [Token.t()]}
          | {:several, [[Token.t()]]}
          | {:kinds, [[Token.t()]]}
          | {:error, :not_a_day}
          | {:stretch, [Token.t()], last_day()}
  def split(tokens, locale) do
    tokens = until_a_year(tokens, locale)

    shared =
      tokens
      |> Kinds.apart(locale)
      |> Enum.flat_map(&time_apart/1)
      |> SharedMonth.dates(locale)

    case Kinds.split(shared, locale) do
      {:ok, lines} -> {:kinds, lines}
      {:error, _reason} = error -> error
      :error -> of_a_year(shared, tokens, locale)
    end
  end

  defp of_a_year(shared, tokens, locale) do
    Enum.find_value(0..length(shared), {:one, until_a_day(tokens, locale)}, fn index ->
      {before, rest} = Enum.split(shared, index)

      from_every(before, rest, locale) || before_every(before, rest, locale)
    end)
  end

  # The 15th of `jeden Montag und den 15. bis 1. März 2030` is of every month and not of
  # that March, as `bis zum` says.
  defp until_a_year(
         [%Token{source: source} = until, %Token{value: %{year: _, day: _}} = last | rest],
         locale
       ) do
    case Language.fetch(:year_days_until_a_year, Locales.language(locale)) do
      {:ok, {^source, any}} -> [until, Token.new(:word, any, any), last | rest]
      _no_such_word -> [until, last | rest]
    end
  end

  defp until_a_year([token | rest], locale) do
    [token | until_a_year(rest, locale)]
  end

  defp until_a_year([], _locale) do
    []
  end

  # `every June 5 to December 30, 2028` ends with that day, as it does with `until`.
  defp until_a_day([every, day, joining | rest] = tokens, locale) do
    last = Enum.find(rest, &(&1.kind == :temporal))

    if every?(every, locale) and day_of_year?(day) and word(joining) in @to and
         match?(%Token{value: %{year: _year, day: _day}}, last) do
      until = Language.fetch!(:year_days_until, Locales.language(locale))

      [every, day, Token.new(:word, until, until) | rest]
    else
      tokens
    end
  end

  defp until_a_day(tokens, _locale) do
    tokens
  end

  # The 9 am of `every June 5 and July 10 at 9am` is that of both.
  defp time_apart(token) do
    case TimesOfDay.apart(token) do
      {day, time} -> [day, time]
      token -> [token]
    end
  end

  # `every June 5 and July 10`, `every year from June 5 to July 10`
  defp from_every(before, [every | rest], locale) do
    if every?(every, locale) do
      {plural, rest} = Enum.split_while(rest, &plural?(&1, locale))
      {opening, days} = rest |> without_year() |> Enum.split_while(&(word(&1) in @opening))

      read(before ++ [every | plural], opening, days, locale)
    end
  end

  defp from_every(_before, [], _locale) do
    nil
  end

  # `June 5 and July 10 every year`
  defp before_every([], tokens, locale) do
    {opening, days} = Enum.split_while(tokens, &(word(&1) in @opening))

    case run(opening, days, locale) do
      {_kind, _days, rest} = found -> every_year?(rest, locale) && lines([], found)
      nil -> nil
    end
  end

  defp before_every(_before, _tokens, _locale) do
    nil
  end

  defp read(before, opening, days, locale) do
    found = run(opening, days, locale)

    found && lines(before, found)
  end

  defp lines(before, {:several, days, rest}) do
    {:several, Enum.map(days, &(before ++ [&1 | rest]))}
  end

  defp lines(before, {{:stretch, last}, [first], rest}) do
    {:stretch, before ++ [first | rest], last_day(last)}
  end

  # The days that a line has next to each other, and what comes after them.
  defp run(opening, tokens, locale) do
    tokens
    |> with_shared_day()
    |> run_from(opening, locale)
  end

  # The 5 of `chaque 5 juin et juillet`, which is written before the months. In `June 5
  # and July` it is of the one alone.
  defp with_shared_day([%Token{value: %{month: _month, day: day}} = first | rest]) do
    if day_of_year?(first) and first.source =~ ~r/^\p{L}*\s*\d/u and
         not String.contains?(first.source, @month_mark) do
      [first | with_day(rest, day)]
    else
      [first | rest]
    end
  end

  # The 5日 of `毎年6月と7月の5日`
  defp with_shared_day([%Token{value: %{month: _month}} | _more] = tokens) do
    {months, rest} = Enum.split_while(tokens, &(month?(&1) or word(&1) in @links))

    case rest do
      [%Token{said: :of}, %Token{kind: :number, value: day}, %Token{said: :day} | rest]
      when day in 1..31 ->
        Enum.map(months, &on_day(&1, day)) ++ rest

      [%Token{value: %{month: _other, day: day}} = last | rest] ->
        if day_of_year?(last) and match?([_, _ | _], months) do
          Enum.map(months, &on_day(&1, day)) ++ [last | rest]
        else
          tokens
        end

      _no_day ->
        tokens
    end
  end

  defp with_shared_day(tokens) do
    tokens
  end

  defp with_day([%Token{} = link, %Token{} = month | rest], day) do
    if word(link) in @links and month?(month) do
      [link, on_day(month, day) | with_day(rest, day)]
    else
      [link, month | rest]
    end
  end

  defp with_day(tokens, _day) do
    tokens
  end

  defp on_day(token, day) do
    if month?(token) do
      %{token | value: Map.put(token.value, :day, day)}
    else
      token
    end
  end

  # A month with no day and of no one year.
  defp month?(%Token{kind: :temporal, value: %{month: _month} = fields}) do
    not Enum.any?([:day, :year, :hour, :relative, :day_of_week], &is_map_key(fields, &1))
  end

  defp month?(_token) do
    false
  end

  defp run_from([%Token{} = first, %Token{} = joining | rest], opening, locale) do
    between? = Enum.any?(opening, &(word(&1) in @between))
    {_articles, after_it} = Enum.split_while(rest, &(word(&1) in @opening))

    cond do
      not day_of_year?(first) -> nil
      # `jeden Vollmond bis 24. Dezember` ends then.
      word(joining) in @to and of_the_sky?(first) -> nil
      word(joining) in @to or (between? and word(joining) in @links) -> to(first, after_it)
      word(joining) in @links -> several([first], [joining | rest], locale)
      true -> nil
    end
  end

  defp run_from(_tokens, _opening, _locale) do
    nil
  end

  defp of_the_sky?(%Token{value: fields}) do
    match?(%{holiday: {_event, {:sky, _zone}}}, fields)
  end

  defp to(first, [%Token{} = last | rest]) do
    if day_of_year?(last) do
      {{:stretch, last}, [first], Enum.drop_while(rest, &(word(&1) in @made))}
    end
  end

  defp to(_first, []) do
    nil
  end

  defp several(found, tokens, locale) do
    {links, rest} = Enum.split_while(tokens, &(word(&1) in @links))

    next =
      Enum.drop_while(rest, &(word(&1) in @opening or every?(&1, locale) or plural?(&1, locale)))

    case {links, next, found} do
      {[_ | _], [%Token{} = day | rest], _found} ->
        if day_of_year?(day) do
          several([day | found], rest, locale)
        else
          all(found, tokens)
        end

      _no_more ->
        all(found, tokens)
    end
  end

  defp all([_only], _rest) do
    nil
  end

  defp all(found, rest) do
    {:several, Enum.reverse(found), rest}
  end

  defp plural?(token, locale) do
    Language.word?(:plural_articles, word(token), locale)
  end

  defp without_year([%Token{kind: :unit, value: "year"} | rest]) do
    rest
  end

  defp without_year(tokens) do
    tokens
  end

  defp every_year?([every, %Token{kind: :unit, value: "year"} | _rest], locale) do
    every?(every, locale)
  end

  defp every_year?(tokens, _locale) do
    match?([%Token{said: :every_year} | _rest], tokens)
  end

  defp day_of_year?(%Token{kind: :temporal, value: %{month: _month, day: _day} = fields}) do
    not Enum.any?([:year, :hour, :relative, :day_of_week], &is_map_key(fields, &1))
  end

  defp day_of_year?(_token) do
    false
  end

  defp last_day(%Token{value: %{holiday: holiday}}) do
    holiday
  end

  defp last_day(%Token{value: %{month: month, day: day}}) do
    {month, day}
  end

  defp every?(token, locale) do
    Lexicon.every?(word(token), locale)
  end

  defp word(%Token{source: source}) do
    String.downcase(source)
  end
end
