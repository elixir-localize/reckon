defmodule Reckon.Tokenizer.TimeOfDay do
  @moduledoc false

  # Reads the word that says when, `um 18 Uhr` or `tomorrow at 6 PM`.
  #
  # The scanner reads `June 15 at 6 PM` as one date, but only where the parser
  # knows the whole phrase. It does not know `morgen`, which is the lexicon's,
  # nor `um 18 Uhr` after a date. So a date and the time that follows it, with
  # that word, a comma or nothing between them, are joined here.
  #
  # German's word is also what people type for `µm`, so `um` is a unit only
  # after a number or where one is asked for: `5 um`, `10 mm in um`.

  # `tomorrow at 14.30` has a time where `at 2.30` alone may have a price, so a
  # number with a point is one only here.

  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Temporal.PointedTime

  @days [:today, :tomorrow, :yesterday, :day_after_tomorrow, :day_before_yesterday]

  # The words for an hour of the clock, `24 Uhr`, of which French says its own of a
  # length of time as well.
  @clock_hours Language.words(:time_of_day_clock_hours)
  @no_hour Language.words(:time_of_day_no_hour)
  @hours Language.words(:time_of_day_hours_after_at)

  @date_fields [:year, :quarter, :month, :week, :day, :day_of_week]

  @doc false
  @spec join([Token.t()], String.t(), Locales.tag()) :: [Token.t()]
  def join(tokens, text, lexicon) do
    phrases = Lexicon.at(lexicon)

    tokens
    |> pointed_times(text, phrases)
    |> words(nil, List.flatten(phrases))
    |> join_times(%{
      phrases: phrases,
      to: phrases_to(phrases, Language.get(:times_of_day_to, Locales.language(lexicon), [])),
      openings: Lexicon.range_openings(lexicon),
      on: Lexicon.on_day(lexicon),
      articles: Lexicon.date_articles(lexicon)
    })
  end

  # Where `at` is said as `to` is, `a las` and `alle`.
  defp phrases_to(phrases, to) do
    Enum.filter(phrases, &(hd(&1) in to))
  end

  @doc false
  # `Friday at 24:00`, `Freitag um 24 Uhr`, `金曜日24時`: midnight at the end of the day.
  @spec midnights([Token.t()], Locales.tag()) :: [Token.t()]
  def midnights(tokens, locale) do
    midnights(tokens, nil, List.flatten(Lexicon.at(locale)))
  end

  defp midnights([%Token{kind: :number, value: 24, length: 2} = number | rest], previous, at) do
    case midnight(rest, previous in at) do
      {[_ | _] = taken, rest} ->
        time = Token.new(:temporal, %{hour: 0, end_of_day: true}, "24:00")

        [Token.covering(time, [number | taken]) | midnights(rest, nil, at)]

      :error ->
        [number | midnights(rest, nil, at)]
    end
  end

  defp midnights([token | rest], _previous, at) do
    [token | midnights(rest, String.downcase(token.source), at)]
  end

  defp midnights([], _previous, _at) do
    []
  end

  defp midnight([%Token{source: ":"} = colon, %Token{value: 0, length: 2} = zero | rest], _at?) do
    {[colon, zero], rest}
  end

  defp midnight([%Token{source: hour} = word | rest], at?) do
    if hour in @clock_hours or (at? and hour in @hours) do
      {[word], rest}
    else
      :error
    end
  end

  defp midnight([], _at?) do
    :error
  end

  defp words([], _previous, _at) do
    []
  end

  defp words([%Token{kind: :unit} = token | rest], previous, at) do
    if String.downcase(token.source) in at and not measured?(previous, rest) do
      [%{token | kind: :word, value: token.source} | words(rest, token, at)]
    else
      [token | words(rest, token, at)]
    end
  end

  defp words([token | rest], _previous, at) do
    [token | words(rest, token, at)]
  end

  # `Tisch für 5 um 18 Uhr` is a table for five, so what follows is asked first.
  defp measured?(previous, [next | _rest]) do
    not time?(next) and measured?(previous)
  end

  defp measured?(previous, []) do
    measured?(previous)
  end

  defp measured?(%Token{kind: kind, source: source}) do
    kind in [:number, :keyword, :operator] or source == ")"
  end

  defp measured?(nil) do
    false
  end

  defp pointed_times([], _text, _phrases) do
    []
  end

  defp pointed_times([token | rest], text, phrases) do
    if day?(token) do
      [token | time_on_day(rest, text, phrases)]
    else
      [token | pointed_times(rest, text, phrases)]
    end
  end

  defp time_on_day(tokens, text, phrases) do
    phrase = Enum.find(phrases, [], &(opening(tokens, &1) == &1))
    {opening, rest} = Enum.split(tokens, length(phrase))

    rest =
      rest
      |> pointed_time(phrase, text)
      |> pointed_times(text, phrases)

    opening ++ rest
  end

  defp pointed_time([%Token{kind: :number, start: start} = number | rest], [_ | _] = phrase, text)
       when is_integer(start) do
    source = binary_part(text, start, number.length)

    case PointedTime.fields(source) do
      {:ok, fields} -> pointed_range(number, fields, source, rest, text)
      :error -> hour_on_day([number | rest], phrase)
    end
  end

  defp pointed_time(tokens, _phrase, _text) do
    tokens
  end

  # `tomorrow at 9`, `morgen um 9`
  defp hour_on_day([%Token{kind: :number, value: hour} = number | rest] = tokens, phrase)
       when hour in 0..23 and phrase not in @no_hour do
    if number.length <= 2 and ends?(rest) and not match?([%Token{kind: :temporal} | _], rest) do
      [%{number | kind: :temporal, value: %{hour: hour, minute: 0}} | rest]
    else
      tokens
    end
  end

  defp hour_on_day(tokens, _phrase) do
    tokens
  end

  # `tomorrow at 14.30-16.00`
  defp pointed_range(
         number,
         fields,
         source,
         [%Token{value: joiner} = join, %Token{kind: :number, start: start} = far | rest] =
           after_time,
         text
       )
       when joiner in [:minus, :to] and is_integer(start) do
    far_source = binary_part(text, start, far.length)
    far_fields = PointedTime.fields(far_source)

    if match?({:ok, _fields}, far_fields) and ends?(rest) do
      {:ok, far_fields} = far_fields

      [
        %{number | kind: :temporal, value: fields, source: source},
        %{join | kind: :keyword, value: :to},
        %{far | kind: :temporal, value: far_fields, source: far_source} | rest
      ]
    else
      [as_time(number, fields, source, after_time) | after_time]
    end
  end

  defp pointed_range(number, fields, source, rest, _text) do
    [as_time(number, fields, source, rest) | rest]
  end

  # `tomorrow at 2.50 km` is no time.
  defp as_time(number, fields, source, rest) do
    if ends?(rest) do
      %{number | kind: :temporal, value: fields, source: source}
    else
      number
    end
  end

  defp ends?([%Token{kind: :operator, value: operator} | _rest]) do
    operator in [:plus, :minus, :rparen]
  end

  defp ends?([%Token{kind: kind, source: source} | _rest]) do
    kind in [:word, :keyword, :temporal] and source =~ ~r/^[\p{L},;!?]/u
  end

  defp ends?([]) do
    true
  end

  defp opening(tokens, phrase) do
    tokens
    |> Enum.take(length(phrase))
    |> Enum.map(&String.downcase(&1.source))
  end

  defp join_times([], _words) do
    []
  end

  defp join_times([token | rest] = tokens, words) do
    case time_after(token, rest, words) do
      {:ok, count} ->
        {covered, rest} = Enum.split(rest, count)

        [joined(token, covered) | join_times(rest, words)]

      :error ->
        join_day(tokens, words)
    end
  end

  # `9am to 5pm tomorrow` is on the day from its start, and its end is left a
  # time, which `22:00 to 6:00 tomorrow` has on the day after.
  # `de 9:00 a las 18:00 mañana` has two words between them.
  defp join_day([from | rest] = tokens, words) do
    case Enum.split(rest, to_length(rest, words.to)) do
      {[_to | _article] = to, [far | after_far]} -> join_days(from, to, far, after_far, words)
      _no_range -> join_day_to(from, tl(tokens), words)
    end
  end

  defp to_length(rest, phrases) do
    phrase = Enum.find(phrases, &(opening(rest, &1) == &1))

    cond do
      phrase -> length(phrase)
      match?([%Token{value: :to} | _rest], rest) -> 1
      true -> 0
    end
  end

  defp join_days(from, to, far, rest, words) do
    count = day_after(rest, words)

    if time?(from) and time?(far) and count > 0 do
      {covered, rest} = Enum.split(rest, count)
      day = List.last(covered)
      source = Enum.map_join([far | covered], " ", & &1.source)

      [
        %{from | value: at(day.value, from.value)}
        | to ++
            [
              Token.covering(Token.new(:temporal, far.value, source), [far | covered])
              | join_times(rest, words)
            ]
      ]
    else
      join_day_to(from, to ++ [far | rest], words)
    end
  end

  # `6 PM tomorrow`, `6 PM on June 15, 2026`.
  defp join_day_to(token, rest, words) do
    count = day_after(rest, words)

    if time?(token) and count > 0 do
      {covered, rest} = Enum.split(rest, count)
      day = List.last(covered)
      all = [token | covered]
      source = Enum.map_join(all, " ", & &1.source)

      [
        Token.covering(Token.new(:temporal, at(day.value, token.value), source), all)
        | join_times(rest, words)
      ]
    else
      [token | join_times(rest, words)]
    end
  end

  # How many tokens it takes to reach the end of the day a time is on. One with
  # a time of its own after it is that time's: `6 PM, June 16 7 PM`.
  defp day_after([%Token{} = word | rest], words) do
    cond do
      day?(word) -> day_alone(rest, 1, words)
      String.downcase(word.source) in ["," | words.on] -> day_after_article(rest, words)
      true -> 0
    end
  end

  defp day_after([], _words) do
    0
  end

  # `9am on the 15th`
  defp day_after_article([%Token{} = article, day | rest], words) do
    count = day_after_word([day | rest], words)

    if count > 0 and String.downcase(article.source) in words.articles do
      count + 1
    else
      day_after_word([article, day | rest], words)
    end
  end

  defp day_after_article(tokens, words) do
    day_after_word(tokens, words)
  end

  defp day_after_word([%Token{} = day | rest], words) do
    if day?(day) do
      day_alone(rest, 2, words)
    else
      0
    end
  end

  defp day_after_word([], _words) do
    0
  end

  defp day_alone(rest, count, words) do
    if time_after_phrase(rest, []) || Enum.any?(words.phrases, &time_after_phrase(rest, &1)) do
      0
    else
      count
    end
  end

  # How many tokens it takes to reach the end of the time a day is given.
  defp time_after(token, rest, words) do
    if day?(token) do
      Enum.find_value(
        [[], [","] | words.phrases],
        range_after(rest, words),
        &time_after_phrase(rest, &1)
      )
    else
      :error
    end
  end

  defp time_after_phrase(tokens, phrase) do
    rest = Enum.drop(tokens, length(phrase))

    if opening(tokens, phrase) == phrase and match?([_ | _], rest) and time?(hd(rest)) do
      {:ok, length(phrase) + 1}
    end
  end

  # `tomorrow from 9:00 to 17:00`. The word opens a range here and nothing else.
  defp range_after([opening, from, %Token{value: :to}, to | _rest], words) do
    if String.downcase(opening.source) in words.openings and time?(from) and time?(to) do
      {:ok, 2}
    else
      :error
    end
  end

  defp range_after(_tokens, _words) do
    :error
  end

  # A date in full is a map of fields as a time is, so the two make one map,
  # which is what the parser gives for a phrase it reads whole. A day named
  # from today has no fields until the line is worked out.
  defp joined(%Token{value: day} = token, covered) do
    %Token{value: time} = List.last(covered)
    all = [token | covered]

    :temporal
    |> Token.new(at(day, time), Enum.map_join(all, " ", & &1.source))
    |> Token.covering(all)
  end

  defp at(day, %{end_of_day: true}) do
    {:at, day, %{hour: 24, minute: 0}}
  end

  defp at(day, time) when is_map(day) do
    Map.merge(day, time)
  end

  defp at(day, time) do
    {:at, day, time}
  end

  defp day?(%Token{kind: :temporal, value: {:deictic, moment}}) do
    moment in @days
  end

  defp day?(%Token{kind: :temporal, value: {:period_day, _period, _day}}) do
    true
  end

  defp day?(%Token{kind: :temporal, value: %{day: _day} = fields}) do
    not is_map_key(fields, :hour)
  end

  # A weekday that `Reckon.Tokenizer.NamedDays` has read as one day.
  defp day?(%Token{kind: :temporal, value: %{day_of_week: _weekday, relative: _side} = fields}) do
    not is_map_key(fields, :hour)
  end

  defp day?(_token) do
    false
  end

  defp time?(%Token{kind: :temporal, value: %{hour: _hour} = fields}) do
    not Enum.any?(@date_fields, &is_map_key(fields, &1))
  end

  defp time?(_token) do
    false
  end
end
