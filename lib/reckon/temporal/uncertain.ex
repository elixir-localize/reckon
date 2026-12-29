defmodule Reckon.Temporal.Uncertain do
  @moduledoc """
  Dates that are not precise: `the 1560s`, `circa 600 BCE`, `1984?`.

  ## Why a notepad should care

  Historians, archaeologists and archivists write dates like this constantly,
  and every calculator makes them convert to something precise first — which
  is exactly the information they are trying not to assert. ISO 8601-2 has
  standardised the notation and Tempo implements the whole of it, so a decade
  or an approximation can be a *value* here rather than a note in the margin.

  ## Phrases in, the units of a value out

  As with recurrence, nothing is implemented here. `the 1560s` becomes a year
  whose last digit is not known, `circa 600 BCE` the year -599 qualified as
  approximate, and `Tempo.new/1` does the rest.

  ## What they are answered with

  `circa 1955` is answered "about 1955" in the reader's language, and a decade,
  which has no one year to show, from its first year to its last.

  """

  use Localize.Message.Sigils,
    backend: Reckon.Gettext,
    sigils: [domain: "answers"]

  import Kernel, except: [to_string: 1]

  alias Reckon.{Lexicon, Locales}

  alias Reckon.Token

  # `5 € gegen 1250` has an amount in it and no year.
  @values [:number, :money, :percentage, :temporal]

  # What says that a year is only a part of the line.
  @counting [:after, :before, :per]

  @typedoc """
  The year as `Tempo.new/1` takes it. The digits of a decade are a mask with an `:x`.
  """
  @type units :: [
          {:year, integer() | {:mask, [0..9 | :x]}} | {:qualifications, %{year: :approximate}}
        ]

  @doc """
  Recognises an imprecise date.

  ### Arguments

  * `tokens` are the tokens for one line.

  ### Returns

  * `{:ok, tree}` with the node of the decade or of the year.

  * `{:error, :not_a_day}` when the line asks more of a decade or of a year that is
    not certain than they can answer.

  * `:error` when the line names no imprecise date.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("the 1560s", locale: english)
      iex> Reckon.Temporal.Uncertain.match(tokens, english)
      {:ok, {:decade, 1560}}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("circa 600 BCE", locale: english)
      iex> Reckon.Temporal.Uncertain.match(tokens, english)
      {:ok, {:approximate, {:year, -599}}}

  """
  @spec match([Token.t()], Locales.tag()) ::
          {:ok, Reckon.Tree.t()} | {:error, :not_a_day} | :error
  def match(tokens, locale) when is_list(tokens) do
    words = Enum.map(tokens, &String.downcase(&1.source))
    repeats? = Enum.any?(words, &Lexicon.every?(&1, locale))
    decade = Enum.find_value(tokens, &decade/1)
    another? = repeats? or Enum.count(tokens, &(&1.kind == :temporal)) > 1

    cond do
      another? and not is_nil(decade) -> {:error, :not_a_day}
      repeats? -> :error
      year = around_year(words, tokens, locale) -> {:ok, in_tree(approximate(year))}
      not is_nil(decade) -> alone(tokens, decade, locale)
      true -> around(tokens, qualified_year(tokens, words, locale), locale)
    end
  end

  # `built circa 1955` is that year. What is counted from one, or is beside another
  # value, says more than the year alone.
  defp alone(tokens, units, locale) do
    {before, after_it} =
      tokens
      |> without_preposition(locale)
      |> Enum.split_while(&(&1.kind not in @values))

    rest =
      without_year(Enum.reverse(before)) ++ without_year(Enum.drop(after_it, 1))

    asks? = question?(tokens, locale)

    if asks? or Enum.any?(rest, &counts?/1) do
      :error
    else
      {:ok, in_tree(units)}
    end
  end

  defp in_tree(year: {:mask, digits}) do
    {:decade, 10 * Integer.undigits(Enum.drop(digits, -1))}
  end

  defp in_tree(year: year) do
    {:year, year}
  end

  defp in_tree(year: year, qualifications: _approximate) do
    {:approximate, {:year, year}}
  end

  # `days in circa 1955` has no answer, and that of 1955 is another line's.
  defp around(tokens, year, locale) do
    with :error <- year_alone(tokens, year, locale) do
      if about_a_year?(tokens, locale) do
        {:error, :not_a_day}
      else
        :error
      end
    end
  end

  defp year_alone(_tokens, nil, _locale) do
    :error
  end

  defp year_alone(tokens, year, locale) do
    alone(tokens, approximate(year), locale)
  end

  # `around 1500 steps in 3 days` and `about 1500 + 200` have a number and no year.
  defp about_a_year?(tokens, locale) do
    words = Lexicon.uncertainty(locale).approximate
    numbers = Enum.count(tokens, &(&1.kind in [:number, :money, :percentage]))
    asks? = question?(tokens, locale)
    lengths? = asks? or Enum.any?(tokens, &(&1.kind == :temporal or length_of_time?(&1)))

    tokens
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.any?(fn
      [word, %Token{kind: :temporal} = date] ->
        about?(word, words) and (not is_nil(year(date)) or in_a_year?(date.value))

      [word, %Token{kind: :number} = number] ->
        about?(word, words) and written_year?(number) and numbers == 1 and lengths? and
          number == List.last(tokens)

      _others ->
        false
    end)
  end

  # `約1955年の最終日` is one token.
  defp in_a_year?({:period_day, period, _day}) when is_map(period) do
    is_map_key(period, :year) and not is_map_key(period, :month)
  end

  defp in_a_year?(%{day: day}) do
    day < 0
  end

  defp in_a_year?(_date) do
    false
  end

  # `18 Uhr gegen 1.250` has no year in it.
  defp written_year?(%Token{value: year, length: length}) do
    year in 1000..2999 and length == 4
  end

  defp question?([first | _rest], locale) do
    Lexicon.how_many?(String.downcase(first.source), locale)
  end

  defp question?([], _locale) do
    false
  end

  defp about?(%Token{source: source}, words) do
    String.downcase(source) in words
  end

  defp length_of_time?(%Token{kind: kind, value: value}) do
    kind == :unit and value in ["day", "week", "month", "quarter", "year"]
  end

  # `in the 1990s`, with nothing before it to be converted.
  defp without_preposition([first | rest] = tokens, locale) do
    if String.downcase(first.source) in Lexicon.uncertainty(locale).within do
      rest
    else
      tokens
    end
  end

  # The word for a year beside it is a part of it, `1955年頃` or `l'année 1955`. The one
  # of `years since circa 1955` is not.
  defp without_year([%Token{kind: :unit, value: "year"} | rest]) do
    rest
  end

  defp without_year(tokens) do
    tokens
  end

  defp counts?(%Token{kind: kind, value: value}) do
    kind in [:unit, :operator | @values] or (kind == :keyword and value in @counting)
  end

  defp approximate(year) do
    [year: year, qualifications: %{year: :approximate}]
  end

  defp decade(%Token{kind: :temporal, value: %{decade: year}}) do
    [year: {:mask, Integer.digits(div(year, 10)) ++ [:x]}]
  end

  defp decade(_token) do
    nil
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

  # `about 50 km` and `around 9` are numbers and no years. A year with fewer than
  # four digits needs its era, which the tokenizer has made a part of it.
  defp qualified_year(tokens, words, locale) do
    if Enum.any?(words, &(&1 in Lexicon.uncertainty(locale).approximate)) do
      year = find_year(tokens)

      if is_integer(year) and (year < 1 or year in 1000..2999) do
        year
      end
    end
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

  @doc """
  Builds the value an imprecise date names.

  ### Arguments

  * `units` is what `match/2` found.

  ### Returns

  * `{:ok, tempo}` on success, or `{:error, reason}`.

  ### Example

      iex> {:ok, tempo} = Reckon.Temporal.Uncertain.resolve(year: {:mask, [1, 9, 8, :x]})
      iex> to_string(tempo)
      "198XY"

  """
  @spec resolve(units()) :: {:ok, Tempo.t()} | {:error, term()}
  def resolve(units) when is_list(units) do
    Tempo.new(units)
  end

  @doc """
  Writes an imprecise year in the reader's language.

  A decade has no one year to show, so it is written from its first to its last.

  ### Arguments

  * `tempo` is the value to write.

  * `locale` is the locale to write it in, a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, string}` on success.

  * `{:error, :not_written}` for a value that is not an imprecise year.

  * `{:error, reason}` where Localize cannot write it.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tempo} = Reckon.Temporal.Uncertain.resolve(year: {:mask, [1, 5, 6, :x]})
      iex> {:ok, words} = Reckon.Temporal.Uncertain.to_string(tempo, english)
      iex> words =~ "1560" and words =~ "1569"
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> units = [year: 1955, qualifications: %{year: :approximate}]
      iex> {:ok, tempo} = Reckon.Temporal.Uncertain.resolve(units)
      iex> {:ok, words} = Reckon.Temporal.Uncertain.to_string(tempo, german)
      iex> words =~ "etwa"
      true

  """
  @spec to_string(Tempo.t(), Locales.tag()) :: {:ok, String.t()} | {:error, term()}
  def to_string(%Tempo{form: {:value, [year: {:mask, digits}]}}, locale) do
    first = 10 * Integer.undigits(Enum.drop(digits, -1))

    Localize.Interval.to_string(Date.new!(first, 1, 1), Date.new!(first + 9, 1, 1),
      locale: locale,
      format: :y
    )
  end

  def to_string(%Tempo{form: {:value, [year: year]}}, locale) when is_integer(year) do
    with {:ok, date} <- Date.new(year, 1, 1),
         {:ok, year} <- Localize.Date.to_string(date, locale: locale, format: format(year)) do
      {:ok, Reckon.Gettext.in_language(locale, fn -> ~t"about #{year = year}" end)}
    end
  end

  def to_string(%Tempo{}, _locale) do
    {:error, :not_written}
  end

  # `600 BC`, which is not the year 600.
  defp format(year) when year < 1 do
    :Gy
  end

  defp format(_year) do
    :y
  end
end
