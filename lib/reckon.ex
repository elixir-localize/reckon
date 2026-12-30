defmodule Reckon do
  @moduledoc """
  A calculator that reads a line the way somebody would write it, in their own
  language.

  `calculate/2` answers one line. `Reckon.Sheet` answers several that refer to
  each other, with names, totals and trips, as a notepad calculator needs.

  A line is prose with a calculation in it. `$25/hour * 14 hours` is an
  amount of money, `1.234,5 Meter in Kilometer` is a distance to a German
  reader, and `3 weeks from Tuesday` is a date. A line with no calculation in it
  is refused, and a line that cannot be answered says why: nothing raises. That
  includes a line of more than 500 characters, and a number over `1.0e100`.

  ## Which languages are read

  English, German, French, Spanish, Italian and Japanese. The words that join a
  calculation together, such as `of`, `per` and `ago`, are written by hand, in a
  module for each language. Everything else, such as the names of units,
  currencies, places and months, comes from the CLDR through
  [Localize](https://hexdocs.pm/localize) and
  [Almanac](https://hexdocs.pm/almanac).

  ## What the host supplies

  Reckon starts only an empty supervisor and reads no configuration of its own. What
  it is built on does, and the README says what to configure: the locale data, a time
  zone database, word-break dictionaries for Japanese, and exchange rates.

  """

  alias Reckon.{Detection, Line, Locales, Options, Sheet}

  @sheet_options [:locale, :prefer_local, :zone, :reference_datetime]

  @doc """
  The answer to one line, written in the reader's own language.

  ### Arguments

  * `source` is the line, a string.

  * `options` is a keyword list of options.

  ### Options

  * `:locale` is the locale the line is read and answered in: a string, an atom
    or a `t:Localize.LanguageTag.t/0`. One that `Reckon.Locales.resolve/1` refuses is
    an error. The default is the language that the line is written in, where its words
    say so, and otherwise `Localize.get_locale/0`.

  * `:zone` is the reader's own IANA time zone, which is the clock `today` and
    `now` are read on and the place `sunrise` is asked about. Its country says which
    `Birmingham` is meant, as the region of a locale such as `en-GB` does without it. The
    default is none: the clock is then UTC, and a line that needs a place says so.

  * `:prefer_local` is whether a quantity is answered in the units the reader's
    territory uses. The default is `false`.

  * `:reference_datetime` is the moment the line is read at, a
    `t:DateTime.t/0`. The default is now.

  ### Returns

  * `{:ok, answer}` where `answer` is a string, or

  * `{:error, reason}`. `Reckon.Refusal.message/2` has words for a reason the
    reader can do something about. The reason is `:no_expression` for a line that
    calculates nothing, `:not_one_line` for text of several lines or for
    anything that is not text, `{:too_long, limit}` for a line of more
    characters than `limit`, and `:out_of_range` for a number too large or too
    close to zero to work with. It is `{:unsupported, language}` for a `:locale` whose
    language Reckon does not read or is not in the `:supported_locales` of Localize, for
    a line with no `:locale` that is written in such a language, and
    `:unknown_locale` for one that is no locale.

  ### Examples

      iex> Reckon.calculate("$25/hour * 14 hours", locale: :en)
      {:ok, "$350.00"}

      iex> Reckon.calculate("1.234,5 Meter in Kilometer", locale: :de)
      {:ok, "1,2345 Kilometer"}

      iex> Reckon.calculate("a note to myself", locale: :en)
      {:error, :no_expression}

      iex> Reckon.calculate("20 % von 700 €")
      {:ok, "140,00\u00A0€"}

      iex> Reckon.calculate("2 + 3", locale: :nl)
      {:error, {:unsupported, "nl"}}

  """
  @spec calculate(String.t(), Keyword.t()) :: {:ok, String.t()} | {:error, term()}
  def calculate(source, options \\ [])

  def calculate(source, options) when is_binary(source) do
    with {:ok, options} <- to_read(source, options) do
      sheet = Sheet.new(source, options)

      answer(sheet.lines)
    end
  end

  def calculate(_source, _options) do
    {:error, :not_one_line}
  end

  @doc """
  The tree that one line is read as.

  ### Arguments

  * `source` is the line, a string.

  * `options` is a keyword list of options.

  ### Options

  * `:locale`, `:zone`, `:prefer_local` and `:reference_datetime` are those of
    `calculate/2`.

  ### Returns

  * `{:ok, tree}` where `tree` is a `t:Reckon.Tree.t/0`, or

  * `{:error, reason}` as `calculate/2` returns it. A line that has no answer has
    no tree.

  ### Examples

      iex> Reckon.parse("2 + 3", locale: :en)
      {:ok, {:add, {:number, 2}, {:number, 3}}}

      iex> Reckon.parse("3 Meter in Fuß", locale: :de)
      {:ok, {:convert, {:quantity, 3, "meter"}, {:unit, "foot"}}}

      iex> Reckon.parse("a note to myself", locale: :en)
      {:error, :no_expression}

  """
  @spec parse(String.t(), Keyword.t()) :: {:ok, Reckon.Tree.t()} | {:error, term()}
  def parse(source, options \\ [])

  def parse(source, options) when is_binary(source) do
    with {:ok, options} <- to_read(source, options) do
      sheet = Sheet.new(source, options)

      tree(sheet.lines)
    end
  end

  def parse(_source, _options) do
    {:error, :not_one_line}
  end

  @doc """
  The answer to a tree, as `parse/2` gives one or as a program has made it.

  The tree, the reader's language and the moment are all that an answer depends on, so
  the tree of a line has the answer of the line, in whatever language it is asked for.

  ### Arguments

  * `tree` is a `t:Reckon.Tree.t/0`. A name of a sheet or the answer of another line is
    refused in one, and `Reckon.Tree.prewalk/2` puts something in its place.

  * `options` is a keyword list of options.

  ### Options

  * `:locale`, `:zone`, `:prefer_local` and `:reference_datetime` are those of
    `calculate/2`.

  ### Returns

  * `{:ok, answer}` where `answer` is a string, or

  * `{:error, reason}`, which is `:not_a_tree` for what is no tree and for one that asks
    for a day where it has something else, `{:unbound_variable, name}` for one with a name
    in it, and otherwise as `calculate/2` returns it.

  ### Examples

      iex> Reckon.evaluate({:mul, {:quantity, 3, "meter"}, {:number, 2}}, locale: :de)
      {:ok, "6 Meter"}

      iex> {:ok, tree} = Reckon.parse("half of 50 euros", locale: :en)
      iex> Reckon.evaluate(tree, locale: :fr)
      {:ok, "25,00 €"}

      iex> Reckon.evaluate({:until, "day", {:number, 3}}, locale: :en)
      {:error, :not_a_tree}

  """
  @spec evaluate(Reckon.Tree.t(), Keyword.t()) :: {:ok, String.t()} | {:error, term()}
  def evaluate(tree, options \\ []) do
    with {:ok, options} <- stated(options) do
      Sheet.tree_answer(tree, options)
    end
  end

  # A caller who names no locale is asking in the language of the line.
  defp to_read(source, options) do
    with {:ok, options} <- stated(options) do
      if Keyword.has_key?(options, :locale) do
        {:ok, options}
      else
        detected(source, options)
      end
    end
  end

  defp detected(source, options) do
    with {:ok, locale} <- Detection.locale(source, options) do
      {:ok, Keyword.put(options, :locale, locale)}
    end
  end

  defp stated(options) do
    options
    |> Options.take(@sheet_options)
    |> Locales.stated()
  end

  defp tree([%Line{tree: nil, error: nil}]) do
    {:error, :no_expression}
  end

  defp tree([%Line{tree: nil, error: reason}]) do
    {:error, reason}
  end

  defp tree([%Line{tree: tree}]) do
    {:ok, tree}
  end

  defp tree(_several_lines) do
    {:error, :not_one_line}
  end

  defp answer([%Line{formatted: formatted}]) when is_binary(formatted) do
    {:ok, formatted}
  end

  defp answer([%Line{error: nil}]) do
    {:error, :no_expression}
  end

  defp answer([%Line{error: reason}]) do
    {:error, reason}
  end

  defp answer(_several_lines) do
    {:error, :not_one_line}
  end
end
