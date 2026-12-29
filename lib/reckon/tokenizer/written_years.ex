defmodule Reckon.Tokenizer.WrittenYears do
  @moduledoc false

  # Years that the date scanner leaves apart from what they are the year of:
  # `enero del 1984`, `sábado, 5 de junio de 2027`, whose words are more than it
  # looks at, `im Jahr 1999`, the French `T1 1999` and `600 BC`.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Lexicon, Locales, Token}

  @years 1000..2999

  # A year that a rate is by is a length of time.
  @dividing [:divide, :per]

  # `av. J.-C.` is four tokens.
  @longest_era 4

  @between_letters ~r/[\s.\-]/u

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    joined(tokens, nil, locale)
  end

  defp joined([], _before, _locale) do
    []
  end

  defp joined([token | rest] = tokens, before, locale) do
    case dated(tokens, before, locale) do
      {fields, count} ->
        {covered, rest} = Enum.split(tokens, count)
        source = Enum.map_join(covered, " ", & &1.source)
        date = Token.covering(Token.new(:temporal, fields, source), covered)

        [date | joined(rest, date, locale)]

      nil ->
        [token | joined(rest, token, locale)]
    end
  end

  defp dated(
         [
           %Token{kind: :temporal, value: %{month: _month} = fields},
           %Token{source: of},
           %Token{kind: :number, value: year, length: 4} | _rest
         ],
         _before,
         locale
       )
       when year in @years and not is_map_key(fields, :year) and not is_map_key(fields, :hour) do
    if of?(String.downcase(of), locale) do
      {Map.put(fields, :year, year), 3}
    end
  end

  defp dated(
         [
           %Token{kind: :unit, value: "year", source: source},
           %Token{kind: :number, value: year, length: 4} | _rest
         ],
         before,
         locale
       )
       when year in @years do
    if not counted?(before) and not decade?(source, year, locale) do
      {%{calendar: Calendar.ISO, year: year}, 2}
    end
  end

  defp dated(
         [
           %Token{source: "T"} = letter,
           %Token{kind: :number, value: quarter} = number,
           %Token{kind: :number, value: year, length: 4} | _rest
         ],
         _before,
         locale
       )
       when quarter in 1..4 and year in @years do
    if trait?(Locales.language(locale), :quarter_in_t) and Token.flush?(letter, number) do
      {%{calendar: Calendar.ISO, year: year, quarter: quarter}, 3}
    end
  end

  # `紀元前600年`, whose era is first.
  defp dated(
         [%Token{kind: :word} = era, %Token{kind: :number, value: year} | rest],
         _before,
         locale
       )
       when is_integer(year) and year > 0 do
    if trait?(Locales.language(locale), :particles) and before_era?([era], locale) and
         match?([%Token{kind: :unit, value: "year"} | _rest], rest) do
      {long_ago(year), 3}
    end
  end

  # `600 BC`, `600 v. Chr.`
  defp dated([%Token{kind: :number, value: year} | rest], _before, locale)
       when is_integer(year) and year > 0 do
    count = Enum.find(@longest_era..1//-1, &before_era?(Enum.take(rest, &1), locale))

    if not is_nil(count) do
      {long_ago(year), 1 + min(count, length(rest))}
    end
  end

  defp dated(_tokens, _before, _locale) do
    nil
  end

  # There is no year nought, so 1 BC is the year 0 and 600 BC is -599.
  defp long_ago(year) do
    %{calendar: Calendar.ISO, year: 1 - year}
  end

  defp before_era?(tokens, locale) do
    letters =
      tokens
      |> Enum.map_join(&String.downcase(&1.source))
      |> String.replace(@between_letters, "")

    letters in Lexicon.uncertainty(locale).before_era and
      Enum.all?(tokens, &(&1.kind in [:word, :operator]))
  end

  # `les années 1990`, for `Reckon.Temporal.Uncertain`.
  defp decade?(source, year, locale) do
    rem(year, 10) == 0 and Lexicon.plural_unit?(String.downcase(source), locale)
  end

  defp of?(word, locale) do
    Lexicon.genitive?(word, locale) or Lexicon.role(word, locale) == {:ok, :of}
  end

  defp counted?(nil) do
    false
  end

  defp counted?(%Token{kind: kind, value: value}) do
    kind in [:number, :money] or value in @dividing
  end
end
