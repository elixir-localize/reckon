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
  alias Reckon.Temporal.Recurrence.{Bounds, DayParts, Lasting, LeftOut}

  @suffixes Language.words(:ordinal_suffixes)

  # What German counts with a point. Anything else after `2.` is the start of
  # another sentence.
  @counted ~w(day week month quarter year)

  # The words between a day of the month and its month: `15. des Monats`.
  @genitives Language.words(:written_ordinals_genitives)

  # Two words that spell one ordinal in Spanish, `vigésimo primero`.
  @two_words ~r/(?<![\p{L}\p{M}])([\p{L}\p{M}]+)\s+([\p{L}\p{M}]+)(?![\p{L}\p{M}])/u

  @doc false
  # `vigésimo primero de junio` as `21.º de junio`, before the date scanner can
  # take `primero de junio` out of it.
  @spec digits(String.t(), Locales.tag()) :: {String.t(), [Reckon.Plain.replacement()]}
  def digits(text, locale) do
    language = Locales.language(locale)

    tens =
      case Language.fetch(:written_ordinals_tens, language) do
        {:ok, tens} -> in_digits(tens, text, locale)
        :error -> []
      end

    dates =
      case Language.fetch(:written_ordinals_of_a_date, language) do
        {:ok, patterns} -> Enum.flat_map(patterns, &of_a_date(&1, text, locale))
        :error -> []
      end

    (tens ++ dates)
    |> Enum.sort()
    |> Enum.dedup_by(fn {start, _length, _digits} -> start end)
    |> written(text)
  end

  # `June first` as `June 1`, `jeden fünften Juni` as `jeden 5. Juni`, and `le quinze de
  # chaque mois` as `le 15 de chaque mois`.
  defp of_a_date({dates, ending}, text, locale) do
    dates
    |> Regex.scan(text, return: :index, capture: ["day", "ordinal"])
    |> Enum.flat_map(fn [{start, length}, {word, size}] ->
      case day_of(String.downcase(binary_part(text, word, size)), locale) do
        {:ok, day} when day in 1..31 -> [{start, length, "#{day}#{ending_of(ending, day)}"}]
        _no_day -> []
      end
    end)
  end

  defp day_of(words, locale) do
    apart = String.replace(words, "-", " ")

    # `twenty first` is written `twenty-first` as well.
    with :error <- Lexicon.ordinal(words, locale),
         :error <- Lexicon.ordinal(String.replace(words, " ", "-"), locale),
         :error <- Lexicon.number(words, locale),
         :error <- Lexicon.number(apart, locale) do
      case String.split(apart) do
        [tens, _and, ones] -> sum(Lexicon.number(tens, locale), Lexicon.number(ones, locale))
        _one_word -> :error
      end
    end
  end

  # `treinta y uno`
  defp sum({:ok, tens}, {:ok, ones}) when tens in [20, 30] and ones in 1..9 do
    {:ok, tens + ones}
  end

  defp sum(_tens, _ones) do
    :error
  end

  defp ending_of({most, others}, day) do
    Map.get(others, day, most)
  end

  defp ending_of(ending, _day) do
    ending
  end

  defp in_digits(tens, text, locale) do
    tens
    |> Regex.scan(text, return: :index)
    |> Enum.flat_map(fn [{start, length}] -> spelled(text, start, length, locale) end)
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
         language,
         locale,
         true
       )
       when value in 1..31 and trait?(language, :ordinals_with_point) do
    if every?(every, locale) and Token.flush?(number, point) do
      written = Token.new(:ordinal, value, number.source <> ".")

      [every, Token.covering(written, [number, point]) | joined(rest, language, locale, true)]
    else
      [every | joined([number, point | rest], language, locale, true)]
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
         (suffixed?(value, suffix.source) or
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
  defp suffixed?(value, suffix) do
    suffix = String.downcase(suffix)

    if suffix in @suffixes do
      case Localize.Number.to_string(value, locale: Locales.english(), format: :ordinal) do
        {:ok, written} -> String.ends_with?(written, suffix)
        {:error, _reason} -> false
      end
    else
      false
    end
  end

  defp local?(language, _value, ".", rest, context)
       when trait?(language, :ordinals_with_point) do
    counts?(rest, context)
  end

  # `1er` and `21e`.
  defp local?(language, value, suffix, _rest, _context)
       when trait?(language, :marked_ordinals) do
    suffixes = Language.fetch!(:written_ordinals_suffixes, language)
    of_number = Language.get(:written_ordinals_of_number, language, %{})

    suffix in Map.get(of_number, value, suffixes)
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

  # `am 5. und am 10.`
  defp counts?(
         [
           %Token{} = link,
           %Token{} = on,
           %Token{kind: :number} = number,
           %Token{source: "."} = point | rest
         ],
         {locale, _every?} = context
       ) do
    String.downcase(on.source) in Lexicon.on_day(locale) and
      counts?([link, number, point | rest], context)
  end

  # `jeden Monat am 5. und am 10. um 9 Uhr`
  defp counts?([%Token{} = at, %Token{kind: :temporal, value: %{hour: _hour}} | _rest], context) do
    {locale, every?} = context

    said = String.downcase(at.source)

    every? and
      ([said] in Lexicon.at(locale) or Language.word?(:times_of_day_from, said, locale))
  end

  # `jeden Monat am 5. und 10. 3 Mal`
  defp counts?([%Token{kind: :number}, %Token{source: source} | _rest], {locale, every?}) do
    every? and Lasting.counting?(source, locale)
  end

  # `1. und dritter Montag`
  defp counts?([%Token{} = link, %Token{kind: :word} = next | rest], {locale, every?} = context) do
    if joins?(link, locale) do
      match?({:ok, _position}, Lexicon.ordinal(String.downcase(next.source), locale)) and
        counts?(rest, context)
    else
      counted?(link, locale) or (every? and ends?([link, next | rest], locale))
    end
  end

  defp counts?([%Token{} = next | _rest] = tokens, {locale, every?}) do
    counted?(next, locale) or (every? and ends?(tokens, locale)) or
      Lexicon.half_year?(String.downcase(next.source), locale)
  end

  # `jeden 15.`
  defp counts?([], {_locale, every?}) do
    every?
  end

  # `jeden Monat am 5. und 10. abends`, `jeden 15. bis März`
  defp ends?(tokens, locale) do
    not is_nil(DayParts.beside_day(tokens, locale)) or
      Bounds.opening(tokens, locale) != :error or LeftOut.opens?(tokens, locale)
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
