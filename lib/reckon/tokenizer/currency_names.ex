defmodule Reckon.Tokenizer.CurrencyNames do
  @moduledoc false

  # Money whose currency is written by name: `2 euros`, `100 New Zealand
  # dollars`, and the `dollars` of `100 EUR in dollars`.
  #
  # CLDR names every currency in every language, so this needs little vocabulary
  # of its own. But the names are made of ordinary words, and claiming them
  # wherever they appear would turn prose into money. So a name is read in two
  # places alone: straight after an amount, and straight after a conversion word.
  #
  # Part of a name may already be something else: `pounds` a unit, `US` the
  # microsecond, `New Zealand` a zone. The whole name outranks its parts, so it
  # is matched as text, longest run first.
  #
  # `pounds` on its own is a weight and a currency. After an amount it is the
  # weight, unless the line is a sum of money or is converted to a currency.
  # `£5/kg * 2 pounds` is neither, because what multiplies a price is a weight.

  alias Reckon.{Currency, Token}

  @additive [:plus, :minus]
  @multiplying [:times, :divide, :power, :per]

  @doc false
  @spec join([Token.t()], Reckon.Locales.locale()) :: [Token.t()]
  def join(tokens, locale) do
    tokens = join_names(tokens, locale)

    if money_only?(tokens, locale) do
      join_units(tokens, nil, locale)
    else
      tokens
    end
  end

  # The currency a line converts to, at the head of the tokens after the
  # conversion word.
  @doc false
  @spec target([Token.t()], Reckon.Locales.locale()) ::
          {:ok, atom(), String.t(), pos_integer()} | :error
  def target(tokens, locale) do
    longest = max(Currency.maximum_name_length(locale), Currency.maximum_marker_length(locale))

    longest_name(tokens, longest, &named_or_marked(&1, locale))
  end

  defp join_names([], _locale) do
    []
  end

  defp join_names([%Token{kind: :number, value: amount} = number | rest], locale)
       when is_number(amount) do
    case amount_name(rest, locale) do
      {:ok, code, name, count} ->
        {named, rest} = Enum.split(rest, count)

        [money(number, code, name, named) | join_names(rest, locale)]

      :error ->
        [number | join_names(rest, locale)]
    end
  end

  defp join_names([token | rest], locale) do
    [token | join_names(rest, locale)]
  end

  defp amount_name([%Token{kind: kind} | _rest] = tokens, locale) when kind in [:word, :unit] do
    longest_name(
      tokens,
      Currency.maximum_name_length(locale),
      &Currency.resolve_amount_name(&1, locale)
    )
  end

  defp amount_name(_tokens, _locale) do
    :error
  end

  defp longest_name(tokens, longest, resolve) do
    tokens
    |> Token.runs(longest)
    |> Enum.find_value(:error, &named(&1, tokens, resolve))
  end

  # One token that already has a reading keeps it. Only a name longer than the
  # token says more than the token does.
  defp named({_source, 1}, [%Token{kind: kind} | _rest], _resolve) when kind != :word do
    nil
  end

  defp named({source, count}, _tokens, resolve) do
    case resolve.(source) do
      {:ok, code} -> {:ok, code, source, count}
      :error -> nil
    end
  end

  defp named_or_marked(source, locale) do
    with :error <- Currency.resolve_name(source, locale) do
      Currency.resolve(source, locale)
    end
  end

  defp money_only?(tokens, locale) do
    not Enum.any?(tokens, &(&1.value in @multiplying)) and
      (Enum.any?(tokens, &(&1.kind == :money)) or converts_to_money?(tokens, locale))
  end

  defp converts_to_money?([], _locale) do
    false
  end

  defp converts_to_money?([token | rest], locale) do
    to_money?([token | rest], locale) or converts_to_money?(rest, locale)
  end

  defp to_money?([%Token{kind: :keyword, value: :to} | target], locale) do
    match?({:ok, _code, _name, _count}, target(target, locale))
  end

  defp to_money?(_tokens, _locale) do
    false
  end

  # A pound is money where it is a term of the sum or what is converted, so the
  # weight in `$20 + $5 for 2 pounds` stays one.
  defp join_units([], _previous, _locale) do
    []
  end

  defp join_units(
         [%Token{kind: :number, value: amount} = number, %Token{kind: :unit} = unit | rest],
         previous,
         locale
       )
       when is_number(amount) do
    term? = additive?(previous) or additive?(List.first(rest)) or to_money?(rest, locale)

    case Currency.resolve_amount_name(unit.source, locale) do
      {:ok, code} when term? ->
        [money(number, code, unit.source, [unit]) | join_units(rest, unit, locale)]

      _weight ->
        [number, unit | join_units(rest, unit, locale)]
    end
  end

  defp join_units([token | rest], _previous, locale) do
    [token | join_units(rest, token, locale)]
  end

  defp additive?(%Token{kind: :operator, value: value}) do
    value in @additive
  end

  defp additive?(_token) do
    false
  end

  defp money(%Token{value: amount} = number, code, name, named) do
    :money
    |> Token.new(Money.new(code, Currency.to_decimal(amount)), "#{amount} #{name}")
    |> Token.covering([number | named])
  end
end
