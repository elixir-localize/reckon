defmodule Reckon.Temporal.Recurrence.Kinds do
  @moduledoc false

  # Days of more than one kind in one repeat: `every June 5 and Monday`, `every Monday
  # and the 15th`, `毎週月曜日と毎月15日`. Those of the year, of the month and of the week
  # come round apart, so each kind has a line of its own, with what the line says of all
  # of them. A day that is of both comes once.
  #
  # Days of one kind are left together, `every Monday and Friday`.

  alias Almanac.Weekdays
  alias Reckon.{Lexicon, Locales, Token}

  @links ~w(and & or und oder et ou y o e u , と や か 、)
  @before_a_day ~w(on the am an dem den der im le la les el los)
  @period ["month", "week", "year"]

  # The most words in `the last day of the month`.
  @most_words 7

  # `every` where a kind has none of its own.
  @japanese %{year: "毎年", month: "毎月", week: "毎週"}

  @doc false
  @spec split([Token.t()], Locales.tag()) :: {:ok, [[Token.t()]]} | {:error, :not_a_day} | :error
  def split(tokens, locale) do
    case Enum.split_while(tokens, &(not every?(&1, locale))) do
      {before, [every | _rest] = days} -> kinds(before, every, days, locale)
      {_all, []} -> :error
    end
  end

  defp kinds(before, every, tokens, locale) do
    {days, rest} = days(tokens, [], locale)

    groups =
      days
      |> Enum.group_by(&elem(&1, 0), &elem(&1, 1))
      |> Enum.sort_by(fn {kind, _days} -> Enum.find_index(days, &(elem(&1, 0) == kind)) end)

    cond do
      Enum.any?(days, &(elem(&1, 0) == :either)) or of_a_month?(rest, days) ->
        {:error, :not_a_day}

      match?([_, _ | _], groups) ->
        {:ok, Enum.map(groups, &(before ++ line(&1, every, locale) ++ rest))}

      true ->
        :error
    end
  end

  # `every Monday and June`, where `chaque 5 juin et juillet` is of both months.
  defp of_a_month?([link, %Token{value: %{month: _month} = fields} | _], [_ | _] = days) do
    word(link) in @links and not is_map_key(fields, :day) and
      not match?({:year, _day}, List.last(days))
  end

  defp of_a_month?(_rest, _days) do
    false
  end

  # The days that are next to each other with a link between them, each with its kind,
  # and what comes after them.
  defp days(tokens, found, locale) do
    {links, rest} = Enum.split_while(tokens, &(word(&1) in @links))
    first? = Enum.empty?(found)

    next = first? != match?([_ | _], links) and day(without_every(rest, locale), locale)

    case not one_day?(found, links, next) && next do
      {kind, day, after_it} ->
        days(after_it, [{kind(kind, found, rest, locale), day} | found], locale)

      _no_day ->
        {Enum.reverse(found), tokens}
    end
  end

  # `jeden Freitag, den 13.` is each that is both.
  defp one_day?([{:week, _weekday} | _found], [%Token{source: ","}], {:month, _day, _rest}) do
    true
  end

  defp one_day?(_found, _links, _next) do
    false
  end

  # The 15th of `every June 5 and the 15th` may be of June or of every month.
  defp kind(:month, [{:year, [%Token{value: fields}]} | _found], [next | _rest], locale) do
    if is_map_key(fields, :holiday) or every?(next, locale) do
      :month
    else
      :either
    end
  end

  defp kind(kind, _found, _rest, _locale) do
    kind
  end

  defp without_every(tokens, locale) do
    Enum.drop_while(tokens, &(every?(&1, locale) or word(&1) in @before_a_day))
  end

  defp day([%Token{kind: :unit, value: "month"} = month, on | rest], locale) do
    with {:month, day, rest} <- day(without_every([on | rest], locale), locale) do
      {:month, [month, on | day], rest}
    end
  end

  defp day([%Token{kind: :temporal, value: %{} = fields} = day | rest], _locale) do
    case kind(fields) do
      nil -> nil
      kind -> {kind, [day], rest}
    end
  end

  defp day(tokens, locale) do
    placed(tokens, locale) || numbered(tokens) || weekend(tokens, locale) ||
      weekday(tokens, locale) || spaced(tokens, locale)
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

  # `last day of the month`, `first Monday of every month`
  defp placed([first | _rest] = tokens, locale) do
    index =
      tokens
      |> Enum.take(@most_words)
      |> Enum.find_index(&(&1.kind == :unit and &1.value in @period))

    if is_integer(index) and place?(first, locale) do
      {day, rest} = Enum.split(tokens, index + 1)

      if List.last(day).value == "month" and not Enum.any?(day, &(word(&1) in @links)) do
        {:month, day, rest}
      end
    end
  end

  defp placed([], _locale) do
    nil
  end

  defp place?(token, locale) do
    token.kind == :ordinal or match?({:ok, _place}, Lexicon.ordinal(word(token), locale))
  end

  # `15th`, `le 15`, `15日`
  defp numbered([%Token{kind: :number, value: day} = number, %Token{source: "日"} = mark | rest])
       when day in 1..31 do
    {:month, [number, mark], rest}
  end

  defp numbered([%Token{kind: :ordinal, value: day} = number | rest]) when day in 1..31 do
    {:month, [number], rest}
  end

  defp numbered([%Token{kind: :number, value: day} = number | rest]) when day in 1..31 do
    if not counts?(rest) do
      {:month, [%{number | kind: :ordinal}], rest}
    end
  end

  defp numbered(_tokens) do
    nil
  end

  # The 3 of `every Monday and 3 times` counts, and is no day.
  defp counts?([next | _rest]) do
    next.kind in [:unit, :word]
  end

  defp counts?([]) do
    false
  end

  # `every weekend and Christmas`
  defp weekend(tokens, locale) do
    count = Lexicon.weekend(Enum.map(tokens, &word/1), locale)

    if not is_nil(count) do
      {weekend, rest} = Enum.split(tokens, count)

      {:week, weekend, rest}
    end
  end

  # `every other Monday and Christmas`
  defp spaced([apart, %Token{value: %{day_of_week: _weekday}} = day | rest], locale) do
    if match?({:ok, _interval}, Lexicon.interval(word(apart), locale)) do
      {:week, [apart, day], rest}
    end
  end

  defp spaced(_tokens, _locale) do
    nil
  end

  defp weekday([token | rest], locale) do
    said = word(token)

    if token.kind == :word and (Lexicon.weekday?(said, locale) or named?(token, locale)) do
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

  defp line({kind, days}, every, locale) do
    {every, link} =
      if Locales.language(locale) == :ja do
        {Token.new(:word, @japanese[kind], @japanese[kind]), "と"}
      else
        {every, ","}
      end

    [every | days |> Enum.intersperse([Token.new(:operator, :comma, link)]) |> Enum.concat()]
  end

  defp every?(token, locale) do
    Lexicon.every?(word(token), locale)
  end

  defp word(%Token{source: source}) do
    String.downcase(source)
  end
end
