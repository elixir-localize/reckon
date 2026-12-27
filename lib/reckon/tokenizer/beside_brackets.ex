defmodule Reckon.Tokenizer.BesideBrackets do
  @moduledoc false

  # `2(3 + 4)` and `(2 + 3)(4 + 5)`, whose sign for a product is left out.
  #
  # After a division it may be of all that is below the line or of the quotient,
  # so `6/2(1 + 2)` is refused, as is `2^3(4)`. A space before the bracket, `20
  # (15)`, may begin a remark, and is a product only before a sum on a line that
  # has nothing else in it.

  alias Reckon.Token

  @before [:number, :money]
  @inside [:number, :money, :unit, :percentage, :operator, :line_ref]
  @sums [:number, :money, :unit, :operator, :line_ref]
  @unclear [:divide, :per, :power]

  @doc false
  @spec arrange([Token.t()], MapSet.t(String.t())) :: [Token.t()]
  def arrange(tokens, variables) do
    if Enum.any?(tokens, &(&1.value == :lparen)) do
      sum? = Enum.all?(tokens, &(&1.kind in @sums or named?(&1, variables)))

      joined(tokens, [], %{variables: variables, sum?: sum?})
    else
      tokens
    end
  end

  # What has been passed is held last first.
  defp joined([%Token{value: :lparen} = open | rest], [before | _more] = passed, context) do
    if product?(passed, open, rest, context) do
      [Token.new(:operator, :times, ""), open | joined(rest, [open | passed], context)]
    else
      [open | joined(rest, [open, before], context)]
    end
  end

  defp joined([token | rest], passed, context) do
    [token | joined(rest, [token | passed], context)]
  end

  defp joined([], _passed, _context) do
    []
  end

  defp product?([before | _more] = passed, open, rest, context) do
    inside = Enum.take_while(rest, &(&1.value != :rparen))

    (before.kind in @before or before.value == :rparen) and clear?(passed) and
      Enum.all?(inside, &(&1.kind in @inside or named?(&1, context.variables))) and
      (Token.flush?(before, open) or (context.sum? and Enum.any?(inside, &added?/1)))
  end

  # The operator before the part of the sum that the bracket ends.
  defp clear?([%Token{value: :rparen} | before]) do
    before
    |> opening(1)
    |> no_quotient?()
  end

  defp clear?([_value | before]) do
    no_quotient?(before)
  end

  defp no_quotient?([%Token{value: value} | _before]) do
    value not in @unclear
  end

  defp no_quotient?([]) do
    true
  end

  # What is before the bracket that the last one closes.
  defp opening(tokens, 0) do
    tokens
  end

  defp opening([%Token{value: :rparen} | before], depth) do
    opening(before, depth + 1)
  end

  defp opening([%Token{value: :lparen} | before], depth) do
    opening(before, depth - 1)
  end

  defp opening([_token | before], depth) do
    opening(before, depth)
  end

  defp opening([], _depth) do
    []
  end

  defp added?(%Token{kind: kind, value: value}) do
    kind == :operator and value not in [:lparen, :rparen]
  end

  defp named?(token, variables) do
    MapSet.member?(variables, token.source)
  end
end
