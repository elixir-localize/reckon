defmodule Reckon.Tokenizer.SpokenSums do
  @moduledoc false

  # Sums whose words are not between two values: `double 40`, `5 squared`,
  # `square root of 16`, `split $90 between 3 people`, `increase 100 by 20%`. Read
  # as remarks, their words left a number that was no answer.
  #
  # The words for what is not worked out here, `cube root of 27` and `log 100`,
  # make a `:malformed` token, which refuses the line.
  #
  # An operator that nobody wrote has an empty source and no place.

  import Reckon.Language, only: [said?: 3, trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token}

  @base ~r/^[xob]/iu

  @dots ~r/^(?:\.{2,}|…)$/u

  @longest 4

  @values [:number, :money, :share, :line_ref, :percentage]
  @amounts [:number, :money, :line_ref]
  @divided [:divide, :per]
  @scales ~w(celsius fahrenheit kelvin)
  @other_scale %{"celsius" => "fahrenheit", "fahrenheit" => "celsius"}
  @degrees %{"c" => "celsius", "f" => "fahrenheit", "k" => "kelvin"}

  # What puts no two points in time together.
  @until Language.words(:spoken_sums_until)
  @no_span Language.words(:spoken_sums_no_span)

  @several_days Language.words(:spoken_sums_weekdays)

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    language = Locales.language(locale)

    tokens
    |> unasked(language)
    |> holidays(Language.get(:spoken_sums_holidays, language, []))
    |> plus_minus(language)
    |> often(language)
    |> based()
    |> unanswered(Language.get(:spoken_sums_unanswered, language, []), language)
    |> verbs(Language.get(:spoken_sums_verbs, language, []))
    |> joined(%{
      before: Language.get(:spoken_sums_before, language, %{}),
      after: Language.get(:spoken_sums_after_number, language, %{}),
      language: language
    })
    |> clock_minutes()
    |> degrees()
    |> unknown_money()
  end

  @doc false
  # Whether the words before a value and after it are those of one of these sums,
  # so that `double forty` has a number in it.
  @spec begins?([String.t()], Locales.tag()) :: boolean()
  def begins?(before, locale) do
    language = Locales.language(locale)
    line = Enum.join(before, " ")

    List.last(before) in verb_names(language) or
      :spoken_sums_before
      |> Language.get(language, %{})
      |> Map.keys()
      |> Enum.any?(&(line == &1 or String.ends_with?(line, " " <> &1)))
  end

  @doc false
  @spec ends?([String.t()], [String.t()], Locales.tag()) :: boolean()
  def ends?(before, rest, locale) do
    language = Locales.language(locale)
    line = Enum.join(rest, " ") <> " "

    (List.last(before) in verb_names(language) and List.first(rest) in joiners(language)) or
      :spoken_sums_after_number
      |> Language.get(language, %{})
      |> Map.keys()
      |> Enum.any?(&String.starts_with?(line, &1 <> " "))
  end

  defp verb_names(language) do
    :spoken_sums_verbs
    |> Language.get(language, [])
    |> Enum.flat_map(fn {names, _joiners, _role} -> names end)
  end

  defp joiners(language) do
    :spoken_sums_verbs
    |> Language.get(language, [])
    |> Enum.flat_map(fn {_names, joiners, _role} -> joiners end)
  end

  defp unasked(tokens, language) do
    names = Language.get(:spoken_sums_unasked, language, [])
    words = named(tokens, language)

    if Enum.any?(names, &holds?(words, &1, language)) do
      refuse(tokens, names)
    else
      tokens
    end
  end

  defp holidays(tokens, names) do
    {years, words} = Enum.split_with(tokens, &year?/1)

    if match?([_year], years) and Enum.all?(words, &(&1.kind in [:word, :keyword])) do
      refuse(tokens, names)
    else
      tokens
    end
  end

  defp year?(%Token{kind: kind, value: value}) do
    kind == :number and is_integer(value) and value in 1000..2999
  end

  # `plus minus 5` is two numbers, and `8 plus minus 5` one.
  defp plus_minus([%Token{} = first, %Token{} = second | rest] = tokens, language) do
    {plus, minus} = Language.get(:spoken_sums_plus_minus, language, {[], []})

    if String.downcase(first.source) in plus and String.downcase(second.source) in minus do
      [first, %{second | kind: :malformed} | rest]
    else
      tokens
    end
  end

  defp plus_minus(tokens, _language) do
    tokens
  end

  # `週に2回` is how often, and not two.
  defp often(
         [%Token{said: each} = length, %Token{said: :at} = particle, count, times],
         language
       )
       when each in [:day, :week, :month, :year] and times.said == :times and
              trait?(language, :particles) do
    [length, particle, count, %{times | kind: :malformed}]
  end

  # `the 80s`, which are no seconds.
  defp often(
         [
           %Token{source: article} = the,
           %Token{value: tens_of, kind: :number} = tens,
           %Token{source: "s"} = years | rest
         ],
         language
       )
       when said?(language, article, :spoken_sums_decade_articles) do
    if tens_of < 100 and Token.flush?(tens, years) do
      [the, %{tens | kind: :malformed}, years | rest]
    else
      [the, tens, years | rest]
    end
  end

  # `5 days left until June` says that it is five, and asks nothing.
  defp often([number, unit | rest] = tokens, language) when unit.kind == :unit do
    words = Enum.map(rest, &String.downcase(&1.source))
    left = Enum.any?(Language.get(:spoken_sums_left_over, language, []), &(&1 in words))

    if number.kind == :number and left and Enum.any?(rest, &(&1.kind == :temporal)) do
      [number, %{unit | kind: :malformed} | rest]
    else
      tokens
    end
  end

  # `il reste 5 jours avant juin`
  defp often([first | rest] = tokens, language) do
    {openings, left} = Language.get(:spoken_sums_there_is_left, language, {[], []})
    word = String.downcase(first.source)

    cond do
      word in openings -> [first | often(rest, language)]
      word in left and match?([_, _ | _], rest) -> days_left(tokens, language)
      true -> tokens
    end
  end

  defp often(tokens, _language) do
    tokens
  end

  # `reste 5 jours avant juin`, and not `reste de 10 divisé par 3`.
  defp days_left([first, number, unit | rest] = tokens, language) do
    if Enum.any?(rest, &(&1.kind == :temporal)) do
      often([number, unit, first | rest], language)
    else
      tokens
    end
  end

  # `0xff` is a number of another base, and no nought.
  defp based([%Token{kind: :number, value: 0} = nought, %Token{kind: :word} = base | rest]) do
    if Token.flush?(nought, base) and base.source =~ @base do
      [%{nought | kind: :malformed}, base | rest]
    else
      [nought, base | based(rest)]
    end
  end

  # Japanese has each point as a token of its own.
  defp based([
         %Token{kind: :number} = from,
         %Token{source: "."} = dot,
         %Token{source: "."} = other | rest
       ]) do
    [from, %{dot | kind: :malformed}, other | rest]
  end

  # `1..5` is a range of something, and not one.
  defp based([%Token{kind: :number} = from, %Token{kind: :word} = dots, to | rest])
       when to.kind == :number do
    if dots.source =~ @dots do
      [from, %{dots | kind: :malformed}, to | rest]
    else
      [from, dots | based([to | rest])]
    end
  end

  # `555-123-4567` and `030-1234567` are telephone numbers.
  defp based([%Token{kind: :number} = first, %Token{value: :minus} = dash, second | rest]) do
    if telephone?([first, dash, second | rest]) do
      [%{first | kind: :malformed}, dash, second | rest]
    else
      [first, dash | based([second | rest])]
    end
  end

  defp based([token | rest]) do
    [token | based(rest)]
  end

  defp based([]) do
    []
  end

  defp telephone?([first, dash, second | rest]) do
    Token.flush?(first, dash) and Token.flush?(dash, second) and
      (grouped?(first, second, rest) or local?(first, second) or area?(second) or
         (area?(first) and second.length >= 4))
  end

  # `555-1234`, which nobody writes for a subtraction: there the smaller comes last.
  defp local?(first, second) do
    [first.length, second.length] == [3, 4] and is_integer(first.value) and
      is_integer(second.value)
  end

  # `030`, whose nought is not kept in its value.
  defp area?(%Token{kind: kind, value: value, length: written}) do
    kind == :number and is_integer(value) and value in 1..999 and
      written > length(Integer.digits(value))
  end

  defp grouped?(first, second, [%Token{value: :minus} = dash, last | _rest]) do
    Token.flush?(second, dash) and Token.flush?(dash, last) and
      [first.length, second.length, last.length] == [3, 3, 4]
  end

  defp grouped?(_first, _second, _rest) do
    false
  end

  defp unanswered(tokens, names, language) do
    words = named(tokens, language)

    if Enum.any?(tokens, &(&1.kind in [:number, :percentage, :temporal])) and
         Enum.any?(names, &holds?(words, &1, language)) do
      refuse(tokens, names)
    else
      tokens
    end
  end

  defp holds?(words, name, language) when trait?(language, :particles) do
    String.contains?(words, name)
  end

  defp holds?(words, name, _language) do
    String.contains?(" " <> words <> " ", " " <> name <> " ")
  end

  # The longest word of a name that is one on the line, which is a word of
  # nothing else. In `numéro de semaine du 5 juin` the week is part of a date.
  defp refuse(tokens, names) do
    written = Enum.map(tokens, &String.downcase(&1.source))
    telling = Enum.map(names, &telling_word(&1, written))

    Enum.map(tokens, &refused(&1, telling))
  end

  defp refused(%Token{kind: kind, source: source} = token, telling)
       when kind in [:word, :unit] do
    if String.downcase(source) in telling do
      %{token | kind: :malformed}
    else
      token
    end
  end

  defp refused(token, _telling) do
    token
  end

  defp telling_word(name, written) do
    name
    |> String.split(" ")
    |> Enum.sort_by(&String.length/1, :desc)
    |> Enum.find(&(&1 in written))
  end

  # `split $90 between 3 people`
  defp verbs([%Token{source: source} = verb | rest] = tokens, verbs) do
    word = String.downcase(source)

    case Enum.find(verbs, fn {names, _joiners, _role} -> word in names end) do
      {_names, joiners, role} -> [%{verb | kind: :word} | done(rest, joiners, role)]
      nil -> tokens
    end
  end

  defp verbs([], _verbs) do
    []
  end

  defp done([amount, joiner | rest] = tokens, joiners, role) do
    {operator, rest} = done_by(joiner, rest, joiners, role)

    cond do
      amount.kind in @amounts and not is_nil(operator) -> [amount, operator | rest]
      amount.kind in [:word, :keyword] -> [amount | done([joiner | rest], joiners, role)]
      true -> tokens
    end
  end

  defp done(tokens, _joiners, _role) do
    tokens
  end

  # The Spanish `en un 20 %` is two words.
  defp done_by(joiner, [%Token{kind: :word} = article, value | rest], joiners, role)
       when value.kind in @values do
    if joins?(joiner, joiners) and joins?(article, joiners) do
      {operator(joiner, role), [value | rest]}
    else
      {nil, [article, value | rest]}
    end
  end

  defp done_by(joiner, [%Token{kind: kind} | _more] = rest, joiners, role) when kind in @values do
    if joins?(joiner, joiners) do
      {operator(joiner, role), rest}
    else
      {nil, rest}
    end
  end

  defp done_by(_joiner, rest, _joiners, _role) do
    {nil, rest}
  end

  defp joins?(%Token{source: source}, joiners) do
    String.downcase(source) in joiners
  end

  defp joined([], _context) do
    []
  end

  defp joined([%Token{kind: :number} = number | rest] = tokens, context) do
    case phrase(rest, context.after, context.language) do
      {{role, by}, taken, rest} ->
        [number, written(taken, role), unwritten(by) | joined(rest, context)]

      nil ->
        times_itself(tokens, context)
    end
  end

  # `小麦粉250gの3倍`
  defp joined(
         [
           %Token{kind: kind} = amount,
           %Token{said: :of} = of,
           %Token{kind: :number} = by,
           %Token{said: :fold} = verb | rest
         ],
         %{language: language} = context
       )
       when kind in [:unit, :money] and trait?(language, :particles) do
    [amount, operator(of, :times), by, %{verb | kind: :word} | joined(rest, context)]
  end

  # `3 m squared` and `16ユーロの平方根`, which may be of the number alone.
  defp joined([%Token{kind: kind} = amount | rest], context) when kind in [:unit, :money] do
    case phrase(rest, context.after, context.language) do
      {{:power, _by}, taken, rest} ->
        [amount | Enum.map(taken, &%{&1 | kind: :malformed}) ++ joined(rest, context)]

      _no_power ->
        [amount | joined(rest, context)]
    end
  end

  defp joined([token | rest] = tokens, context) do
    case operation(phrase(tokens, context.before, context.language)) do
      {:ok, operation, rest} -> operation ++ joined(rest, context)
      :error -> [token | joined(rest, context)]
    end
  end

  # A phrase and what it is done to. The root of `16 m²` is of the metres too,
  # which `√16 m²` does not say, so neither is worked out.
  defp operation(
         {role, taken, [%Token{kind: :number} = number, %Token{kind: :unit} = unit | rest]}
       )
       when role == :root or is_tuple(role) do
    {:ok, Enum.map(taken, &%{&1 | kind: :malformed}) ++ [number, unit], rest}
  end

  defp operation({role, taken, after_phrase}) do
    case operand(after_phrase) do
      {[_ | _] = operand, rest} -> {:ok, done_to(role, taken, operand), rest}
      {[], _rest} -> :error
    end
  end

  defp operation(nil) do
    :error
  end

  # `5の2乗` is five to the second power, and `40の2倍` twice forty.
  defp times_itself(
         [number, %Token{said: :of} = of, %Token{kind: :number} = by, verb | rest],
         %{language: language} = context
       )
       when trait?(language, :particles) do
    case verb.said do
      :power -> [number, operator(of, :power), by, %{verb | kind: :word} | joined(rest, context)]
      :fold -> [number, operator(of, :times), by, %{verb | kind: :word} | joined(rest, context)]
      _other -> [number | joined([of, by, verb | rest], context)]
    end
  end

  defp times_itself([number | rest], context) do
    [number | joined(rest, context)]
  end

  # `cube root of` has been refused, and is not a root of something else.
  defp phrase([%Token{kind: :malformed} | _rest], _phrases, _language) do
    nil
  end

  defp phrase(tokens, phrases, language) do
    Enum.find_value(@longest..1//-1, fn length ->
      {taken, rest} = Enum.split(tokens, length)
      role = Map.get(phrases, named(taken, language))

      if length(taken) == length and not is_nil(role) do
        {role, taken, rest}
      end
    end)
  end

  defp named(tokens, language) when trait?(language, :particles) do
    Enum.map_join(tokens, &String.downcase(&1.source))
  end

  defp named(tokens, _language) do
    Enum.map_join(tokens, " ", &String.downcase(&1.source))
  end

  # A value, or a sum in brackets.
  defp operand([%Token{value: :lparen} | _rest] = tokens) do
    case closing(tokens, 0, 0) do
      nil -> {[], tokens}
      length -> Enum.split(tokens, length)
    end
  end

  defp operand([%Token{kind: kind} = value | rest]) when kind in @values do
    {[value], rest}
  end

  defp operand(tokens) do
    {[], tokens}
  end

  # How many tokens there are to the bracket that closes the first.
  defp closing([%Token{value: :rparen} | _rest], 1, length) do
    length + 1
  end

  defp closing([%Token{value: value} | rest], depth, length) do
    case value do
      :lparen -> closing(rest, depth + 1, length + 1)
      :rparen -> closing(rest, depth - 1, length + 1)
      _inside -> closing(rest, depth, length + 1)
    end
  end

  defp closing([], _depth, _length) do
    nil
  end

  defp done_to(:root, taken, operand) do
    [word(taken) | operand] ++ [Token.new(:operator, :power, ""), unwritten(0.5)]
  end

  defp done_to({:power, by}, taken, operand) do
    [word(taken) | operand] ++ [Token.new(:operator, :power, ""), unwritten(by)]
  end

  defp done_to(times, taken, operand) do
    [written_number(taken, times), Token.new(:operator, :times, "") | operand]
  end

  defp written_number(taken, value) do
    :number
    |> Token.new(value, source(taken))
    |> Token.covering(taken)
  end

  defp written(taken, role) do
    :operator
    |> Token.new(role, source(taken))
    |> Token.covering(taken)
  end

  defp word(taken) do
    :word
    |> Token.new(source(taken), source(taken))
    |> Token.covering(taken)
  end

  defp source(taken) do
    Enum.map_join(taken, " ", & &1.source)
  end

  defp unwritten(number) do
    Token.new(:number, number, "")
  end

  defp operator(token, role) do
    %{token | kind: :operator, value: role, alternatives: []}
  end

  # The `m` of `1h 20m` is a minute, and so is every other on the line.
  defp clock_minutes(tokens) do
    if clock_length?(tokens) do
      Enum.map(tokens, &minute/1)
    else
      tokens
    end
  end

  defp clock_length?([
         %Token{kind: :unit, value: "hour"},
         %Token{kind: :number},
         %Token{kind: :unit, value: "meter", source: "m"} | _rest
       ]) do
    true
  end

  defp clock_length?([_token | rest]) do
    clock_length?(rest)
  end

  defp clock_length?([]) do
    false
  end

  defp minute(%Token{kind: :unit, value: "meter", source: "m"} = token) do
    %{token | value: "minute", alternatives: []}
  end

  defp minute(token) do
    token
  end

  # `摂氏20度` has the scale before its number.
  defp degrees([%Token{value: scale} = name, %Token{kind: :number} = number, degree | rest])
       when scale in @scales and degree.said == :degree do
    degrees([Token.covering(number, [name, number]), %{degree | value: scale} | rest])
  end

  # `20 degrees C`
  defp degrees([%Token{kind: :number} = number, %Token{value: "degree"} = degree, letter | rest])
       when letter.source in ["C", "F", "K"] do
    scale = scale(degree, @degrees[letter(letter.source)])

    degrees([number, Token.covering(scale, [degree, letter]) | rest])
  end

  # `20 Grad in Fahrenheit` is from the other of the two scales.
  defp degrees([
         %Token{kind: :number} = number,
         %Token{value: "degree"} = degree,
         to,
         into | rest
       ])
       when to.value == :to and is_map_key(@other_scale, into.value) do
    [number, %{degree | value: @other_scale[into.value]}, to, into | rest]
  end

  # `180 C to F`, whose letters are the coulomb and the farad elsewhere.
  defp degrees([%Token{kind: :number} = number, from, %Token{value: :to} = to, into | rest]) do
    scales = Enum.map([from, into], &scale_of/1)

    case scales do
      [first, second] when is_binary(first) and is_binary(second) and first != second ->
        [number, scale(from, first), to, scale(into, second) | rest]

      _no_scales ->
        [number, from, to, into | rest]
    end
  end

  defp degrees([token | rest]) do
    [token | degrees(rest)]
  end

  defp degrees([]) do
    []
  end

  defp scale_of(%Token{value: scale}) when scale in @scales do
    scale
  end

  defp scale_of(%Token{source: source}) do
    Map.get(@degrees, letter(source))
  end

  defp letter(source) do
    source
    |> String.trim_leading("°")
    |> String.downcase()
  end

  defp scale(token, name) do
    %{token | kind: :unit, value: name, alternatives: []}
  end

  # `1 btc in usd`, whose first currency is not one that is known. The number
  # alone is no answer to it.
  defp unknown_money([
         %Token{kind: :number} = number,
         %Token{kind: :word} = word,
         %Token{value: :to} = to,
         %Token{kind: kind, source: code} = currency
       ])
       when kind in [:currency, :word] do
    if kind == :currency or match?({:ok, _code}, Localize.Currency.validate_currency(code)) do
      [number, %{word | kind: :malformed}, to, currency]
    else
      [number, word, to, currency]
    end
  end

  # `two Fridays from now` is not now.
  defp unknown_money([%Token{} = day, %Token{value: :after} = from, %Token{} = now | rest]) do
    if String.downcase(day.source) in @several_days and now.value == {:deictic, :now} do
      [%{day | kind: :malformed}, from, now | rest]
    else
      [day | unknown_money([from, now | rest])]
    end
  end

  defp unknown_money([token | rest]) when rest != [] do
    [token | unknown_money(rest)]
  end

  defp unknown_money(tokens) do
    tokens
  end

  @doc false
  # `6pm in 6pm` and `6pm before 8pm` are no length of time. The parser asks,
  # since `Mondays in June` and `Mondays before June` have been read by then.
  @spec apart([Token.t()], Locales.tag()) :: [Token.t()]
  def apart(tokens, locale) do
    if Enum.any?(tokens, &every?(&1, locale)) and not Enum.any?(tokens, &hour?/1) do
      tokens
    else
      {before, from_every} = Enum.split_while(tokens, &(not every?(&1, locale)))

      sides_of_every(before, from_every)
    end
  end

  # The `Morgen` of `jeden Morgen vor 9 Uhr` is no tomorrow, and `vor` is not between two
  # moments.
  defp sides_of_every(before, [every, %Token{value: {:deictic, _day}} = part | rest]) do
    sides_apart(before, false) ++ [every, part | sides_apart(rest, false)]
  end

  defp sides_of_every(before, from_every) do
    sides_apart(before ++ from_every, false)
  end

  # `every June 5 before December 30, 2028` ends with a day, and `every day except
  # Christmas and the day before Easter` leaves one out.
  defp every?(token, locale) do
    Lexicon.every?(String.downcase(token.source), locale)
  end

  defp hour?(token) do
    match?(%Token{value: %{hour: _hour}}, token)
  end

  # `20時間後18時`, whose `後` comes after what it is said of. `18時の20時間後`
  # has been put in the same order by now, and its time was written first.
  defp sides_apart([%Token{said: side} = word, %Token{} = next | rest], _after_moment?)
       when side in [:before, :after] do
    if moment?(next) and next.start > word.start do
      [%{word | kind: :malformed}, next | rest]
    else
      [word | sides_apart([next | rest], false)]
    end
  end

  # `every June 5 until 2030` ends with a year.
  defp sides_apart(
         [%Token{value: %{day: _day} = fields} = day, %Token{} = until, year | rest],
         _after?
       )
       when not is_map_key(fields, :hour) and year.kind == :number and year.value in 1901..9999 do
    if String.downcase(until.source) in @until do
      [day, until | sides_apart([year | rest], false)]
    else
      [day | sides_apart([until, year | rest], true)]
    end
  end

  # `18:00 antes de 19:00`
  defp sides_apart([%Token{} = word, %Token{value: :of} = of, %Token{} = next | rest], true) do
    if moment?(next) and String.downcase(word.source) in @no_span do
      [%{word | kind: :malformed}, of, next | rest]
    else
      [word | sides_apart([of, next | rest], word.kind != :operator)]
    end
  end

  defp sides_apart([%Token{} = word, %Token{} = next | rest], true) do
    source = String.downcase(word.source)

    # `18:00 hasta 20` is not 18:00.
    if (moment?(next) and source in @no_span) or (next.kind == :number and source in @until) do
      [%{word | kind: :malformed}, next | rest]
    else
      # `after 9am and before 5pm` is the hours between them.
      [word | sides_apart([next | rest], word.kind != :operator and word.value != :intersect)]
    end
  end

  defp sides_apart([token | rest], _after_moment?) do
    [token | sides_apart(rest, moment?(token) and not of_a_day?(token, rest))]
  end

  defp sides_apart([], _after_moment?) do
    []
  end

  # `every June 5 before 9am` is hours of that day, `antes de las 9:00` as well.
  defp of_a_day?(token, [%Token{} = side | rest]) do
    [%Token{} = next | _rest] =
      Enum.drop_while(rest, &(&1.kind in [:word, :keyword])) ++ [side]

    not hour?(token) and hour?(next) and not is_map_key(next.value, :day)
  end

  defp of_a_day?(_token, []) do
    false
  end

  defp moment?(%Token{kind: :temporal, value: {:deictic, _day}}) do
    true
  end

  # One Friday is a moment, and `Mondays` are not.
  defp moment?(%Token{kind: :temporal, value: %{} = fields}) do
    is_map_key(fields, :hour) or is_map_key(fields, :day) or is_map_key(fields, :relative)
  end

  defp moment?(_token) do
    false
  end

  @doc false
  # `100 km / 80 km/h`, whose last slash is within its unit.
  @spec bind([Token.t()]) :: [Token.t()]
  def bind([
        %Token{value: divided} = by,
        %Token{kind: :number} = number,
        %Token{kind: :unit} = unit,
        %Token{value: per} = slash,
        %Token{kind: :unit} = each | rest
      ])
      when per in @divided and divided in @divided do
    if slash.kind != :operator or within?(unit, slash, each) do
      [by | bracketed([number, unit, slash, each])] ++ bind(rest)
    else
      [by, number, unit, slash | bind([each | rest])]
    end
  end

  # `€1000 / €20/hour`, `€1000 / €20 an hour`
  def bind([
        %Token{value: divided} = by,
        %Token{kind: :money} = money,
        %Token{value: per} = slash,
        %Token{kind: :unit} = each | rest
      ])
      when per in @divided and divided in @divided do
    if slash.kind != :operator or within?(money, slash, each) do
      [by | bracketed([money, slash, each])] ++ bind(rest)
    else
      [by, money, slash | bind([each | rest])]
    end
  end

  # `300km÷時速100km`, `100000円÷時給2000円`
  def bind([%Token{value: :divide} = by, %Token{kind: :word} = word | rest]) do
    {rate, after_rate} = Enum.split_while(rest, &(&1.source != ""))

    case after_rate do
      [%Token{value: :per} = per, %Token{kind: :unit, source: ""} = each | rest]
      when length(rate) in 1..2 ->
        [%{by | kind: :operator}, word | bracketed(rate ++ [per, each])] ++ bind(rest)

      _no_rate ->
        [by, word | bind(rest)]
    end
  end

  def bind([token | rest]) do
    [token | bind(rest)]
  end

  def bind([]) do
    []
  end

  defp within?(unit, slash, each) do
    Token.flush?(unit, slash) and Token.flush?(slash, each)
  end

  defp bracketed(tokens) do
    [Token.new(:operator, :lparen, "") | tokens] ++ [Token.new(:operator, :rparen, "")]
  end
end
