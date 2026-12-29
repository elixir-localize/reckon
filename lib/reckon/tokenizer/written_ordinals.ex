defmodule Reckon.Tokenizer.WrittenOrdinals do
  @moduledoc false

  # Ordinals in digits: `4th`, `2.` in German, `1er` and `2e` in French, `2.º`
  # in Spanish. The number scanner takes the digits and leaves the rest behind,
  # so they reach here as two tokens and leave as one.
  #
  # English is read on every sheet. The others are read on their own, since
  # `2e` on an English sheet is anything but the second.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token}

  @english ~w(st nd rd th)

  # What German counts with a point. Anything else after `2.` is the start of
  # another sentence.
  @counted ~w(day week month quarter year)

  # The words between a day of the month and its month: `15. des Monats`.
  @genitives ~w(des im)

  # Two words that spell one ordinal in Spanish, `vigésimo primero`.
  @two_words ~r/(?<![\p{L}\p{M}])([\p{L}\p{M}]+)\s+([\p{L}\p{M}]+)(?![\p{L}\p{M}])/u

  @tens ~r/(?<![\p{L}\p{M}])(?:vig[ée]sim|trig[ée]sim)[oa]\s+[\p{L}\p{M}]+(?![\p{L}\p{M}])/iu

  @doc false
  # `vigésimo primero de junio` as `21.º de junio`, before the date scanner can
  # take `primero de junio` out of it.
  @spec digits(String.t(), Locales.tag()) :: {String.t(), [Reckon.Plain.replacement()]}
  def digits(text, locale) do
    if Locales.language(locale) == :es do
      in_digits(text, locale)
    else
      {text, []}
    end
  end

  defp in_digits(text, locale) do
    @tens
    |> Regex.scan(text, return: :index)
    |> Enum.flat_map(fn [{start, length}] -> spelled(text, start, length, locale) end)
    |> written(text)
  end

  defp spelled(text, start, length, locale) do
    words =
      text
      |> binary_part(start, length)
      |> String.downcase()
      |> String.replace(@two_words, "\\1 \\2")

    case Lexicon.ordinal(words, locale) do
      {:ok, position} -> [{start, length, "#{position}.º"}]
      :error -> []
    end
  end

  defp written(replacements, text) do
    {written, position} =
      Enum.reduce(replacements, {"", 0}, fn {start, length, digits}, {written, position} ->
        {written <> binary_part(text, position, start - position) <> digits, start + length}
      end)

    {written <> binary_part(text, position, byte_size(text) - position),
     Enum.map(replacements, fn {start, length, digits} -> {start, length, byte_size(digits)} end)}
  end

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    joined(tokens, Locales.language(locale), locale, Enum.any?(tokens, &every?(&1, locale)))
  end

  defp every?(%Token{source: source}, locale) do
    source
    |> String.downcase()
    |> Lexicon.every?(locale)
  end

  defp joined([], _language, _locale, _every?) do
    []
  end

  # `jeden 15. bis März`, where the point ends no sentence.
  defp joined(
         [
           %Token{} = every,
           %Token{kind: :number, value: value} = number,
           %Token{kind: :word, source: "."} = point | rest
         ],
         :de,
         locale,
         true
       )
       when value in 1..31 do
    if every?(every, locale) and Token.flush?(number, point) do
      written = Token.new(:ordinal, value, number.source <> ".")

      [every, Token.covering(written, [number, point]) | joined(rest, :de, locale, true)]
    else
      [every | joined([number, point | rest], :de, locale, true)]
    end
  end

  # The suffix may already have been classified. `st` is Unity's abbreviation
  # for the stone, so it is a unit here where `nd` is a word.
  defp joined(
         [
           %Token{kind: :number, value: value} = number,
           %Token{kind: kind} = suffix | rest
         ],
         language,
         locale,
         every?
       )
       when is_integer(value) and kind in [:word, :unit] do
    # `1st` is the first of something, and `1 st` is a stone.
    if Token.flush?(number, suffix) and
         (english?(value, suffix.source) or
            local?(language, value, suffix.source, rest, {locale, every?})) do
      source = number.source <> suffix.source
      written = Token.covering(Token.new(:ordinal, value, source), [number, suffix])

      [written | joined(rest, language, locale, every?)]
    else
      [number | joined([suffix | rest], language, locale, every?)]
    end
  end

  defp joined([token | rest], language, locale, every?) do
    [token | joined(rest, language, locale, every?)]
  end

  # Whether the number takes that suffix at all. English writes `1st` and
  # `21st` but `11th` and `10th`, so `10st` is a weight. CLDR writes the form,
  # so there is no table of suffixes and their exceptions here. The end of the
  # form is compared rather than the whole of it, since CLDR writes the
  # thousandth as `1,000th`.
  defp english?(value, suffix) do
    suffix = String.downcase(suffix)

    if suffix in @english do
      case Localize.Number.to_string(value, locale: :en, format: :ordinal) do
        {:ok, written} -> String.ends_with?(written, suffix)
        {:error, _reason} -> false
      end
    else
      false
    end
  end

  defp local?(:de, _value, ".", rest, context) do
    counts?(rest, context)
  end

  defp local?(:es, value, suffix, _rest, _context) when value in [1, 3] do
    suffix in Language.fetch!(:written_ordinals_suffixes, :es) or
      suffix in Language.fetch!(:written_ordinals_first, :es)
  end

  defp local?(:fr, 1, suffix, _rest, _context) do
    suffix in Language.fetch!(:written_ordinals_first, :fr)
  end

  defp local?(language, _value, suffix, _rest, _context)
       when trait?(language, :marked_ordinals) do
    suffix in Language.fetch!(:written_ordinals_suffixes, language)
  end

  defp local?(_language, _value, _suffix, _rest, _context) do
    false
  end

  # Whether what follows `2.` is something to count, or the next of a list of
  # ordinals that something follows.
  defp counts?([%Token{kind: :temporal, value: %{day_of_week: _weekday}} | _rest], _context) do
    true
  end

  defp counts?([%Token{kind: :unit, value: unit} | _rest], _context) when unit in @counted do
    true
  end

  defp counts?(
         [%Token{} = link, %Token{kind: :number}, %Token{source: "."} | rest],
         {locale, _every?} = context
       ) do
    joins?(link, locale) and counts?(rest, context)
  end

  # `1. und dritter Montag`
  defp counts?([%Token{} = link, %Token{kind: :word} = next | rest], {locale, _every?} = context) do
    if joins?(link, locale) do
      match?({:ok, _position}, Lexicon.ordinal(String.downcase(next.source), locale)) and
        counts?(rest, context)
    else
      counted?(link, locale)
    end
  end

  defp counts?([%Token{} = next | _rest], {locale, _every?}) do
    counted?(next, locale) or Lexicon.half_year?(String.downcase(next.source), locale)
  end

  # `jeden 15.`
  defp counts?([], {_locale, every?}) do
    every?
  end

  defp counted?(%Token{source: source} = next, locale) do
    word = String.downcase(source)

    word in @genitives or Lexicon.weekday?(word, locale) or every?(next, locale)
  end

  defp joins?(%Token{source: ","}, _locale) do
    true
  end

  defp joins?(%Token{source: source}, locale) do
    source
    |> String.downcase()
    |> Lexicon.link(locale)
    |> Kernel.==({:ok, :join})
  end
end
