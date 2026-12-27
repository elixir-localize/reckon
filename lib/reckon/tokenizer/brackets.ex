defmodule Reckon.Tokenizer.Brackets do
  @moduledoc false

  # Square and curly brackets around a sum are parentheses, as in
  # `[3 + 4] * 2`. Around anything else they are punctuation: `[x] milk $5`,
  # `coffee [see page 12] $4`.

  alias Reckon.Token

  @closing %{"[" => "]", "{" => "}", "【" => "】", "［" => "］", "｛" => "｝"}
  @closers Map.values(@closing)

  @inside [:number, :money, :percentage, :unit, :operator, :line_ref]

  @doc false
  @spec join([Token.t()], Enumerable.t()) :: [Token.t()]
  def join(tokens, variables) do
    if Enum.any?(tokens, &is_map_key(@closing, &1.source)) do
      joined(tokens, Enum.map(variables, &String.downcase/1))
    else
      tokens
    end
  end

  @doc false
  # A remark in parentheses after an amount or before one, `19 + 22 (for lunch)`,
  # which the parser drops. A name of the sheet's is no remark.
  @spec without_remarks([Token.t()], Enumerable.t()) :: [Token.t()]
  def without_remarks(tokens, variables) do
    remarks(tokens, nil, Enum.map(variables, &String.downcase/1))
  end

  defp remarks([%Token{value: :lparen} = open | rest], before, names) do
    {inside, after_inside} = Enum.split_while(rest, &(&1.kind == :word))

    if remark?(inside, after_inside, names) and beside_amount?(before) do
      remarks(tl(after_inside), before, names)
    else
      [open | remarks(rest, open, names)]
    end
  end

  defp remarks([token | rest], _before, names) do
    [token | remarks(rest, token, names)]
  end

  defp remarks([], _before, _names) do
    []
  end

  defp remark?([_ | _] = inside, [%Token{value: :rparen} | _rest], names) do
    not Enum.any?(inside, &(String.downcase(&1.source) in names))
  end

  defp remark?(_inside, _after_inside, _names) do
    false
  end

  defp beside_amount?(nil) do
    true
  end

  defp beside_amount?(%Token{kind: kind}) do
    kind in [:number, :money, :percentage, :unit, :temporal]
  end

  defp joined([], _names) do
    []
  end

  # The inner pair of `[2 * {3 + 4}]` is joined first, and is operators to the
  # outer one.
  defp joined([%Token{source: source} = open | rest], names) when is_map_key(@closing, source) do
    rest = joined(rest, names)
    {inside, after_inside} = Enum.split_while(rest, &(&1.source not in @closers))

    case after_inside do
      [%Token{} = close | more] ->
        if close.source == Map.fetch!(@closing, source) and sum?(inside, names) do
          [operator(open, :lparen) | inside] ++ [operator(close, :rparen) | more]
        else
          [open | rest]
        end

      [] ->
        [open | rest]
    end
  end

  defp joined([token | rest], names) do
    [token | joined(rest, names)]
  end

  defp sum?(tokens, names) do
    Enum.all?(tokens, &(&1.kind in @inside or String.downcase(&1.source) in names)) and
      Enum.any?(tokens, &(&1.kind == :operator and &1.value not in [:lparen, :rparen]))
  end

  # A bracket that has been joined is no longer one to look for.
  defp operator(token, value) do
    %{token | kind: :operator, value: value, source: parenthesis(value)}
  end

  defp parenthesis(:lparen) do
    "("
  end

  defp parenthesis(:rparen) do
    ")"
  end
end
