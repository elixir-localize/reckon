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

  alias Reckon.{Lexicon, Locales, Plain, Token}
  alias Reckon.Temporal.Recurrence.DayParts
  alias Reckon.Tokenizer.{BareDays, Spelled}

  @days [:today, :tomorrow, :yesterday, :day_after_tomorrow, :day_before_yesterday]
  @date_fields [:year, :quarter, :month, :week, :day, :day_of_week]

  # `Montagabend` and `Montagabends`, whose day and part the scanner reads apart.
  @compound ~r/(?<!\p{L})((?:Mon|Diens|Donners|Frei|Sams|Sonn)tag|Mittwoch|Sonnabend)(früh|morgen|vormittag|mittag|nachmittag|abend|nacht)(s?)(?!\p{L})/iu

  @hour_and_day ~r/^\d{1,2} \p{L}+$/u

  @short_weekday ~r/[月火水木金土日]曜(?!日)/u

  # The words that are a day and a part of it, with how far the day is from today.
  @named %{
    en: %{"tonight" => {0, :night}},
    de: %{},
    fr: %{},
    es: %{"anoche" => {-1, :night}},
    ja: %{
      "今朝" => {0, :morning},
      "今晩" => {0, :night},
      "今夜" => {0, :night},
      "昨夜" => {-1, :night},
      "昨晩" => {-1, :night},
      "明朝" => {1, :morning},
      "明晩" => {1, :night}
    }
  }

  # `this morning`, `ce soir`, and `last night`, whose word is not said of others.
  @this %{
    en: ~w(this),
    de: ~w(diesen diese),
    fr: ~w(ce cet cette),
    es: ~w(esta),
    ja: []
  }
  @last_night %{
    en: [~w(last night)],
    de: [~w(letzte nacht)],
    fr: [~w(la nuit dernière), ~w(nuit dernière)],
    es: [~w(la noche pasada)],
    ja: []
  }

  # `the morning of June 7`, `am Abend des 7. Juni`, `le soir du 7 juin`.
  @of %{
    en: ~w(of on),
    de: ~w(des vom am von),
    fr: ~w(du de),
    es: ~w(del de),
    ja: []
  }
  @articles %{en: ~w(the), de: ~w(dem der), fr: ~w(le), es: ~w(el), ja: []}

  # `the morning after`, `la mañana después de`, `クリスマスの翌朝`
  @beside %{
    en: [{~w(after), :after}, {~w(before), :before}],
    de: [{~w(nach), :after}, {~w(vor), :before}],
    fr: [{~w(après), :after}, {~w(avant), :before}],
    es: [
      {~w(después de), :after},
      {~w(después del), :after},
      {~w(antes de), :before},
      {~w(antes del), :before}
    ],
    ja: []
  }

  # `翌朝`, `前の晩` and `前日の夜`, whose last word is the part where it is not one word.
  @beside_japanese [
    {~w(翌朝), {:after, :morning}},
    {~w(翌晩), {:after, :night}},
    {~w(前夜), {:before, :night}},
    {~w(翌日 の), :after},
    {~w(翌日), :after},
    {~w(次 の 日 の), :after},
    {~w(次 の), :after},
    {~w(翌), :after},
    {~w(前日 の), :before},
    {~w(前日), :before},
    {~w(前 の 日 の), :before},
    {~w(前 の), :before}
  ]

  @until ["hasta", "jusqu'à", "jusqu’à", "jusqu'au", "jusqu’au"]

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
  defp apart_in(:ja, text, names) do
    @short_weekday
    |> Regex.scan(text, return: :index)
    |> Enum.map(&hd/1)
    |> Enum.reject(fn _place -> Enum.any?(names, &(&1 =~ @short_weekday)) end)
    |> Enum.map(fn {start, length} = place -> {start, length, slice(text, place) <> "日"} end)
    |> Spelled.written(text)
  end

  defp apart_in(:de, text, names) do
    @compound
    |> Regex.scan(text, return: :index)
    |> Enum.reject(fn [whole | _parts] -> String.downcase(slice(text, whole)) in names end)
    |> Enum.map(fn [{start, length}, day, part, plural] ->
      {start, length, "#{slice(text, day)} #{part(slice(text, part), slice(text, plural))}"}
    end)
    |> Spelled.written(text)
  end

  defp apart_in(_language, text, _names) do
    {text, []}
  end

  # `Montag Abend`, `Montag abends`
  defp part(part, "") do
    if String.downcase(part) == "früh" do
      "früh"
    else
      String.capitalize(part)
    end
  end

  defp part(part, plural) do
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
      |> through(language)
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
    if previous in ["at", "um"] and previous in at and day?(day) do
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

  # `月曜日から金曜日[まで]`. A particle is a word until the days beside it are read, and
  # `明日から金曜日` would be the first Friday from tomorrow. What is asked of the two,
  # `まで何日`, is read by `Reckon.Temporal.Countdown`.
  defp through([%Token{} = from, %Token{source: "から"} = word, %Token{} = to | rest], :ja) do
    if whole_day?(from) and whole_day?(to) and Enum.map(rest, & &1.source) in [[], ["まで"]] do
      [from, %{word | kind: :keyword, value: :to, source: "〜"} | through([to | rest], :ja)]
    else
      [from | through([word, to | rest], :ja)]
    end
  end

  # `Monday morning until Wednesday evening`, whose parts were in the way before.
  defp through([%Token{} = from, %Token{value: :before} = word, %Token{} = to | rest], :en) do
    if whole_day?(from) and whole_day?(to) and spoken(word) in ["until", "till"] do
      [from, %{word | kind: :keyword, value: :to} | through([to | rest], :en)]
    else
      [from | through([word, to | rest], :en)]
    end
  end

  # `desde el viernes hasta el domingo`, `de lundi jusqu'à vendredi`
  defp through([%Token{} = from, %Token{} = word | rest], language)
       when language in [:es, :fr] do
    days = Enum.drop_while(rest, &(spoken(&1) in Map.fetch!(@articles, language)))
    to = List.first(days)

    if spoken(word) in @until and whole_day?(from) and whole_day?(to) do
      # `de lundi` counts the Mondays where it finds the word itself.
      word = %{word | kind: :keyword, value: :to, source: "à", alternatives: []}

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

    if named == tokens or not Enum.any?(remaining(named), &amount?/1) do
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

      phrase = Enum.find(Map.fetch!(@last_night, context.language), &starts?(tokens, &1)) ->
        {-1, :night, length(phrase)}

      said in Map.fetch!(@this, context.language) ->
        this(rest, context)

      true ->
        nil
    end
  end

  defp context_names(%{language: language}) do
    Map.fetch!(@named, language)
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

  # The amounts that are not a length moved from the day.
  defp remaining(tokens) do
    if Enum.any?(tokens, &(&1.value in @moving)) do
      without_lengths(tokens)
    else
      tokens
    end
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

  defp joined(tokens, done, %{language: :ja} = context) do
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
  defp moved_part([%Token{} = day, %Token{source: "の"} | rest], context) do
    if day?(day) do
      with {part, moved, rest} <- length_and_part(rest, context) do
        {made, rest} = with_time(day.value, part, [day], rest, context)

        {moved ++ made, rest}
      end
    end
  end

  defp moved_part(tokens, context) do
    with {part, moved, rest} <- length_and_part(tokens, context) do
      today = Token.new(:temporal, {:deictic, :today}, "今日")
      {made, rest} = with_time(today.value, part, [today], rest, context)

      {moved ++ made, rest}
    end
  end

  defp length_and_part(
         [
           %Token{kind: :number} = count,
           %Token{kind: :unit, value: unit} = length,
           %Token{value: side} = way,
           %Token{source: "の"},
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

  defp many?(%Token{} = word, %{language: language}) when language in [:en, :fr, :es] do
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
  defp next_day_part([%Token{} = day, %Token{} = word | rest], %{language: :ja} = context) do
    {words, count} =
      if word.source == "の" do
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
    side = Enum.find(Map.fetch!(@beside, context.language), &starts?(rest, elem(&1, 0)))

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
    case Enum.find(@beside_japanese, &starts?(words, elem(&1, 0))) do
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
         spoken(of) in Map.fetch!(@of, context.language) do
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

      spoken(token) in Map.fetch!(@articles, context.language) ->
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
    case {clock(tokens, words), opens?(words, context)} do
      {{time, more}, false} -> at_time(day, part, {taken, words, time}, more)
      {{time, more}, true} -> from_time(day, part, {taken, words, time}, more)
      {nil, _opens?} -> nil
    end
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

    case time_before(before, part, context) do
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
