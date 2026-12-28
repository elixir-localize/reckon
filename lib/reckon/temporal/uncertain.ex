defmodule Reckon.Temporal.Uncertain do
  @moduledoc """
  Dates that are not precise: `the 1560s`, `circa 600 BCE`, `1984?`.

  ## Why a notepad should care

  Historians, archaeologists and archivists write dates like this constantly,
  and every calculator makes them convert to something precise first — which
  is exactly the information they are trying not to assert. ISO 8601-2 has
  standardised the notation and Tempo implements the whole of it, so a decade
  or an approximation can be a *value* here rather than a note in the margin.

  ## Phrases in, ISO 8601-2 out

  As with recurrence, nothing is implemented here. `the 1560s` becomes the
  masked year `156X`, `circa 600 BCE` becomes `-0599~`, and Tempo does the
  rest.

  ## They explain themselves

  A masked year has no single date to display, so these render through
  `Tempo.explain/1` — "A masked year spanning the 1560s" — which is more
  useful than any date could be, and is exactly the affordance §9 wanted for
  "why did I get this answer".

  """

  alias Reckon.{Lexicon, Locales}

  alias Reckon.Token

  # What says that a year is the first of ten, around the year.
  @decades %{
    de: ~r/^(?:(?:die|der|den|in den) )?\d{4} er(?: Jahren?)?$/iu,
    fr: ~r/^(?:(?:les|dans les) )?années \d{4}$/iu,
    es: ~r/^(?:(?:los|en los) )?años \d{4}$|^(?:(?:la|en la) )?década (?:de|de los) \d{4}$/iu,
    ja: ~r/^\d{4} 年代$/u
  }

  # `5 € gegen 1250` has an amount in it and no year.
  @values [:number, :money, :percentage, :temporal]

  @between_letters ~r/[\s.\-]/u

  @doc """
  Recognises an imprecise date.

  ### Arguments

  * `tokens` are the tokens for one line.

  ### Returns

  * `{:ok, {:uncertain, iso}}` where `iso` is an ISO 8601-2 string.

  * `:error` when the line names no imprecise date.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("the 1560s", locale: english)
      iex> Reckon.Temporal.Uncertain.match(tokens, english)
      {:ok, {:uncertain, "156X"}}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("circa 600 BCE", locale: english)
      iex> Reckon.Temporal.Uncertain.match(tokens, english)
      {:ok, {:uncertain, "-0599~"}}

  """
  @spec match([Token.t()], Locales.tag()) :: {:ok, {:uncertain, String.t()}} | :error
  def match(tokens, locale) when is_list(tokens) do
    words = Enum.map(tokens, &String.downcase(&1.source))
    vocabulary = Lexicon.uncertainty(locale)

    cond do
      Enum.any?(words, &Lexicon.every?(&1, locale)) -> :error
      year = named_before_era(tokens) -> {:ok, {:uncertain, era_year(year)}}
      year = around_year(words, tokens, locale) -> {:ok, {:uncertain, "#{pad(year)}~"}}
      decade = find_decade(tokens, locale) -> {:ok, {:uncertain, decade}}
      qualified = find_qualified(tokens, words, vocabulary) -> {:ok, {:uncertain, qualified}}
      true -> :error
    end
  end

  # `紀元前600年`, which the date parser reads whole.
  defp named_before_era([
         %Token{kind: :temporal, source: "紀元前" <> _, value: %{year: year} = fields}
       ])
       when not is_map_key(fields, :month) do
    1 - year
  end

  defp named_before_era(_tokens) do
    nil
  end

  defp era_year(year) do
    {sign, year} = signed(year, true)

    sign <> pad(year)
  end

  # `um 1955`, whose `um` is a word for a time everywhere else.
  defp around_year([word, _year], [_word, %Token{} = year], locale) do
    if word in Lexicon.before_year(locale) and year.value in 1000..2999 do
      year.value
    end
  end

  defp around_year(_words, _tokens, _locale) do
    nil
  end

  # `the 1560s`. The number scanner takes the digits and leaves a bare `s`,
  # which is the marker.
  defp find_decade(tokens, locale) do
    find_marked_decade(tokens) || find_named_decade(tokens, Locales.language(locale))
  end

  # `die 1990er Jahre`, `les années 1990`, `la década de 1990`, `1990年代`.
  defp find_named_decade(tokens, language) do
    decade = Map.get(@decades, language)
    year = Enum.find(tokens, &decade_year?/1)
    line = Enum.map_join(tokens, " ", & &1.source)

    if not is_nil(decade) and not is_nil(year) and Regex.match?(decade, line) do
      "#{div(year.value, 10)}X"
    end
  end

  defp decade_year?(%Token{kind: kind, value: year}) do
    kind == :number and is_integer(year) and year >= 1000 and rem(year, 10) == 0
  end

  defp find_marked_decade(tokens) do
    tokens
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.find_value(fn
      # The trailing `s` may arrive classified as a unit rather than a word —
      # `s` is the CLDR abbreviation for `second` — so accept either.
      [%Token{kind: kind, value: year}, %Token{kind: follower, source: "s"}]
      when kind == :number and follower in [:word, :unit] and is_integer(year) and
             year >= 1000 and rem(year, 10) == 0 ->
        "#{div(year, 10)}X"

      _other ->
        nil
    end)
  end

  # `circa 600 BCE`, `1984?`. An era marker makes the year negative; an
  # approximation marker adds ISO 8601-2's `~`.
  defp find_qualified(tokens, words, vocabulary) do
    approximate? = Enum.any?(words, &(&1 in vocabulary.approximate))
    before_era? = before_era?(tokens, words, vocabulary)

    if approximate? or before_era? do
      tokens
      |> find_year()
      |> written_year(tokens, before_era?)
      |> qualified_year(approximate?, before_era?)
    end
  end

  # `about 50 km` and `around 9` are numbers and no years. A year with fewer than
  # four digits needs its era.
  defp written_year(year, _tokens, true) do
    year
  end

  defp written_year(year, tokens, false) do
    if is_integer(year) and year in 1000..2999 and not Enum.any?(tokens, &measure?/1) and
         Enum.count(tokens, &(&1.kind in @values)) == 1 do
      year
    end
  end

  # `約1955年` has the word for a year after it.
  defp measure?(%Token{kind: kind, value: value}) do
    kind == :unit and value != "year"
  end

  # The marker may be several words, as `v. Chr.` and `av. J.-C.` are, and is
  # then all there is after the year.
  defp before_era?(tokens, words, vocabulary) do
    after_year =
      tokens
      |> Enum.drop_while(&(&1.kind != :number))
      |> Enum.drop(1)
      |> Enum.map_join(&String.downcase(&1.source))
      |> String.replace(@between_letters, "")

    Enum.any?(words, &(&1 in vocabulary.before_era)) or after_year in vocabulary.before_era
  end

  defp qualified_year(year, approximate?, before_era?) when is_integer(year) do
    {sign, year} = signed(year, before_era?)

    qualifier =
      if approximate? do
        "~"
      else
        ""
      end

    "#{sign}#{pad(year)}#{qualifier}"
  end

  defp qualified_year(_year, _approximate?, _before_era?) do
    nil
  end

  # There is no year nought: 1 BCE is `0000`, and 600 BCE is `-0599`.
  defp signed(1, true) do
    {"", 0}
  end

  defp signed(year, true) do
    {"-", year - 1}
  end

  defp signed(year, false) do
    {"", year}
  end

  defp find_year(tokens) do
    Enum.find_value(tokens, &year/1)
  end

  defp year(%Token{kind: :number, value: year}) when is_integer(year) and year > 0 do
    year
  end

  # `vers 1955`, which the tokenizer has made a year already.
  defp year(%Token{kind: :temporal, value: %{year: year} = fields})
       when not is_map_key(fields, :month) and not is_map_key(fields, :quarter) do
    year
  end

  defp year(_token) do
    nil
  end

  # ISO 8601 wants four digits, so a year before 1000 is padded.
  defp pad(year) do
    year
    |> Integer.to_string()
    |> String.pad_leading(4, "0")
  end

  @doc """
  Builds the value an imprecise date names.

  ### Arguments

  * `iso` is an ISO 8601-2 string from `match/1`.

  ### Returns

  * `{:ok, tempo}` on success, or `{:error, reason}`.

  ### Example

      iex> {:ok, tempo} = Reckon.Temporal.Uncertain.resolve("198X")
      iex> to_string(tempo)
      "198XY"

  """
  @spec resolve(String.t()) :: {:ok, Tempo.t()} | {:error, term()}
  def resolve(iso) when is_binary(iso) do
    Tempo.from_iso8601(iso)
  rescue
    exception -> {:error, exception}
  end

  @doc """
  Describes an imprecise value in words.

  A masked year has no single date to show, so it says what it is instead.

  ### Arguments

  * `tempo` is the value to describe.

  ### Returns

  * `{:ok, string}` on success, or `{:error, reason}`.

  ### Example

      iex> {:ok, tempo} = Reckon.Temporal.Uncertain.resolve("198X")
      iex> {:ok, words} = Reckon.Temporal.Uncertain.explain(tempo)
      iex> String.contains?(words, "1980 – 1989")
      true

  """
  @spec explain(Tempo.t()) :: {:ok, String.t()} | {:error, term()}
  def explain(%Tempo{} = tempo) do
    # `explain/1` returns several lines, the last two of which tell a developer
    # how to iterate and materialise the value. A margin wants the headline;
    # the qualification is read from the struct rather than from Tempo's prose,
    # which is written for a terminal and not to be parsed.
    headline =
      tempo
      |> Tempo.explain()
      |> to_string()
      |> String.split("\n", trim: true)
      |> List.first()

    {:ok, headline <> qualifier(tempo)}
  rescue
    exception -> {:error, exception}
  end

  # Tempo 2 qualifies each unit of a value rather than the value as a whole —
  # `2026Y6~M` is approximate in its month and certain in its year — so the
  # marks are gathered and the strongest one reported. A reader wants to know
  # the value is approximate, not which field carries the tilde.
  defp qualifier(%Tempo{} = tempo) do
    marks =
      tempo
      |> Tempo.qualification()
      |> marks()

    cond do
      :both in marks -> " Uncertain and approximate."
      :uncertain in marks and :approximate in marks -> " Uncertain and approximate."
      :uncertain in marks -> " Uncertain."
      :approximate in marks -> " Approximate."
      true -> ""
    end
  end

  defp marks(nil) do
    []
  end

  defp marks(qualifications) do
    Map.values(qualifications)
  end
end
