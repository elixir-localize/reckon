defmodule Reckon.Tokenizer.LetterTimes do
  @moduledoc false

  # Reads the `x` people type for `×`.
  #
  # `2 x 3`, `5 m x 3 m` and `3 nights x $120` multiply. An `x` is a sign when
  # there is a value before it and one right after it: `2x coffee $4` is two
  # coffees, and `x 3` a note. It is a name on a sheet that has declared one
  # with it in, which the tokenizer does not know, so the parser and the
  # highlighter ask for this themselves.

  alias Reckon.Token

  @letters ["x", "X"]

  # What a line holds that can be multiplied.
  @values [:number, :money, :percentage, :share, :line_ref]

  @clock ~r/^\d{1,2}:\d\d(?::\d\d)?$/

  @doc false
  @spec mark([Token.t()], MapSet.t(String.t())) :: [Token.t()]
  def mark(tokens, variables) do
    if Enum.any?(tokens, &letter?/1) and not Enum.any?(variables, &named_with_letter?/1) do
      mark_after(tokens, false)
    else
      tokens
    end
  end

  # The second argument is whether there has been a value since the last
  # operator, whatever words are between them.
  defp mark_after([%Token{kind: :word} = token | rest], true) do
    if letter?(token) and value_first?(rest) do
      [%{token | kind: :operator, value: :times} | mark_after(rest, false)]
    else
      [token | mark_after(rest, true)]
    end
  end

  # `1:30 x €2` is no less a product for being one of a time, and is refused as
  # `1:30 * €2` is, instead of being read as the €2.
  defp mark_after([%Token{source: source} = clock, %Token{} = letter | rest], after_value?)
       when is_binary(source) do
    if letter?(letter) and value_first?(rest) and Regex.match?(@clock, source) do
      [clock, %{letter | kind: :operator, value: :times} | mark_after(rest, false)]
    else
      [clock | mark_after([letter | rest], after_value?(clock, after_value?))]
    end
  end

  defp mark_after([token | rest], after_value?) do
    [token | mark_after(rest, after_value?(token, after_value?))]
  end

  defp mark_after([], _after_value?) do
    []
  end

  defp after_value?(%Token{kind: :operator, value: value}, _after_value?) do
    value == :rparen
  end

  defp after_value?(%Token{kind: kind}, after_value?) do
    after_value? or kind in @values
  end

  # The sign of `2 x -3` is written against its number, and the dash of
  # `size x - 3` is not.
  defp value_first?([%Token{kind: :operator, value: :minus} = minus, %Token{} = next | _rest]) do
    next.kind in @values and is_integer(minus.start) and
      minus.start + minus.length == next.start
  end

  defp value_first?([%Token{kind: :operator, value: value} | _rest]) do
    value == :lparen
  end

  defp value_first?([%Token{kind: kind} | _rest]) do
    kind in @values
  end

  defp value_first?([]) do
    false
  end

  defp letter?(%Token{kind: kind, source: source}) do
    kind == :word and source in @letters
  end

  defp named_with_letter?(name) do
    name
    |> String.split()
    |> Enum.any?(&(&1 in @letters))
  end
end
