defmodule Reckon.Tokenizer.EveryOther do
  @moduledoc false

  # `un lundi sur deux` and `un lunes de cada dos`, which say `every` after the day, are
  # made `chaque deux lundi` and `cada dos lunes`. What reads the line after this finds the
  # word where the other languages have it, so that nothing takes the Monday for one day.
  #
  # The tokenizer changes the French `un` alone, by `mark/2`, since its words have to stay
  # in the order written; `cada` is in the Spanish line already.

  alias Reckon.{Language, Lexicon, Locales, Token}

  @doc false
  @spec mark([Token.t()], Locales.tag()) :: [Token.t()]
  def mark(tokens, locale) do
    words = Language.get(:every_other, Locales.language(locale))

    if is_nil(words) do
      tokens
    else
      marked(tokens, words, locale)
    end
  end

  defp marked([%Token{} = one, %Token{kind: :temporal, value: %{}} = day | rest], words, locale) do
    one =
      if word(one) in words.ones and match?({:ok, _two, _rest}, out_of(rest, words, locale)) and
           words.every not in words.out_of do
        %{one | kind: :word, source: words.every, value: words.every}
      else
        one
      end

    [one | marked([day | rest], words, locale)]
  end

  defp marked([token | rest], words, locale) do
    [token | marked(rest, words, locale)]
  end

  defp marked([], _words, _locale) do
    []
  end

  @doc false
  @spec arrange([Token.t()], Locales.tag()) :: [Token.t()]
  def arrange(tokens, locale) do
    words = Language.get(:every_other, Locales.language(locale))

    if is_nil(words) do
      tokens
    else
      every_other(tokens, words, locale)
    end
  end

  defp every_other(
         [%Token{} = one, %Token{kind: :temporal, value: %{}} = day | rest],
         words,
         locale
       ) do
    # `chaque lundi sur deux` is said too.
    one? = word(one) in [words.every | words.ones] and not is_map_key(day.value, :hour)

    case one? and out_of(rest, words, locale) do
      {:ok, two, rest} ->
        day = %{day | value: Map.delete(day.value, :relative)}

        [
          Token.new(:word, words.every, words.every),
          spacing(two),
          day | every_other(rest, words, locale)
        ]

      _one_day ->
        [one | every_other([day | rest], words, locale)]
    end
  end

  defp every_other([token | rest], words, locale) do
    [token | every_other(rest, words, locale)]
  end

  defp every_other([], _words, _locale) do
    []
  end

  # `sur deux`, `de cada dos`
  defp out_of(tokens, words, locale) do
    {between, rest} = Enum.split(tokens, length(words.out_of))

    with true <- Enum.map(between, &word/1) == words.out_of,
         [%Token{} = two | rest] <- rest,
         true <- interval?(two, locale) do
      {:ok, two, rest}
    end
  end

  # The 2 of `un lundi sur 2 à 9h` has been left as a word, since no unit follows it.
  defp spacing(%Token{} = two) do
    case Integer.parse(two.source) do
      {count, ""} -> %{two | kind: :number, value: count}
      _in_words -> two
    end
  end

  defp interval?(%Token{kind: :number, value: count}, _locale) do
    count in 2..100
  end

  defp interval?(%Token{source: <<digit, _more::binary>> = count}, _locale)
       when digit in ?1..?9 do
    match?({number, ""} when number in 2..100, Integer.parse(count))
  end

  defp interval?(two, locale) do
    match?({:ok, _interval}, Lexicon.interval(word(two), locale))
  end

  defp word(%Token{source: source}) do
    String.downcase(source)
  end
end
