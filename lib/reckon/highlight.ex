defmodule Reckon.Highlight do
  @moduledoc """
  Breaking a line into coloured segments, for an editor to draw.

  ## Highlighting is the engine's opinion, not a second one

  A syntax highlighter is usually its own little parser, and it drifts: the
  editor colours `in` as a keyword while the evaluator reads it as inches, and
  the reader believes the colour. That is worse than no colour at all, because
  a wrong highlight is indistinguishable from a right one until the answer
  disagrees.

  So there is no second parser here. Segments come from the same tokens the
  sheet was evaluated from, placed by the spans `Reckon.Tokenizer` records.
  If the engine changes its mind about a word, the colour changes with it.

  The fidelity is to the *tokenizer*, which is one stage short of the whole
  truth. `a` in "just a thought" is coloured as a keyword because that is what
  it is — CLDR's abbreviation for `year` — and the parser then discards it as
  prose, having found nothing for it to bind to. The colour is a shade keener
  than the reading. That is the limit of colouring without evaluating,
  and it errs in the direction of showing what the engine *considered*, never
  of inventing a reading the engine never had.

  ## The whole line is covered

  Every byte of the line lands in exactly one segment, gaps included — the
  spaces between tokens come back as segments with no class. An editor drawing
  these in order reproduces the line exactly, which is what lets the result be
  laid *behind* a transparent textarea without a character drifting out of
  place.

  ## What is coloured

  Token kinds, plus three things the tokenizer never sees because
  `Reckon.Line` strips them first: the `#` heading, the `//` comment, and
  the `Label:` prefix. Those are classified here rather than tokenized, which
  is why a comment's contents are never coloured as arithmetic — it is text the
  engine deliberately ignored, and colouring it would claim otherwise.

  """

  alias Almanac.Text
  alias Reckon.{Lexicon, Line, Locales, Options, Plain, Token, Tokenizer, Trip}
  alias Reckon.Temporal.CalendarFact

  alias Reckon.Tokenizer.{
    AtRate,
    CityNames,
    Factorials,
    LetterTimes,
    OutOf,
    Remainders,
    Scales,
    SeveralPrices,
    TimesEach
  }

  @type segment :: {atom() | [atom()] | nil, String.t()}

  @options [:locale, :zone, :variables, :mark_authored]

  @trailing_comment ~r{//.*$}u
  # The classes `:mark_authored` can mark.
  #
  # Only these classes can be marked, because only in these did our grammar win
  # the reading. `:variable` and `:definition` are the sheet's own names — the
  # units example declares `height` precisely to show the word is still yours,
  # and underlining it would say the opposite. `:unit` is a CLDR display name:
  # the `week` in `$99 per week` is the unit, not the `week` in our
  # day-of-the-week word set, and the highlighter has already decided which.
  #
  # Prose needs no rule. A word nobody wrote down is not in the set, so
  # `Friday`, `Tokio` and `Australian dollars` stay unmarked.
  @markable [:word, :keyword, :operator, :preference, :tax, nil]

  @doc """
  Breaks a line of source into segments.

  ### Arguments

  * `source` is one line of the sheet, exactly as typed.

  * `options` is a keyword list of options.

  ### Options

  * `:locale` is the locale to read the line in, which decides what is a number
    and what is a unit. Defaults to `Localize.get_locale/0`.

  * `:zone` is the reader's own IANA time zone, the one given to `Reckon.Sheet.new/2`.
    Its country says which `Birmingham` is meant, and a city that is not known to be one
    is not coloured. Defaults to none.

  * `:variables` are the names bound above this line. A word matching one is
    coloured as a variable, which is the only way to see at a glance that a
    name was recognised rather than skipped as prose. Defaults to `[]`.

  * `:mark_authored` is whether to report which segments are words this library
    had to be told, as against read from CLDR. Those come back with a class of
    `[kind, :authored]` in place of `kind`. Defaults to `false`.

  ### Returns

  * A list of `{class, text}` segments whose texts concatenate to `source`.
    `class` is a token kind, one of `:heading`, `:comment` or `:label`, or
    `nil` for text that carries no colour. A line too long to be read is one
    segment with no colour, a byte that is not valid UTF-8 comes back as the
    replacement character, and the list is empty when `source` is not text.

  ### Examples

      iex> Reckon.Highlight.line("19 + 22", locale: :en)
      [{:number, "19"}, {nil, " "}, {:operator, "+"}, {nil, " "}, {:number, "22"}]

      iex> Reckon.Highlight.line("# Trip", locale: :en)
      [{:heading, "# Trip"}]

  """
  @spec line(String.t(), keyword()) :: [segment()]
  def line(source, options \\ [])

  def line(source, options) when is_binary(source) do
    written = Text.scrub(source)
    source = Plain.plain(written)
    options = Options.take(options, @options)
    locale = Locales.from(options)

    variables =
      options
      |> Keyword.get(:variables)
      |> names()

    0
    |> Line.classify(source, locale)
    |> segments(source, [locale: locale, zone: Keyword.get(options, :zone)], variables)
    |> colour_tags()
    |> as_written(written, Plain.replaced(written))
    |> Enum.reject(fn {_class, text} -> text == "" end)
    |> mark_authored(locale, Keyword.get(options, :mark_authored) == true)
  end

  def line(_not_text, _options) do
    []
  end

  # The segments were cut from a copy with plain spaces in it, and the editor
  # needs the ones the reader has.
  defp as_written(segments, _written, []) do
    segments
  end

  defp as_written(segments, written, replaced) do
    {segments, _cursor} =
      Enum.map_reduce(segments, 0, fn {class, text}, cursor ->
        finish = cursor + byte_size(text)
        from = Plain.original_position(cursor, replaced)
        to = Plain.original_position(finish, replaced)

        {{class, binary_part(written, from, to - from)}, finish}
      end)

    segments
  end

  defp names(%MapSet{} = names) do
    names
  end

  defp names(names) when is_list(names) do
    MapSet.new(names)
  end

  defp names(_unstated) do
    MapSet.new()
  end

  defp mark_authored(segments, _locale, false) do
    segments
  end

  defp mark_authored(segments, locale, true) do
    authored = Lexicon.authored(locale)

    Enum.map(segments, fn {class, text} ->
      if class in @markable and authored?(text, authored) do
        {[class, :authored], text}
      else
        {class, text}
      end
    end)
  end

  # A phrase counts when every word in it does. `preferred weight` arrives as
  # one segment and is two authored words; `Australian dollars` is one segment
  # and neither word is ours.
  defp authored?(text, authored) do
    words =
      text
      |> String.downcase()
      |> String.split(~r/\s+/, trim: true)

    match?([_ | _], words) and Enum.all?(words, &MapSet.member?(authored, &1))
  end

  @doc """
  Breaks every line of a sheet into segments.

  ### Arguments

  * `source` is the sheet's text.

  * `options` is a keyword list of options.

  ### Options

  * The options of `line/2`, except `:variables`. The names a sheet declares
    are bound for the lines below them.

  ### Returns

  * A list of segment lists, one per line, in order.

  ### Example

      iex> length(Reckon.Highlight.lines("# Trip\\n19 + 22", locale: :en))
      2

  """
  @spec lines(String.t(), keyword()) :: [[segment()]]
  def lines(source, options \\ [])

  def lines(source, options) when is_binary(source) do
    options = Options.take(options, @options)
    options = Keyword.put(options, :locale, Locales.from(options))

    {segments, _bound} =
      source
      |> String.split("\n")
      |> Enum.map_reduce(MapSet.new(), fn source, bound ->
        segments = line(source, Keyword.put(options, :variables, bound))

        {segments, bind(source, bound)}
      end)

    segments
  end

  def lines(_not_text, _options) do
    []
  end

  # A tag is not tokenized — it is lifted out of the line before the engine
  # reads it, so it arrives here inside the uncoloured run around the
  # expression. Colouring it is therefore a split of that run rather than a
  # token kind, and only uncoloured runs are split: a heading and a comment
  # are whole-line decisions, and a `#` inside either is part of what the
  # reader wrote rather than a tag.
  defp colour_tags(segments) do
    Enum.flat_map(segments, fn
      {nil, text} -> split_tags(text)
      segment -> [segment]
    end)
  end

  defp split_tags(text) do
    Line.tag_pattern()
    |> Regex.split(text, include_captures: true)
    |> Enum.map(fn part ->
      if String.starts_with?(part, "#") do
        {:tag, part}
      else
        {nil, part}
      end
    end)
  end

  # Declare-before-use, so a name colours from the line below the one that
  # bound it. Reading the declaration off the line itself keeps this
  # independent of whether the sheet evaluated.
  defp bind(source, bound) do
    case Line.classify(0, source) do
      %Line{kind: :declaration, name: name} -> MapSet.put(bound, name)
      _other -> bound
    end
  end

  # A heading and a comment are whole-line decisions, and neither is tokenized
  # at all — colouring a comment's contents as arithmetic would claim the
  # engine read something it deliberately skipped.
  defp segments(%Line{kind: :heading}, source, _reader, _variables) do
    [{:heading, source}]
  end

  defp segments(%Line{kind: :comment}, source, _reader, _variables) do
    [{:comment, source}]
  end

  defp segments(%Line{kind: :blank}, source, _reader, _variables) do
    [{nil, source}]
  end

  defp segments(%Line{kind: kind, expression: expression}, source, _reader, _variables)
       when is_nil(expression) or kind == :aggregate do
    [{nil, source}]
  end

  defp segments(%Line{expression: expression} = line, source, reader, variables) do
    {body, comment} = split_comment(source)

    case :binary.match(body, expression) do
      {start, length} ->
        prefix(line, binary_part(body, 0, start)) ++
          tokenized(line, reader, variables) ++
          [{nil, binary_part(body, start + length, byte_size(body) - start - length)}] ++
          comment

      # The expression was rewritten rather than sliced out — nothing to align
      # against, so the line is left plain rather than coloured by guesswork.
      :nomatch ->
        [{nil, body} | comment]
    end
  end

  # Whatever precedes the expression is the label, the name of a declaration,
  # or leading space.
  defp prefix(_line, "") do
    []
  end

  defp prefix(%Line{label: nil, name: nil}, text) do
    [{nil, text}]
  end

  # The name being *bound* is the most useful thing on a declaration line, and
  # it was the dimmest — labels are muted, and a name shared that class. It now
  # takes the colour its own references take, so the eye can follow one name
  # from where it is defined to everywhere it is used.
  #
  # Split on the `=` rather than on the parsed name: a name may be several
  # words with any spacing between them (`monthly  rent`), and the parsed form
  # has already collapsed that, so it cannot be measured against the source.
  defp prefix(%Line{name: name}, text) when not is_nil(name) do
    case String.split(text, "=", parts: 2) do
      [bound, rest] -> [{:definition, bound}, {:label, "=" <> rest}]
      [_no_equals] -> [{:label, text}]
    end
  end

  defp prefix(_line, text) do
    [{:label, text}]
  end

  defp split_comment(source) do
    case Regex.run(@trailing_comment, source, return: :index) do
      [{start, length}] ->
        {binary_part(source, 0, start), [{:comment, binary_part(source, start, length)}]}

      nil ->
        {source, []}
    end
  end

  # The gaps matter as much as the tokens: an editor drawing these in order has
  # to reproduce the line byte for byte, or the text drifts out from under the
  # cursor.
  defp tokenized(%Line{expression: expression} = line, reader, variables) do
    locale = Keyword.fetch!(reader, :locale)
    {:ok, tokens} = Tokenizer.tokenize(expression, [{:variables, variables} | reader])

    {segments, cursor} =
      tokens
      |> with_city(city(line, reader, variables))
      |> CalendarFact.worded(locale)
      |> Remainders.arrange(variables, locale)
      |> Factorials.arrange(variables, locale)
      |> OutOf.arrange(locale)
      |> SeveralPrices.arrange(variables, locale)
      |> TimesEach.arrange(locale)
      |> Scales.apart(variables)
      |> LetterTimes.mark(variables)
      |> AtRate.mark(variables, locale)
      |> Enum.filter(&placed?/1)
      |> classify(variables)
      # A Japanese price stands after what it is for and is read before it.
      |> Enum.sort_by(fn {token, _class} -> token.start end)
      |> Enum.reduce({[], 0}, fn {token, class}, {segments, cursor} ->
        gap = {nil, binary_part(expression, cursor, token.start - cursor)}
        coloured = {class, binary_part(expression, token.start, token.length)}

        {[coloured, gap | segments], token.start + token.length}
      end)

    tail = {nil, binary_part(expression, cursor, byte_size(expression) - cursor)}

    Enum.reverse([tail | segments])
  end

  # The city of a stop of a trip, `3 nights in Kyoto`. The sheet reads the days alone, and
  # its tokens may have no place in them.
  defp city(%Line{expression: expression} = line, reader, variables) do
    with {:ok, _nights, place} <- Trip.stop(line, Keyword.fetch!(reader, :locale)),
         false <- MapSet.member?(variables, place),
         {start, _length} <- :binary.match(expression, place),
         {:ok, tokens} <- Tokenizer.tokenize(place, reader),
         [%Token{kind: :zone} = city | _rest] <- CityNames.stop(tokens, side(line), reader) do
      Token.at(city, start + city.start, city.length)
    end
  end

  defp side(%Line{kind: :trip_stop}) do
    :after
  end

  defp side(_line) do
    :before
  end

  defp with_city(tokens, %Token{start: start, length: length} = city) do
    Enum.reject(tokens, fn token ->
      placed?(token) and token.start < start + length and token.start + token.length > start
    end) ++ [city]
  end

  defp with_city(tokens, _no_city) do
    tokens
  end

  # A bare word is a variable reference when the sheet has bound that name, and
  # prose otherwise. It is the one colour that says "this word did something".
  #
  # Names are phrases — `monthly rent` is one variable and two word tokens — so
  # runs are matched longest-first, exactly as `Reckon.Parser` does. Asking
  # the question a different way here is how a highlighter starts disagreeing
  # with the engine it is supposed to be reporting on.
  defp classify([], _variables) do
    []
  end

  defp classify([%Token{kind: :word} | _rest] = tokens, variables) do
    case longest_name(tokens, variables) do
      {:ok, count} ->
        Enum.map(Enum.take(tokens, count), &{&1, :variable}) ++
          classify(Enum.drop(tokens, count), variables)

      :error ->
        [{hd(tokens), :word} | classify(tl(tokens), variables)]
    end
  end

  # A declared name that is also a unit resolves as the variable — see
  # `Reckon.Parser` — so it has to colour as one. A highlighter that
  # showed `week` as a unit while the engine read it as 5 would be reporting
  # on a parse that never happened.
  defp classify([%Token{kind: :unit, source: source} = token | rest], variables) do
    class =
      if MapSet.member?(variables, source) do
        :variable
      else
        :unit
      end

    [{token, class} | classify(rest, variables)]
  end

  defp classify([%Token{kind: kind} = token | rest], variables)
       when kind in [:malformed, :share] do
    [{token, :number} | classify(rest, variables)]
  end

  defp classify([token | rest], variables) do
    [{token, token.kind} | classify(rest, variables)]
  end

  defp longest_name(tokens, variables) do
    words = Enum.take_while(tokens, &(&1.kind == :word))

    words
    |> Enum.count()
    |> countdown()
    |> Enum.find_value(:error, fn length ->
      name =
        words
        |> Enum.take(length)
        |> Enum.map_join(" ", & &1.source)

      if MapSet.member?(variables, name) do
        {:ok, length}
      end
    end)
  end

  defp countdown(0) do
    []
  end

  defp countdown(count) do
    Enum.to_list(count..1//-1)
  end

  # A token whose span overlaps the one before it would make the gap negative
  # and the line unreproducible. None should, but a highlighter that corrupts
  # the text under the cursor is a worse failure than one that skips a colour.
  defp placed?(%Token{start: start, length: length}) do
    is_integer(start) and is_integer(length)
  end
end
