defmodule Reckon.Tokenizer.FromUntil do
  @moduledoc false

  # The Japanese for from one moment to another where one is `今` or in a place:
  # `9時から今まで`, `今から東京の18時まで`. The words after each end say what it is, and
  # `から` is made the word that joins two ends in every language.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Locales, Token}
  alias Reckon.Tokenizer.TimesThere

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    if trait?(Locales.language(locale), :particles) do
      {from, rest} = Enum.split_while(tokens, &(&1.source != "から"))
      from_to(from, rest, tokens, locale)
    else
      tokens
    end
  end

  defp from_to(from, [%Token{} = joiner | to], tokens, locale) do
    ends = {TimesThere.join(from, locale), to |> without_until() |> TimesThere.join(locale)}

    case ends do
      {[%Token{kind: :temporal} = from], [%Token{kind: :temporal} = to]} ->
        joined([from, %{joiner | kind: :keyword, value: :to}, to], tokens)

      _more ->
        tokens
    end
  end

  defp from_to(_from, [], tokens, _locale) do
    tokens
  end

  defp joined([from, _to, to] = joined, tokens) do
    if a_moment?(from.value) or a_moment?(to.value) do
      joined
    else
      tokens
    end
  end

  defp without_until(tokens) do
    if match?(%Token{source: "まで"}, List.last(tokens)) do
      Enum.drop(tokens, -1)
    else
      tokens
    end
  end

  defp a_moment?({:deictic, :now}) do
    true
  end

  defp a_moment?(fields) do
    is_map(fields) and (is_map_key(fields, :time_zone) or is_map_key(fields, :of_now))
  end
end
