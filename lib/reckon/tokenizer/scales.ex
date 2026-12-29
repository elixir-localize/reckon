defmodule Reckon.Tokenizer.Scales do
  @moduledoc false

  # Numbers whose size is a word: `2 million`, `3 mil millones`, `2 Mio.`, `$2k`
  # and `2万5千`. The word becomes part of the number, and before anything looks
  # for a unit or a currency after it.
  #
  # A scale multiplies the smaller ones before it, and what is left is added, so
  # `2 million 500 thousand` is 2,500,000 and `3千5百万` is 35,000,000. A number
  # goes on after a scale where it has a smaller scale of its own, or in
  # Japanese where nothing is between them.
  #
  # A letter is a scale only against its number. `k` is one anywhere, and `M`
  # and `B` only in money, because `2M` is a length on most sheets. A sheet may
  # have a `k` of its own, which the tokenizer does not know, so the parser and
  # the highlighter ask `apart/2` for the two tokens back.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Currency, Language, Lexicon, Locales, Token}

  @thousand 1000
  @million 1_000_000

  @money_letters %{
    "k" => @thousand,
    "K" => @thousand,
    "m" => @million,
    "M" => @million,
    "b" => 1_000_000_000,
    "B" => 1_000_000_000
  }

  # `2 M€` and `3 Mrd€`, which are one word.
  @written_scales Enum.join(Map.keys(Language.entries(:scales_before_symbol)), "|")
  @before_symbol ~r/^(k|M|(?:#{@written_scales})\.?)(\p{Sc})$/u

  @symbol_scales Map.merge(
                   %{"k" => @thousand, "M" => @million},
                   Language.entries(:scales_before_symbol)
                 )

  @doc false
  @spec join([Token.t()], Locales.tag(), (String.t() -> Token.t())) :: [Token.t()]
  def join(tokens, locale, classify) do
    join(tokens, nil, locale, classify)
  end

  # `2k` as a number and the name of a variable.
  @doc false
  @spec apart([Token.t()], MapSet.t(String.t())) :: [Token.t()]
  def apart(tokens, variables) do
    Enum.flat_map(tokens, &parts(&1, Keyword.get(&1.alternatives, :apart), variables))
  end

  defp parts(token, nil, _variables) do
    [token]
  end

  defp parts(token, [_number, %Token{source: letter}] = parts, variables) do
    if MapSet.member?(variables, letter) do
      parts
    else
      [token]
    end
  end

  defp join([], _previous, _locale, _classify) do
    []
  end

  defp join([%Token{kind: :number, value: value} = number | rest], previous, locale, classify)
       when is_number(value) do
    case read(number, rest, previous, locale, classify) do
      {:ok, scaled, rest} -> [scaled | join(rest, scaled, locale, classify)]
      :error -> [number | join(rest, number, locale, classify)]
    end
  end

  defp join([token | rest], _previous, locale, classify) do
    [token | join(rest, token, locale, classify)]
  end

  defp read(number, rest, previous, locale, classify) do
    with :error <- lettered(number, rest, previous, locale),
         :error <- symbolled(number, rest, classify) do
      worded(number, rest, locale, classify)
    end
  end

  defp lettered(number, [%Token{source: letter} = token | rest], previous, locale)
       when is_map_key(@money_letters, letter) do
    if against?(number, token) and (letter == "k" or symbol?(previous, locale)) do
      scale = Map.fetch!(@money_letters, letter)
      scaled = scaled(number, [{number.value, 1}], scale, [token])

      {:ok, %{scaled | alternatives: [apart: [number, token]]}, rest}
    else
      :error
    end
  end

  defp lettered(_number, _rest, _previous, _locale) do
    :error
  end

  defp symbol?(%Token{source: source}, locale) do
    Currency.currency?(source, locale)
  end

  defp symbol?(nil, _locale) do
    false
  end

  defp symbolled(number, [%Token{kind: :word, source: source} = token | rest], classify) do
    case Regex.run(@before_symbol, source) do
      [_whole, letters, symbol] ->
        scale = Map.fetch!(@symbol_scales, String.trim_trailing(letters, "."))
        {word, currency} = split(token, letters, symbol, classify)

        {:ok, scaled(number, [{number.value, 1}], scale, [word]), [currency | rest]}

      nil ->
        :error
    end
  end

  defp symbolled(_number, _rest, _classify) do
    :error
  end

  defp worded(number, rest, locale, classify) do
    case scale(rest, locale, classify) do
      {:ok, scale, word, rest} ->
        terms = scale_terms([{number.value, 1}], scale)
        {terms, words, rest} = more(terms, [word], rest, locale, classify)
        {words, rest} = partitive(terms, words, rest, locale, classify)

        {:ok, number(number, terms, Enum.reverse(words)), rest}

      :error ->
        :error
    end
  end

  # The scales and the smaller numbers that go on from one. The terms are held
  # last first, each with the scale it has reached.
  defp more([{_value, last} | _terms] = terms, words, rest, locale, classify) do
    case scale(rest, locale, classify) do
      {:ok, scale, word, rest} ->
        terms
        |> scale_terms(scale)
        |> more([word | words], rest, locale, classify)

      :error ->
        smaller_number(terms, last, words, rest, locale, classify)
    end
  end

  defp smaller_number(
         terms,
         last,
         words,
         [%Token{kind: :number, value: value} = number | after_number] = rest,
         locale,
         classify
       )
       when is_integer(value) and value > 0 and value < last do
    if Enum.all?(terms, fn {term, _scale} -> term > 0 end) and
         goes_on?(number, last, hd(words), after_number, locale, classify) do
      more([{value, 1} | terms], [number | words], after_number, locale, classify)
    else
      {terms, words, rest}
    end
  end

  defp smaller_number(terms, _last, words, rest, _locale, _classify) do
    {terms, words, rest}
  end

  defp goes_on?(number, last, word, after_number, locale, classify) do
    case scale(after_number, locale, classify) do
      {:ok, scale, _word, _rest} -> scale < last
      :error -> trait?(Locales.language(locale), :unspaced) and against?(word, number)
    end
  end

  # `3千5百万`: the ten thousand is of everything smaller before it.
  defp scale_terms(terms, scale) do
    case Enum.split_while(terms, fn {_value, reached} -> reached < scale end) do
      {[], [{value, reached} | larger]} ->
        [{times(value, scale), reached * scale} | larger]

      {smaller, larger} ->
        [{times(sum(smaller), scale), scale} | larger]
    end
  end

  defp scale([%Token{kind: kind, source: source} = token | rest], locale, classify)
       when kind in [:word, :unit] do
    case Lexicon.scale(source, locale) do
      {:ok, scale} -> {:ok, scale, token, rest}
      :error -> first_scale(token, rest, locale, classify)
    end
  end

  defp scale(_tokens, _locale, _classify) do
    :error
  end

  # Japanese writes a scale against the word it counts: `3千円`, `200万人`.
  defp first_scale(%Token{source: source} = token, rest, locale, classify) do
    {first, remainder} = String.split_at(source, 1)

    with {:ok, scale} <- unspaced_scale(first, locale) do
      {word, remainder} = split(token, first, remainder, classify)

      {:ok, scale, word, [remainder | rest]}
    end
  end

  defp unspaced_scale(first, locale) do
    if trait?(Locales.language(locale), :unspaced) do
      Lexicon.scale(first, locale)
    else
      :error
    end
  end

  # French and Spanish count millions *of* a thing: `2 millions d'euros`,
  # `2 millones de euros`. The word joins them and asks for no share.
  defp partitive([{_value, reached} | _terms], words, rest, locale, classify)
       when reached >= @million do
    if trait?(Locales.language(locale), :millions_of) do
      without_of(words, rest, classify)
    else
      {words, rest}
    end
  end

  defp partitive(_terms, words, rest, _locale, _classify) do
    {words, rest}
  end

  defp without_of(words, [%Token{kind: :keyword, value: :of} = of, next | rest], _classify)
       when next.kind in [:word, :unit] do
    {[of | words], [next | rest]}
  end

  defp without_of(words, [%Token{kind: :word, source: source} = token | rest] = tokens, classify) do
    case Regex.run(~r/^(d['’])(.+)$/iu, source) do
      [_whole, elided, noun] ->
        {of, noun} = split(token, elided, noun, classify)

        {[of | words], [noun | rest]}

      nil ->
        {words, tokens}
    end
  end

  defp without_of(words, rest, _classify) do
    {words, rest}
  end

  defp split(%Token{start: start} = token, first, second, classify) do
    length = byte_size(first)

    {
      Token.at(%{token | source: first, kind: :word, value: first}, start, length),
      second
      |> classify.()
      |> Token.at(start + length, byte_size(second))
    }
  end

  defp against?(%Token{start: start, length: length}, %Token{start: next}) do
    start + length == next
  end

  defp scaled(number, terms, scale, words) do
    number(number, scale_terms(terms, scale), words)
  end

  defp number(%Token{source: source} = number, terms, words) do
    written = Enum.map_join([source | Enum.map(words, & &1.source)], " ", & &1)

    :number
    |> Token.new(sum(terms), written)
    |> Token.covering([number | words])
  end

  defp sum(terms) do
    terms
    |> Enum.map(fn {value, _reached} -> value end)
    |> Enum.sum()
  end

  # `1.1 million` is 1100000, where a float has `1.1 * 1_000_000` a little over.
  defp times(value, scale) when is_integer(value) do
    value * scale
  end

  defp times(value, scale) when is_float(value) do
    product =
      value
      |> Decimal.from_float()
      |> Decimal.mult(scale)

    if Decimal.integer?(product) do
      Decimal.to_integer(product)
    else
      Decimal.to_float(product)
    end
  end
end
