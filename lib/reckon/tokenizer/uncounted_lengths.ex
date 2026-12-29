defmodule Reckon.Tokenizer.UncountedLengths do
  @moduledoc false

  # `days until June + 1 month` asks how many there are, and `a few days after
  # June 5` does not say. A unit alone is one of itself, so each of them would be
  # answered with the day beside the date. `day before June 5` is that day.

  alias Reckon.{Language, Lexicon, Locales, Token}

  # French `mois` is one of them as well.
  @one_or_more Language.words(:uncounted_one_or_more)

  @doc false
  @spec refuse([Token.t()], MapSet.t(String.t()), Locales.tag()) :: [Token.t()]
  def refuse(tokens, variables, locale) do
    refused(tokens, nil, variables, locale)
  end

  defp refused([%Token{kind: :unit} = unit, %Token{value: role} | _] = tokens, before, names, tag)
       when role in [:before, :after] do
    [_unit | rest] = tokens

    if counted?(before, names) or not many?(unit, tag) do
      [unit | refused(rest, unit, names, tag)]
    else
      [%{unit | kind: :malformed, alternatives: []} | rest]
    end
  end

  defp refused([token | rest], _before, names, tag) do
    [token | refused(rest, token, names, tag)]
  end

  defp refused([], _before, _names, _tag) do
    []
  end

  defp many?(%Token{source: source}, tag) do
    word = String.downcase(source)

    word not in @one_or_more and Lexicon.plural_unit?(word, tag)
  end

  defp counted?(nil, _names) do
    false
  end

  # `n days after June 5`, on a sheet that says what `n` is.
  defp counted?(%Token{kind: :word, source: source}, names) do
    source in names
  end

  defp counted?(_number, _names) do
    true
  end
end
