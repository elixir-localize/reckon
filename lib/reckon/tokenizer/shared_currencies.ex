defmodule Reckon.Tokenizer.SharedCurrencies do
  @moduledoc false

  # `100 EUR in francs` and `2 pesos`, on a sheet whose reader has neither at
  # home. Several countries have a franc, so the line is refused with the name
  # in the reason, where ignoring it would answer with the euros unconverted.
  #
  # The name has to be the whole of what is converted to, or the unit of a
  # number, so `3 couronnes à 2 €` are loaves.

  alias Reckon.{Lexicon, Locales, Token}

  @doc false
  @spec check([Token.t()], MapSet.t(String.t()), Locales.locale()) ::
          :ok | {:error, {:several_currencies, String.t(), atom()}}
  def check(tokens, variables, locale) do
    shared = fn token -> shared(token, variables, locale) end

    find(tokens, false, shared)
  end

  defp find([], _amount?, _shared) do
    :ok
  end

  defp find([%Token{kind: :number}, %Token{kind: :word} = name | rest], _amount?, shared) do
    refuse(ends?(rest), name, rest, shared)
  end

  defp find([%Token{value: :to}, %Token{kind: :word} = name | rest], true, shared) do
    refuse(ends?(rest), name, rest, shared)
  end

  # `100 EUR をフランに`, where the word that converts comes last.
  defp find([%Token{kind: :word} = name, %Token{value: :to} = to], true, shared) do
    refuse(true, name, [to], shared)
  end

  defp find([%Token{kind: kind} | rest], amount?, shared) do
    find(rest, amount? or kind in [:number, :money, :variable, :line_ref], shared)
  end

  defp refuse(whole?, name, rest, shared) do
    code = shared.(name)

    if whole? and not is_nil(code) do
      {:error, {:several_currencies, name.source, code}}
    else
      find([name | rest], true, shared)
    end
  end

  defp ends?([]) do
    true
  end

  defp ends?([%Token{kind: :keyword, value: :per} | _rest]) do
    true
  end

  # `100 EUR をフランに`, whose first particle converts.
  defp ends?([%Token{kind: :word, source: "に"}]) do
    true
  end

  # `3 francs a kilo`.
  defp ends?([%Token{kind: :word}, %Token{kind: :unit}]) do
    true
  end

  defp ends?([%Token{kind: :operator, value: value} | _rest]) do
    value not in [:comma, :lparen]
  end

  defp ends?([%Token{value: :to}, %Token{kind: kind} | _rest]) do
    kind not in [:number, :money]
  end

  defp ends?([%Token{value: :to}]) do
    true
  end

  defp ends?(_more) do
    false
  end

  defp shared(%Token{source: source}, variables, locale) do
    if MapSet.member?(variables, source) do
      nil
    else
      Lexicon.shared_currency_noun(source, locale)
    end
  end
end
