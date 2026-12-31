defmodule Reckon.Tokenizer.DeclaredNames do
  @moduledoc false

  # Names a sheet has declared that have a word of the calculation language in
  # them: `price per hour`, `room square feet`, `day rate`, and `a` or `in`
  # alone. Each is made one word, before anything reads its parts.
  #
  # A name of several words is that name wherever it is written. One that is a
  # single word is it only where an operand can be, so that the `a` of `$10 a
  # day * 5 days` still divides on a sheet with an `a`.

  alias Reckon.Token

  @typep name :: {String.t(), [String.t()]}

  @doc false
  @spec join([Token.t()], [String.t()], String.t()) :: [Token.t()]
  def join(tokens, [], _text) do
    tokens
  end

  def join(tokens, names, text) do
    marked = Enum.flat_map(tokens, &with_its_mark(&1, names, text))

    names =
      names
      |> Enum.map(&{&1, String.split(&1)})
      |> Enum.sort_by(fn {_name, words} -> -length(words) end)

    joined(marked, nil, names, text)
  end

  # `n!`, whose mark is the end of a sentence after any other word and is not kept, or is
  # part of the word.
  defp with_its_mark(%Token{kind: :word, source: source, start: start} = token, names, text)
       when is_integer(start) do
    name = String.trim_trailing(source, "!")

    if name in names and mark_at?(text, start + byte_size(name)) do
      [
        %{token | source: name, value: name, length: byte_size(name)},
        mark(text, start + byte_size(name))
      ]
    else
      [token]
    end
  end

  # `(n)!`
  defp with_its_mark(%Token{value: :rparen} = token, _names, text) when is_integer(token.start) do
    if mark_at?(text, ending(token)) and after_a_name?(text, token.start) do
      [token, mark(text, ending(token))]
    else
      [token]
    end
  end

  defp with_its_mark(token, _names, _text) do
    [token]
  end

  # After a number the mark is a token by itself.
  defp after_a_name?(text, position) do
    binary_part(text, 0, position) =~ ~r/\p{L}\s*$/u
  end

  defp mark_at?(text, position) do
    position < byte_size(text) and binary_part(text, position, 1) == "!" and
      not String.starts_with?(binary_part(text, position, byte_size(text) - position), "!=")
  end

  # `n!!` has two, which are refused.
  defp mark(text, position) do
    [marks] = Regex.run(~r/^!+/, binary_part(text, position, byte_size(text) - position))

    Token.at(Token.new(:word, marks, marks), position, byte_size(marks))
  end

  @spec joined([Token.t()], Token.t() | nil, [name()], String.t()) :: [Token.t()]
  defp joined([], _previous, _names, _text) do
    []
  end

  defp joined([token | rest] = tokens, previous, names, text) do
    case Enum.find_value(names, &named(&1, tokens, previous, text)) do
      {name, count} ->
        {covered, rest} = Enum.split(tokens, count)
        word = Token.covering(Token.new(:word, name, name), covered)

        [word | joined(rest, word, names, text)]

      nil ->
        [token | joined(rest, token, names, text)]
    end
  end

  defp named({name, [_only]}, [%Token{source: name, kind: kind} = token | rest], previous, _text)
       when kind not in [:word, :unit, :number] do
    if operand?(token, previous, List.first(rest)) do
      {name, 1}
    end
  end

  defp named(
         {name, [_first, _second | _more] = words},
         [%Token{start: start} | _] = tokens,
         _,
         text
       )
       when is_integer(start) do
    case finish(words, start, text) do
      nil -> nil
      finish -> covering(name, tokens, finish)
    end
  end

  defp named(_name, _tokens, _previous, _text) do
    nil
  end

  # A name that is plain words already needs nothing done to it.
  defp covering(name, tokens, finish) do
    covered = Enum.take_while(tokens, &(ending(&1) <= finish))

    if match?([_ | _], covered) and ending(List.last(covered)) == finish and
         Enum.any?(covered, &(&1.kind != :word)) do
      {name, length(covered)}
    end
  end

  # Where the words end in the text, if it has them from `start`.
  defp finish([word | words], start, text) do
    rest = binary_part(text, start, byte_size(text) - start)

    if String.starts_with?(rest, word) do
      finish_after(words, start + byte_size(word), text)
    end
  end

  defp finish_after([], finish, _text) do
    finish
  end

  defp finish_after(words, position, text) do
    rest = binary_part(text, position, byte_size(text) - position)
    trimmed = String.trim_leading(rest)

    if trimmed != rest do
      finish(words, position + byte_size(rest) - byte_size(trimmed), text)
    end
  end

  defp ending(%Token{start: start, length: length}) do
    start + length
  end

  # `a + 1`, `10 + a`, `3 a + 1` and `a in EUR`, and not `$10 a day`. After a
  # number `in` may be inches and `EUR` is euros.
  defp operand?(token, %Token{kind: :number}, next) do
    token.kind == :keyword and not Token.is?(token, :unit) and closes?(next)
  end

  defp operand?(_token, previous, next) do
    closes?(next) or (opens?(previous) and match?(%Token{kind: :keyword}, next))
  end

  defp closes?(nil) do
    true
  end

  defp closes?(%Token{kind: kind, value: value}) do
    kind == :operator and value != :lparen
  end

  defp opens?(nil) do
    true
  end

  defp opens?(%Token{kind: kind, value: value}) do
    kind == :keyword or (kind == :operator and value != :rparen)
  end
end
