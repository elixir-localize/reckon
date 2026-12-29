defmodule Reckon.Tokenizer.Remainders do
  @moduledoc false

  # What is left when one number is divided by another: `10 mod 3`, `remainder of
  # 10 divided by 3`, `10÷3の余り`.
  #
  # It is arranged as the line is parsed, since the values may be names of the
  # sheet's. A word for a remainder that is left over makes a `:malformed` token:
  # `10 km mod 3` is not ten kilometres.

  alias Reckon.{Language, Locales, Token}

  @between Language.words(:remainders_between)

  @left_over Language.words(:remainders_after)

  @values [:number, :line_ref]
  @divided [:divide, :per]

  @doc false
  @spec arrange([Token.t()], MapSet.t(String.t()), Locales.tag()) :: [Token.t()]
  def arrange(tokens, variables, locale) do
    tokens
    |> said(Language.fetch!(:remainders_before, Locales.language(locale)), variables)
    |> between(nil, variables)
  end

  # `10÷3の余り`
  defp said(tokens, nil, variables) do
    case Enum.split_while(tokens, &(&1.value != :of_reversed)) do
      {[left, %Token{value: :divide} = line, right], [of, %Token{source: name} = left_over]}
      when name in @left_over ->
        divided([], [left, line, right], [word(of), left_over], variables)

      _no_remainder ->
        Enum.reduce(@left_over, tokens, &unread(&2, &1))
    end
  end

  # `the remainder of 10 divided by 3`
  defp said(tokens, name, variables) do
    {before, rest} = Enum.split_while(tokens, &(lower(&1) != name))

    case rest do
      [remainder, %Token{value: :of} = of, left, %Token{value: role} = line, right | words]
      when role in @divided ->
        divided(before ++ [remainder, word(of)], [left, line, right], words, variables)

      _no_remainder ->
        unread(tokens, name)
    end
  end

  defp divided(before, [left, line, right] = sum, rest, variables) do
    if value?(left, variables) and value?(right, variables) and words?(before) and words?(rest) do
      Enum.map(before, &word/1) ++ [left, operator(line), right | Enum.map(rest, &word/1)]
    else
      Enum.map(before, &malformed/1) ++ sum ++ Enum.map(rest, &malformed/1)
    end
  end

  # `the rest is $20` and `Rest von 100 €` are something else.
  defp unread(tokens, name) do
    if Enum.any?(tokens, &(&1.value in @divided)) and Enum.any?(tokens, &(lower(&1) == name)) do
      Enum.map(tokens, &named(&1, name))
    else
      tokens
    end
  end

  defp named(token, name) do
    if lower(token) == name do
      malformed(token)
    else
      token
    end
  end

  defp between([%Token{} = word, next | rest], before, variables) do
    cond do
      lower(word) not in @between or word.kind != :word or is_nil(before) ->
        [word | between([next | rest], word, variables)]

      ends?(before, variables) and begins?(next, rest, variables) ->
        [operator(word) | between([next | rest], word, variables)]

      before.kind in [:word, :keyword] ->
        [word | between([next | rest], word, variables)]

      true ->
        [malformed(word) | between([next | rest], word, variables)]
    end
  end

  defp between(tokens, _before, _variables) do
    tokens
  end

  defp ends?(token, variables) do
    token.value == :rparen or value?(token, variables)
  end

  defp begins?(%Token{value: :lparen}, _rest, _variables) do
    true
  end

  # `10 mod 3 km`
  defp begins?(token, [%Token{kind: kind} | _rest], _variables) when kind in [:unit, :currency] do
    token.kind == :line_ref
  end

  defp begins?(token, _rest, variables) do
    value?(token, variables)
  end

  defp value?(token, variables) do
    token.kind in @values or MapSet.member?(variables, token.source)
  end

  defp words?(tokens) do
    Enum.all?(tokens, &(&1.kind in [:word, :keyword, :malformed]))
  end

  defp operator(token) do
    %{token | kind: :operator, value: :modulo, alternatives: []}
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
