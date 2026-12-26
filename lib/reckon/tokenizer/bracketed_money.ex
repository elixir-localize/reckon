defmodule Reckon.Tokenizer.BracketedMoney do
  @moduledoc false

  # A sum in brackets whose currency is outside them: `(2+3) EUR`, `(10+20)
  # dollars` and `$ (2+3)`. The currency becomes one of itself, which what is in
  # the brackets multiplies.

  alias Reckon.{Currency, Locales, Token}

  @doc false
  @spec join([Token.t()], Locales.locale()) :: [Token.t()]
  def join(tokens, locale) do
    joined(tokens, nil, locale)
  end

  defp joined([%Token{value: :rparen} = bracket | rest], _previous, locale) do
    case currency(rest, locale) do
      {:ok, code, count} ->
        {named, rest} = Enum.split(rest, count)
        one = one(code, named)

        [bracket, one | joined(rest, one, locale)]

      :error ->
        [bracket | joined(rest, bracket, locale)]
    end
  end

  # `10 / $ (2+3)` divides by all of what is after it, and is left alone.
  defp joined(
         [%Token{kind: :currency, value: code} = currency, %Token{value: :lparen} | _] = tokens,
         previous,
         locale
       ) do
    [_currency | rest] = tokens

    if operand?(previous) do
      times = Token.new(:operator, :times, "")

      [one(code, [currency]), times | joined(rest, times, locale)]
    else
      [currency | joined(rest, currency, locale)]
    end
  end

  defp joined([token | rest], _previous, locale) do
    [token | joined(rest, token, locale)]
  end

  defp joined([], _previous, _locale) do
    []
  end

  defp currency([%Token{kind: :currency, value: code} | rest], _locale) do
    if ends?(rest) do
      {:ok, code, 1}
    else
      :error
    end
  end

  defp currency([%Token{kind: :word} | _rest] = tokens, locale) do
    tokens
    |> Token.runs(Currency.maximum_name_length(locale))
    |> Enum.find_value(:error, fn {name, count} ->
      case Currency.resolve_amount_name(name, locale) do
        {:ok, code} -> {:ok, code, count}
        :error -> nil
      end
    end)
  end

  defp currency(_tokens, _locale) do
    :error
  end

  # `(2+3) EUR 10` has an amount of its own.
  defp ends?([%Token{kind: kind} | _rest]) do
    kind not in [:number, :money]
  end

  defp ends?([]) do
    true
  end

  defp operand?(nil) do
    true
  end

  defp operand?(%Token{kind: :operator, value: value}) do
    value not in [:rparen, :divide, :power]
  end

  defp operand?(_token) do
    false
  end

  defp one(code, tokens) do
    :money
    |> Token.new(Money.new(code, Decimal.new(1)), Enum.map_join(tokens, " ", & &1.source))
    |> Token.covering(tokens)
  end
end
