defmodule Reckon.Tokenizer.Factorials do
  @moduledoc false

  # `5!`, `5 factorial`, `factorial of 5` and `5の階乗`.
  #
  # An exclamation mark after a number is far more often the end of a sentence,
  # `Dinner for 3!`, so it is a factorial only on a line that has nothing else but
  # a sum in it.

  alias Reckon.{Locales, Token}

  @names %{
    en: "factorial",
    de: "fakultät",
    fr: "factorielle",
    es: "factorial",
    ja: "階乗"
  }

  @articles ~w(the la el die le)

  @sums [:number, :operator, :line_ref]

  @doc false
  @spec arrange([Token.t()], MapSet.t(String.t()), Locales.tag()) :: [Token.t()]
  def arrange(tokens, variables, locale) do
    name = Map.fetch!(@names, Locales.language(locale))
    tokens = in_one_word(tokens)

    cond do
      Enum.any?(tokens, &(&1.source == "!")) and Enum.all?(tokens, &sum?(&1, variables)) ->
        marked(tokens, nil, variables)

      Enum.any?(tokens, &(lower(&1) == name)) ->
        named(tokens, name, variables)

      true ->
        measured(tokens)
    end
  end

  # `5 km! / 3 km!`
  defp measured([%Token{kind: kind} = before, %Token{source: "!"} = mark, next | rest])
       when kind in [:number, :unit, :money, :currency, :percentage] do
    if next.kind == :operator and next.value != :comma do
      [before, malformed(mark) | measured([next | rest])]
    else
      [before, mark | measured([next | rest])]
    end
  end

  # A word takes the mark at its end with it.
  defp measured([%Token{kind: :number} = number, %Token{kind: :word} = unit, next | rest]) do
    if String.ends_with?(unit.source, "!") and next.kind == :operator and next.value != :comma do
      [number, malformed(unit) | measured([next | rest])]
    else
      [number | measured([unit, next | rest])]
    end
  end

  defp measured([token | rest]) do
    [token | measured(rest)]
  end

  defp measured([]) do
    []
  end

  # Japanese has the word in two.
  defp in_one_word([%Token{source: "階"} = first, %Token{source: "乗"} = last | rest]) do
    [Token.covering(Token.new(:word, "階乗", "階乗"), [first, last]) | rest]
  end

  defp in_one_word([token | rest]) do
    [token | in_one_word(rest)]
  end

  defp in_one_word([]) do
    []
  end

  defp sum?(token, variables) do
    token.kind in @sums or token.source == "!" or MapSet.member?(variables, token.source)
  end

  defp marked([%Token{source: "!"} = mark | rest], before, variables) do
    if operand?(before, variables) and Token.flush?(before, mark) do
      [operator(mark) | marked(rest, mark, variables)]
    else
      [mark | marked(rest, mark, variables)]
    end
  end

  defp marked([token | rest], _before, variables) do
    [token | marked(rest, token, variables)]
  end

  defp marked([], _before, _variables) do
    []
  end

  # `7 factorial`
  defp named([value, %Token{} = word | rest] = tokens, name, variables) do
    if lower(word) == name and operand?(value, variables) do
      [value, operator(word) | named(rest, name, variables)]
    else
      of_a_number(tokens, name, variables)
    end
  end

  defp named(tokens, name, variables) do
    of_a_number(tokens, name, variables)
  end

  # `5の階乗`
  defp of_a_number(
         [value, %Token{value: :of_reversed} = of, %Token{} = word | rest],
         name,
         variables
       )
       when word.source == name do
    if operand?(value, variables) do
      [value, Token.covering(operator(word), [of, word]) | named(rest, name, variables)]
    else
      [value, of, malformed(word) | rest]
    end
  end

  # `factorial of 5`
  defp of_a_number([%Token{} = word, %Token{value: :of} = of, value | rest], name, variables) do
    if lower(word) == name and operand?(value, variables) and not measured?(rest) do
      [word, word(of), value, Token.new(:operator, :factorial, "") | named(rest, name, variables)]
    else
      [refused(word, name) | named([of, value | rest], name, variables)]
    end
  end

  # `factorielle 7`
  defp of_a_number([%Token{} = word, value | rest], name, variables) do
    if lower(word) == name and operand?(value, variables) and not measured?(rest) do
      [word, value, Token.new(:operator, :factorial, "") | named(rest, name, variables)]
    else
      [refused(word, name) | named([value | rest], name, variables)]
    end
  end

  defp of_a_number([token | rest], name, variables) do
    [refused(token, name) | named(rest, name, variables)]
  end

  defp of_a_number([], _name, _variables) do
    []
  end

  defp refused(token, name) do
    if lower(token) == name do
      malformed(token)
    else
      article(token)
    end
  end

  # `la factorielle de 5`
  defp article(token) do
    if lower(token) in @articles do
      word(token)
    else
      token
    end
  end

  defp operand?(nil, _variables) do
    false
  end

  defp operand?(token, variables) do
    token.kind in [:number, :line_ref] or token.value == :rparen or
      MapSet.member?(variables, token.source)
  end

  defp measured?([%Token{kind: kind} | _rest]) do
    kind in [:unit, :currency]
  end

  defp measured?([]) do
    false
  end

  defp operator(token) do
    %{token | kind: :operator, value: :factorial, alternatives: []}
  end

  defp malformed(token) do
    %{token | kind: :malformed, alternatives: []}
  end

  defp word(token) do
    %{token | kind: :word, value: token.source, alternatives: []}
  end

  defp lower(%Token{source: source}) do
    String.downcase(source)
  end
end
