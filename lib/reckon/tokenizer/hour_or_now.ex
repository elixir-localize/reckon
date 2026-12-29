defmodule Reckon.Tokenizer.HourOrNow do
  @moduledoc false

  # Italian has one word for now and for an hour. `ora + 2 ore` begins with the first, and
  # `20 € all'ora` ends with the second. It is now where a moment can be: at the head of
  # what is said, after a sign, or after the word that something runs from or to.

  alias Reckon.{Language, Locales, Token}

  @signs [:plus, :minus]

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    language = Locales.language(locale)

    case Language.fetch(:hour_or_now, language) do
      {:ok, %{} = words} -> each(tokens, nil, words)
      :error -> tokens
    end
  end

  defp each([%Token{value: {:deictic, :now}} = token | rest], before, words) do
    if spoken(token) in words.said and not now?(before, List.first(rest), words) do
      hour = %{token | kind: :unit, value: "hour"}

      [hour | each(rest, hour, words)]
    else
      [token | each(rest, token, words)]
    end
  end

  defp each([token | rest], _before, words) do
    [token | each(rest, token, words)]
  end

  defp each([], _before, _words) do
    []
  end

  # `ora di Londra` is the hour there.
  defp now?(nil, %Token{} = next, words) do
    spoken(next) not in words.of_a_place
  end

  defp now?(nil, nil, _words) do
    true
  end

  defp now?(%Token{kind: :operator, value: value}, _next, _words) do
    value in @signs
  end

  defp now?(%Token{} = before, _next, words) do
    spoken(before) in words.after_words
  end

  defp spoken(%Token{source: source}) do
    String.downcase(source)
  end
end
