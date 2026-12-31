defmodule Reckon.Tokenizer.TrailingWords do
  @moduledoc false

  # What is said of a line after it: `every 5th in the morning with Tom`, `biweekly on
  # Friday from June 5, Zumba` and `closed Mondays (Zumba)`. Much of what is read is read
  # only to the end of a line, so the line is read without them.
  #
  # They are words that no table of the language has, as in `Reckon.Tokenizer.LeadingWords`,
  # after `with`, a comma, a dash or a bracket, or right after a day, a time or a word that
  # says something. `5pm in Gotham` keeps its word.
  #
  # Right after a number it is not known whose the number is, and `party on the 5th Zumba`
  # may be of a day and `the 5th floor` is not. Such a line is refused where the words make
  # another calculation of it (`:unclear`).
  #
  # A name after a place may be of it, as in `Paris, Texas` (`:placed`), and is left out only
  # where the line is not refused for a place that is not known.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Tokenizer.LeadingWords

  # More words than this are a sentence.
  @most_words 5

  @with Language.words(:said_with_with)

  @capital ~r/^\p{Lu}/u
  @comma ~r/\s*[,;、，；]\s*$/u
  @apart ~r/(?:\s*[(（\[]|\s[-–—:])\s*$/u

  @times ~w(second minute hour day week month quarter year)

  @doc false
  # Where the line ends without them, in bytes.
  @spec from([Token.t()], String.t(), Locales.tag(), [String.t()]) ::
          {:ok | :placed | :unclear, pos_integer()} | :error
  def from(tokens, text, locale, names) do
    {words, said} =
      tokens
      |> Enum.reverse()
      |> Enum.split_while(&after_it?(&1, locale, names))

    case Enum.drop_while(Enum.reverse(words), &(&1.kind != :word)) do
      [%Token{start: start} | _more] = words
      when is_integer(start) and length(words) <= @most_words ->
        cond do
          of_the_line?(said, text, locale) -> :error
          of_a_place?(words, said) -> {:placed, before_mark(text, start)}
          true -> cut(said, start, binary_part(text, 0, start), Locales.language(locale))
        end

      _none ->
        :error
    end
  end

  # The `not` of `9時ではない`, the noun of `3 au restaurant` and that of `$50 Mother's Day
  # flowers`.
  defp of_the_line?([last | _earlier] = said, text, locale) do
    amount?(said) or negated?(text, locale) or
      (not with?(last) and
         (each?(last, locale) or prose_before?(said, locale) or paid_day?(said)))
  end

  defp of_the_line?([], _text, _locale) do
    false
  end

  # The comma of `sunset in Berlin in UTC, Zumba` is not left behind.
  defp before_mark(text, start) do
    said = binary_part(text, 0, start)

    [@comma, @apart]
    |> Enum.reduce(said, &Regex.replace(&1, &2, ""))
    |> byte_size()
  end

  # `100 páginas a 2 min cada página`
  defp each?(%Token{source: source}, locale) do
    Lexicon.every?(String.downcase(source), locale)
  end

  # The state of `Paris, Texas` and the second city of `sunset in Berlin and Atlantis`.
  defp of_a_place?([%Token{source: first} | _words], said) do
    first =~ @capital and place?(said_last(said))
  end

  # Paris, or the San of `hora en San Luis`
  defp place?([%Token{kind: :zone} | _said]) do
    true
  end

  defp place?([%Token{kind: :word, source: source}, %Token{value: :to} | _said]) do
    source =~ @capital
  end

  defp place?(_said) do
    false
  end

  # `6pm Zumba` is as much without its word, and `18h réunion` a time by its meeting.
  defp amount?([%Token{kind: :temporal, value: %{hour: _hour}}]) do
    true
  end

  # The `の` of `90分間の会議` is of its noun.
  defp amount?(said) do
    Enum.all?(said, &(&1.kind in [:number, :unit] or &1.value == :of_reversed))
  end

  # What is said last, before a comma and an `and`.
  defp said_last(said) do
    Enum.drop_while(said, &(&1.kind in [:operator, :keyword] or &1.source =~ @comma))
  end

  defp negated?(text, locale) do
    said = String.trim(text)

    :negated_after
    |> Language.get(Locales.language(locale), [])
    |> Enum.any?(&String.ends_with?(said, &1))
  end

  defp prose_before?([%Token{source: source} | _said], locale) do
    Lexicon.unit_preposition?(source, locale)
  end

  defp paid_day?([%Token{kind: :word} | said]) do
    Enum.any?(said, &(&1.kind in [:money, :currency]))
  end

  defp paid_day?(_said) do
    false
  end

  # `with Tom and Ann)`
  defp after_it?(%Token{kind: :operator, value: value}, _locale, _names) do
    value in [:lparen, :rparen]
  end

  defp after_it?(%Token{kind: :keyword, value: value}, _locale, _names) do
    value == :intersect
  end

  defp after_it?(%Token{source: source} = token, locale, names) do
    source not in names and LeadingWords.unknown?(token, locale)
  end

  # What is before the words, the last first.
  defp cut([%Token{kind: :word} = with_word | [_ | _] = said], start, before, language) do
    cond do
      with?(with_word) -> {:ok, with_word.start}
      with?(hd(said)) -> {:ok, hd(said).start}
      true -> beside([with_word | said], start, before, language)
    end
  end

  defp cut([_ | _] = said, start, before, language) do
    beside(said, start, before, language)
  end

  defp cut([], _start, _before, _language) do
    :error
  end

  defp beside([last | _earlier] = said, start, before, language) do
    apart? = before =~ @apart
    dated? = Enum.any?(said, &dated?/1)

    cond do
      before =~ @comma -> without(before, @comma, :ok)
      apart? and dated? -> without(before, @apart, :ok)
      not says?(last, language) -> :error
      apart? -> without(before, @apart, :unclear)
      dated? -> {certainty(last), start}
      true -> {:unclear, start}
    end
  end

  defp certainty(%Token{kind: kind}) when kind in [:number, :ordinal, :operator] do
    :unclear
  end

  defp certainty(_last) do
    :ok
  end

  defp without(before, mark, certainty) do
    case byte_size(Regex.replace(mark, before, "")) do
      0 -> :error
      size -> {certainty, size}
    end
  end

  defp with?(%Token{kind: :word, source: source, start: start}) do
    is_integer(start) and start > 0 and String.downcase(source) in @with
  end

  defp with?(_token) do
    false
  end

  defp dated?(%Token{kind: kind, value: value}) do
    kind in [:temporal, :zone] or (kind == :unit and value in @times)
  end

  # `until`, `in` and `except` want what comes after them, and `まで` what is before it.
  defp says?(%Token{kind: kind}, language)
       when kind in [:word, :keyword] and trait?(language, :particles) do
    true
  end

  defp says?(%Token{kind: :word, said: said}, _language) do
    is_nil(said)
  end

  defp says?(%Token{kind: kind}, _language) do
    kind in [:temporal, :zone, :unit, :number, :ordinal, :operator]
  end
end
