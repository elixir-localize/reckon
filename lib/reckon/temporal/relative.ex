defmodule Reckon.Temporal.Relative do
  @moduledoc """
  A duration counted from today: `in 3 days`, `3 weeks ago`, `vor 2 Monaten`,
  `dans 3 jours`, `hace 2 meses`.

  ## Why this is not `3 weeks after March 14`

  That phrase names both ends — a duration and the date it is counted from —
  so the parser folds it as an ordinary infix operator and always has. These
  phrases name one end only, because the other is today and nobody writes
  today down. The word saying which side of today it falls on sits *before*
  the duration or *after* it rather than between two operands, so an infix
  parser has nothing to fold and steps over the word as noise. That is how
  `vor 3 Tagen` came to answer "3 Tage": the duration survived and the word
  that made it a date did not.

  ## What decides it is a date rather than a quantity

  The unit, and only the unit. `in 3 days` is a date and `in 3 metres` is a
  conversion somebody has written backwards, and the two are identical in
  every other respect — the same three tokens, the same roles. So a duration
  is counted from today when its unit measures time, and left alone when it
  measures anything else.

  """

  alias Reckon.Lexicon
  alias Reckon.Token

  # Units that can be counted from today. A length or a mass in the same shape
  # is a conversion, not a date.
  @time_units ~w(second minute hour day week fortnight month quarter year decade century)

  @clock_units ~w(second minute hour)

  # The longest such phrase in any locale the lexicon covers: French writes the
  # past as `il y a`.
  @days_long ["day", "week", "month", "quarter", "year"]

  # Between a day and its time.
  @at ~w(at um à a las la の)

  # `7pm in 5 days` is a time on a day, and `7pm until 5 days` is nothing.
  @not_on_a_day ~w(to until till as before from zu bis à a avant antes desde は)

  @maximum_words 3

  @doc """
  Reads a duration counted from today.

  ### Arguments

  * `tokens` are the line's tokens.

  * `options` is a keyword list of options.

  ### Options

  * `:locale` is the locale whose words to read, a
    `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, node}` where `node` adds the duration to today or subtracts it, or

  * `:error` when the line is not a duration counted from today.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("in 3 days", locale: english)
      iex> Reckon.Temporal.Relative.match(tokens, locale: english)
      {:ok, {:binary, :add, {:temporal, {:deictic, :today}},
             {:binary, :mul, {:number, 3}, {:unit, "day"}}}}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("in 3 metres", locale: english)
      iex> Reckon.Temporal.Relative.match(tokens, locale: english)
      :error

  """
  @spec match([Token.t()], keyword()) :: {:ok, tuple()} | :error
  def match(tokens, options) when is_list(tokens) do
    locale = Keyword.fetch!(options, :locale)
    tokens = without_particle(tokens)

    at_time(tokens, locale) || said(tokens, locale) || :error
  end

  defp said(tokens, locale) do
    leading(tokens, locale) || trailing(tokens, locale) || noted(tokens, locale)
  end

  # `in 3 days at 3pm`, `3日後の15時`, `call at 3pm in 2 days`
  defp at_time(tokens, locale) do
    case Enum.split_with(tokens, &time_alone?/1) do
      {[time], [_, _ | _]} -> on_day(time, tokens, locale)
      _not_one_time -> nil
    end
  end

  defp on_day(time, tokens, locale) do
    {before, [_time | rest]} = Enum.split_while(tokens, &(&1 != time))

    cond do
      Enum.empty?(rest) ->
        before
        |> without_at()
        |> without_today()
        |> said(locale)
        |> day_at(time.value)

      match?([_ | _], rest) and String.downcase(hd(rest).source) in @not_on_a_day ->
        nil

      Enum.all?(before, &(&1.kind == :word or without_at([&1]) == [])) ->
        rest
        |> said(locale)
        |> day_at(time.value)

      true ->
        nil
    end
  end

  defp day_at({:ok, {:binary, _way, _today, {:binary, :mul, _count, {:unit, unit}}} = day}, time)
       when unit in @days_long do
    {:ok, {:at_time, day, {:temporal, time}}}
  end

  defp day_at(_no_day, _time) do
    nil
  end

  # `3 days from now at 3pm`, where `from now` is the direction.
  defp without_today(tokens) do
    if match?([_, _, _ | _], tokens) and
         match?(%Token{value: {:deictic, :today}}, List.last(tokens)) do
      Enum.drop(tokens, -1)
    else
      tokens
    end
  end

  defp time_alone?(%Token{kind: :temporal, value: %{hour: _hour} = time}) do
    Enum.empty?(Map.keys(time) -- [:hour, :minute, :second, :calendar])
  end

  defp time_alone?(_token) do
    false
  end

  defp without_at(tokens) do
    tokens
    |> Enum.reverse()
    |> Enum.drop_while(&(String.downcase(&1.source) in @at))
    |> Enum.reverse()
  end

  # `due in 30 days`, `bezahlt vor 3 Tagen`: words that say what the date is of.
  # Before any other token, since `5 km in 3 days` is no date.
  defp noted([%Token{kind: :word} | [_, _ | _] = rest], locale) do
    leading(rest, locale) || trailing(rest, locale) || noted(rest, locale)
  end

  # `期限は30日後`
  defp noted([%Token{source: "は"} | rest], locale) do
    leading(rest, locale) || trailing(rest, locale)
  end

  defp noted(_tokens, _locale) do
    nil
  end

  # `3日後に`, `3日前に支払い`
  defp without_particle(tokens) do
    {date, rest} = Enum.split_while(tokens, &(&1.source != "に"))

    if match?([_ | _], rest) and Enum.all?(rest, &(&1.kind == :word)) do
      date
    else
      tokens
    end
  end

  # `in 3 days`, `vor 3 Tagen`, `hace 2 meses`, `il y a 3 jours`. Longest
  # phrase first, so a phrase wins over a word that begins it.
  defp leading(tokens, locale) do
    Enum.find_value(@maximum_words..1//-1, &leading_match(tokens, locale, &1))
  end

  defp leading_match(tokens, locale, words) do
    {phrase, rest} = Enum.split(tokens, words)

    counted(direction(phrase, locale, :leading), duration(rest, locale))
  end

  # `3 days ago`. One word: no locale here writes a trailing phrase.
  defp trailing(tokens, locale) do
    {rest, last} = Enum.split(tokens, -1)

    counted(direction(last, locale, :trailing), duration(rest, locale))
  end

  defp counted(nil, _duration) do
    nil
  end

  defp counted(_direction, nil) do
    nil
  end

  defp counted(:add, duration) do
    {:ok, {:binary, :add, start(duration), duration}}
  end

  defp counted(:sub, duration) do
    {:ok, {:binary, :sub, start(duration), duration}}
  end

  defp direction([], _locale, _position) do
    nil
  end

  # `会議は90分` is how long it lasts, and `期限は30日後` when it is.
  defp direction([%Token{source: "は"} | _rest], _locale, :leading) do
    nil
  end

  defp direction(phrase, locale, position) do
    phrase
    |> Enum.map_join(" ", &String.downcase(String.trim(&1.source)))
    |> role_direction(locale, position)
  end

  defp role_direction(words, locale, position) do
    case Lexicon.role(words, locale) do
      {:ok, :before} -> :sub
      {:ok, :after} -> :add
      {:ok, :to} -> future(position)
      _not_deictic -> nil
    end
  end

  # A line cannot *begin* with a conversion — `3 metres in feet` needs the
  # metres first — so `in` or `en` opening one is the future rather than a
  # conversion target. At the end of a line it is neither.
  defp future(:leading) do
    :add
  end

  defp future(:trailing) do
    nil
  end

  defp duration([%Token{kind: :number, value: count}, %Token{kind: :unit, value: unit}], _locale)
       when is_number(count) and is_binary(unit) do
    of_time(count, unit)
  end

  # `in a week`, `vor einem Monat`.
  defp duration([%Token{source: article}, %Token{kind: :unit, value: unit}], locale)
       when is_binary(unit) do
    if Lexicon.article?(String.downcase(article), locale) do
      of_time(1, unit)
    end
  end

  defp duration([%Token{kind: :duration, value: parts}], _locale) do
    {:duration, parts}
  end

  defp duration(_tokens, _locale) do
    nil
  end

  # No value is half a year, and half a year is six months.
  defp of_time(0.5, "year") do
    of_time(6, "month")
  end

  defp of_time(count, unit) do
    if unit in @time_units do
      {:binary, :mul, {:number, count}, {:unit, unit}}
    end
  end

  # `in 2 hours` is two hours from now, and `in 2 days` is a day.
  defp start({:binary, :mul, _count, {:unit, unit}}) when unit in @clock_units do
    {:temporal, {:deictic, :now}}
  end

  # Half a day is 12 hours.
  defp start({:binary, :mul, {:number, count}, {:unit, "day"}})
       when is_float(count) and trunc(count) != count do
    {:temporal, {:deictic, :now}}
  end

  defp start(_duration) do
    {:temporal, {:deictic, :today}}
  end
end
