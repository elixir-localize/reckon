defmodule Reckon.Tokenizer.Everyday do
  @moduledoc false

  # Decides whether a unit that is also an ordinary word was meant as one.
  #
  # `2 cups to mL` needs `cups` to be a unit. `hotel * 3 nights` needs `nights`
  # to be prose. Both are a number followed by a word, so position cannot tell
  # them apart the way it separates `in` the keyword from `in` the inch — and
  # the parser's demote-and-retry cannot help either, because `360 nights`
  # succeeds and only a failure triggers a second reading.
  #
  # What does separate them is the rest of the line. A line that converts has
  # units in it, so each of these words is one there. The other unit has to be
  # an unambiguous one, which is what keeps `12 items in the basket` prose: `in`
  # is a conversion keyword, but `the basket` is not a unit, so nothing in that
  # line asks for `items` to be one.
  #
  # A cup, a stone and a knot are units in a line about quantities as well:
  # `2 cups`, `2 cups + 1 tablespoon`, `1½ cups * 3`. They are prose beside
  # anything else, so `$4 * 2 cups` is two coffees and `500 + 300 cups` a sum.

  alias Reckon.{Token, Units}

  @additive [:plus, :minus]
  @multiplying [:times, :divide]
  @brackets [:lparen, :rparen]

  @doc false
  @spec mark([Token.t()]) :: [Token.t()]
  def mark(tokens) do
    cond do
      not Enum.any?(tokens, &everyday?/1) -> tokens
      converts?(tokens) -> Enum.map(tokens, &promote/1)
      priced = priced_unit(tokens) -> Enum.map(tokens, &promote_priced(&1, priced))
      quantities?(tokens) -> Enum.map(tokens, &promote_measure/1)
      true -> tokens
    end
  end

  defp everyday?(%Token{kind: kind} = token) do
    kind == :word and Token.is?(token, :unit)
  end

  defp promote(%Token{} = token) do
    if everyday?(token) do
      {:ok, unit_name} = Token.as(token, :unit)

      %{token | kind: :unit, value: unit_name, alternatives: []}
    else
      token
    end
  end

  # `$100/night` is a rate, and the `3 nights` it is multiplied by are nights.
  defp priced_unit([%Token{kind: :money}, %Token{value: role}, %Token{} = next | rest])
       when role in [:divide, :per] do
    if everyday?(next) do
      {:ok, unit_name} = Token.as(next, :unit)
      unit_name
    else
      priced_unit([next | rest])
    end
  end

  defp priced_unit([_token | rest]) do
    priced_unit(rest)
  end

  defp priced_unit([]) do
    nil
  end

  defp promote_priced(token, unit_name) do
    if everyday?(token) and Token.as(token, :unit) == {:ok, unit_name} do
      promote(token)
    else
      token
    end
  end

  defp promote_measure(token) do
    if measure?(token) do
      promote(token)
    else
      token
    end
  end

  defp measure?(token) do
    everyday?(token) and Units.measure?(token.source)
  end

  # `local units` is itself a resolved target, so a line asking for it needs no
  # other unit to prove it is a conversion — `2 cups in local units` has none.
  # A bare `to` does need one.
  defp converts?(tokens) do
    Enum.any?(tokens, &(&1.kind == :preference)) or
      (Enum.any?(tokens, &conversion?/1) and Enum.any?(tokens, &(&1.kind == :unit)))
  end

  defp conversion?(%Token{kind: kind, value: value}) do
    kind == :keyword and value == :to
  end

  # Whether each part of the sum has one quantity in it, and nothing but numbers
  # multiplying it or dividing it.
  defp quantities?(tokens) do
    tokens
    |> Enum.reject(&operator?(&1, @brackets))
    |> split(&operator?(&1, @additive))
    |> Enum.all?(&quantity_term?/1)
  end

  defp quantity_term?(tokens) do
    [first | multipliers] =
      tokens
      |> split(&times_or_divide?/1)
      |> Enum.map(&factor/1)

    case {first, multipliers} do
      {:quantity, multipliers} -> Enum.all?(multipliers, &(&1 == :number))
      {:number, [:quantity]} -> not Enum.any?(tokens, &operator?(&1, [:divide]))
      {:percentage, []} -> true
      _other -> false
    end
  end

  defp split(tokens, separator?) do
    tokens
    |> Enum.chunk_by(separator?)
    |> Enum.reject(fn [first | _rest] -> separator?.(first) end)
    |> or_empty()
  end

  defp or_empty([]) do
    [[]]
  end

  defp or_empty(parts) do
    parts
  end

  # `2 cups x 3`, where the parser has yet to say that the letter multiplies.
  defp times_or_divide?(%Token{kind: kind, source: source} = token) do
    operator?(token, @multiplying) or (kind == :word and source in ["x", "X"])
  end

  defp operator?(%Token{kind: kind, value: value}, operators) do
    kind == :operator and value in operators
  end

  # Words are noise here, as they are to the parser, and one that has a value
  # to it is a variable this cannot see: `hotel` in `hotel * 2 cups` leaves its
  # part of the line without a number.
  defp factor(tokens) do
    if Enum.all?(tokens, &(&1.kind in [:number, :unit, :word, :percentage, :share, :keyword])) do
      tokens
      |> values()
      |> Enum.uniq()
      |> only()
    else
      :other
    end
  end

  defp values([%Token{kind: :number}, next | rest]) do
    if next.kind == :unit or measure?(next) do
      [:quantity | values(rest)]
    else
      [:number | values([next | rest])]
    end
  end

  defp values([%Token{kind: kind} | rest]) when kind in [:number, :percentage] do
    [kind | values(rest)]
  end

  defp values([%Token{kind: :share} | rest]) do
    [:percentage | values(rest)]
  end

  defp values([_noise | rest]) do
    values(rest)
  end

  defp values([]) do
    []
  end

  defp only([kind]) do
    kind
  end

  # `10% of 2 cups`
  defp only([:percentage, :quantity]) do
    :quantity
  end

  defp only(_kinds) do
    :other
  end
end
