defmodule Reckon.Tokenizer.AtRate do
  @moduledoc false

  # The `at` of `8 hours at $20/hour`, which multiplies: `zu`, `à` and `a` in
  # German, French and Spanish, where the same word elsewhere converts.
  #
  # It is one only between a value and a rate, a price or a speed for each of
  # something: `2 hours at work` is a remark, `10 km à 5 miles` no rate, and
  # `Parking at $5/hour` has nothing to multiply. A name the sheet has declared
  # may hold a rate, which the tokenizer does not know, so the parser and the
  # highlighter ask for this themselves.

  alias Reckon.{Lexicon, Locales, Token}

  # What a line holds that can be so much for each of something.
  @values [:number, :unit, :money, :temporal, :share, :line_ref]

  @dividing [:divide, :per]

  @doc false
  @spec mark([Token.t()], MapSet.t(String.t()), Locales.locale()) :: [Token.t()]
  def mark(tokens, variables, locale) do
    words = Lexicon.at_rate(locale)

    if Enum.any?(tokens, &at?(&1, words)) do
      mark_after(tokens, false, variables, words)
    else
      tokens
    end
  end

  # The second argument is whether there has been a value since the last
  # operator, whatever words are between them.
  defp mark_after([], _after_value?, _variables, _words) do
    []
  end

  defp mark_after([token | rest] = tokens, after_value?, variables, words) do
    if after_value? and at?(token, words) and rate_first?(token, rest, variables) do
      at = %{token | kind: :keyword, value: :at, alternatives: []}

      [at | mark_after(rest, false, variables, words)]
    else
      after_value? = after_value?(tokens, after_value?, variables)

      [token | mark_after(rest, after_value?, variables, words)]
    end
  end

  defp at?(%Token{kind: kind, source: source}, words) when kind in [:word, :keyword] do
    String.downcase(source) in words
  end

  defp at?(_token, _words) do
    false
  end

  defp after_value?([%Token{kind: :operator, value: value} | _rest], _after_value?, _variables) do
    value == :rparen
  end

  defp after_value?([%Token{kind: kind} | _rest], _after_value?, _variables)
       when kind in @values do
    true
  end

  defp after_value?(tokens, after_value?, variables) do
    after_value? or named?(tokens, variables)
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

  defp speed?(%Token{value: name}, _rest) do
    String.contains?(name, "-per-")
  end

  defp named?(tokens, variables) do
    match?({:ok, _name, _rest}, Token.take_name(tokens, variables))
  end
end
