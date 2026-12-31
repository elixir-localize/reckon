defmodule Reckon.Tokenizer.AroundAmounts do
  @moduledoc false

  # Sums whose words stand after an amount or around it: `$50 split 4 ways`,
  # `50 € mit 20 % Rabatt`, `100 increased by 20%`, `half off $60`, `$50 per
  # person for 4 people`, `5000円の半額`.
  #
  # The words that say what is done become its operator, and what is left of them
  # is a remark. Everything stays in the order it is written, since a highlighter
  # reads the tokens too.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Locales, Token}

  @on Language.words(:about_portion)

  # Between a dozen and what it is a dozen of.
  @of_things Language.words(:around_amounts_of_things)

  # `a tip of 20% on $50`
  @linking Language.words(:around_amounts_linking)

  @bare Language.words(:split_words)
  @ways Language.words(:split_ways)

  @amounts [:number, :money, :line_ref, :unit]
  @longest 5

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    language = Locales.language(locale)

    context = %{
      language: language,
      between: Language.fetch!(:around_amounts_between, language),
      before: Language.fetch!(:around_amounts_before, language),
      after: Language.fetch!(:around_amounts_after_amount, language)
    }

    tokens
    |> each_for(language)
    |> unclear(Language.fetch!(:around_amounts_unclear, language))
    |> shared(Language.fetch!(:around_amounts_shared, language), context)
    |> joined(nil, context)
  end

  # `je 240 € für 4 Personen`
  defp each_for(tokens, language) do
    case Language.fetch(:around_amounts_each_for, language) do
      {:ok, around} -> each_of(tokens, around)
      :error -> tokens
    end
  end

  defp each_of([%Token{} = each, %Token{kind: :money} = amount, %Token{} = for | rest], around) do
    if {String.downcase(each.source), String.downcase(for.source)} == around and
         match?([%Token{kind: :number} | _rest], rest) do
      [word(each), amount, multiplied(for) | rest]
    else
      [each | each_of([amount, for | rest], around)]
    end
  end

  defp each_of([token | rest], around) do
    [token | each_of(rest, around)]
  end

  defp each_of([], _around) do
    []
  end

  defp shared(tokens, phrases, context) do
    index = Enum.find_index(tokens, &share_word?(&1, phrases)) || 0
    {before, rest} = Enum.split(tokens, index)

    case {values(before), shared_by(rest, phrases, context)} do
      {0, _shared} -> tokens
      {1, {:ok, operator, people}} -> before ++ [operator | people]
      {_several, {:ok, operator, people}} -> bracketed(before, context) ++ [operator | people]
      {_values, :error} -> tokens
    end
  end

  defp values(tokens) do
    Enum.count(tokens, &(&1.kind in [:number, :money, :percentage]))
  end

  defp bracketed(tokens, context) do
    [unwritten(:operator, :lparen) | joined(tokens, nil, context)] ++
      [unwritten(:operator, :rparen)]
  end

  defp share_word?(%Token{source: source}, phrases) do
    Enum.any?(phrases, &(hd(String.split(&1, " ")) == String.downcase(source)))
  end

  defp shared_by(tokens, phrases, context) do
    Enum.find_value(@longest..1//-1, :error, fn length ->
      {taken, rest} = Enum.split(tokens, length)
      said = spoken(taken, context)

      if said in phrases and people?(rest, said) do
        {:ok, operator(:divide, taken), rest}
      end
    end)
  end

  # `split 4 ways`, and not the `shared 3 rooms` of a remark.
  defp people?([%Token{kind: :number}, %Token{source: ways} | _rest], said)
       when said in @bare do
    String.downcase(ways) in @ways
  end

  defp people?([%Token{kind: :number} | _rest], said) do
    said not in @bare
  end

  defp people?(_rest, _said) do
    false
  end

  @doc false
  # Once the words for a sum have been read, since `auf` is one of them.
  @spec portions([Token.t()], Locales.tag()) :: [Token.t()]
  def portions(tokens, locale) do
    portion(tokens, Language.fetch!(:around_amounts_portions, Locales.language(locale)))
  end

  defp unclear([%Token{kind: :word, source: verb} = word | rest] = tokens, verbs) do
    if String.downcase(verb) in verbs and Enum.any?(rest, &(&1.kind == :percentage)) do
      [%{word | kind: :malformed} | rest]
    else
      tokens
    end
  end

  defp unclear(tokens, _verbs) do
    tokens
  end

  # `tip 20% on $50 split 4 ways`, whose sum has its brackets by now.
  defp portion([%Token{value: :lparen, source: ""} = bracket | rest], names) do
    [bracket | portion(rest, names)]
  end

  # `a tip of 20% on $50`
  defp portion(
         [%Token{source: name} = word, %Token{source: linking} = of, share, on | rest],
         names
       )
       when linking in @linking and share.kind == :percentage do
    if of?(on) and String.downcase(name) in names do
      [word, word(of), share, %{on | kind: :keyword, value: :of, alternatives: []} | rest]
    else
      [word, of, share, on | rest]
    end
  end

  defp portion(
         [%Token{source: name} = word, %Token{kind: :percentage} = share, on | rest] = tokens,
         names
       ) do
    if of?(on) and String.downcase(name) in names do
      [word, share, %{on | kind: :keyword, value: :of, alternatives: []} | rest]
    else
      tokens
    end
  end

  # `tip on $50 at 20%`
  defp portion([%Token{source: name} = word, on, amount, at, share], names)
       when amount.kind in [:number, :money] and share.kind == :percentage do
    if String.downcase(name) in names and on.kind in [:word, :keyword] and
         at.kind in [:word, :keyword] do
      [%{word | kind: :word}, %{on | kind: :word}, amount, multiplied(at), share]
    else
      [word, on, amount, at, share]
    end
  end

  # `50 € Trinkgeld 20 %`
  defp portion([amount, %Token{source: name} = word, share], names)
       when amount.kind in [:number, :money] and share.kind == :percentage do
    if String.downcase(name) in names do
      [amount, %{word | kind: :malformed}, share]
    else
      [amount, word, share]
    end
  end

  # `una docena de huevos`, `una veintena de huevos`
  defp portion(
         [
           %Token{kind: :number, value: dozens} = number,
           %Token{source: linking} = of,
           egg | rest
         ],
         _names
       )
       when linking in @of_things and is_integer(dozens) and
              (rem(dozens, 12) == 0 or rem(dozens, 10) == 0) do
    if egg.kind == :word do
      [number, word(of), egg | rest]
    else
      [number, of, egg | rest]
    end
  end

  # `1人5000円で4人` is so much for each of four.
  defp portion(
         [%Token{kind: :number, value: 1} = one, %Token{said: :person} = person | rest],
         _names
       ) do
    case Enum.split_while(rest, &(&1.kind != :money)) do
      {each, [money, %Token{said: :by} = by, %Token{kind: :number} = people | rest]} ->
        Enum.map([one, person | each], &word/1) ++ [money, multiplied(by), people | rest]

      _another ->
        [one, person | rest]
    end
  end

  # `a discount of 20%`, `my tip 20%`
  defp portion([%Token{kind: kind} = word, %Token{} = named | rest], names)
       when kind == :word or word.value == :per do
    if String.downcase(named.source) in names do
      [word | portion([named | rest], names)]
    else
      [word, named | rest]
    end
  end

  defp portion(tokens, _names) do
    tokens
  end

  defp of?(%Token{value: value, source: source}) do
    value in [:on, :to, :of] or String.downcase(source) in @on
  end

  defp word(%Token{source: source} = token) do
    %{token | kind: :word, value: source, alternatives: []}
  end

  defp multiplied(at) do
    %{at | kind: :operator, value: :times, alternatives: []}
  end

  defp joined([], _before, _context) do
    []
  end

  defp joined([token | rest] = tokens, before, context) do
    case around(tokens, before, context) do
      {:ok, [_ | _] = read, rest} -> read ++ joined(rest, List.last(read), context)
      :error -> [token | joined(rest, token, context)]
    end
  end

  defp around(tokens, %Token{kind: kind}, context) when kind in @amounts do
    with :error <- part_left(tokens, context) do
      Enum.find_value(context.between, :error, &between(tokens, &1, context))
    end
  end

  defp around(tokens, _before, context) do
    case phrase(tokens, context.before, context) do
      {taken, {part, parts}, [%Token{kind: kind} | _more] = rest}
      when kind in [:number, :money] ->
        {:ok, [number(part / parts, taken), unwritten(:operator, :times)], rest}

      _another ->
        :error
    end
  end

  defp part_left(tokens, context) do
    case phrase(tokens, context.after, context) do
      {taken, {part, parts}, rest} ->
        {:ok, [operator(:times, taken), unwritten(:number, part / parts)], rest}

      nil ->
        :error
    end
  end

  defp phrase(tokens, phrases, context) do
    Enum.find_value(@longest..1//-1, fn length ->
      {taken, rest} = Enum.split(tokens, length)
      part = Map.get(phrases, spoken(taken, context))

      if length(taken) == length and not is_nil(part) do
        {taken, part, rest}
      end
    end)
  end

  defp between(tokens, {opening, operator, kind, closing}, context) do
    Enum.find_value(@longest..0//-1, fn length ->
      {taken, rest} = Enum.split(tokens, length)

      if length(taken) == length and spoken(taken, context) in opening do
        done(taken, operator, kind, closing, rest, context)
      end
    end)
  end

  defp done(taken, operator, kind, closing, [%Token{kind: kind} = value | rest], context) do
    if closed?(rest, closing, context) and not listed?(rest) do
      {:ok, [operator(operator, taken), value], remark(rest, closing, context)}
    end
  end

  defp done(_taken, _operator, _kind, _closing, _tokens, _context) do
    nil
  end

  defp closed?(_rest, [], _context) do
    true
  end

  defp closed?(rest, :last, _context) do
    Enum.empty?(rest)
  end

  defp closed?(rest, closing, context) do
    not is_nil(closing_length(rest, closing, context))
  end

  defp closing_length(_rest, :last, _context) do
    nil
  end

  defp closing_length(rest, closing, context) do
    Enum.find(@longest..1//-1, fn length ->
      taken = Enum.take(rest, length)

      length(taken) == length and spoken(taken, context) in closing
    end)
  end

  # The words that close a phrase have been read, and say nothing more: the `off`
  # of `with 20% off`, and the people of `for 4 people`, who are no unit.
  defp remark(rest, closing, context) do
    length = closing_length(rest, closing, context) || people(rest)
    {taken, rest} = Enum.split(rest, length)

    Enum.map(taken, &word/1) ++ rest
  end

  defp people([%Token{kind: :unit, value: value} | _rest]) when value in ["person", "item"] do
    1
  end

  defp people(_rest) do
    0
  end

  # `between 4 and 5`
  defp listed?([%Token{value: :intersect}, %Token{kind: :number} | _rest]) do
    true
  end

  defp listed?(_rest) do
    false
  end

  defp operator(operator, []) do
    unwritten(:operator, operator)
  end

  defp operator(operator, taken) do
    :operator
    |> Token.new(operator, source(taken))
    |> Token.covering(taken)
  end

  defp number(value, taken) do
    :number
    |> Token.new(value, source(taken))
    |> Token.covering(taken)
  end

  defp unwritten(kind, value) do
    Token.new(kind, value, "")
  end

  defp source(taken) do
    Enum.map_join(taken, " ", & &1.source)
  end

  defp spoken(tokens, %{language: language}) when trait?(language, :particles) do
    Enum.map_join(tokens, &String.downcase(&1.source))
  end

  defp spoken(tokens, _context) do
    Enum.map_join(tokens, " ", &String.downcase(&1.source))
  end
end
