defmodule Reckon.Tokenizer.PerThing do
  @moduledoc false

  # A price or an amount for each of something that is no unit: `€10/ticket for 3
  # tickets`, `5 kg per box × 4`. The thing divides nothing, and `€10 per ticket +
  # €2` divided by the two.
  #
  # `a` after a word is an article: `€10 for a taxi and 3 coffees`.

  alias Reckon.{Lexicon, Locales, Token}

  # What stands between the thing and how many there are of it.
  @joining %{
    en: ~w(for times x × * ·),
    de: ~w(für mal x × * ·),
    fr: ~w(pour fois x × * ·),
    es: ~w(para por x × * ·),
    ja: []
  }

  @signs ~w(times mal fois por x × * ·)

  @amounts [:money, :unit, :number]
  @numbers [:number, :money, :percentage]

  # How many of a thing there may be before its price.
  @several 2..999

  # The letters that a word and its plural share.
  @stem 3

  @doc false
  @spec join([Token.t()], Locales.tag(), [String.t()]) :: [Token.t()]
  # `2 €20 tickets`
  def join(
        [
          %Token{kind: :number, value: count} = number,
          %Token{kind: :money} = price,
          %Token{kind: :word} = thing | rest
        ],
        locale,
        names
      )
      when is_integer(count) and count in @several do
    if thing.source in names or not Regex.match?(~r/^\p{L}/u, thing.source) do
      [number, price | join([thing | rest], locale, names)]
    else
      [number, Token.new(:operator, :times, ""), price | join([thing | rest], locale, names)]
    end
  end

  def join(tokens, locale, names) do
    joined(tokens, [], %{
      joining: Map.fetch!(@joining, Locales.language(locale)),
      names: names,
      locale: locale
    })
  end

  defp joined([], _before, _context) do
    []
  end

  defp joined([per, %Token{kind: :word} = thing | rest], before, context) do
    if per?(per) and thing.source not in context.names do
      each(per, thing, rest, before, context)
    else
      [per | joined([thing | rest], [per | before], context)]
    end
  end

  defp joined([token | rest], before, context) do
    [token | joined(rest, [token | before], context)]
  end

  defp per?(%Token{kind: kind, value: value}) do
    (kind == :keyword and value == :per) or (kind == :operator and value == :divide)
  end

  defp each(per, thing, rest, before, context) do
    cond do
      article?(per, before) or priced?(thing, before, context) ->
        word = %{per | kind: :word, value: per.source, alternatives: []}

        [word | joined([thing | rest], [word | before], context)]

      counted?(thing, rest, before, context) ->
        [joining, count | rest] = rest
        said = [per, thing, joining]
        times = Token.new(:operator, :times, Enum.map_join(said, " ", & &1.source))

        [Token.covering(times, said), count | joined(rest, [count | before], context)]

      divides?(thing, rest) ->
        [%{per | kind: :malformed, alternatives: []}, thing | rest]

      true ->
        [per | joined([thing | rest], [per | before], context)]
    end
  end

  # An article has a word before it, and a rate the amount that it is of.
  defp article?(%Token{kind: :operator}, _before) do
    false
  end

  defp article?(_per, []) do
    true
  end

  defp article?(_per, [%Token{kind: kind} | _before]) do
    kind not in @amounts
  end

  # `3 tickets at €10 a ticket + €5`
  defp priced?(thing, [%Token{kind: :money}, %Token{source: at}, counted | _before], context) do
    String.downcase(at) in Lexicon.at_rate(context.locale) and same?(thing, counted)
  end

  defp priced?(_thing, _before, _context) do
    false
  end

  defp counted?(thing, [joining, %Token{kind: :number} | rest], [amount | _before], context) do
    word = String.downcase(joining.source)

    amount.kind in [:money, :unit] and word in context.joining and
      (same?(thing, List.first(rest)) or (word in @signs and not match?([%Token{} | _], rest)))
  end

  defp counted?(_thing, _rest, _before, _context) do
    false
  end

  defp same?(thing, %Token{kind: :word, source: counted}) do
    stem(thing.source) == stem(counted)
  end

  defp same?(_thing, _counted) do
    false
  end

  defp stem(word) do
    word
    |> String.downcase()
    |> String.slice(0, @stem)
  end

  # The number after the thing would be what the amount is divided by. `90 / about
  # 3` has no thing.
  defp divides?(_thing, [%Token{kind: :number} | _rest]) do
    false
  end

  defp divides?(_thing, rest) do
    Enum.any?(rest, &(&1.kind in @numbers))
  end
end
