defmodule Reckon.Tokenizer.OperatorWords do
  @moduledoc false

  # The words for a sum, between two values: `12 plus 5`, `12 geteilt durch 5`,
  # `12に5を足す`, and those of a discount or a surcharge, `25 % Rabatt auf 300 €`
  # and `€300の25%引き`.
  #
  # Every one of them is a word of prose elsewhere, `3 times a day` and `2 fois
  # plus grand`, so it is an operator only with a value on both sides of it.
  #
  # A dash that is longer than a hyphen is a minus sign between two values of one
  # kind, `$20 – $5`, and punctuation after a label, `Lunch – $20`.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token, Units}
  alias Reckon.Temporal.Recurrence.{Bounds, Lasting}

  @values [
    :number,
    :money,
    :percentage,
    :share,
    :line_ref,
    :temporal,
    :duration,
    :ordinal
  ]

  @sums [:plus, :minus, :times, :divide]

  # `au moins 5` and `al menos 5` are at least five, and `plus ou moins 5` is a
  # range.

  # What a percentage is of, off or on.
  @bases [:number, :money, :line_ref]

  # The most tokens in one phrase: `de descuento sobre el`.
  @longest 4

  @dashes ["–", "—"]

  # The Japanese verb comes last, after what it is done to: `12に5を足す`.
  @sources Language.words(:operator_words_sources)
  @objects Language.words(:operator_words_objects)

  # What Japanese counts people with: `90ユーロを3人で割る`.
  @people Language.words(:operator_words_people)

  # What it counts things with: `450円が3個`.
  @counters Language.words(:operator_words_counters)

  @of_joined Language.words(:operator_words_of_joined)

  @lengths ~w(minute hour day week month quarter year)

  @doc false
  @spec join([Token.t()], Locales.tag(), MapSet.t(String.t())) :: [Token.t()]
  def join(tokens, locale, names) do
    joined(tokens, nil, %{
      phrases: Lexicon.operator_words(locale),
      names: names,
      signs: signs(locale),
      articles: Language.fetch!(:operator_words_articles, Locales.language(locale)),
      particles?: trait?(Locales.language(locale), :particles),
      locale: locale,
      every?: Enum.any?(tokens, &Lexicon.every?(String.downcase(&1.source), locale)),
      counted?: false
    })
  end

  defp joined([], _before, _context) do
    []
  end

  defp joined([token | rest] = tokens, before, context) do
    context = %{context | counted?: context.counted? or counted?(token, context)}

    case operator(tokens, before, context) do
      {:ok, operator, rest} -> [operator | joined(rest, operator, context)]
      :error -> [token | joined(rest, passed(token, before), context)]
    end
  end

  # A value, or the word that begins a repeat.
  defp counted?(%Token{kind: kind, source: source}, context) do
    kind in @values or Lexicon.every?(String.downcase(source), context.locale)
  end

  # `€90 with a 20% tip plus 5`, whose tip is the name of the percentage.
  defp passed(%Token{kind: :word} = name, %Token{kind: :percentage} = percentage) do
    {:named, percentage, name}
  end

  # `20 % de pourboire plus 5 €`
  defp passed(%Token{value: :of} = word, %Token{kind: :percentage} = percentage) do
    {:named, percentage, word}
  end

  defp passed(%Token{kind: :word} = name, {:named, percentage, %Token{value: :of}}) do
    {:named, percentage, name}
  end

  defp passed(token, _before) do
    token
  end

  defp operator(tokens, {:named, percentage, name}, context) do
    case operator(tokens, percentage, context) do
      {:ok, %Token{value: role}, _rest} = sum when role in @sums -> sum
      _no_sum -> operator(tokens, name, context)
    end
  end

  # `minus 5`, with nothing for it to be taken from. The word is the sign of the
  # value after it.
  defp operator([%Token{kind: :word} = word, next | rest], before, context) do
    if String.downcase(word.source) in context.signs and signed?(before, next, context) do
      {:ok, %{word | kind: :operator, value: :minus}, [next | rest]}
    else
      between([word, next | rest], before, context)
    end
  end

  defp operator(tokens, before, context) do
    between(tokens, before, context)
  end

  defp signed?(before, %Token{} = next, context) do
    next.kind in [:number, :money, :percentage] and not follows?(before, context) and
      not joining?(before, context)
  end

  defp joining?(nil, _context) do
    false
  end

  defp joining?(before, context) do
    Language.word?(:operator_words_no_sign, String.downcase(before.source), context.locale)
  end

  defp follows?(nil, _context) do
    false
  end

  defp follows?(before, context) do
    value?(before, context)
  end

  defp signs(locale) do
    minus = for {word, :minus} <- Lexicon.operator_words(locale), do: word

    Language.fetch!(:operator_words_signs, Locales.language(locale)) ++
      (minus -- Language.words(:operator_words_no_dash))
  end

  defp between(_tokens, nil, _context) do
    :error
  end

  defp between([%Token{source: dash} = token, next | rest], before, _context)
       when dash in @dashes do
    minus(token, before, next, rest)
  end

  # `12 km ^ 5 km` has a length for its power, and is no sixth power of one.
  defp between(
         [
           %Token{value: :power} = power,
           %Token{kind: :number} = number,
           %Token{kind: :unit, value: unit} = again | rest
         ],
         %Token{kind: :unit, value: unit},
         _context
       ) do
    {:ok, %{power | kind: :malformed, alternatives: []}, [number, again | rest]}
  end

  # `10-12 people`, whose hyphen is a minus sign already.
  defp between(
         [%Token{value: :minus} = token, next, %Token{kind: :word} = counted | rest],
         before,
         context
       ) do
    # `every evening 7-9 for 3 weeks` counts nothing.
    hours? =
      context.every? and
        (Lasting.ahead?(counted, context.locale) or excepting?(counted, context.locale) or
           Bounds.opening([counted | rest], context.locale) != :error or
           in_a_month?(rest))

    if not hours? and between_counts?(token, before, next, [counted]) do
      {:ok, %{token | kind: :malformed, alternatives: []}, [next, counted | rest]}
    else
      :error
    end
  end

  defp between(tokens, before, %{particles?: true} = context) do
    with :error <- so_many(tokens, before),
         :error <- reversed(tokens, before, context),
         :error <- verb_last(tokens, before, context) do
      phrase(tokens, before, context)
    end
  end

  defp between(tokens, before, context) do
    phrase(tokens, before, context)
  end

  # `jeden Abend 19-21 im Juni`
  defp in_a_month?(rest) do
    match?([%Token{kind: :temporal} | _], rest)
  end

  defp excepting?(%Token{source: source}, locale) do
    Enum.any?(Lexicon.exceptions(locale), fn {[word | _more], _kind} ->
      word == String.downcase(source)
    end)
  end

  defp minus(token, before, next, rest) do
    cond do
      # `10–12 people` is how many there may be, which is no sum and no number.
      between_counts?(token, before, next, rest) ->
        {:ok, %{token | kind: :malformed}, [next | rest]}

      token.kind == :word and like?(before, next, rest) ->
        {:ok, operator_token(:minus, [token]), [next | rest]}

      true ->
        :error
    end
  end

  defp between_counts?(
         dash,
         %Token{kind: :number, value: from} = before,
         %Token{kind: :number, value: to} = next,
         [%Token{kind: kind} | _rest]
       )
       when kind in [:word, :unit] and is_number(from) and is_number(to) and from < to do
    Token.flush?(before, dash) and Token.flush?(dash, next)
  end

  defp between_counts?(_dash, _before, _next, _rest) do
    false
  end

  # The value of `5 km` ends in a unit, and begins as a number.
  defp like?(%Token{kind: :unit}, %Token{kind: :number}, [%Token{kind: :unit} | _rest]) do
    true
  end

  defp like?(%Token{kind: kind}, %Token{kind: kind}, rest) when kind in [:number, :money] do
    not match?([%Token{kind: :unit} | _rest], rest)
  end

  # `€12 – 5` takes a number from money, which is refused, where `€12 – 5 people`
  # is a remark.
  defp like?(%Token{kind: kind}, %Token{kind: :number}, []) when kind in [:money, :unit] do
    true
  end

  defp like?(%Token{kind: :money}, %Token{kind: :percentage}, _rest) do
    true
  end

  defp like?(_before, _next, _rest) do
    false
  end

  defp phrase(tokens, before, context) do
    with :error <- said(tokens, before, context) do
      unsaid(tokens, before, context)
    end
  end

  # `€90 divided by everyone and 3 more` is not €90.
  defp unsaid(tokens, before, context) do
    {taken, rest} = Enum.split(tokens, 2)

    if role(taken, 2, context) in [:divide, :times] and value?(before, context) and
         Enum.any?(rest, &(&1.kind in @values)) do
      {:ok, %{operator_token(:divide, taken) | kind: :malformed}, rest}
    else
      :error
    end
  end

  defp said(tokens, before, context) do
    Enum.find_value(@longest..1//-1, :error, fn length ->
      {taken, rest} = Enum.split(tokens, length)

      said = role(taken, length, context)
      {article, rest} = article(said, rest, context)
      role = sided(said, before, rest, taken)

      if length > 1 and role in [:on, :off] and unlike?(before, rest) do
        {:ok, %{operator_token(role, taken) | kind: :malformed}, rest}
      else
        read_as(role, taken ++ article, before, rest, context)
      end
    end)
  end

  defp read_as(role, taken, before, rest, context) do
    if not is_nil(role) and
         (between?(role, before, rest, context) or goes_on?(role, before, rest, context)) do
      {:ok, operator_token(role, taken), rest}
    end
  end

  # `20 % de plus que 30 %`, which may be 36% or 50%.
  defp unlike?(%Token{kind: :percentage}, [%Token{kind: :percentage} | _rest]) do
    true
  end

  # `6pm more than €30`, `€20 more than yesterday`
  defp unlike?(%Token{kind: before}, [%Token{kind: next} | _rest])
       when :temporal in [before, next] do
    before in [:unit | @values] and next in @values
  end

  # `20 km/h more than 30`
  defp unlike?(%Token{kind: :unit}, [%Token{kind: :number} | rest]) do
    not match?([%Token{kind: :unit} | _rest], rest)
  end

  defp unlike?(_before, _rest) do
    false
  end

  # `a` is a rate before most amounts, and not where one is taken away.
  defp article(role, [%Token{} = article, %Token{kind: kind} = amount | rest], context)
       when role in @sums and kind in [:number, :money, :percentage] do
    if String.downcase(article.source) in context.articles do
      {[article], [amount | rest]}
    else
      {[], [article, amount | rest]}
    end
  end

  defp article(_role, rest, _context) do
    {[], rest}
  end

  # `split €90 between 3 people plus 5`: the word goes on with the sum, though
  # what it is said of ends in words. `at least 5` and `au moins 5` do not.
  defp goes_on?(role, before, [%Token{} = next | _rest], context)
       when role in [:plus, :minus] do
    context.counted? and next.kind in [:number, :money, :percentage] and
      not joining?(before, context)
  end

  defp goes_on?(_role, _before, _rest, _context) do
    false
  end

  # What so many words say, where there are that many.
  defp role(taken, length, context) do
    if length(taken) == length do
      Map.get(context.phrases, name(taken, context))
    end
  end

  defp name(taken, %{particles?: true}) do
    Enum.map_join(taken, "", & &1.source)
  end

  defp name(taken, _context) do
    Enum.map_join(taken, " ", &spoken/1)
  end

  # `d’acompte` is written `d'acompte` in the tables.
  defp spoken(%Token{source: source}) do
    source
    |> String.downcase()
    |> String.replace("’", "'")
  end

  # `10 m sur 12 m` and `10 m por 12 m` are the sides of an area.
  defp sided(
         role,
         %Token{kind: :unit, value: unit},
         [
           %Token{kind: :number},
           %Token{kind: :unit, value: unit} | _rest
         ],
         [_word]
       )
       when role in [:on, :times_number] do
    :times_length
  end

  defp sided(role, _before, _rest, _taken) do
    role
  end

  # `20 % plus 300 €` puts the percentage on the amount, where `300 € plus 20 %`
  # adds it.
  defp between?(role, before, rest, context) when role in [:off, :on, :of] do
    before.kind in [:percentage, :tax] and first_of?(rest, @bases, context)
  end

  defp between?(_role, %Token{kind: kind}, _rest, _context) when kind == :tax do
    false
  end

  # `12 por 5 km` is five kilometres twelve times.
  defp between?(
         :times_number,
         %Token{kind: :number},
         [%Token{kind: :number}, %Token{kind: :unit} | _rest],
         _context
       ) do
    true
  end

  # `10 € por 3 horas` is a rate.
  defp between?(:times_number, before, [%Token{kind: :number} | rest], context) do
    value?(before, context) and not match?([%Token{kind: :unit} | _rest], rest) and
      not match?([%Token{kind: :word} | _rest], rest)
  end

  defp between?(:times_number, _before, _rest, _context) do
    false
  end

  # `10 ft by 12 ft`
  defp between?(:times_length, before, rest, _context) do
    case rest do
      [%Token{kind: :number}, %Token{kind: :unit, value: other} | after_it] ->
        before.kind == :unit and length?(before.value) and length?(other) and
          not match?([%Token{value: :divide} | _rest], after_it)

      _no_length ->
        false
    end
  end

  # `entre 9 y 10`
  defp between?(:divide_apart, before, [%Token{} = next, %Token{value: :intersect} | _], _context) do
    before.kind == :money and next.kind == :money
  end

  defp between?(_role, before, rest, context) do
    value?(before, context) and first_of?(rest, @values, context)
  end

  defp length?(unit) do
    is_binary(unit) and Units.alike?(unit, "meter")
  end

  defp first_of?([%Token{kind: :operator, value: :lparen} | _rest], _kinds, _context) do
    true
  end

  # `10 times minus 5`
  defp first_of?([%Token{kind: :word} = word, %Token{} = next | _rest] = tokens, kinds, context) do
    (String.downcase(word.source) in context.signs and next.kind in kinds) or
      match?({:ok, _name, _rest}, Token.take_name(tokens, context.names))
  end

  defp first_of?([%Token{kind: :word} | _rest] = tokens, _kinds, context) do
    match?({:ok, _name, _rest}, Token.take_name(tokens, context.names))
  end

  defp first_of?([%Token{kind: kind} | _rest], kinds, _context) do
    kind in kinds
  end

  defp first_of?([], _kinds, _context) do
    false
  end

  defp value?(%Token{kind: :operator, value: value}, _context) do
    value == :rparen
  end

  defp value?(%Token{kind: :word, source: source}, context) do
    MapSet.member?(context.names, source)
  end

  defp value?(%Token{kind: kind}, _context) do
    kind == :unit or kind in @values
  end

  defp operator_token(role, taken) do
    {kind, value} = kind(role)

    kind
    |> Token.new(value, Enum.map_join(taken, " ", & &1.source))
    |> Token.covering(taken)
  end

  defp kind(role) when role in [:off, :on, :of] do
    {:keyword, role}
  end

  defp kind(:times_number) do
    {:operator, :times}
  end

  defp kind(:times_length) do
    {:operator, :times}
  end

  defp kind(:divide_apart) do
    {:operator, :divide}
  end

  defp kind(role) do
    {:operator, role}
  end

  # `450円が3個`, `450円で3個`
  defp so_many(
         [%Token{said: said} = particle, %Token{kind: :number} = count, counter | rest],
         %Token{kind: :money}
       )
       when said in [:subject, :object, :by] do
    if counter.source in @counters and ends?(rest) do
      {:ok, times(particle), [count, counter | rest]}
    else
      :error
    end
  end

  # `100円のりんご3個`
  defp so_many([%Token{said: :of} | _things] = tokens, %Token{kind: :money}) do
    things_of(tokens)
  end

  # The segmenter reads the `のり` of `100円のりんご3個` as a word, which is not the
  # particle and the beginning of an apple.
  defp so_many([%Token{kind: :word, source: source} | _rest] = tokens, %Token{kind: :money}) do
    if String.starts_with?(source, @of_joined) do
      with {:ok, operator, counted} <- things_of(tokens) do
        {:ok, %{operator | source: "", said: nil}, counted}
      end
    else
      :error
    end
  end

  # `月100ユーロを5年`, whose rate is in months that nobody wrote.
  defp so_many(
         [%Token{said: :object} = particle, %Token{kind: :number}, %Token{kind: :unit} = unit | _] =
           tokens,
         %Token{kind: :unit, source: ""}
       ) do
    if unit.value in @lengths do
      {:ok, times(particle), tl(tokens)}
    else
      :error
    end
  end

  defp so_many(_tokens, _before) do
    :error
  end

  defp things_of([particle | _rest] = tokens) do
    {things, counted} =
      tokens
      |> Enum.drop_while(&(&1.said == :of))
      |> Enum.split_while(&(&1.kind == :word and &1.said != :object))

    case {things, count_after(counted)} do
      {[_ | _], {:ok, count}} -> {:ok, times(particle), things ++ count}
      _no_count -> :error
    end
  end

  defp count_after([%Token{said: :object} | counted]) do
    count_after(counted)
  end

  defp count_after([%Token{kind: :number} = count, %Token{} = counter | rest]) do
    if counter.source in @counters and ends?(rest) do
      {:ok, [count, counter | rest]}
    else
      :error
    end
  end

  defp count_after(_tokens) do
    :error
  end

  defp ends?([]) do
    true
  end

  defp ends?([%Token{kind: kind} | _rest]) do
    kind == :operator
  end

  defp times(particle) do
    %{particle | kind: :operator, value: :times, alternatives: []}
  end

  # `€300の25%引き` and `€300の消費税`. The amount is first and the verb last, so the
  # particle takes what the verb says and the verb is a word.
  defp reversed([%Token{value: :of_reversed} = of, %Token{kind: :tax} = tax | rest], before, _) do
    if before.kind in @bases do
      {:ok, %{of | value: :on_reversed}, [tax | rest]}
    else
      :error
    end
  end

  defp reversed(
         [%Token{value: :of_reversed} = of, %Token{kind: :percentage} = percentage | rest],
         before,
         context
       ) do
    with :ok <- check(before.kind in @bases),
         {:ok, role, verb, rest} <- side(rest, context) do
      {:ok, %{of | value: role}, [percentage, verb | rest]}
    end
  end

  # `€300から25%引き`, `€300 25%オフ`
  defp reversed(
         [%Token{kind: kind} = particle, %Token{kind: :percentage} = percentage | rest],
         before,
         context
       )
       when kind in [:word, :keyword] do
    with :ok <- check(before.kind in @bases and particle.source in @sources),
         {:ok, role, verb, rest} <- side(rest, context) do
      {:ok, %{particle | kind: :keyword, value: role, alternatives: []},
       [percentage, verb | rest]}
    end
  end

  defp reversed(_tokens, _before, _context) do
    :error
  end

  defp side(tokens, context) do
    Enum.find_value(2..1//-1, :error, fn length ->
      {taken, rest} = Enum.split(tokens, length)

      role = role(taken, length, context)

      if role in [:off, :on] do
        {:ok, reversed_role(role), word(taken), rest}
      end
    end)
  end

  defp reversed_role(:off) do
    :off_reversed
  end

  defp reversed_role(:on) do
    :on_reversed
  end

  defp word(taken) do
    source = Enum.map_join(taken, "", & &1.source)

    :word
    |> Token.new(source, source)
    |> Token.covering(taken)
  end

  # `12に5を足す` is `12 + 5`.
  defp verb_last([%Token{source: source} = particle | rest], before, context)
       when source in @sources do
    {operand, after_operand} =
      Enum.split_while(rest, &(&1.kind in [:unit | @values] or &1.source in @people))

    with :ok <- check(value?(before, context) and match?([_ | _], operand)),
         {:ok, marker, verb} <- object(after_operand),
         {:ok, role, verb, rest} <- verb(verb, context) do
      operator = %{particle | kind: :operator, value: role, alternatives: []}

      {:ok, operator, operand ++ remark(marker) ++ [verb | rest]}
    end
  end

  defp verb_last(_tokens, _before, _context) do
    :error
  end

  defp remark(nil) do
    []
  end

  defp remark(marker) do
    [%{marker | kind: :word, alternatives: []}]
  end

  defp object([%Token{source: source} = marker | verb]) when source in @objects do
    {:ok, marker, verb}
  end

  # `5000円から1000円引く`
  defp object([%Token{said: :less} | _rest] = verb) do
    {:ok, nil, verb}
  end

  defp object(_tokens) do
    :error
  end

  defp check(true) do
    :ok
  end

  defp check(false) do
    :error
  end

  defp verb(tokens, context) do
    Enum.find_value(@longest..1//-1, :error, fn length ->
      {taken, rest} = Enum.split(tokens, length)

      role = role(taken, length, context)

      if role in [:plus, :minus, :times, :divide] do
        {:ok, role, word(taken), rest}
      end
    end)
  end
end
