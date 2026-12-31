defmodule Reckon.Tokenizer.EndsFirst do
  @moduledoc false

  # What is said of a repeat may come before it: `at 9am, closed Mondays`, `until December 24,
  # every Monday`, `9 to 5 the next 3 Mondays`. It means there what it means at the end, so
  # the parser reads a line that has lost one of the two again with it at the end.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token, Tree}
  alias Reckon.Temporal.Recurrence.{Bounds, Lasting}

  # More words than this say something else.
  @longest 8

  @between [:to, :minus]

  # `from 9am to 5pm`
  @opens [:after, :of]

  @doc false
  # What is said first, and the rest of the line.
  @spec split([Token.t()], Locales.tag()) :: {[Token.t()], [Token.t()]} | :error
  def split(tokens, locale) do
    with :error <- count(tokens, locale),
         :error <- bound(tokens, locale),
         :error <- hours(tokens, locale) do
      period(tokens, locale)
    end
  end

  @doc false
  # The day of `in June, Friday the 13th` with its month, or nothing where none is said.
  @spec of_the_month([Token.t()], [Token.t()]) :: [Token.t()]
  def of_the_month(said, [%Token{value: %{day: _, day_of_week: _} = day} = token | rest]) do
    case List.last(said).value do
      %{month: _} = month when not is_map_key(month, :day) ->
        [%{token | value: Map.merge(Map.take(month, [:month, :year]), day)} | rest]

      _no_month ->
        []
    end
  end

  def of_the_month(_said, _day) do
    []
  end

  @doc false
  # Whether the tokens say when something begins or ends, and no more.
  @spec bound?([Token.t()], Locales.tag()) :: boolean()
  def bound?(tokens, locale) do
    match?({_bound, [_nothing]}, bound(tokens ++ [Token.new(:word, "", "")], locale))
  end

  @doc false
  # Whether a line is the repeat with one more thing said of it.
  @spec of?(Tree.t(), Tree.t()) :: boolean()
  def of?({:repeat, apart, which, bounds}, {:repeat, {count, _unit} = every, days, said}) do
    (count == 1 or apart == every) and Enum.empty?(days -- which) and
      length(which ++ bounds) > length(days ++ said) and
      Enum.all?(said, &kept?(&1, bounds))
  end

  # `2030年3月1日まで毎週月曜日と6月5日`
  def of?({:repeat, :several, which, bounds}, {:repeat, :several, which, said}) do
    length(bounds) > length(said) and Enum.empty?(said -- bounds)
  end

  def of?(_tree, _repeat) do
    false
  end

  # The year of `2027年6月1日から12月25日まで` is that of its first day.
  defp kept?({:until, _day}, [{:from, _first}, {:until, _last} | _bounds]) do
    true
  end

  defp kept?({key, value}, bounds) do
    key == :part or bounds[key] == value
  end

  @doc false
  # Whether the days of a repeat are said by more than its period, where `3 times every day`
  # is so many a day and `5 to 10 every month` the days of it.
  @spec more_than_a_period?(Tree.t()) :: boolean()
  def more_than_a_period?({:repeat, _every, which, bounds}) do
    match?([_ | _], which) or match?([_ | _], bounds)
  end

  def more_than_a_period?(_tree) do
    false
  end

  # `3 times closed Mondays`, and `3 volte il 15`, whose word has the article with it.
  defp count([%Token{kind: :number} = number, %Token{source: source} = word | rest], locale) do
    [times | articles] = Enum.map(String.split(source, " "), &worded(word, &1))

    # `3 times every Monday` is how often on each.
    if Lasting.counting?(times.source, locale) and not every?(articles ++ rest, locale) do
      parted([number, times], articles ++ rest)
    else
      :error
    end
  end

  defp count(_tokens, _locale) do
    :error
  end

  defp every?(tokens, locale) do
    Enum.any?(1..2, fn count ->
      tokens
      |> Enum.take(count)
      |> Enum.map_join(" ", &spoken/1)
      |> Lexicon.every?(locale)
    end)
  end

  defp worded(token, source) do
    %{token | kind: :word, value: source, source: source, said: nil}
  end

  # `until December 24, …` and `12月24日まで…`
  defp bound(tokens, locale) do
    if Lexicon.bounds(locale).side == :after do
      bound_after(tokens, locale)
    else
      bound_before(tokens, locale)
    end
  end

  defp bound_after([%Token{kind: :temporal} = day | rest], locale) do
    with {:ok, taken} <- Bounds.opening(rest, locale) do
      {bound, rest} = Enum.split(rest, taken)

      # `6月2日後の最初の月曜日` is the Monday after a day, and the 21st of
      # `6月7日から6月21日を除く毎週月曜日` the end of what is left out.
      if match?([%Token{said: :of} | _], rest) or left_out?(rest, locale) do
        :error
      else
        parted([day | bound], rest)
      end
    end
  end

  defp bound_after(_tokens, _locale) do
    :error
  end

  # The 21 of `6月7日から21日を除く` has its month from the day before it.
  defp left_out?([%Token{kind: :number}, %Token{said: :day} | rest], locale) do
    excepted?(rest, locale)
  end

  defp left_out?([%Token{kind: :temporal} | rest], locale) do
    excepted?(rest, locale)
  end

  defp left_out?(_rest, _locale) do
    false
  end

  defp excepted?(rest, locale) do
    Enum.any?(Lexicon.exceptions(locale), fn {words, _kind} ->
      rest
      |> Enum.take(3)
      |> Enum.map_join(&spoken/1)
      |> String.starts_with?(Enum.join(words))
    end)
  end

  defp bound_before(tokens, locale) do
    with {:ok, taken} <- Bounds.opening(tokens, locale) do
      {bound, rest} = Enum.split(tokens, taken)

      # The `zum` of `bis zum 5. Juni` as well.
      skipped = Lexicon.date_articles(locale) ++ Lexicon.bounds(locale).skip
      {articles, rest} = Enum.split_while(rest, &(spoken(&1) in skipped))

      # The days of `dal lunedì al venerdì` are no bound.
      if match?([%Token{kind: :temporal} | _], rest) and not hour?(hd(rest)) and
           not match?([_day, %Token{value: :to} | _], rest) do
        parted(bound ++ articles ++ [hd(rest)], tl(rest))
      else
        :error
      end
    end
  end

  # The month of `6月と7月の毎週月曜日` and `3月末毎年` is of what comes after it, since in
  # Japanese all that is said of a thing is before it. One with a comma is not.
  defp period(tokens, locale) do
    if trait?(Locales.language(locale), :particles) and
         not match?([_, %{source: "、"} | _], tokens) do
      :error
    else
      period(tokens)
    end
  end

  # `in June, closed Mondays`
  defp period([%Token{kind: kind} = within, period | rest]) when kind in [:word, :keyword] do
    if period?(period) do
      parted([within, period], rest)
    else
      :error
    end
  end

  defp period([period | rest]) do
    if period?(period) do
      parted([period], rest)
    else
      :error
    end
  end

  defp period([]) do
    :error
  end

  # A month or a year, and no day of one.
  defp period?(%Token{kind: :temporal, value: %{} = fields}) when not is_struct(fields) do
    is_map_key(fields, :month) and Enum.empty?(Map.keys(fields) -- [:calendar, :month, :year])
  end

  defp period?(%Token{kind: :temporal, value: {:deictic, {unit, _offset}}}) do
    unit in [:month, :quarter, :year]
  end

  defp period?(_token) do
    false
  end

  # `at 9am`, `from 9am to 5pm`, `9-17`
  defp hours(tokens, locale) do
    {from, others} = Enum.split_while(tokens, &(&1.value in @opens))
    {hours, rest} = Enum.split_while(others, &of_the_hours?(&1, locale))

    if length(hours) <= @longest and (Enum.any?(hours, &hour?/1) or two_numbers?(hours)) do
      parted(from ++ hours, rest)
    else
      :error
    end
  end

  defp of_the_hours?(token, locale) do
    hour?(token) or token.kind == :number or token.value in @between or
      Enum.any?(
        [:times_of_day_at, :times_of_day_from, :times_of_day_to, :moments_hour_articles],
        &Language.word?(&1, spoken(token), locale)
      )
  end

  defp hour?(%Token{kind: kind, value: value}) do
    kind == :temporal and is_map(value) and is_map_key(value, :hour) and
      Enum.empty?(Map.keys(value) -- [:calendar, :hour, :minute, :second])
  end

  defp two_numbers?(hours) do
    Enum.count(hours, &(&1.kind == :number)) == 2 and Enum.any?(hours, &(&1.value in @between))
  end

  defp parted(first, rest) do
    case Enum.drop_while(rest, &(&1.source in [",", "、"])) do
      [_ | _] = rest -> {first, rest}
      [] -> :error
    end
  end

  defp spoken(%Token{source: source}) do
    String.downcase(source)
  end
end
