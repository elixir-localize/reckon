defmodule Reckon.Tokenizer.StatedTax do
  @moduledoc false

  # A tax with its rate beside it on the line, `100 € + 21 % IVA` and `VAT 20% on
  # £100`, which needs no rate declared above.
  #
  # The tax itself is what `VAT 20% on £100` asks for, as `tip 20% on £50` asks
  # for the tip, and `20% VAT on £100` is the amount with it. A price that has the
  # tax in it already, `£120 inc VAT 20%`, is left to be refused, since the line
  # does not say which of three amounts is wanted.

  alias Reckon.{Language, Token}

  @amounts [:number, :money, :variable, :line_ref]
  # `£100 plus VAT 20%`
  @plus Language.words(:stated_tax_plus)

  @adding [:plus, :minus, :on, :off, :of]

  # `€45 plus VAT of 21%`, `45 € más IVA del 21 %`
  @linking Language.words(:stated_tax_linking)

  # `4500円に消費税10%を足す`
  @added Language.words(:stated_tax_added)

  @doc false
  @spec join([Token.t()]) :: [Token.t()]
  def join(tokens) do
    if Enum.any?(tokens, &(&1.kind == :tax)) and Enum.any?(tokens, &(&1.kind in @amounts)) do
      stated(tokens, nil)
    else
      tokens
    end
  end

  # `VAT 20% on £100`
  defp stated(
         [
           %Token{kind: :tax} = tax,
           %Token{kind: :percentage} = rate,
           %Token{value: :on} = on,
           %Token{kind: amount} = base | rest
         ],
         nil
       )
       when amount in @amounts do
    [word(tax), rate, %{on | kind: :keyword, value: :of, alternatives: []}, base | rest]
  end

  # `VAT of 20% on £100`
  defp stated([%Token{kind: :tax} = tax, %Token{source: linking} = of, rate, on | rest], nil)
       when linking in @linking and rate.kind == :percentage do
    [first | rest] = stated([tax, rate, on | rest], nil)

    [first, word(of) | rest]
  end

  # `€45 + VAT of 21%`
  defp stated([%Token{kind: :tax} = tax, %Token{source: linking} = of, rate | rest], before)
       when linking in @linking and rate.kind == :percentage do
    [first | rest] = stated([tax, rate | rest], before)

    [first, word(of) | rest]
  end

  # `4500円に消費税10%`, `4500円に10%の消費税を足す`
  defp stated([%Token{said: :at} = particle | rest], %Token{kind: :money} = before) do
    plus = %{particle | kind: :operator, value: :plus, alternatives: []}

    case stated(rest, plus) do
      [%Token{kind: :word}, %Token{kind: :percentage} | _rest] = stated ->
        [plus | Enum.take(stated, 2)] ++ added(Enum.drop(stated, 2))

      [%Token{kind: :percentage}, %Token{said: :of}, %Token{kind: :word} | _rest] = stated ->
        [plus | Enum.take(stated, 3)] ++ added(Enum.drop(stated, 3))

      _no_tax ->
        [particle | stated(rest, before)]
    end
  end

  # `£100 + VAT 20%`
  defp stated([%Token{kind: :tax} = tax, %Token{kind: :percentage} = rate | rest], %Token{
         value: role
       })
       when role in @adding do
    [word(tax), rate | stated(rest, rate)]
  end

  defp stated(
         [%Token{source: source} = word, %Token{kind: :tax} = tax | rest],
         %Token{} = before
       )
       when source in @plus do
    plus = %{word | kind: :operator, value: :plus, alternatives: []}

    case stated([tax | rest], plus) do
      [%Token{kind: :word} | _rate] = stated -> [plus | stated]
      _no_rate -> [word | stated([tax | rest], before)]
    end
  end

  # `19 % MwSt`, `10%の消費税`
  defp stated([%Token{kind: :percentage} = rate, %Token{kind: :tax} = tax | rest], before) do
    if is_nil(before) or before.value in [:of_reversed | @adding] do
      [rate, word(tax) | stated(rest, rate)]
    else
      [rate, tax | rest]
    end
  end

  defp stated(
         [
           %Token{kind: :percentage} = rate,
           %Token{value: :of_reversed} = particle,
           %Token{kind: :tax} = tax | rest
         ],
         _before
       ) do
    [rate, word(particle), word(tax) | rest]
  end

  # `20 % de TVA`
  defp stated(
         [
           %Token{kind: :percentage} = rate,
           %Token{value: :of} = of,
           %Token{kind: :tax} = tax | rest
         ],
         _before
       ) do
    stated([rate, word(of), word(tax) | rest], tax)
  end

  defp stated([token | rest], _before) do
    [token | stated(rest, token)]
  end

  defp stated([], _before) do
    []
  end

  defp added([%Token{said: :object} = marker | verb] = tokens) do
    if Enum.map_join(verb, "", & &1.source) in @added do
      Enum.map([marker | verb], &word/1)
    else
      tokens
    end
  end

  defp added(tokens) do
    tokens
  end

  defp word(%Token{source: source} = token) do
    %{token | kind: :word, value: source, alternatives: []}
  end
end
