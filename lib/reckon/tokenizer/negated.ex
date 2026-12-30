defmodule Reckon.Tokenizer.Negated do
  @moduledoc false

  # `not at 9am`, `pas lundi` and `9時ではない` say when something is not, and the time alone
  # is a wrong answer. A repeat may leave its days out, `every day not Monday`, and no hour.

  alias Reckon.{Language, Lexicon, Locales, Token}

  @doc false
  # The word that says so, where the tree has a time that it is about.
  @spec word([Token.t()], Reckon.Tree.t(), Locales.tag()) :: String.t() | nil
  def word(tokens, tree, locale) do
    repeat? = match?({:repeat, _every, _which, _bounds}, tree)

    before(tokens, repeat?, locale) || after_it(tokens, repeat?, locale)
  end

  defp before([%Token{source: source} | rest], repeat?, locale) do
    if Language.word?(:negated_before, String.downcase(source), locale) and
         about?(rest, repeat?, locale) do
      source
    else
      before(rest, repeat?, locale)
    end
  end

  defp before([], _repeat?, _locale) do
    nil
  end

  defp about?(tokens, repeat?, locale) do
    case Enum.drop_while(tokens, &between?(&1, locale)) do
      [%Token{kind: :temporal} = moment | _rest] -> not repeat? or hour?(moment)
      _another -> false
    end
  end

  # `not before 9am`, `pas le lundi`, `no a las 9`
  defp between?(%Token{kind: :temporal}, _locale) do
    false
  end

  defp between?(%Token{source: source} = token, locale) do
    word = String.downcase(source)

    token.kind in [:keyword, :operator] or word in List.flatten(Lexicon.at(locale)) or
      word in Lexicon.date_articles(locale) or
      Language.word?(:left_out_opening, word, locale)
  end

  # `am Montag nicht`
  defp after_it(tokens, repeat?, locale) do
    line = Enum.map_join(tokens, &String.downcase(&1.source))

    said =
      :negated_after
      |> Language.get(Locales.language(locale), [])
      |> Enum.find(&String.ends_with?(line, &1))

    if not is_nil(said) and Enum.any?(tokens, &(&1.kind == :temporal and not repeat?)) do
      said
    end
  end

  defp hour?(%Token{value: value}) do
    match?({:at, _day, _time}, value) or (is_map(value) and is_map_key(value, :hour))
  end
end
