defmodule Reckon.Tokenizer.LeadingWords do
  @moduledoc false

  # What a line is about, before what it says: the `Zumba` of `Zumba full moons in 2027` and
  # of `Zumba next 3 Mondays`. Much of what is read is read only where a line begins, so the
  # rest of such a line is a line of its own.
  #
  # Only a word that is in no table of the language is left out, since any other may say how
  # the rest is to be taken: `Orthodox Easter` is no Easter. A meeting is in some of them for
  # `monthly meeting`, and is a subject by itself (`:leading_subjects`). Nothing is left out
  # before a mere amount, `log 100`, or before what is worked out with it, `Tom and Ann`.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.{Units, Weekdays}
  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Language.Tables

  # More words than this are a sentence.
  @most_words 3

  # What is not worked out here, `log 100`, which is no 100.
  @functions ~w(sin cos tan log ln lg exp sqrt cbrt gcd lcm mod abs ceil floor choose cube cubic)

  # What follows the unit of `Zumba hours in a week`.
  @after_unit [:word, :keyword]

  @word ~r/\p{L}+/u
  @year ~r/^\d{4}$/
  @capitals ~r/^\p{Lu}+$/u

  # A pattern as it stands, and with each choice of letters and each part that may be left
  # out made: `num[eé]ro` is `numero` and `numéro`, and `lun(?:di)?` is `lun` and `lundi`.
  chosen = fn source ->
    [
      Regex.replace(~r/\[(\p{L})\p{L}*\]\??/u, source, "\\1"),
      Regex.replace(~r/\[\p{L}*(\p{L})\]\??/u, source, "\\1")
    ]
  end

  written_out = fn source ->
    sources = [source | chosen.(source)]

    sources ++ Enum.map(sources, &Regex.replace(~r/\(\?:|\)\??/, &1, ""))
  end

  # Every word of a language, and every part of one that is in a pattern of its tables.
  texts = fn
    text, _texts when is_binary(text) -> [text]
    %Regex{} = pattern, _texts -> pattern |> Regex.source() |> written_out.()
    %{} = table, texts -> table |> Map.to_list() |> texts.(texts)
    table, texts when is_list(table) -> Enum.flat_map(table, &texts.(&1, texts))
    entry, texts when is_tuple(entry) -> entry |> Tuple.to_list() |> texts.(texts)
    _name, _texts -> []
  end

  @vocabulary (for code <- Language.codes(), into: %{} do
                 words =
                   for name <- Tables.names(),
                       {:ok, table} <- [Language.fetch(name, code)],
                       text <- texts.(table, texts),
                       [word] <- Regex.scan(@word, String.downcase(text)),
                       into: %{} do
                     {word, true}
                   end

                 {code, words}
               end)

  @doc false
  # Where the rest of the line begins, in bytes.
  @spec rest([Token.t()], String.t(), Locales.tag(), [String.t()]) ::
          {:ok, pos_integer()} | :error
  def rest(tokens, text, locale, names) do
    case Enum.split_while(tokens, &(&1.source not in names and unknown?(&1, locale))) do
      {[_ | _] = words, [%Token{start: start} | _more] = others}
      when is_integer(start) and start > 0 ->
        if length(words) <= @most_words and begins?(others, locale) and
             text |> binary_part(0, start) |> spaced?(words) do
          {:ok, start}
        else
          :error
        end

      _no_such_words ->
        :error
    end
  end

  # Nothing but spaces is between the words, and between them and the rest.
  defp spaced?(before, words) do
    String.split(before) == Enum.map(words, & &1.source) and before =~ ~r/\s$/u
  end

  @doc false
  # Whether a word is in no table of the language.
  @spec unknown?(Token.t(), Locales.tag()) :: boolean()
  def unknown?(%Token{kind: :word, said: nil, source: source, value: value}, locale) do
    word = String.downcase(source)

    # `LA`, and any other name in capitals, may be a place.
    is_binary(value) and not (source =~ @capitals) and word =~ ~r/^\p{L}{2,}$/u and
      (Language.word?(:leading_subjects, word, locale) or not known?(word, locale))
  end

  def unknown?(_token, _locale) do
    false
  end

  defp known?(word, locale) do
    in_a_table?(word, Locales.language(locale)) or
      word in @functions or Lexicon.weekday?(word, locale) or
      weekday?(word, locale) or
      Lexicon.role(word, locale) != :error or Lexicon.interval(word, locale) != :error or
      Lexicon.number(word, locale) != :error or Lexicon.ordinal(word, locale) != :error or
      Units.resolve(word, locale) != :error
  end

  # Japanese has no spaces, and the `アワー` of `ゴールデンアワー` may be a token by itself.
  defp in_a_table?(word, language) do
    words = Map.fetch!(@vocabulary, language)

    is_map_key(words, word) or
      (trait?(language, :particles) and Enum.any?(Map.keys(words), &String.contains?(&1, word)))
  end

  # `Montage` is the plural of `Montag`.
  defp weekday?(word, locale) do
    singular =
      case Language.fetch(:habits_plural, Locales.language(locale)) do
        {:ok, %Regex{} = plural} -> Regex.replace(plural, word, "")
        _none -> word
      end

    Enum.any?([word, singular], &(Weekdays.resolve(&1, locale) != :error))
  end

  # The number of `room 2027 at 6pm` and `iPhone 15 case at $20` is of the word before it, and
  # that of `3 times every Monday` or `9 to 5` is not.
  defp begins?([%Token{kind: :number}, %Token{} = next | more], locale) do
    not Enum.any?(more, &(&1.kind in [:money, :currency])) and
      next.kind in [:word, :unit, :keyword, :operator] and next.source =~ ~r/^\p{L}/u and
      [String.downcase(next.source)] not in Lexicon.at(locale)
  end

  defp begins?([%Token{kind: :keyword, value: value, source: source} | _more], _locale) do
    source =~ ~r/^\p{L}/u and value not in [:intersect, :per]
  end

  defp begins?([%Token{kind: kind} = next | _more] = others, locale)
       when kind in [:word, :unit, :temporal, :ordinal, :zone, :malformed] do
    not (next.source =~ @year) and
      (known_or_dated?(others, locale) or
         (kind == :word and next.source =~ @capitals))
  end

  defp begins?(_others, _locale) do
    false
  end

  defp known_or_dated?([next | _more] = others, locale) do
    Enum.any?(others, &(&1.kind in [:temporal, :zone])) or
      match?([%Token{kind: :unit}, %Token{kind: kind} | _more] when kind in @after_unit, others) or
      (next.kind == :word and known?(String.downcase(next.source), locale))
  end
end
