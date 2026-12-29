defmodule Reckon.Tokenizer.Decades do
  @moduledoc false

  # `the 1990s`, `die 1990er Jahre`, `les années 1990`, `la década de 1990` and
  # `1990年代` are ten years, and one token. Left as they are written, a repeat or a count
  # beside one has the year 1990 to read, or 1990 seconds.

  import Reckon.Language, only: [said?: 3, trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token}

  @the Language.words(:the)

  @years 1000..2999

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    joined(tokens, nil, {Locales.language(locale), locale})
  end

  defp joined([], _before, _context) do
    []
  end

  defp joined([token | rest] = tokens, before, context) do
    case decade(tokens, before, context) do
      {year, count} ->
        {covered, rest} = Enum.split(tokens, count)
        decade = token(year, covered)

        [decade | joined(rest, decade, context)]

      nil ->
        [token | joined(rest, token, context)]
    end
  end

  defp token(year, covered) do
    source = Enum.map_join(covered, " ", & &1.source)
    fields = %{calendar: Calendar.ISO, decade: year}

    Token.covering(Token.new(:temporal, fields, source), covered)
  end

  # `die 1990er` and `die 1990er Jahre`.
  defp decade(
         [%Token{kind: :number, value: year}, %Token{source: ending} | rest],
         _before,
         {language, _locale}
       )
       when year in @years and rem(year, 10) == 0 and said?(language, ending, :decade_ending) do
    if match?([%Token{kind: :unit, value: "year"} | _rest], rest) do
      {year, 3}
    else
      {year, 2}
    end
  end

  defp decade(
         [%Token{kind: :number, value: year}, %Token{said: :decade} | _rest],
         _before,
         {language, _locale}
       )
       when year in @years and rem(year, 10) == 0 and trait?(language, :particles) do
    {year, 2}
  end

  # `les années 1990`, `los años 1990`. `5 años 1990` counts them.
  defp decade(
         [%Token{source: source}, %Token{kind: :number, value: year} | _rest],
         before,
         {language, locale}
       )
       when trait?(language, :decade_after_years) and year in @years and rem(year, 10) == 0 do
    if String.downcase(source) in Language.get(:decade_years, language, []) and
         not counted?(before) and
         Lexicon.plural_unit?(String.downcase(source), locale) do
      {year, 2}
    end
  end

  # `la década de 1990`, `la década de los 1990`.
  defp decade([%Token{kind: :unit, value: "decade"} | rest], before, {language, _locale}) do
    links = Language.get(:decade_links, language, [])
    {words, others} = Enum.split_while(rest, &(&1.source in links))

    case others do
      [%Token{kind: :number, value: year} | _rest]
      when year in @years and rem(year, 10) == 0 and words != [] ->
        unless_counted({year, 2 + length(words)}, before)

      _not_a_year ->
        nil
    end
  end

  # `1800s in minutes` is a length, and `the 1800s` a century of years by its first ten.
  defp decade(
         [%Token{kind: :number, value: year} = number, %Token{source: "s"} = mark | rest],
         before,
         {_language, locale}
       )
       when year in @years and rem(year, 10) == 0 do
    if Token.flush?(number, mark) and (article?(before, locale) or alone?(before, rest)) do
      {year, 2}
    end
  end

  defp decade(_tokens, _before, _context) do
    nil
  end

  defp unless_counted(decade, before) do
    if not counted?(before) do
      decade
    end
  end

  defp counted?(%Token{kind: kind}) do
    kind == :number
  end

  defp counted?(nil) do
    false
  end

  defp article?(nil, _locale) do
    false
  end

  defp article?(%Token{source: source}, locale) do
    Lexicon.article?(String.downcase(source), locale) or String.downcase(source) in @the
  end

  defp alone?(before, rest) do
    not operator?(before) and not operator?(List.first(rest)) and
      not match?([%Token{kind: :keyword, value: :to} | _rest], rest)
  end

  defp operator?(%Token{kind: kind}) do
    kind == :operator
  end

  defp operator?(nil) do
    false
  end
end
