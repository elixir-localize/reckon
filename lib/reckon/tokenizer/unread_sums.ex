defmodule Reckon.Tokenizer.UnreadSums do
  @moduledoc false

  # Words that say something is to be done to the number beside them, which is
  # not done here: `round 3.7`, `half 9`, `10 over 2`, `15 sur 20`, `31 in hex`.
  #
  # Each is a word of prose to everything else, and passing over it would answer
  # with the number that was there before. So the word is made `:malformed`, and
  # the line refused by its name.

  alias Reckon.{Lexicon, Locales, Token}

  @amounts [:number, :money, :percentage]

  # After a number, and before one that is not whole.
  @rounding %{
    en: ~w(round rounded),
    de: ~w(runde runden gerundet aufgerundet abgerundet),
    fr: ~w(arrondi arrondir arrondis arrondie),
    es: ~w(redondea redondear redondeado redondeada),
    ja: ~w(四捨五入 切り上げ 切り捨て)
  }

  # `half of 9` and `half a kilo` are read.
  @halves %{
    en: ~w(half),
    de: ~w(hälfte),
    fr: ~w(moitié demi demie),
    es: ~w(mitad medio media),
    ja: ~w(半分)
  }

  # A mark out of twenty, a pressure, the sides of a board, or a quotient. And how
  # far something goes, `9 hasta 5`.
  @over %{
    en: ~w(over by),
    de: ~w(über),
    fr: ~w(sur par jusqu'à jusqu’à),
    es: ~w(sobre hasta),
    ja: []
  }

  # `$100 plus tax`, where nobody has said how much the tax is.
  @added %{
    en: ~w(plus minus),
    de: ~w(plus minus zzgl zuzüglich abzüglich),
    fr: ~w(plus moins),
    es: ~w(más menos),
    ja: []
  }

  # `1100円の10%税抜き`, the price without a tax that is in it.
  @in_price %{
    en: [],
    de: [],
    fr: [],
    es: [],
    ja: ~w(税込 税込み 税抜 税抜き 抜き 込み)
  }

  # `how long to double at 7%`
  @growing %{
    en: ~w(double triple),
    de: ~w(verdoppeln verdoppelt verdreifachen),
    fr: ~w(doubler tripler),
    es: ~w(duplicar duplicarse triplicar),
    ja: ~w(2倍 倍増)
  }

  @bases ~w(
    hex hexadecimal binary octal decimal base roman words
    hexadezimal binär oktal dezimal römisch worten
    hexadécimal binaire octal décimal romain lettres
    binario decimal romano letras
  )

  @doc false
  @spec mark([Token.t()], Locales.tag()) :: [Token.t()]
  def mark(tokens, locale) do
    language = Locales.language(locale)

    over =
      if in_percent?(tokens, locale) do
        []
      else
        Map.fetch!(@over, language)
      end

    marked(tokens, nil, %{
      rounding: Map.fetch!(@rounding, language),
      halves: Map.fetch!(@halves, language),
      over: over,
      added: Map.fetch!(@added, language),
      never: growing(tokens, language) ++ in_price(tokens, language)
    })
  end

  defp growing(tokens, language) do
    amounts = Enum.filter(tokens, &(&1.kind in @amounts))

    if match?([%Token{kind: :percentage}], amounts) do
      Map.fetch!(@growing, language)
    else
      []
    end
  end

  defp in_price(tokens, language) do
    kinds = Enum.map(tokens, & &1.kind)

    if :percentage in kinds and :operator not in kinds do
      Map.fetch!(@in_price, language)
    else
      []
    end
  end

  # `15 sur 20 en pourcentage` says what is to be made of the two, and so does
  # `quel pourcentage représente 15 sur 20`.
  defp in_percent?(tokens, locale) do
    tokens
    |> Enum.take(3)
    |> Enum.concat(Enum.take(tokens, -1))
    |> Enum.any?(
      &(&1.value in [:percent, "percent"] or Lexicon.percent?(String.downcase(&1.source), locale))
    )
  end

  defp marked([], _before, _words) do
    []
  end

  defp marked([token | rest], before, words) do
    token =
      if token.kind in [:word, :keyword] and
           unread?(String.downcase(token.source), before, rest, words) do
        %{token | kind: :malformed, alternatives: []}
      else
        token
      end

    [token | marked(rest, token, words)]
  end

  defp unread?(word, before, rest, words) do
    cond do
      word in words.rounding -> amount?(before) or fraction?(rest)
      word in words.halves -> begins?(before) and amount?(List.first(rest))
      word in words.added -> amount?(before) and words_only?(rest)
      word in words.never -> true
      true -> between_numbers?(word, before, rest, words)
    end
  end

  defp between_numbers?(word, before, rest, words) do
    cond do
      word in words.over -> number?(before) and number?(List.first(rest))
      # `9から5まで`
      word == "まで" -> number?(before) and match?([], rest)
      true -> based?(before, rest)
    end
  end

  defp words_only?([]) do
    false
  end

  defp words_only?(rest) do
    Enum.all?(rest, &(&1.kind == :word))
  end

  # `H1 revenue, first half $500` is a label.
  defp begins?(before) do
    is_nil(before) or before.kind == :operator
  end

  defp based?(before, [%Token{kind: kind, source: source} | _rest]) when kind in [:word, :unit] do
    number?(before) and String.downcase(source) in @bases
  end

  defp based?(_before, _rest) do
    false
  end

  defp fraction?([%Token{kind: kind, value: value} | _rest]) when kind in @amounts do
    kind != :number or not is_integer(value)
  end

  defp fraction?(_rest) do
    false
  end

  defp amount?(%Token{kind: kind}) do
    kind in @amounts
  end

  defp amount?(nil) do
    false
  end

  defp number?(%Token{kind: kind}) do
    kind == :number
  end

  defp number?(nil) do
    false
  end
end
