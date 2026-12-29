defmodule Reckon.Tokenizer.AskedMoney do
  @moduledoc false

  # `how many dollars is €100` and `100ユーロは何ドル`, which ask for a conversion: the
  # amount is put before the currency, as it is in `€100 in dollars`. Left as it was, the
  # question was answered with the €100 that it is about.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Locales, Token}
  alias Reckon.Temporal.Within
  alias Reckon.Tokenizer.CurrencyNames

  @doc false
  @spec turned([Token.t()], Locales.tag()) :: [Token.t()]
  def turned(tokens, locale) do
    language = Locales.language(locale)
    asked = Enum.reject(tokens, &(&1.source in ["?", "？", "¿"]))

    case conversion(asked, language, locale) do
      {money, currency} -> [money, Token.new(:keyword, :to, ""), currency]
      :error -> tokens
    end
  end

  defp conversion([%Token{kind: :money} = money | rest], language, locale)
       when trait?(language, :particles) do
    case rest do
      [_topic, %Token{said: :what} | named] ->
        named
        |> without_trailing(language)
        |> priced(money, locale)

      _no_question ->
        :error
    end
  end

  defp conversion(tokens, language, locale) do
    case Within.asked(tokens, locale) do
      ^tokens -> :error
      rest -> named_first(Enum.reverse(rest), language, locale)
    end
  end

  # Last first: the amount, the verb, and the currency before it.
  defp named_first([%Token{kind: :money} = money, %Token{source: verb} | named], language, locale) do
    if String.downcase(verb) in Language.get(:how_many_equal, language, []) do
      named
      |> Enum.reverse()
      |> Enum.drop_while(&(&1.value == :of))
      |> priced(money, locale)
    else
      :error
    end
  end

  defp named_first(_tokens, _language, _locale) do
    :error
  end

  defp without_trailing(tokens, language) do
    trailing = Language.fetch!(:how_many_trailing, language)

    Enum.reject(tokens, &(&1.source in trailing))
  end

  # What is left over is of the currency's name, the `americani` of `dollari americani`,
  # and only words are.
  defp priced(named, money, locale) do
    with {:ok, code, source, count} <- CurrencyNames.target(named, locale) do
      {read, left} = Enum.split(named, count)

      if Enum.all?(left, &(&1.kind == :word)) do
        {money, Token.covering(Token.new(:currency, code, source), read)}
      else
        :error
      end
    end
  end
end
