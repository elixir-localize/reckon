defmodule Reckon.Tokenizer.Moments do
  @moduledoc false

  # A day and its time as one, however they are said: `10 de julio de 2030 al mediodía`,
  # `um halb 10 an Weihnachten`, `a las 9 del lunes`. The date scanner joins most of them,
  # and leaves those whose day or time only the tokenizer knows.
  #
  # Two moments with `from` and `until` around them are made a span with `to`, which is
  # `jusqu'à`, `hasta` and `から` here and a word anywhere else. The days of a repeat are left
  # as they are said.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Locales, Token}
  alias Reckon.Tokenizer.SeveralDays

  @now Language.words(:moments_now)

  @of_the_day Language.words(:moments_of_the_day)

  # Between two moments, and before the first of them.
  @until Language.words(:moments_until)
  @only_until Language.words(:moments_only_until)
  @from Language.words(:moments_from)
  @articles Language.words(:moments_articles)
  @last Language.words(:moments_until_after)

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    language = Locales.language(locale)

    cond do
      not Enum.any?(tokens, &timed?/1) and not hour_of_day?(tokens, language) ->
        tokens

      SeveralDays.repeats?(tokens, locale) ->
        middles(tokens, language)

      true ->
        tokens
        |> places_first(language)
        |> weekdays(language)
        |> middles(language)
        |> tomorrow(language)
        |> on_days(language)
        |> spans_of(language)
    end
  end

  @doc false
  # `dalle 9:00 alle 17:00`, whose `alle` is `at` before any other time.
  @spec hours_apart([Token.t()]) :: [Token.t()]
  def hours_apart([%Token{} = from, %Token{} = first, %Token{} = until, %Token{} = last | rest]) do
    span? = word(from) in @from and time?(first) and word(until) in @until and time?(last)

    if span? and until.kind == :word do
      [from, first, %{until | kind: :keyword, value: :to, alternatives: []}, last | rest]
    else
      [from | hours_apart([first, until, last | rest])]
    end
  end

  def hours_apart(tokens) do
    tokens
  end

  # `las 9 del lunes`, whose 9 is a number.
  defp hour_of_day?(tokens, language) do
    around = Language.get(:moments_hour_of_day, language)

    tokens
    |> Enum.chunk_every(3, 1, :discard)
    |> Enum.any?(fn [article, number, of] ->
      number.kind == :number and {word(article), word(of)} == around
    end)
  end

  # `明日のベルリンの9時` is `ベルリンの明日の9時`, whose day is beside its time.
  defp places_first([%Token{} = day, %Token{said: :of} = of | rest] = tokens, language)
       when trait?(language, :particles) do
    {places, others} = Enum.split_while(rest, &(&1.kind == :zone or &1.value == :intersect))

    if SeveralDays.day?(day) and match?([_ | _], places) and
         match?([%Token{said: :of} | _], others) do
      [last | time] = others

      places ++ [last, day, of | time]
    else
      tokens
    end
  end

  defp places_first(tokens, _language) do
    tokens
  end

  # The Friday of `月曜日の9時と金曜日の17時`.
  defp weekdays(tokens, language) do
    if Enum.any?(tokens, &moment?/1) do
      SeveralDays.weekdays_apart(tokens, language)
    else
      tokens
    end
  end

  @doc false
  # Whether a line runs from a time on one day to a time on another.
  @spec span?([Token.t()]) :: boolean()
  def span?(tokens) do
    tokens
    |> Enum.reject(&(word(&1) in @articles))
    |> Enum.chunk_every(3, 1, :discard)
    |> Enum.any?(fn [from, to, until] ->
      to.value == :to and moment?(from) and moment?(until)
    end)
  end

  # The article of `el mediodía` and that of `al mediodía`, where `de las 9 al mediodía`
  # is to it.
  defp middles(tokens, language) do
    case Language.fetch(:moments_middle_articles, language) do
      {:ok, articles} -> middles(tokens, nil, articles)
      :error -> tokens
    end
  end

  defp middles([%Token{} = article, %Token{} = time | rest], before, articles) do
    after_time? = is_struct(before, Token) and timed?(before)

    cond do
      not time?(time) ->
        [article | middles([time | rest], article, articles)]

      word(article) == articles.silent ->
        [time | middles(rest, time, articles)]

      word(article) == articles.at and not after_time? ->
        written = articles.written
        at = %{article | kind: :word, value: written, source: written, alternatives: []}

        [at, time | middles(rest, time, articles)]

      true ->
        [article | middles([time | rest], article, articles)]
    end
  end

  defp middles(tokens, _before, _articles) do
    tokens
  end

  # `um 9 Uhr morgen`, which the date parser takes for nine in the morning.
  defp tomorrow(tokens, language) do
    case Language.fetch(:moments_tomorrow, language) do
      {:ok, pattern} -> by_tomorrow(tokens, pattern)
      :error -> tokens
    end
  end

  defp by_tomorrow(tokens, pattern) do
    Enum.map(tokens, fn token ->
      if time?(token) and token.source =~ pattern do
        %{token | value: {:at, {:deictic, :tomorrow}, by_noon(token.value, token.source)}}
      else
        token
      end
    end)
  end

  defp by_noon(%{hour: 0} = time, "12" <> _rest) do
    %{time | hour: 12}
  end

  defp by_noon(time, _source) do
    time
  end

  # ── A day and its time ──

  defp on_days([%Token{} = first | rest] = tokens, language) do
    case on_day(tokens, language) do
      {:ok, moment, rest} -> on_days([moment | rest], language)
      :error -> [first | on_days(rest, language)]
    end
  end

  defp on_days([], _language) do
    []
  end

  defp on_day([%Token{} = first, %Token{} = link | rest], language) do
    cond do
      SeveralDays.day?(first) and at?(link, language) ->
        timed(first, link, rest, language)

      time?(first) and word(link) in Language.fetch!(:moments_on, language) ->
        dated(first, [link], rest)

      hour_article?(first, language) ->
        hour_of_day(first, link, rest)

      true ->
        :error
    end
  end

  defp on_day(_tokens, _language) do
    :error
  end

  defp hour_article?(token, language) do
    case Language.fetch(:moments_hour_of_day, language) do
      {:ok, {article, _of}} -> word(token) == article
      :error -> false
    end
  end

  # `tomorrow until 5pm` is tomorrow at five, as `until 5pm` is five.
  defp at?(link, language) do
    word(link) in Language.fetch!(:moments_at, language) or word(link) in @only_until
  end

  # `now at 3pm`, where three days from now are counted first.
  defp timed(%Token{source: now}, _link, _rest, _language) when now in @now do
    :error
  end

  defp timed(day, link, rest, language) do
    hour_articles = Language.get(:moments_hour_articles, language, [])

    case Enum.split_while(rest, &(word(&1) in hour_articles)) do
      {articles, [%Token{} = time | rest]} ->
        if time?(time) do
          {:ok, moment(day, time, [day, link] ++ articles ++ [time]), rest}
        else
          :error
        end

      {_articles, []} ->
        :error
    end
  end

  defp dated(time, links, [%Token{} = day | rest]) do
    if SeveralDays.day?(day) do
      {:ok, moment(day, time, [time] ++ links ++ [day]), rest}
    else
      :error
    end
  end

  defp dated(_time, _links, []) do
    :error
  end

  # `a las 9 del lunes`
  defp hour_of_day(article, %Token{kind: :number, value: hour} = number, [of | rest])
       when hour in 0..23 do
    if word(of) in @of_the_day do
      time = %{number | kind: :temporal, value: %{hour: hour}}

      with {:ok, moment, rest} <- dated(time, [of], rest) do
        {:ok, Token.covering(moment, [article, moment]), rest}
      end
    else
      :error
    end
  end

  defp hour_of_day(_article, _number, _rest) do
    :error
  end

  defp moment(day, time, taken) do
    source = Enum.map_join(taken, " ", & &1.source)

    Token.covering(
      %{day | value: SeveralDays.with_time(day.value, {:clock, time.value}), source: source},
      taken
    )
  end

  # ── From one to another ──

  # `から` and `まで` are what a wage in Japanese runs between.
  defp spans_of(tokens, language) do
    if trait?(language, :particles) and Enum.any?(tokens, &(&1.kind == :money)) do
      tokens
    else
      spans(tokens, [])
    end
  end

  defp spans([%Token{} = from, %Token{} = until | rest] = tokens, before) do
    case timed?(from) and until?(until, before) and far_end(rest) do
      {:ok, to, rest} ->
        until = %{until | kind: :keyword, value: :to, alternatives: []}
        {before, from} = beginning(before, from)

        Enum.reverse(before) ++ [from, until, in_month(to, from) | without_last(rest)]

      _no_span ->
        spans(tl(tokens), [from | before])
    end
  end

  defp spans(tokens, before) do
    Enum.reverse(before, tokens)
  end

  # `時給20ユーロで9時から17時まで` is a rate from one to the other.
  defp until?(%Token{} = until, before) do
    word(until) in @until and (until.said != :from or Enum.all?(before, &beside?/1))
  end

  defp beside?(token) do
    word(token) in Language.words(:moments_at) or SeveralDays.day?(token)
  end

  defp far_end(tokens) do
    case articles(tokens) do
      {_articles, [%Token{} = to | rest]} ->
        if timed?(to) do
          {:ok, to, rest}
        else
          :error
        end

      {_articles, []} ->
        :error
    end
  end

  defp articles(tokens) do
    Enum.split_while(tokens, &(word(&1) in @articles))
  end

  # The first of the two without the `from` before it, and with the day of `Noël de 9h
  # jusqu'à 14:45`.
  defp beginning(before, from) do
    {articles, rest} = articles(before)

    case rest do
      [%Token{} = of, day | rest] ->
        cond do
          word(of) not in @from -> {before, from}
          time?(from) and SeveralDays.day?(day) -> {rest, moment(day, from, [day, of, from])}
          # `60 km/h von 9 bis 17 Uhr` is a rate from one to the other.
          true -> {before, from}
        end

      [%Token{} = of] ->
        if word(of) in @from do
          {[], from}
        else
          {articles ++ rest, from}
        end

      [] ->
        {before, from}
    end
  end

  # The 13th of `June 5 at 9am to the 13th at 10pm` is of June.
  defp in_month(%Token{value: %{day: _} = to} = token, %Token{value: %{day: _, month: _} = from})
       when not is_map_key(to, :month) and not is_map_key(to, :day_of_week) and
              not is_map_key(from, :holiday) do
    %{token | value: Map.merge(Map.take(from, [:month, :year]), to)}
  end

  defp in_month(to, _from) do
    to
  end

  defp without_last([%Token{} = last | rest] = tokens) do
    if word(last) in @last and Enum.empty?(rest) do
      []
    else
      tokens
    end
  end

  defp without_last([]) do
    []
  end

  defp timed?(token) do
    time?(token) or moment?(token)
  end

  defp moment?(%Token{value: {:at, _day, _time}}) do
    true
  end

  defp moment?(%Token{kind: :temporal, value: %{hour: _hour} = fields}) do
    is_map_key(fields, :day) or is_map_key(fields, :day_of_week)
  end

  defp moment?(_token) do
    false
  end

  # A time and no day.
  defp time?(%Token{kind: :temporal, value: %{hour: _hour}} = token) do
    not moment?(token)
  end

  defp time?(_token) do
    false
  end

  defp word(%Token{source: source}) do
    String.downcase(source)
  end
end
