defmodule Reckon.Tokenizer.AtRate do
  @moduledoc false

  # The `at` of `8 hours at $20/hour` and `3 apples at $2`, which multiplies:
  # `zu`, `à` and `a` in German, French and Spanish, where the same word
  # elsewhere converts.
  #
  # Before a rate it is one after any value: `2 hours at work` is a remark,
  # `10 km à 5 miles` no rate, and `Parking at $5/hour` has nothing to multiply.
  #
  # Before a price it is one only after a count of things. A number that begins
  # its part of the sum counts what follows it. One with words before it may be
  # part of a name, `iPhone 15 case at $20`, or say when, `dinner at 8 at $50`,
  # so it counts only nights and the like, or where the price is `each`.
  #
  # A name the sheet has declared may hold a rate, which the tokenizer does not
  # know, so the parser and the highlighter ask for this themselves.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token}

  @other_plurals Enum.map(Language.table(:one_and_people), &elem(&1, 1))

  # What a line holds that can be so much for each of something.
  @values [:number, :unit, :money, :temporal, :share, :line_ref]

  @dividing [:divide, :per]

  # Units that count and do not measure, so that each of them has a price.
  @counted ["night", "item"]

  @doc false
  @spec mark([Token.t()], MapSet.t(String.t()), Locales.tag()) :: [Token.t()]
  def mark(tokens, variables, locale) do
    words = Lexicon.at_rate(locale)

    if Enum.any?(tokens, &at?(&1, words)) do
      mark_after(tokens, [], %{variables: variables, words: words, locale: locale})
    else
      tokens
    end
  end

  # What has been passed of this part of the sum is held last first.
  defp mark_after([], _passed, _context) do
    []
  end

  defp mark_after([token | rest], passed, context) do
    if at?(token, context.words) do
      mark_at(token, rest, passed, context)
    else
      [token | mark_after(rest, passed(token, passed), context)]
    end
  end

  defp mark_at(token, rest, passed, context) do
    at = %{token | kind: :keyword, value: :at, alternatives: []}

    if value?(passed, context.variables) and rate_first?(token, rest, context.variables) do
      [at | mark_after(together(rest), [], context)]
    else
      case price_each(rest, counting(passed), context) do
        {:ok, price} -> [at | mark_after(price, [], context)]
        :error -> [token | mark_after(rest, [token | passed], context)]
      end
    end
  end

  # `400 km at 7 l/100 km`, whose rate is a division by more than one.
  defp together([
         %Token{kind: :number} = number,
         %Token{kind: :unit} = unit,
         %Token{value: role} = per,
         %Token{kind: :number} = count,
         %Token{kind: :unit} = each | rest
       ])
       when role in @dividing do
    [bracket(:lparen), number, unit, per, count, each, bracket(:rparen) | rest]
  end

  defp together(tokens) do
    tokens
  end

  defp bracket(side) do
    Token.new(:operator, side, "")
  end

  # `10% of 3 apples at $2` counts from the 3.
  defp counting(passed) do
    passed
    |> Enum.take_while(&(&1.value != :of))
    |> Enum.reverse()
  end

  defp passed(%Token{kind: :operator, value: value} = token, passed) do
    if value == :rparen do
      [token | passed]
    else
      []
    end
  end

  defp passed(token, passed) do
    [token | passed]
  end

  defp at?(%Token{kind: kind, source: source}, words) when kind in [:word, :keyword] do
    String.downcase(source) in words
  end

  defp at?(_token, _words) do
    false
  end

  defp value?(passed, variables) do
    Enum.any?(passed, &(&1.kind in @values or &1.value == :rparen)) or
      passed
      |> Enum.reverse()
      |> named_anywhere?(variables)
  end

  defp named_anywhere?([], _variables) do
    false
  end

  defp named_anywhere?([_token | rest] = tokens, variables) do
    named?(tokens, variables) or named_anywhere?(rest, variables)
  end

  defp rate_first?(_at, [%Token{kind: :money}, %Token{value: role}, next | _rest], _variables)
       when role in @dividing do
    next.kind == :unit
  end

  defp rate_first?(_at, [%Token{kind: :number}, %Token{kind: :unit} = unit | rest], _variables) do
    speed?(unit, rest)
  end

  # A word that also converts is left to the evaluator before a name, since
  # `10 km à distance` may be a conversion.
  defp rate_first?(%Token{kind: kind}, tokens, variables) do
    kind == :word and named?(tokens, variables)
  end

  defp speed?(_unit, [%Token{value: role}, %Token{kind: :unit} | _rest])
       when role in @dividing do
    true
  end

  defp speed?(_unit, [%Token{value: role}, %Token{kind: :number}, %Token{kind: :unit} | _rest])
       when role in @dividing do
    true
  end

  defp speed?(%Token{value: name}, _rest) do
    String.contains?(name, "-per-")
  end

  # `zu je 12 €`, at 12 € each.
  defp price_each(
         [%Token{value: :per} = each, %Token{kind: :money} = price | rest],
         left,
         context
       ) do
    with {:ok, [price | rest]} <- price_each([price | rest], left, context) do
      {:ok, [word(each), price | rest]}
    end
  end

  defp price_each([%Token{kind: :money} = price | rest], left, context) do
    with {:ok, noun, begins?} <- count(left, context),
         :ok <- no_range(left, price, context),
         {:ok, each?, rest} <- each(rest, noun) do
      if begins? or (each? and is_struct(noun, Token)) do
        {:ok, [price | rest]}
      else
        :error
      end
    end
  end

  defp price_each(_tokens, _left, _context) do
    :error
  end

  # `10 à 20 €` is from one to the other, `3 à 4,50 €` three of them, and `7,5 à
  # 10 €` counts nothing.
  defp no_range([%Token{kind: :number, value: from}], _price, context) when is_float(from) do
    if trait?(Locales.language(context.locale), :one_word_for_to_and_at) do
      :error
    else
      :ok
    end
  end

  defp no_range([%Token{kind: :number, value: from}], %Token{value: price}, context)
       when is_integer(from) do
    if trait?(Locales.language(context.locale), :one_word_for_to_and_at) and
         Decimal.integer?(price.amount) and
         Decimal.gt?(price.amount, from) do
      :error
    else
      :ok
    end
  end

  defp no_range(_left, _price, _context) do
    :ok
  end

  # What is counted, and whether it is plainly a count.
  defp count(left, context) do
    {before, counted} = Enum.split_while(left, &(&1.kind == :word and not counts?(left, context)))

    case counted do
      [%Token{kind: kind} | nouns] when kind in [:number, :line_ref] ->
        counted(before, nouns, context)

      [%Token{kind: :word} | _name] ->
        {:ok, _name, nouns} = Token.take_name(counted, context.variables)
        counted(before, nouns, context)

      _no_count ->
        :error
    end
  end

  defp counts?(left, context) do
    named?(left, context.variables)
  end

  defp counted(before, nouns, context) do
    noun = List.first(nouns)

    cond do
      not Enum.all?(nouns, &(&1.kind == :word or counted?(&1))) -> :error
      Enum.any?(before, &at?(&1, context.words)) -> :error
      true -> {:ok, noun, before == [] or counted?(noun) or counter?(noun, context.locale)}
    end
  end

  defp counted?(%Token{} = token) do
    case Token.as(token, :unit) do
      {:ok, name} -> name in @counted
      :error -> token.kind == :unit and token.value in @counted
    end
  end

  defp counted?(nil) do
    false
  end

  # Japanese has a word that counts after each of its numbers: `りんご3個`.
  defp counter?(noun, locale) do
    is_struct(noun, Token) and trait?(Locales.language(locale), :particles)
  end

  # What says that the price is for one: `each`, `per person`, `/apple`. The
  # words are remarks once the price has been multiplied.
  defp each([%Token{value: role} = per, %Token{kind: kind} = one | rest], noun)
       when role in @dividing and kind in [:word, :unit] do
    if same?(one, noun) do
      {:ok, true, [word(per), word(one) | rest]}
    else
      :error
    end
  end

  defp each([%Token{value: :per} = each | rest], _noun) do
    {:ok, true, [word(each) | rest]}
  end

  # `3 nuits à 100 € la nuit`.
  defp each([%Token{kind: :word} = the, %Token{kind: :unit} = one | rest], noun) do
    if same?(one, noun) do
      {:ok, true, [the, word(one) | rest]}
    else
      :error
    end
  end

  defp each([%Token{value: role} | _rest], _noun) when role in @dividing do
    :error
  end

  defp each(rest, _noun) do
    {:ok, false, rest}
  end

  # `apples` and `apple`, which no table here has the plural of.
  defp same?(%Token{} = one, %Token{} = noun) do
    one_name = String.downcase(one.source)
    noun_name = String.downcase(noun.source)

    (one.kind == :unit and one.value == noun.value) or
      String.starts_with?(noun_name, one_name) or {one_name, noun_name} in @other_plurals
  end

  defp same?(_one, nil) do
    false
  end

  defp word(%Token{source: source} = token) do
    %{token | kind: :word, value: source, alternatives: []}
  end

  defp named?(tokens, variables) do
    match?({:ok, _name, _rest}, Token.take_name(tokens, variables))
  end
end
