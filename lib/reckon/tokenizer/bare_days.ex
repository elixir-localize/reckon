defmodule Reckon.Tokenizer.BareDays do
  @moduledoc false

  # A day of the month with no month, `rent due on the 1st`, `am 15.`, `le 15`,
  # `el día 15`. It is the next day with that number, today among them.
  #
  # The number has to be the last of what is said, or be moved or measured from:
  # `the 2nd attempt` and `le 15 euros` count something. `every month on the 15th`
  # is a repeat, which reads its days itself.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.{DayParts, Habits}

  @to_the Language.words(:bare_days_to)

  @going_on [:plus, :minus, :to, :rparen]

  # What joins one to a day of another kind, `the 13th and Christmas`.
  @links Language.words(:link_and_or) ++ ~w(&)
  @links_by_particles Language.words(:bare_days_links)
  @another_article Language.words(:bare_days_another_article)

  @before_article Language.words(:day_parts_every_before_article)

  @before [:word, :keyword, :operator, :unit]
  @days 1..31

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    language = Locales.language(locale)

    cond do
      trait?(language, :particles) and not repeats?(tokens, locale) ->
        days(linked(in_parts(tokens, nil, locale), nil), nil, language)

      trait?(language, :particles) ->
        tokens

      repeats?(tokens, locale) ->
        tokens
        |> on_a_side(locale)
        |> before_time(day_words(language, locale), locale)

      true ->
        tokens
        |> on_a_side(locale)
        |> coming()
        |> in_parts(nil, locale)
        |> days(nil, language)
    end
  end

  # `le 5 au soir`, `5th in the evening`, `the evening of the 5th`, `5日の夜`
  defp in_parts([%Token{} = token | rest] = tokens, before, locale) do
    case day_in_part(tokens, before, locale) do
      {:ok, day, rest} -> [day | in_parts(rest, day, locale)]
      :error -> [token | in_parts(rest, part_or_word(token, before, locale), locale)]
    end
  end

  defp in_parts([], _before, _locale) do
    []
  end

  # What stands before a day that is said with its part: the part itself, for as long as
  # only `of the` comes after it.
  defp part_or_word(token, before, locale) do
    language = Locales.language(locale)
    part = DayParts.named_by(token, locale)

    cond do
      not is_nil(part) -> :part
      before == :part and joins_part?(token, language) -> :part
      true -> token
    end
  end

  defp joins_part?(_token, language) when trait?(language, :particles) do
    false
  end

  defp joins_part?(token, language) do
    word(token) in (Language.fetch!(:parts_of_day_of, language) ++
                      Language.fetch!(:parts_of_day_articles, language) ++
                      Language.fetch!(:bare_days_articles, language).opens)
  end

  defp day_in_part(
         [
           %Token{kind: :number, value: day} = number,
           %Token{said: :day} = unit,
           %Token{said: :of} = of,
           %Token{} = part | rest
         ],
         _before,
         locale
       )
       when day in @days do
    if is_nil(DayParts.named_by(part, locale)) do
      :error
    else
      {:ok, on_day(day, [number, unit]), [of, part | rest]}
    end
  end

  defp day_in_part(tokens, before, locale) do
    language = Locales.language(locale)

    with {:ok, day, taken, rest} <- day(tokens, language),
         :ok <- beside_part(taken, before, rest, locale) do
      {:ok, on_day(day, taken), rest}
    end
  end

  # `the evening of the 5th at 8`
  defp beside_part(_taken, :part, rest, locale) do
    if Enum.any?(
         Lexicon.at(locale),
         &(Enum.map(Enum.take(rest, length(&1)), fn token -> word(token) end) == &1)
       ) do
      :ok
    else
      ends(rest, Locales.language(locale))
    end
  end

  defp beside_part(taken, before, rest, locale) do
    case DayParts.beside_day(rest, locale) do
      {_part, count} -> if_day(said_as_day?(taken, count, before, locale))
      nil -> :error
    end
  end

  defp if_day(true) do
    :ok
  end

  defp if_day(false) do
    :error
  end

  # `5th in the evening` needs no article, and `the 5th evening` is the fifth of them.
  defp said_as_day?([%Token{kind: :ordinal} | _point], count, _before, _locale) do
    count > 1
  end

  defp said_as_day?(_number, _count, %Token{} = before, locale) do
    articles = Language.fetch!(:bare_days_articles, Locales.language(locale))

    word(before) in (articles.after ++ articles.opens)
  end

  defp said_as_day?(_number, _count, _before, _locale) do
    false
  end

  # `on the 5`, `el día 5`, `am 5`
  defp day_words(language, locale) do
    [Language.get(:habits_on_day, language) | Lexicon.date_articles(locale)]
  end

  # `ogni mese il 5 alle 9` and `chaque mois le 5 à 9h`, whose numbers are a day and an hour
  # and not two hours, nor five who come at nine. `cada 15 antes de las 9:00` is a day of it too.
  defp before_time([%Token{} = on, %Token{kind: :number} = number | rest], words, locale) do
    if number.value in @days and timed?(on, rest, words, locale) do
      [on, %{number | kind: :ordinal, alternatives: []} | without_point(rest, locale)]
    else
      [on | before_time([number | rest], words, locale)]
    end
  end

  defp before_time([token | rest], words, locale) do
    [token | before_time(rest, words, locale)]
  end

  defp before_time([], _words, _locale) do
    []
  end

  defp timed?(on, rest, words, locale) do
    on_day? = String.downcase(on.source) in words

    (on_day? and (time_next?(rest, locale) or part_next?(rest, locale))) or
      pointed_before_part?(rest, locale) or
      (every?(on, locale) and side_next?(rest, locale)) or
      (each?(on, locale) and part_after_words?(rest, locale))
  end

  # `chaque 15 au soir`, `tous les 15 au soir`
  defp each?(token, locale) do
    every?(token, locale) or
      Enum.any?(@before_article, &Lexicon.every?("#{&1} #{word(token)}", locale))
  end

  defp part_after_words?(tokens, locale) do
    match?({_part, count} when count > 1, DayParts.beside_day(tokens, locale))
  end

  # `jeden Monat am 5. abends`
  defp pointed_before_part?(tokens, locale) do
    match?([%Token{source: "."} | _], tokens) and part_next?(tl(tokens), locale)
  end

  defp without_point(tokens, locale) do
    if pointed_before_part?(tokens, locale) do
      tl(tokens)
    else
      tokens
    end
  end

  # `chaque mois le 5 au soir`
  defp part_next?(tokens, locale) do
    not is_nil(DayParts.beside_day(tokens, locale))
  end

  defp side_next?([%Token{value: side} | rest], _locale) when side in [:before, :after] do
    rest
    |> Enum.drop_while(&(&1.kind == :word or &1.value == :of))
    |> hour_next?()
  end

  # `chaque 15 à partir de 9h`
  defp side_next?(tokens, locale) do
    opening =
      :times_of_day_open
      |> Language.fetch!(Locales.language(locale))
      |> Enum.find(
        [],
        &(Enum.map(Enum.take(tokens, length(&1)), fn token -> word(token) end) == &1)
      )

    hour_next?(Enum.drop(tokens, length(opening)))
  end

  defp hour_next?(tokens) do
    match?([%Token{kind: :temporal, value: %{hour: _hour}} | _rest], tokens)
  end

  defp time_next?(tokens, locale) do
    Enum.any?(Lexicon.at(locale), fn at ->
      {said, rest} = Enum.split(tokens, length(at))

      Enum.map(said, &String.downcase(&1.source)) == at and
        match?([%Token{kind: :temporal, value: %{hour: _hour}} | _rest], rest)
    end)
  end

  @doc false
  # `the next 13th`, which the end of a repeat may be, and which is no day of one.
  @spec on_a_side([Token.t()], Locales.tag()) :: [Token.t()]
  def on_a_side(tokens, locale) do
    if trait?(Locales.language(locale), :particles) do
      tokens
    else
      sided(tokens, nil, locale)
    end
  end

  @doc false
  # Whether a line says of itself that it repeats.
  @spec repeats?([Token.t()], Locales.tag()) :: boolean()
  def repeats?(tokens, locale) do
    Enum.any?(tokens, &every?(&1, locale)) or Habits.adverb_on_a_day?(tokens, locale)
  end

  @doc false
  # The number of a day that begins the tokens and is not of anything more.
  @spec numbered([Token.t()], atom()) :: {:ok, 1..31, [Token.t()], [Token.t()]} | :error
  def numbered(tokens, language) do
    with {:ok, day, taken, rest} <- day(tokens, language),
         :ok <- ends(rest, language) do
      {:ok, day, taken, rest}
    end
  end

  defp every?(%Token{source: source}, locale) do
    source
    |> String.downcase()
    |> Lexicon.every?(locale)
  end

  # `the next 13th`, `last 13th`, `le 13 prochain`, `el pasado 13`
  defp sided([word | rest], before, locale) do
    case side_first(word, rest, before, locale) || side_last(word, rest, locale) do
      {day, rest} -> day ++ sided(rest, List.last(day), locale)
      nil -> [word | sided(rest, word, locale)]
    end
  end

  defp sided([], _before, _locale) do
    []
  end

  defp side_first(word, rest, before, locale) do
    language = Locales.language(locale)

    day =
      with true <- opens_side?(before, Language.fetch!(:bare_days_articles, language)),
           {:ok, side} <- side(word, :before, locale),
           {:ok, day, taken, rest} <- numbered(rest, language) do
        {[on_side(day, side, [word | taken])], rest}
      end

    found(day)
  end

  defp side_last(article, rest, locale) do
    language = Locales.language(locale)

    day =
      with true <- word(article) in Language.fetch!(:bare_days_articles, language).after,
           {:ok, day, taken, [word | rest]} <- day(rest, language),
           {:ok, side} <- side(word, :after, locale) do
        {[article, on_side(day, side, taken ++ [word])], rest}
      end

    found(day)
  end

  defp found({[_ | _], _rest} = day) do
    day
  end

  defp found(_no_day) do
    nil
  end

  defp side(token, position, locale) do
    named = Language.get(:bare_days_sides, Locales.language(locale))[word(token)]

    if position == :before and not is_nil(named) do
      {:ok, named}
    else
      Lexicon.relative_month(word(token), position, locale)
    end
  end

  defp opens_side?(nil, _articles) do
    true
  end

  # `week of next 13th`
  defp opens_side?(%Token{value: :of}, _articles) do
    true
  end

  # `every Monday last 13th`, which is refused for it.
  defp opens_side?(%Token{kind: :temporal}, _articles) do
    true
  end

  defp opens_side?(before, articles) do
    word(before) in (articles.after ++ articles.opens ++ articles.leads)
  end

  defp on_side(day, side, taken) do
    token = on_day(day, taken)

    %{token | value: Map.put(token.value, :relative, side)}
  end

  # The next one is the coming one, as it is with no word for it.
  defp coming(tokens) do
    Enum.map(tokens, fn token ->
      case token.value do
        %{day: _day, relative: side} = fields
        when side in [:next, :this] and not is_map_key(fields, :month) ->
          %{token | value: Map.delete(fields, :relative)}

        _another ->
          token
      end
    end)
  end

  defp word(%Token{source: source}) do
    String.downcase(source)
  end

  # `月曜日の9時から13日の22時`
  defp linked(
         [
           %Token{kind: :number, value: day} = number,
           %Token{said: :day} = unit,
           %Token{said: :of} = of,
           %Token{kind: :temporal, value: %{hour: _hour}} = time | rest
         ],
         _before
       )
       when day in @days do
    [on_day(day, [number, unit]), of, time | linked(rest, time)]
  end

  # `13日とクリスマス`, `月曜日と13日`, `13日と15日`, where `13日と3時間` is a length.
  defp linked(
         [%Token{kind: :number, value: day} = number, %Token{said: :day} = unit | rest],
         before
       )
       when day in @days do
    if linked_before?(before) or linked_after?(rest) do
      day = on_day(day, [number, unit])

      [day | linked(rest, day)]
    else
      [number, unit | linked(rest, unit)]
    end
  end

  defp linked([%Token{source: link} = join | rest], before) when link in @links_by_particles do
    if is_struct(before, Token) and a_day?(before) and not dated?(before) do
      [join | linked(rest, :linked)]
    else
      [join | linked(rest, join)]
    end
  end

  defp linked([token | rest], _before) do
    [token | linked(rest, token)]
  end

  defp linked([], _before) do
    []
  end

  # The 11th of `1月4日と11日` is of January, which `SharedMonth` says. It leaves a date with
  # a year alone, and `SeveralDays` shares the month of that one.
  defp dated?(%Token{value: %{month: _month} = fields}) do
    not is_map_key(fields, :holiday) and not is_map_key(fields, :year)
  end

  defp dated?(_token) do
    false
  end

  defp linked_before?(before) do
    before == :linked
  end

  # The dictionary has a word `と金`, which `SeveralDays` takes apart.
  defp linked_after?([%Token{said: :and_gold}, %Token{said: :weekday} | _rest]) do
    true
  end

  defp linked_after?([%Token{source: link}, %Token{} = next | rest])
       when link in @links_by_particles do
    a_day?(next) or (next.kind == :number and match?([%Token{said: :day} | _], rest))
  end

  defp linked_after?(_tokens) do
    false
  end

  defp days([], _before, _language) do
    []
  end

  # `15日に`, `15日まで`
  defp days(
         [
           %Token{kind: :number, value: day} = number,
           %Token{said: :day} = unit,
           %Token{said: particle} = last
         ],
         nil,
         language
       )
       when day in @days and particle in [:at, :until] and trait?(language, :particles) do
    [on_day(day, [number, unit]), %{last | kind: :word, alternatives: []}]
  end

  # `1日20ユーロ 15日まで`
  defp days(
         [%Token{value: 1} = one, %Token{said: :day} = unit, paid | [_, _, _ | _] = rest],
         nil,
         language
       )
       when paid.kind in [:number, :currency] and trait?(language, :particles) do
    {more, last} = Enum.split(rest, -3)

    [one, unit, paid | more] ++ days(last, nil, language)
  end

  # `15日は何曜日`, `15日の午前9時`, `15日の3日後`, `15日まで何日`
  defp days(
         [
           %Token{kind: :number, value: day} = number,
           %Token{said: :day} = unit,
           %Token{} = particle | rest
         ],
         nil,
         language
       )
       when day in @days and trait?(language, :particles) do
    if day_before?(particle.said, rest) do
      [on_day(day, [number, unit]), particle | rest]
    else
      [number, unit, particle | rest]
    end
  end

  # `bis 20.` of `vom 15. bis 20.`
  defp days([%Token{} = join | rest], %Token{kind: :temporal} = first, language)
       when not trait?(language, :particles) do
    joins = Language.fetch!(:bare_days_joins, language)

    case String.downcase(join.source) in joins and day(rest, language) do
      {:ok, day, taken, rest} ->
        last = on_day(day, taken)

        [joined(join), last | days(rest, last, language)]

      _another ->
        article([join | rest], first, language)
    end
  end

  defp days([%Token{} | _rest] = tokens, before, language)
       when not trait?(language, :particles) do
    article(tokens, before, language)
  end

  defp days(tokens, _before, _language) do
    tokens
  end

  # `1日は何分` is a day in minutes.
  defp day_before?(:topic, [%Token{said: :what}, %Token{said: :weekday} | _rest]) do
    true
  end

  defp day_before?(:topic, [%Token{said: asked} | _rest]) do
    asked in [:business_day, :workday, :which_weekday]
  end

  defp day_before?(:until, [%Token{said: :what} | _rest]) do
    true
  end

  # `15日まで1日20ユーロ`
  defp day_before?(:until, rest) do
    match?([%Token{value: 1}, %Token{said: :day}, _amount, _currency | _more], rest)
  end

  defp day_before?(:of, [%Token{kind: :temporal, value: %{hour: _hour}} | _rest]) do
    true
  end

  defp day_before?(:of, [%Token{kind: :number}, %Token{kind: :unit}, %Token{value: side} | _]) do
    side in [:after, :before]
  end

  defp day_before?(_particle, _rest) do
    false
  end

  defp article([article | rest], before, language) do
    case day_after(article, before, rest, language) do
      {:ok, day, taken, rest} ->
        day = on_day(day, taken)

        [%{article | kind: :word, alternatives: []}, day | days(rest, day, language)]

      :error ->
        [article | days(rest, article, language)]
    end
  end

  # `au` and `al` are `to` here.
  defp joined(%Token{source: source} = join) when source in @to_the do
    %{join | kind: :keyword, value: :to, alternatives: []}
  end

  defp joined(join) do
    join
  end

  defp day_after(article, before, rest, language) do
    with :ok <-
           opens(
             article,
             before_day(before, rest, language),
             Language.fetch!(:bare_days_articles, language)
           ) do
      numbered(rest, language)
    end
  end

  # `$20/hour the 13th 9am to 5pm`, where the hours say that it is a day.
  defp before_day(%Token{kind: :unit} = unit, rest, language) do
    case day(rest, language) do
      {:ok, _day, _taken, rest} -> unless_hours_after(unit, rest, language)
      :error -> unit
    end
  end

  defp before_day(before, _rest, _language) do
    before
  end

  defp unless_hours_after(unit, rest, language) do
    if hours_after?(rest, language) do
      nil
    else
      unit
    end
  end

  defp opens(%Token{source: source, kind: kind}, before, articles) when kind in @before do
    article = String.downcase(source)

    if article in articles.after or (article in articles.opens and led?(before, articles.leads)) do
      :ok
    else
      :error
    end
  end

  defp opens(_article, _before, _articles) do
    :error
  end

  defp led?(nil, _leads) do
    true
  end

  defp led?(%Token{source: source}, leads) do
    String.downcase(source) in leads
  end

  defp day([%Token{kind: :ordinal, value: day} = ordinal | rest], language)
       when day in @days and trait?(language, :ordinal_days) do
    {:ok, day, [ordinal], rest}
  end

  # `am 15.`, whose point says that it is no number.
  defp day(
         [%Token{kind: :number, value: day} = number, %Token{source: "."} = point | rest],
         language
       )
       when day in @days and trait?(language, :ordinals_with_point) do
    if Token.flush?(number, point) do
      {:ok, day, [number, point], rest}
    else
      :error
    end
  end

  defp day([%Token{kind: :number, value: day, length: length} = number | rest], language)
       when day in @days and length <= 2 and trait?(language, :bare_day_numbers) do
    {:ok, day, [number], rest}
  end

  # `hasta el día 15`
  defp day([%Token{kind: kind, value: "day"} = word | rest], language)
       when kind in [:word, :unit] and trait?(language, :day_before_number) do
    with {:ok, day, taken, rest} <- day(rest, language) do
      {:ok, day, [word | taken], rest}
    end
  end

  defp day(_tokens, _language) do
    :error
  end

  defp ends([], _language) do
    :ok
  end

  defp ends([%Token{value: role} | _rest], _language) when role in @going_on do
    :ok
  end

  # `the 13th after 9am`, `el 13 después de las 9`
  defp ends([%Token{value: side} | rest], _language) when side in [:after, :before] do
    {_articles, rest} = Enum.split_while(rest, &(&1.kind == :word or &1.value == :of))

    if match?([%Token{kind: :temporal, value: %{hour: _hour}} | _], rest) do
      :ok
    else
      :error
    end
  end

  defp ends([%Token{source: mark} | _rest], _language)
       when mark in [",", ".", ";", "!", "?", ")"] do
    :ok
  end

  defp ends(tokens, language) do
    if joins?(tokens, language) or beside_a_day?(tokens) or workday_asked?(tokens, language) or
         hours_after?(tokens, language) do
      :ok
    else
      :error
    end
  end

  defp workday_asked?([%Token{source: asked} | rest], language) do
    asked in Language.fetch!(:bare_days_asked, language) and
      rest
      |> Enum.take(3)
      |> Enum.any?(
        &(String.downcase(&1.source) in Language.fetch!(:bare_days_workdays, language))
      )
  end

  defp joins?([%Token{source: join}, article | rest], language) do
    join in Language.fetch!(:bare_days_joins, language) and
      (match?({:ok, _day, _taken, _rest}, day([article | rest], language)) or
         match?({:ok, _day, _taken, _rest}, day(rest, language)))
  end

  defp joins?(_tokens, _language) do
    false
  end

  # `Friday the 13th and Christmas`
  defp beside_a_day?([%Token{source: link} | rest]) do
    next = Enum.drop_while(rest, &(String.downcase(&1.source) in @another_article))

    String.downcase(link) in @links and match?([_ | _], next) and a_day?(hd(next))
  end

  defp a_day?(%Token{kind: :temporal, value: %{} = fields}) do
    is_map_key(fields, :day) or is_map_key(fields, :day_of_week)
  end

  defp a_day?(%Token{kind: :temporal, value: value}) do
    match?({:period_day, _period, _day}, value) or
      value in [{:deictic, :today}, {:deictic, :tomorrow}, {:deictic, :yesterday}]
  end

  defp a_day?(_token) do
    false
  end

  # `the 15th at 3pm`, `the 15th 14:45`, `the 15th between 9am and 5pm`
  defp hours_after?(tokens, language) do
    case Enum.drop_while(tokens, &(word(&1) in Language.fetch!(:bare_days_hours, language))) do
      [%Token{kind: :temporal, value: %{hour: _hour} = time} | _rest] ->
        not is_map_key(time, :day) and not is_map_key(time, :day_of_week)

      _no_time ->
        false
    end
  end

  defp on_day(day, taken) do
    source = Enum.map_join(taken, "", & &1.source)

    :temporal
    |> Token.new(%{day: day, calendar: Calendar.ISO}, source)
    |> Token.covering(taken)
  end
end
