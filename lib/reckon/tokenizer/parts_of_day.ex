defmodule Reckon.Tokenizer.PartsOfDay do
  @moduledoc false

  # The part of the day that one day has: `Monday morning`, `Montagabend`, `demain
  # soir`, `el lunes por la noche`, `明日の朝`, and the ones that say their day
  # themselves, `tonight`, `heute Nacht`, `anoche`, `今朝`.
  #
  # A day and its part are one token, `{:day_part, day, part}`. With a time beside
  # them the part says which half of the day the time is in, and is gone: `Friday
  # evening at 7` is Friday at 19:00. A time that is not in the part is left where it
  # is, and the line is refused.
  #
  # A line that repeats has its parts read by `Reckon.Temporal.Recurrence.DayParts`,
  # whose words these are.

  import Reckon.Language, only: [said?: 3, trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Plain, Token}
  alias Reckon.Temporal.Recurrence.{DayParts, Habits}
  alias Reckon.Tokenizer.{BareDays, Spelled}

  @at_hour Language.words(:parts_of_day_at)

  @days [:today, :tomorrow, :yesterday, :day_after_tomorrow, :day_before_yesterday]
  @date_fields [:year, :quarter, :month, :week, :day, :day_of_week]

  @hour_and_day ~r/^\d{1,2} \p{L}+$/u

  @until Language.words(:parts_of_day_until)

  # The hour that the night is over.
  @night_ends 6

  @offsets %{-1 => :yesterday, 0 => :today, 1 => :tomorrow}

  # What a number can count beside `tonight` without making it a remark.
  @lengths ~w(day week month year)
  @moving [:plus, :minus, :after, :before]

  @doc false
  # The line with `Montagabend` as `Montag Abend`, unless it is the name of something.
  @spec apart(String.t(), Locales.tag(), [String.t()]) :: {String.t(), [Plain.replacement()]}
  def apart(text, locale, variables) do
    if String.contains?(text, "=") do
      {text, []}
    else
      apart_in(Locales.language(locale), text, Enum.map(variables, &String.downcase/1))
    end
  end

  # `月曜の夜` leaves out the last letter of `月曜日`.
  defp apart_in(language, text, names) when trait?(language, :particles) do
    {short, last} = Language.fetch!(:parts_of_day_short_weekday, language)

    short
    |> Regex.scan(text, return: :index)
    |> Enum.map(&hd/1)
    |> Enum.reject(fn _place -> Enum.any?(names, &(&1 =~ short)) end)
    |> Enum.map(fn {start, length} = place -> {start, length, slice(text, place) <> last} end)
    |> Spelled.written(text)
  end

  # `Montagabend` and `Montagabends`, whose day and part the scanner reads apart.
  defp apart_in(language, text, names) do
    case Language.fetch(:parts_of_day_compound, language) do
      {:ok, compound} -> in_two(compound, text, names)
      :error -> {text, []}
    end
  end

  defp in_two({pattern, small}, text, names) do
    pattern
    |> Regex.scan(text, return: :index)
    |> Enum.reject(fn [whole | _parts] -> String.downcase(slice(text, whole)) in names end)
    |> Enum.map(fn [{start, length}, day, part, plural] ->
      part = part(slice(text, part), slice(text, plural), small)

      {start, length, "#{slice(text, day)} #{part}"}
    end)
    |> Spelled.written(text)
  end

  # `Montag Abend`, `Montag abends`
  defp part(part, "", small) do
    part = String.downcase(part)

    if part in small do
      part
    else
      String.capitalize(part)
    end
  end

  defp part(part, plural, _small) do
    String.downcase(part <> plural)
  end

  defp slice(text, {start, length}) do
    binary_part(text, start, length)
  end

  @doc false
  # The days that parts of them were named with, for what counts in whole days.
  @spec whole_days([Token.t()]) :: [Token.t()]
  def whole_days(tokens) do
    Enum.map(tokens, fn
      %Token{value: {:day_part, day, _part}} = token -> %{token | value: day}
      token -> token
    end)
  end

  @doc false
  @spec join([Token.t()], Locales.tag(), [String.t()]) :: [Token.t()]
  def join(tokens, locale, variables) do
    tokens = hour_before_day(tokens, nil, List.flatten(Lexicon.at(locale)))

    if BareDays.repeats?(tokens, locale) do
      tokens
    else
      language = Locales.language(locale)

      context = %{
        locale: locale,
        language: language,
        at: Lexicon.at(locale),
        openings: Lexicon.range_openings(locale),
        on: ["," | Lexicon.on_day(locale)] ++ Lexicon.date_articles(locale),
        variables: variables
      }

      tokens
      |> named_days(context)
      |> joined([], context)
      |> through_days(locale)
    end
  end

  # `dinner at 7 Friday`, whose 7 is no day of the month.
  defp hour_before_day(
         [%Token{kind: :temporal, value: %{day: hour, day_of_week: weekday}} = token | rest],
         previous,
         at
       )
       when hour in 1..23 do
    if previous in at and String.match?(token.source, @hour_and_day) do
      day = %{relative: :this, calendar: token.value.calendar, day_of_week: weekday}
      [hour_source, day_source] = String.split(token.source, " ", parts: 2)
      length = byte_size(hour_source)

      [
        placed(as_time(token, hour), hour_source, 0, length),
        placed(%{token | value: day}, day_source, length + 1, token.length - length - 1)
        | hour_before_day(rest, nil, at)
      ]
    else
      [token | hour_before_day(rest, nil, at)]
    end
  end

  defp hour_before_day(
         [%Token{kind: :number, value: hour, length: length} = token, %Token{} = day | rest],
         previous,
         at
       )
       when hour in 1..23 and length <= 2 do
    if previous in @at_hour and previous in at and day?(day) do
      [as_time(token, hour), day | hour_before_day(rest, nil, at)]
    else
      [token | hour_before_day([day | rest], nil, at)]
    end
  end

  defp hour_before_day([token | rest], _previous, at) do
    [token | hour_before_day(rest, String.downcase(token.source), at)]
  end

  defp hour_before_day([], _previous, _at) do
    []
  end

  defp placed(%Token{start: nil} = token, source, _from, _length) do
    %{token | source: source}
  end

  defp placed(%Token{start: start} = token, source, from, length) do
    %{token | source: source, start: start + from, length: length}
  end

  # `riunione mensile l'ultimo venerdì fino al 24 dicembre` is a day that comes round.
  defp through_days(tokens, locale) do
    if Enum.any?(tokens, &Habits.word?(&1, locale)) or placed_weekday?(tokens, locale) do
      tokens
    else
      through(tokens, Locales.language(locale))
    end
  end

  # `le dernier vendredi jusqu'au 24 décembre`
  defp placed_weekday?(tokens, locale) do
    tokens
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.any?(fn [place, day] ->
      place.kind == :word and match?(%{day_of_week: _weekday}, day.value) and
        Lexicon.ordinal(spoken(place), locale) != :error
    end)
  end

  # `月曜日から金曜日[まで]`. A particle is a word until the days beside it are read, and
  # `明日から金曜日` would be the first Friday from tomorrow. What is asked of the two,
  # `まで何日`, is read by `Reckon.Temporal.Countdown`.
  defp through([%Token{} = from, %Token{said: :from} = word, %Token{} = to | rest], language)
       when trait?(language, :particles) do
    if whole_day?(from) and whole_day?(to) and Enum.map(rest, & &1.said) in [[], [:until]] do
      [from, %{word | kind: :keyword, value: :to, source: "–"} | through([to | rest], language)]
    else
      [from | through([word, to | rest], language)]
    end
  end

  # `Monday morning until Wednesday evening`, whose parts were in the way before.
  defp through(
         [%Token{} = from, %Token{value: :before, source: up_to} = word, %Token{} = to | rest],
         language
       )
       when said?(language, up_to, :parts_of_day_up_to) do
    if whole_day?(from) and whole_day?(to) do
      [from, %{word | kind: :keyword, value: :to} | through([to | rest], language)]
    else
      [from | through([word, to | rest], language)]
    end
  end

  # `desde el viernes hasta el domingo`, `de lundi jusqu'à vendredi`
  defp through([%Token{} = from, %Token{} = word | rest], language)
       when trait?(language, :from_and_to_with_articles) do
    days =
      Enum.drop_while(rest, &(spoken(&1) in Language.fetch!(:parts_of_day_articles, language)))

    to = List.first(days)

    if spoken(word) in @until and whole_day?(from) and whole_day?(to) do
      # `de lundi` counts the Mondays where it finds the word itself.
      word = %{word | kind: :keyword, value: :to, source: "–", alternatives: []}

      [from, word | through(days, language)]
    else
      [from | through([word | rest], language)]
    end
  end

  defp through([token | rest], language) do
    [token | through(rest, language)]
  end

  defp through([], _language) do
    []
  end

  defp whole_day?(%Token{value: {:day_part, _day, _part}}) do
    true
  end

  defp whole_day?(token) do
    day?(token)
  end

  # ── The parts that say their day ──

  # Beside an amount `tonight` is a remark, as any other word is: `dinner tonight
  # $20`, `ran 5 km this morning`.
  defp named_days(tokens, context) do
    named = named(tokens, [], context)

    if named == tokens or not Enum.any?(remaining(named, context), &amount?/1) do
      named
    else
      tokens
    end
  end

  # `done` is the line so far, last first, since a time may be before the day: `5pm
  # tonight`, `minuit ce soir`.
  defp named([], done, _context) do
    Enum.reverse(done)
  end

  defp named([%Token{} = token | rest] = tokens, done, context) do
    case day_said(tokens, context) do
      {offset, part, count} ->
        {taken, rest} = Enum.split(tokens, count)
        day = {:deictic, Map.fetch!(@offsets, offset)}
        {made, rest} = with_time(day, part, taken, rest, context)
        {made, done} = after_time(made, part, done, context)

        named(rest, Enum.reverse(made, done), context)

      nil ->
        named(rest, [token | done], context)
    end
  end

  defp day_said([%Token{} = token | rest] = tokens, context) do
    said = spoken(token)

    cond do
      token.source in context.variables ->
        nil

      is_map_key(context_names(context), said) ->
        {offset, part} = Map.fetch!(context_names(context), said)
        {offset, part, 1}

      phrase =
          Enum.find(
            Language.fetch!(:parts_of_day_last_night, context.language),
            &starts?(tokens, &1)
          ) ->
        {-1, :night, length(phrase)}

      said in Language.fetch!(:parts_of_day_this, context.language) ->
        this(rest, context)

      true ->
        nil
    end
  end

  defp context_names(%{language: language}) do
    Language.fetch!(:parts_of_day_named, language)
  end

  defp this([%Token{} = word | _rest], context) do
    part = DayParts.named_by(word, context.locale)

    if not is_nil(part) and not many?(word, context) do
      {0, part, 2}
    end
  end

  defp this([], _context) do
    nil
  end

  # The amounts that are neither a length moved from the day nor the hour of `this evening
  # until 9`.
  defp remaining(tokens, context) do
    tokens = without_hour(tokens, context)

    if Enum.any?(tokens, &(&1.value in @moving)) do
      without_lengths(tokens)
    else
      tokens
    end
  end

  defp without_hour(tokens, context) do
    case Enum.reverse(tokens) do
      [%Token{kind: :number, value: hour}, %Token{} = side | before] when hour in 1..12 ->
        if side?(side, :times_of_day_sides, context) do
          Enum.reverse(before)
        else
          tokens
        end

      _no_hour ->
        tokens
    end
  end

  defp side?(token, table, %{language: language}) do
    word = spoken(token)

    table
    |> Language.fetch!(language)
    |> Enum.any?(fn {_side, words} -> word in words end)
  end

  defp without_lengths([%Token{kind: :number}, %Token{kind: :unit, value: unit} | rest])
       when unit in @lengths do
    without_lengths(rest)
  end

  defp without_lengths([token | rest]) do
    [token | without_lengths(rest)]
  end

  defp without_lengths([]) do
    []
  end

  defp amount?(%Token{kind: kind}) do
    kind in [:number, :money, :percentage, :currency]
  end

  # ── The part beside a day ──

  # `done` is the line so far, last first.
  defp joined([], done, _context) do
    Enum.reverse(done)
  end

  defp joined(tokens, done, %{language: language} = context) when trait?(language, :particles) do
    case moved_part(tokens, context) do
      {made, rest} -> joined(rest, Enum.reverse(made, done), context)
      nil -> joined_day(tokens, done, context)
    end
  end

  defp joined(tokens, done, context) do
    joined_day(tokens, done, context)
  end

  defp joined_day([%Token{} = token | rest] = tokens, done, context) do
    case next_day_part(tokens, context) || part_of(tokens, context) ||
           day_and_part(token, rest, context) do
      {{side, words}, day, part, count} ->
        {taken, rest} = Enum.split(tokens, count)
        {made, rest} = with_time(day, part, Enum.drop(taken, words), rest, context)

        joined(rest, Enum.reverse(moved(side, Enum.take(taken, words)) ++ made, done), context)

      {day, part, count} ->
        {taken, rest} = Enum.split(tokens, count)
        {made, rest} = with_time(day, part, taken, rest, context)
        {made, done} = after_time(made, part, done, context)

        joined(rest, Enum.reverse(made, done), context)

      nil ->
        joined(rest, [token | done], context)
    end
  end

  # `6月7日の3日前の晩` and `3日前の晩`, which is counted from today. The part is that of the
  # day the line begins from, and is kept as it moves.
  defp moved_part([%Token{} = day, %Token{said: :of} | rest], context) do
    if day?(day) do
      with {part, moved, rest} <- length_and_part(rest, context) do
        {made, rest} = with_time(day.value, part, [day], rest, context)

        {moved ++ made, rest}
      end
    end
  end

  defp moved_part(tokens, context) do
    with {part, moved, rest} <- length_and_part(tokens, context) do
      today = Token.new(:temporal, {:deictic, :today}, "")
      {made, rest} = with_time(today.value, part, [today], rest, context)

      {moved ++ made, rest}
    end
  end

  defp length_and_part(
         [
           %Token{kind: :number} = count,
           %Token{kind: :unit, value: unit} = length,
           %Token{value: side} = way,
           %Token{said: :of},
           %Token{} = word | rest
         ],
         context
       )
       when unit in @lengths and side in [:before, :after] do
    part = DayParts.named_by(word, context.locale)

    if not is_nil(part) do
      {part, [count, length, way], rest}
    end
  end

  defp length_and_part(_tokens, _context) do
    nil
  end

  defp day_and_part(token, rest, context) do
    if day?(token) and not DayParts.habit?(token, rest, context.locale) do
      beside(token, rest, DayParts.beside_day(rest, context.locale), context)
    end
  end

  defp beside(_token, _rest, nil, _context) do
    nil
  end

  # `combien de nuits du 1er au 5 juin` counts them, and `Monday mornings` and `Monday
  # morning and evening` are no one part of a day.
  defp beside(token, rest, {part, count}, context) do
    word = Enum.at(rest, count - 1)

    if not many?(word, context) and not another?(Enum.drop(rest, count), context) do
      {token.value, part, count + 1}
    end
  end

  defp many?(%Token{} = word, %{language: language}) when trait?(language, :plural_in_s) do
    String.ends_with?(spoken(word), "s")
  end

  defp many?(_word, _context) do
    false
  end

  defp another?([link | rest], context) do
    DayParts.link?(link) and not is_nil(DayParts.beside_day(rest, context.locale))
  end

  defp another?([], _context) do
    false
  end

  # `the morning after Christmas`, `der Abend vor Weihnachten`: that of the next day or
  # of the day before.
  defp next_day_part([%Token{} = day, %Token{} = word | rest], %{language: language} = context)
       when trait?(language, :particles) do
    {words, count} =
      if word.said == :of do
        {rest, 2}
      else
        {[word | rest], 1}
      end

    if day?(day) do
      # What moves the day is said after it, and so nothing of it is before the day.
      with {side, part, said} <- side_and_part(words, context) do
        {{side, 0}, day.value, part, count + said}
      end
    end
  end

  defp next_day_part([%Token{} = word | rest], context) do
    part = DayParts.named_by(word, context.locale)

    side =
      Enum.find(
        Language.fetch!(:parts_of_day_beside, context.language),
        &starts?(rest, elem(&1, 0))
      )

    if not is_nil(part) and not many?(word, context) and not is_nil(side) do
      {phrase, direction} = side

      with {day, part, count} <- of_day(Enum.drop(rest, length(phrase)), part, 0, context) do
        words = count - 1 + length(phrase) + 1

        {{direction, words}, day, part, words + 1}
      end
    end
  end

  defp next_day_part(_tokens, _context) do
    nil
  end

  defp side_and_part(words, context) do
    case Enum.find(
           Language.fetch!(:parts_of_day_beside_days, context.language),
           &starts?(words, elem(&1, 0))
         ) do
      {[_one_word], {side, part}} ->
        {side, part, 1}

      {phrase, side} ->
        part_after(Enum.drop(words, length(phrase)), side, length(phrase), context)

      nil ->
        nil
    end
  end

  defp part_after([%Token{} = word | _rest], side, count, context) do
    part = DayParts.named_by(word, context.locale)

    if not is_nil(part) do
      {side, part, count + 1}
    end
  end

  defp part_after([], _side, _count, _context) do
    nil
  end

  # One day after or before, as the words between say it.
  defp moved(side, words) do
    [
      covered(Token.new(:number, 1, "1"), Enum.take(words, 1)),
      Token.new(:unit, "day", "day"),
      covered(Token.new(:keyword, side, Atom.to_string(side)), Enum.drop(words, 1))
    ]
  end

  defp covered(token, []) do
    token
  end

  defp covered(token, words) do
    Token.covering(token, words)
  end

  defp part_of([%Token{} = word, %Token{} = of | rest], context) do
    part = DayParts.named_by(word, context.locale)

    if not is_nil(part) and not many?(word, context) and
         spoken(of) in Language.fetch!(:parts_of_day_of, context.language) do
      of_day(rest, part, 2, context)
    end
  end

  defp part_of(_tokens, _context) do
    nil
  end

  defp of_day([%Token{} = token | rest], part, count, context) do
    cond do
      day?(token) or timed_day?(token) ->
        {token.value, part, count + 1}

      spoken(token) in Language.fetch!(:parts_of_day_articles, context.language) ->
        of_day(rest, part, count + 1, context)

      true ->
        nil
    end
  end

  defp of_day([], _part, _count, _context) do
    nil
  end

  # ── The time beside both ──

  # `the evening of June 7 at 8`, whose day has its time already.
  defp with_time(%{hour: _hour} = fields, part, taken, rest, _context) do
    {time, day} = Map.split(fields, [:hour, :minute, :second, :time_zone])

    case in_part(%{List.last(taken) | value: time}, part) do
      {:ok, time} -> {[at_hour(day, taken, time)], rest}
      :error -> {[day_part(fields, part, taken)], rest}
    end
  end

  defp with_time(day, part, taken, rest, context) do
    {words, after_words} = opening(rest, context)

    with nil <- hours(day, part, {taken, words}, after_words),
         nil <- time(day, part, {taken, words}, after_words, context) do
      {[day_part(day, part, taken)], rest}
    end
  end

  # What stands between a day and its time: `at`, a comma or the word that opens a
  # range.
  defp opening(rest, context) do
    phrases = [[","] | context.at] ++ Enum.map(context.openings, &[&1])
    phrase = Enum.find(phrases, [], &starts?(rest, &1))

    Enum.split(rest, length(phrase))
  end

  # `Friday evening 7 to 9`, `Monday morning 9-11`
  defp hours(day, part, {taken, words}, [
         %Token{kind: :number, value: from} = near,
         %Token{value: join} = joiner,
         %Token{} = far | rest
       ])
       when join in [:to, :minus] and from in 1..12 do
    joiner = %{joiner | kind: :keyword, value: :to, alternatives: []}
    near = in_part(near, part)
    far = ends?(rest) && far_end(far, near)

    if far do
      {:ok, near} = near

      {[day_token(day, taken ++ words), near, joiner, far], rest}
    end
  end

  defp hours(_day, _part, _taken, _tokens) do
    nil
  end

  # The end is the next time a clock shows it, which may be after midnight.
  defp far_end(%Token{kind: :number, value: hour} = token, {:ok, %Token{value: %{hour: from}}})
       when hour in 1..12 and from < 24 do
    if hour <= from and hour < 12 and hour + 12 > from do
      as_time(token, hour + 12)
    else
      as_time(token, hour)
    end
  end

  defp far_end(token, {:ok, %Token{value: %{hour: from}}}) when from < 24 do
    if time?(token) do
      token
    end
  end

  defp far_end(_token, _no_time) do
    nil
  end

  defp time(day, part, {taken, words}, tokens, context) do
    case {on_no_side(clock(tokens, words), context), opens?(words, context)} do
      {{time, more}, false} -> at_time(day, part, {taken, words, time}, more)
      {{_time, []}, true} -> nil
      {{time, more}, true} -> from_time(day, part, {taken, words, time}, more)
      {nil, _opens?} -> nil
    end
  end

  # `今晩9時まで` and `Monday morning from 9` have the rest of the part, which is kept.
  # `夜22時から2時` has both of its ends.
  defp on_no_side({_time, [%Token{} = word | rest]} = found, context) do
    if not side?(word, :times_of_day_sides_after, context) or
         match?([%Token{kind: :temporal, value: %{hour: _hour}} | _more], rest) do
      found
    end
  end

  defp on_no_side(found, _context) do
    found
  end

  # `Friday evening from 7pm to 9pm`
  defp opens?([%Token{} = word], context) do
    spoken(word) in context.openings and [spoken(word)] not in context.at
  end

  defp opens?(_words, _context) do
    false
  end

  defp clock([%Token{kind: :number, value: hour, length: length} = number | rest], [_ | _])
       when hour in 0..24 and length <= 2 do
    if ends?(rest) do
      {as_time(number, hour), rest}
    end
  end

  defp clock([%Token{} = token | rest], _phrase) do
    if time?(token) do
      {token, rest}
    end
  end

  defp clock([], _phrase) do
    nil
  end

  defp ends?([%Token{kind: kind, value: value} | _rest]) do
    kind in [:word, :keyword, :temporal] or value in [:plus, :minus, :rparen]
  end

  defp ends?([]) do
    true
  end

  # The words between go, since a day with a time against it is one with it.
  defp at_time(day, part, {taken, words, time}, rest) do
    case in_part(time, part) do
      {:ok, %Token{value: %{hour: hour}} = time} when hour < 24 ->
        {[day_token(day, taken ++ words), time], rest}

      {:ok, time} ->
        {[at_hour(day, taken ++ words ++ [time], time)], rest}

      :error ->
        nil
    end
  end

  defp from_time(day, part, {taken, words, time}, rest) do
    case in_part(time, part) do
      {:ok, %Token{value: %{hour: hour}} = time} when hour < 24 ->
        {[day_token(day, taken)] ++ words ++ [time], rest}

      _another_day ->
        nil
    end
  end

  # `7pm Friday evening`, `19 Uhr am Freitagabend`
  defp after_time([%Token{value: {:day_part, day, _part}} = token] = made, part, done, context) do
    {words, before} = Enum.split_while(done, &(spoken(&1) in context.on))

    case past_midnight(before, part, context) || time_before(before, part, context) do
      {:ok, %Token{value: %{hour: hour}} = time, before} when hour < 24 ->
        {[time] ++ Enum.reverse(words) ++ [%{token | value: day}], before}

      {:ok, time, before} ->
        {[at_hour(day, [time, token], time)], before}

      :error ->
        {made, done}
    end
  end

  defp after_time(made, _part, done, _context) do
    {made, done}
  end

  # `10 to 2 on Friday night` ends on the clock of the next day, as `10pm to 2am` does.
  defp past_midnight([far, %Token{} = to, near | before], part, context) do
    if time?(near) and time?(far) and far.value.hour < @night_ends and to?(to, context) do
      to = %{to | kind: :keyword, value: :to, alternatives: []}

      case in_part(near, part) do
        {:ok, %Token{value: %{hour: hour}} = near} when hour in 12..23 ->
          {:ok, far, [to, near | before]}

        _another_part ->
          nil
      end
    end
  end

  defp past_midnight(_before, _part, _context) do
    nil
  end

  defp to?(token, context) do
    token.value == :to or spoken(token) in Language.get(:times_of_day_to, context.language, [])
  end

  # `dinner at 7 Friday evening`
  defp time_before(
         [%Token{kind: :number, value: hour} = number, %Token{} = at | _] = done,
         part,
         context
       )
       when hour in 1..12 do
    if [spoken(at)] in context.at do
      time_before([as_time(number, hour) | tl(done)], part, context)
    else
      :error
    end
  end

  defp time_before([%Token{} = time | before], part, _context) do
    if time?(time) do
      with {:ok, time} <- in_part(time, part) do
        {:ok, time, before}
      end
    else
      :error
    end
  end

  defp time_before([], _part, _context) do
    :error
  end

  defp as_time(number, hour) do
    %{number | kind: :temporal, value: %{hour: hour, minute: 0}, alternatives: []}
  end

  defp in_part(%Token{kind: :number, value: hour} = number, part) do
    number
    |> as_time(hour)
    |> in_part(part)
  end

  defp in_part(%Token{value: %{hour: hour} = fields, source: source} = time, part) do
    settled? = Regex.match?(~r/[ap]\.?\s?m\.?$/iu, source) or hour > 12
    hour = DayParts.hour(part, hour, settled?)

    if DayParts.fits?(part, hour) do
      {:ok, %{time | value: %{fields | hour: hour}}}
    else
      :error
    end
  end

  # ── Tokens ──

  defp day_part(day, part, taken) do
    temporal({:day_part, day, part}, taken)
  end

  defp day_token(day, taken) do
    temporal(day, taken)
  end

  # One in the morning of `Friday night at 1` is on the Saturday, and its hour is 25.
  defp at_hour(day, taken, %Token{value: time}) do
    temporal({:at, day, time}, taken)
  end

  defp temporal(value, taken) do
    :temporal
    |> Token.new(value, Enum.map_join(taken, " ", & &1.source))
    |> Token.covering(taken)
  end

  defp day?(%Token{kind: :temporal, value: {:deictic, moment}}) do
    moment in @days
  end

  defp day?(%Token{kind: :temporal, value: {:period_day, _period, _day}}) do
    true
  end

  defp day?(%Token{kind: :temporal, value: %{} = fields}) do
    not is_map_key(fields, :hour) and
      (is_map_key(fields, :day) or is_map_key(fields, :holiday) or
         (is_map_key(fields, :day_of_week) and is_map_key(fields, :relative)))
  end

  defp day?(_token) do
    false
  end

  defp timed_day?(%Token{kind: :temporal, value: fields}) do
    is_map(fields) and is_map_key(fields, :day) and is_map_key(fields, :hour)
  end

  defp timed_day?(_token) do
    false
  end

  defp time?(%Token{kind: :temporal, value: %{hour: _hour} = fields}) do
    not Enum.any?(@date_fields, &is_map_key(fields, &1))
  end

  defp time?(_token) do
    false
  end

  defp starts?(tokens, words) do
    said =
      tokens
      |> Enum.take(length(words))
      |> Enum.map(&spoken/1)

    said == words
  end

  defp spoken(%Token{source: source}) do
    String.downcase(source)
  end
end
