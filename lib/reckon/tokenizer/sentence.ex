defmodule Reckon.Tokenizer.Sentence do
  @moduledoc false

  # The marks of a sentence, which are no part of what it says: the point of
  # `Dinner 20 kg.`, the question mark of `12 plus five?`, a comma that nothing is after and the capital that
  # begins `A week from Friday`, which is the ampere elsewhere.
  #
  # A mark becomes a space, and a capital its small letter. The point of an
  # abbreviation stays, `9 p.m.`, `2 Std.` and `600 v. Chr.`, as does the
  # one that makes an ordinal in German, `jeden 15.`. A `!` after a number, or a name for
  # one, is a factorial.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.Weekdays
  alias Reckon.{Currency, Language, Lexicon, Locales, Plain, Units}
  alias Reckon.Tokenizer.Spelled

  # The last mark of a line, with the word before it.
  @last ~r/(\S*?)([.!?。…,;、，；]+)(["'”’»)\]]*)\s*$/u

  # The end of a sentence that another comes after.
  @inner ~r/(?<=\s)(?!#{Language.pattern(:sentence_era)})([\p{L}\p{Sc}%°²³\/]+)([.!?。])(?=\s+\p{Lu})/u

  # What a line of a list begins with. A number and a point is a day in German,
  # `1. Juni`.
  @marker ~r/^\s*(?:[-*•‣◦]|\d{1,2}\))\s+(?:\[[ xX]?\]\s*)?(?=(\p{L}+))/u
  @list ~r/^\s*(?:[-*•‣◦]|\d{1,2}[.)])\s+(?:\[[ xX]?\]\s*)?(?=(\p{L}+))/u

  @article ~r/^\s*(A)(?=\s+[\p{L}\p{N}])/u

  # `v. Chr.` and `a. C.` are in two words.
  @in_two_words ~r/(?<!\p{L})\p{L}{1,2}\.\s?$/u

  @day ~r/^(?:0?[1-9]|[12]\d|3[01]|(?:.*[-–])?\d{1,2}\.\d{1,2})$/u
  @at ~r/(?<!\p{L})(?:#{Language.pattern(:sentence_before_time)})\s+$/iu

  # `nach 5.6.` is after the fifth of June.
  @day_and_month ~r/^(?:0?[1-9]|[12]\d|3[01])\.(?:0?[1-9]|1[0-2])$/
  @at_a_time ~r/(?<!\p{L})(?:#{Language.pattern(:sentence_at_time)})\s+$/iu

  @doc false
  @spec digits(String.t(), Locales.tag(), [String.t()]) ::
          {String.t(), [Plain.replacement()]}
  def digits(text, locale, names) do
    language = Locales.language(locale)

    [
      marker(text, language, names),
      article(text, language, names),
      inner(text, locale),
      last(text, locale, names)
    ]
    |> Enum.concat()
    |> Enum.sort()
    |> Enum.dedup_by(fn {start, _length, _written} -> start end)
    |> Spelled.written(text)
  end

  # `- milk $4`, `2) milk $4`. A dash before a number or a name of the sheet's is
  # a minus sign.
  defp marker(text, language, names) do
    pattern =
      if Language.get(:sentence_numbered, language, false) do
        @list
      else
        @marker
      end

    case Regex.run(pattern, text, return: :index) do
      [{start, length}, word] ->
        if slice(text, word) in names do
          []
        else
          [{start, length, " "}]
        end

      nil ->
        []
    end
  end

  defp article(text, language, names) when trait?(language, :a_begins_a_sentence) do
    case Regex.run(@article, text, return: :index) do
      [_whole, {start, length}] ->
        if "A" in names do
          []
        else
          [{start, length, small(language)}]
        end

      nil ->
        []
    end
  end

  defp article(_text, _language, _names) do
    []
  end

  # `A 9 heures`, whose capital goes without its accent.
  defp small(language) do
    Language.fetch!(:sentence_small_a, language)
  end

  defp last(text, locale, names) do
    case Regex.run(@last, text, return: :index) do
      [_whole, word, {start, length}, _closing] ->
        before = binary_part(text, 0, elem(word, 0))
        mark = binary_part(text, start, 1)
        marks = binary_part(text, start, length)

        # `at 9 p.m.?` has the point of an abbreviation and then its own.
        cond do
          not said?(slice(text, word), mark, before, locale) and
              not (mark == "!" and named?(slice(text, word), names)) ->
            blank(start, length)

          # `5!!` is no `5!`, and is 15 to some.
          marks =~ ~r/^!!/ ->
            factorials = length - byte_size(String.trim_leading(marks, "!"))
            blank(start + factorials, length - factorials)

          true ->
            blank(start + 1, length - 1)
        end

      nil ->
        []
    end
  end

  # `n!` and `(n)!`
  defp named?(word, names) do
    name =
      word
      |> String.trim_trailing(")")
      |> String.trim_leading("(")

    name in names
  end

  defp blank(_start, 0) do
    []
  end

  defp blank(start, length) do
    [{start, length, " "}]
  end

  # `20 kg. Bring the wine.` has a unit at the end of the first.
  defp inner(text, locale) do
    for [_whole, word, {start, length}] <- Regex.scan(@inner, text, return: :index),
        name = slice(text, word),
        before = binary_part(text, 0, elem(word, 0)),
        not said?(name, binary_part(text, start, length), before, locale),
        measure?(name, locale) do
      {start, length, " "}
    end
  end

  # Whether the mark is part of what is said.
  defp said?(word, "!", _before, _locale) do
    Regex.match?(~r/^[^\p{L}]*[\p{N})]$/u, word)
  end

  defp said?(word, ".", before, locale) do
    word == "" or ordinal?(word, before, Locales.language(locale)) or
      Regex.match?(~r/\p{L}\./u, word) or
      Regex.match?(@in_two_words, before) or
      abbreviation?(word <> ".", locale)
  end

  defp said?(_word, _mark, _before, _locale) do
    false
  end

  # `2 Std.`, `1.234,00 Cg.` and `jeden Mi.`
  defp abbreviation?(word, locale) do
    match?({:ok, _unit}, Lexicon.unit_word(word, locale)) or
      match?({:ok, _code}, Currency.resolve(word, locale)) or
      (word =~ ~r/^\p{Lu}/u and match?({:ok, _weekday}, Weekdays.resolve(word, locale)))
  end

  # `jeden 15.`, and not `Montag um 9.`
  defp ordinal?(word, before, language) when trait?(language, :ordinals_with_point) do
    Regex.match?(@day, word) and
      (not Regex.match?(@at, before) or
         (Regex.match?(@day_and_month, word) and not Regex.match?(@at_a_time, before)))
  end

  defp ordinal?(_word, _before, _language) do
    false
  end

  defp measure?(name, locale) do
    Units.named?(name, locale) or name =~ ~r/^[\p{Sc}%]$/u or
      match?({:ok, _code}, Currency.resolve(name, locale))
  end

  defp slice(text, {start, length}) do
    binary_part(text, start, length)
  end
end
