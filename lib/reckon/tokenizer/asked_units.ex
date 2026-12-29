defmodule Reckon.Tokenizer.AskedUnits do
  @moduledoc false

  # A unit that is one word with what asks how many: `何年` and `何時間`, which the
  # Japanese dictionary keeps whole or cuts in the wrong place, and the French
  # `d'heures` of `combien d'heures`.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.Units
  alias Reckon.{Language, Lexicon, Locales, Said, Token}

  # `何時間` arrives as `何時` and `間`.
  @hours Language.words(:asked_units_hours)

  @counters Language.entries(:asked_units_counters)

  @doc false
  @spec split([Token.t()], Locales.tag()) :: [Token.t()]
  def split(tokens, locale) do
    language = Locales.language(locale)

    cond do
      trait?(language, :particles) -> counters(tokens, language)
      trait?(language, :elided_articles) -> elided(tokens, locale)
      true -> tokens
    end
  end

  defp counters([%Token{source: first} = what, %Token{source: second} = unit | rest], language)
       when [first, second] == @hours do
    whole = Token.covering(%{what | source: first <> second}, [what, unit])

    counter(whole, "hour", language) ++ counters(rest, language)
  end

  defp counters([%Token{source: source} = word | rest], language)
       when is_map_key(@counters, source) do
    counter(word, Map.fetch!(@counters, source), language) ++ counters(rest, language)
  end

  defp counters([token | rest], language) do
    [token | counters(rest, language)]
  end

  defp counters([], _language) do
    []
  end

  defp counter(word, unit, language) do
    apart(word, Said.word(:what, language), unit)
  end

  defp elided([%Token{kind: :word, source: source} = word | rest], locale) do
    {opening, name} = Lexicon.split_elision(source, locale)

    unit = Units.resolve(name, locale)

    if opening != "" and match?({:ok, _unit}, unit) do
      apart(word, opening, elem(unit, 1)) ++ elided(rest, locale)
    else
      [word | elided(rest, locale)]
    end
  end

  defp elided([token | rest], locale) do
    [token | elided(rest, locale)]
  end

  defp elided([], _locale) do
    []
  end

  # The word as two tokens, each in its own place.
  defp apart(%Token{start: start, length: length} = word, opening, unit) do
    size = byte_size(opening)
    name = binary_part(word.source, size, byte_size(word.source) - size)

    [
      Token.at(Token.new(:word, opening, opening), start, size),
      Token.at(Token.new(:unit, unit, name), start + size, length - size)
    ]
  end
end
