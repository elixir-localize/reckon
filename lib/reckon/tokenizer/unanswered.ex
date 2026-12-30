defmodule Reckon.Tokenizer.Unanswered do
  @moduledoc false

  # A line whose tree has left out what it is about. `how many meetings at 9am` is no nine
  # o'clock, and `every day at 9 45` has an hour that its days have not.

  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Tree.Fields

  @doc false
  # The words that the tree has no answer to.
  @spec word([Token.t()], Reckon.Tree.t(), Locales.tag()) :: String.t() | nil
  def word(tokens, {:repeat, _every, _which, bounds}, locale) do
    asked(tokens, locale) || lost_hour(tokens, bounds, locale)
  end

  def word(tokens, tree, locale) do
    if Fields.moment?(tree) do
      asked(tokens, locale) || one_side(List.last(tokens), locale)
    end
  end

  # `明日19時以降` is from seven on, and not at seven.
  defp one_side(%Token{kind: :word, source: source}, locale) do
    sides = Language.fetch!(:times_of_day_sides_after, Locales.language(locale))

    if Enum.any?(sides, fn {_side, words} -> source in words end) do
      source
    end
  end

  defp one_side(_no_word, _locale) do
    nil
  end

  # The `de` of `combien de` asks nothing where a line begins with it.
  defp asked([%Token{kind: :word, source: source} | _rest], locale) do
    if Lexicon.how_many?(String.downcase(source), locale) do
      source
    end
  end

  defp asked(_tokens, _locale) do
    nil
  end

  # `at 1400` and `at 9 45`, and not the `at 3 sites` of a remark.
  defp lost_hour(tokens, bounds, locale) do
    if not Keyword.has_key?(bounds, :at) and not Keyword.has_key?(bounds, :during) do
      lost(tokens, Lexicon.at(locale))
    end
  end

  defp lost([], _at) do
    nil
  end

  # The `à` of `de 2028 à 2030` goes from one number to another.
  defp lost([%Token{kind: :number}, _to | rest], at) do
    lost(rest, at)
  end

  defp lost([_token | rest] = tokens, at) do
    Enum.find_value(at, &after_words(tokens, &1)) || lost(rest, at)
  end

  defp after_words(tokens, words) do
    {said, rest} = Enum.split(tokens, length(words))

    if Enum.map(said, &String.downcase(&1.source)) == words do
      number_alone(rest)
    end
  end

  defp number_alone([%Token{kind: :number, source: source}]) do
    source
  end

  defp number_alone([%Token{kind: :number, source: source}, %Token{kind: :number} | _rest]) do
    source
  end

  defp number_alone(_tokens) do
    nil
  end
end
