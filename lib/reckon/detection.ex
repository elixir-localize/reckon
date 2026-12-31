defmodule Reckon.Detection do
  @moduledoc """
  Which language a line is written in, by the words of it that each language knows.

  The words of a language are those of its module, of `Reckon.Grammar`, and the
  names it has for numbers and units. So a line is of the language that knows the most
  of its words, and a line with no words, such as `2 + 3`, is of none.

  The locale a reader already has is the better guess wherever a line does not say, so
  a line stays in it unless all of this is so:

  * Another language knows more of its words. Where the line has no answer in the
    reader's own locale, as many are enough.

  * That language knows two words more, or every word of the line, or the line has no
    answer in the reader's own locale. `Pizza con tutto 12 €` is German for a German.

  * It makes another calculation of the line. `parking 20 € * 3` is the same in each.

  A line that is surely of a language that Reckon reads and the host has not configured
  is refused with that language, since it would be read by the rules of another.

  """

  alias Almanac.Weekdays
  alias Reckon.{Grammar, Language, Lexicon, Line, Locales, Sheet, Tree}
  alias Reckon.Grammar.Words
  alias Reckon.Language.Tables
  alias Reckon.Tokenizer.Rephrased

  @word ~r/\p{L}[\p{L}\p{M}]*/u

  # How many words more settle it, where some of the words are of no language.
  @sure 2

  # The most words of the name of a unit or a currency that is looked up.
  @longest_name 4

  # A shorter one is a symbol, which is written alike everywhere: `m`, `kg`.
  @shortest_unit 3

  texts = fn
    _texts, text when is_binary(text) ->
      [text]

    # The whole words of a pattern, without its classes and escapes.
    _texts, %Regex{source: source} ->
      plain = Regex.replace(~r/\\p\{\w+\}|\\\w|\[[^\]]*\]|\(\?[a-z]*:?/u, source, "|")

      ~r/(?<=[\s|(]|^)\p{L}{4,}(?=[\s|)]|$)/u
      |> Regex.scan(plain)
      |> List.flatten()

    texts, %{} = map ->
      map |> Map.to_list() |> Enum.flat_map(&texts.(texts, &1))

    texts, list when is_list(list) ->
      Enum.flat_map(list, &texts.(texts, &1))

    texts, pair when is_tuple(pair) ->
      pair |> Tuple.to_list() |> Enum.flat_map(&texts.(texts, &1))

    _texts, _other ->
      []
  end

  said = fn language ->
    for rule <- Grammar.rules(),
        cell <- rule |> Grammar.cells() |> Enum.take(60),
        phrases = Grammar.phrases(rule, cell, language),
        is_list(phrases),
        phrase <- phrases do
      phrase
    end
  end

  tables = fn language ->
    for name <- Tables.names(), {:ok, table} <- [Language.fetch(name, language)] do
      texts.(texts, table)
    end
  end

  # The tables of holidays pair each name with the English one, which is no word of theirs.
  english =
    for language <- Language.codes(),
        {name, side} <- [holidays_everywhere: 0, holidays_called: 1, holidays_unlisted: 0],
        {:ok, %{} = table} <- [Language.fetch(name, language)],
        pair <- table,
        is_binary(elem(pair, side)) do
      elem(pair, side)
    end

  # The months and the weekdays, which the phrases of the grammar have only some of.
  calendar = fn language ->
    Enum.flat_map(1..12, &Words.said(:month, &1, language, nil)) ++
      Enum.flat_map(1..7, &Words.said(:weekday, &1, language, nil))
  end

  @words Map.new(Language.codes(), fn language ->
           words =
             [tables.(language), said.(language), calendar.(language)]
             |> List.flatten()
             |> then(
               &if(language == Locales.language(Locales.english()),
                 do: &1 ++ english,
                 else: &1 -- english
               )
             )
             |> Enum.flat_map(&Regex.scan(~r/\p{L}[\p{L}\p{M}]*/u, String.downcase(&1)))
             |> List.flatten()

           {language, Map.from_keys(words, true)}
         end)

  # The letters of the languages that are not written in the Latin alphabet. They put no
  # space between words, so a line of one is not many words that can be looked up, and
  # one letter says as much.
  @letters Map.new(@words, fn {language, words} ->
             letters =
               words
               |> Map.keys()
               |> Enum.join()
               |> String.codepoints()
               |> Enum.reject(&(&1 =~ ~r/[\p{Latin}\p{M}\p{Common}]/u))

             {language, Map.from_keys(letters, true)}
           end)

  @doc """
  The locale to read a text in, where its reader has not said.

  ### Arguments

  * `source` is the text, a string.

  * `options` is the keyword list of options that the text is to be read with.

  ### Options

  * `:locale` is the reader's own locale, as `Reckon.Locales.from/1` takes it. The default
    is `Localize.get_locale/0`. The other options are those of `Reckon.Sheet.new/2`.

  ### Returns

  * `{:ok, language_tag}`, which is the reader's own locale unless the text is of another
    language, or

  * `{:error, {:unsupported, language}}` where it is of one that is not configured.

  ### Examples

      iex> {:ok, tag} = Reckon.Detection.locale("20 % von 700", [])
      iex> to_string(tag)
      "de"

      iex> {:ok, tag} = Reckon.Detection.locale("2 + 3", [])
      iex> to_string(tag)
      "en"

  """
  @spec locale(String.t(), Keyword.t()) ::
          {:ok, Locales.tag()} | {:error, {:unsupported, String.t()}}
  def locale(source, options) do
    current = Locales.from(options)
    words = words(source)
    known = Map.new(Language.codes(), &{&1, known(&1, words, source)})
    own = Map.fetch!(known, Locales.language(current))

    known
    |> Enum.filter(fn {_language, count} -> count >= own and count > 0 end)
    |> most()
    |> chosen(%{source: source, options: options, current: current, own: own, all: length(words)})
  end

  defp words(source) do
    source
    |> every_word()
    |> Enum.uniq()
  end

  defp every_word(source) do
    @word
    |> Regex.scan(String.downcase(source))
    |> List.flatten()
  end

  # A word that a language writes another way before it reads the line is one it knows,
  # such as `mensuels`, which is in a pattern and in no table.
  defp known(language, words, source) do
    tag = resolved(language)
    rephrased = rephrased(tag, source)
    unknown = Enum.reject(words, &(knows?(language, &1) or &1 not in rephrased))

    length(words) - length(unknown -- in_names(unknown, tag, source))
  end

  # The words of a name of several, `metri cubi` or `sterline britanniche`, which are
  # looked up together since none of them has to be a name alone.
  defp in_names([_ | _], {:ok, tag}, source) do
    language = Locales.language(tag)
    line = every_word(source)

    for count <- 2..@longest_name,
        name <- Enum.chunk_every(line, count, 1, :discard),
        name?(Enum.join(name, " "), language),
        word <- name do
      word
    end
  end

  defp in_names(_words, _tag, _source) do
    []
  end

  defp name?(name, language) do
    match?({:ok, _unit}, Almanac.Units.resolve(name, language)) or
      match?({:ok, _currency}, Almanac.Currencies.resolve(name, language))
  end

  defp rephrased({:ok, tag}, source) do
    {text, _places} = Rephrased.replaced(source, tag)

    words(text)
  end

  defp rephrased({:error, _reason}, source) do
    words(source)
  end

  defp knows?(language, word) do
    is_map_key(Map.fetch!(@words, language), word) or lettered?(language, word) or
      named?(resolved(language), word)
  end

  defp lettered?(language, word) do
    letters = Map.fetch!(@letters, language)

    word
    |> String.codepoints()
    |> Enum.any?(&is_map_key(letters, &1))
  end

  defp resolved(language) do
    Locales.resolve(language)
  end

  defp named?({:ok, tag}, word) do
    match?({:ok, _number}, Lexicon.number(word, tag)) or
      match?({:ok, _currency}, Lexicon.currency_noun(word, tag)) or weekday?(word, tag) or
      unit?(word, Locales.language(tag))
  end

  defp named?({:error, _reason}, _word) do
    false
  end

  # The `sáb` of `sáb y dom 10:00`, which CLDR writes with a point in some languages.
  defp weekday?(word, tag) do
    match?({:ok, _weekday}, Weekdays.resolve(word, tag)) or
      match?({:ok, _weekday}, Weekdays.resolve(word <> ".", tag))
  end

  defp unit?(word, language) do
    String.length(word) >= @shortest_unit and
      match?({:ok, _unit}, Almanac.Units.resolve(word, language))
  end

  # The languages that know the most words, which may be several.
  defp most([]) do
    {[], 0}
  end

  defp most(known) do
    {_language, most} = Enum.max_by(known, &elem(&1, 1))

    {for({language, ^most} <- known, do: language), most}
  end

  defp chosen({[], _none}, line) do
    {:ok, line.current}
  end

  defp chosen({languages, count}, line) do
    sure? = count - line.own >= @sure
    readable = for language <- languages, {:ok, tag} <- [resolved(language)], do: tag

    case {readable, languages} do
      {tags, _any} when count == line.own -> {:ok, answered(tags, false, line)}
      {[], [language]} when sure? -> {:error, {:unsupported, to_string(language)}}
      {[], _several} -> {:ok, line.current}
      {tags, _any} -> {:ok, answered(tags, sure? or count == line.all, line)}
    end
  end

  # A line that has an answer in the reader's own locale stays in it, unless another
  # language is settled on and makes another calculation of it: `parking 20 € * 3` is the
  # same in French as in English.
  defp answered([first | _rest] = tags, settled?, line) do
    own = trees(line.current, line)
    other = Enum.find(tags, &answers?(trees(&1, line)))

    cond do
      answers?(own) and (not settled? or is_nil(other)) -> line.current
      answers?(own) and same?(own, trees(other, line), line.source) -> line.current
      not is_nil(other) -> other
      settled? -> first
      true -> line.current
    end
  end

  defp answers?(trees) do
    Enum.any?(trees, &(not is_nil(&1)))
  end

  # A `$` is of the reader's place, so whose it is says nothing of the language. A currency
  # that is named does: `2 dollars canadiens`.
  defp same?(own, other, source) do
    if source =~ ~r/\p{Sc}/u do
      Enum.map(own, &unplaced/1) == Enum.map(other, &unplaced/1)
    else
      own == other
    end
  end

  defp unplaced(nil) do
    nil
  end

  defp unplaced({:no_exchange_rate, _currencies}) do
    :no_exchange_rate
  end

  defp unplaced(tree) do
    Tree.prewalk(tree, fn
      {:money, _code, amount} -> {:money, :XXX, amount}
      other -> other
    end)
  end

  defp trees(tag, line) do
    sheet = Sheet.new(line.source, Keyword.put(line.options, :locale, tag))

    Enum.map(sheet.lines, &calculation/1)
  end

  # A line that only lacks an exchange rate has been read.
  defp calculation(%Line{error: {:no_exchange_rate, _currencies} = unrated}) do
    unrated
  end

  defp calculation(%Line{formatted: nil}) do
    nil
  end

  defp calculation(%Line{tree: tree}) do
    tree
  end
end
