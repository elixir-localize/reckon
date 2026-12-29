defmodule Reckon.Tokenizer.TimesEach do
  @moduledoc false

  # So much of a unit for each of several things: `100 pages at 2 min per page`,
  # `5 boxes at 3 kg each`, `1ページ2分で100ページ`, and the speed that a distance is
  # travelled at in Japanese, `60kmを時速80kmで`.
  #
  # The word between them becomes the `:at` of a price for each.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token}

  @each Language.words(:times_each_each)
  @every Language.words(:times_each_every)

  # Before a speed in Japanese.
  @degrees Language.words(:times_each_degrees)
  @speeds Language.words(:times_each_speeds)

  @doc false
  @spec arrange([Token.t()], Locales.tag()) :: [Token.t()]
  def arrange(tokens, locale) do
    if trait?(Locales.language(locale), :particles) do
      by_particles(tokens)
    else
      arranged(tokens, Lexicon.at_rate(locale))
    end
  end

  # `100 pages at 2 min per page`
  defp arranged([%Token{kind: :number} = count | rest] = tokens, words) do
    {things, joined} = Enum.split_while(rest, &(&1.kind == :word and lower(&1) not in words))

    case joined do
      [%Token{} = at, %Token{kind: :number} = number, %Token{kind: :unit} = unit | each] ->
        if match?([_ | _], things) and lower(at) in words and each?(each) do
          [count | things] ++ [at(at), number, unit | Enum.map(each, &word/1)]
        else
          tokens
        end

      _no_rate ->
        tokens
    end
  end

  defp arranged(tokens, _words) do
    tokens
  end

  defp each?([%Token{value: :per}, %Token{kind: :word} | rest]) do
    Enum.all?(rest, &(&1.kind == :word))
  end

  defp each?([%Token{} = each | rest]) do
    lower(each) in @each or (lower(each) in @every and match?([_ | _], rest))
  end

  defp each?([]) do
    false
  end

  # `60kmを時速80kmで`
  defp by_particles([
         number,
         %Token{kind: :unit} = unit,
         %Token{said: :object} = by,
         speed | rest
       ])
       when speed.source in @speeds do
    [number, unit, at(by), speed | rest]
  end

  # `1ページ2分で100ページ`
  defp by_particles([
         %Token{value: 1} = one,
         %Token{kind: :word} = thing,
         %Token{kind: :number} = number,
         %Token{kind: :unit} = unit,
         %Token{said: by} = joining,
         %Token{kind: :number} = count,
         %Token{source: counted} = things
       ])
       when by in [:by, :of] and thing.source == counted do
    times = %{joining | kind: :operator, value: :times, alternatives: []}

    [word(one), word(thing), number, unit, times, count, things]
  end

  # `100ページを1ページ2分で`
  defp by_particles([
         %Token{kind: :number} = count,
         %Token{source: counted} = things,
         %Token{said: :object} = joining,
         %Token{value: 1} = one,
         %Token{kind: :word} = thing,
         %Token{kind: :number} = number,
         %Token{kind: :unit} = unit | rest
       ])
       when thing.source == counted do
    [count, things, at(Token.covering(joining, [joining, one, thing])), number, unit | rest]
  end

  # `25度は華氏何度`
  defp by_particles([number, unit, %Token{value: :to} = to, %Token{kind: :unit} = wanted | rest]) do
    if Enum.map_join(rest, & &1.source) in @degrees do
      [number, unit, to, wanted | Enum.map(rest, &word/1)]
    else
      [number, unit, to, wanted | rest]
    end
  end

  defp by_particles(tokens) do
    tokens
  end

  defp at(token) do
    %{token | kind: :keyword, value: :at, alternatives: []}
  end

  defp word(token) do
    %{token | kind: :word, value: token.source, alternatives: []}
  end

  defp lower(%Token{source: source}) do
    String.downcase(source)
  end
end
