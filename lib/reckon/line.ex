defmodule Reckon.Line do
  @moduledoc """
  One line of a sheet: its source text, what kind of line it is, and — once
  the sheet has been evaluated — its answer.

  ## Line kinds

  * `:blank` — nothing but whitespace.

  * `:heading` — begins with `#`. Shows no answer, and bounds the range a
    subtotal reaches back over.

  * `:comment` — begins with `//`.

  * `:aggregate` — `sum`, `average`, `median`, `count`, `min` or `max`, alone
    on a line. Summarises every entry above it, back to the previous aggregate
    or heading.

  * `:declaration` — `name = expression`. Binds a name for the lines below.

  * `:trip`, `:trip_stop`, `:trip_end` — the lines of an itinerary. See
    `Reckon.Trip`.

  * `:expression` — everything else, including a line carrying a label.

  ## Aggregates are typed, not clicked

  In Soulver a subtotal is made by a keystroke on an empty line, and the sheet
  file records it out of band. A sheet here is plain text first — it has to
  survive being copied into a chat window and pasted back — so the aggregate
  is a word you can type. `sum` on its own line is the marker, and `average`,
  `mean`, `median`, `count`, `min` and `max` are the others.

  Which words those are is the reader's business, not English's:
  `Durchschnitt` on a German sheet is the same line as `average` on an English
  one. `Reckon.Lexicon.aggregate/2` holds the vocabulary.

  ## The tree

  `:tree` is what an answered line was read as, a `t:Reckon.Tree.t/0`. It is
  `nil` where a line has no answer, and for a total and the lines of a trip,
  which are not calculations of their own.

  ## Labels

  `Cost of the iPhone: $999` evaluates to 999; the label is stripped before
  parsing so its digits cannot leak into the arithmetic. A colon must be
  followed by whitespace to count as a label, which is what keeps a clock time
  like `14:45` from being read as a label named "14". The full-width colon of
  `昼食：500円` needs none.

  """

  alias Almanac.Text

  alias Reckon.{
    Evaluator,
    Lexicon,
    Locales,
    NamedValues,
    Notes,
    Parser,
    Plain,
    Telemetry,
    Token,
    Tokenizer,
    Tree,
    Trip,
    Value
  }

  alias Reckon.Temporal.Recurrence.Unread
  alias Reckon.Tokenizer.Unanswered.Endings
  alias Reckon.Tree.{Evaluation, Fields}

  @type kind ::
          :blank
          | :heading
          | :comment
          | :aggregate
          | :declaration
          | :expression
          | :trip
          | :trip_stop
          | :trip_end

  @type t :: %__MODULE__{
          index: non_neg_integer(),
          source: String.t(),
          kind: kind(),
          label: String.t() | nil,
          name: String.t() | nil,
          aggregate: Lexicon.aggregate() | nil,
          expression: String.t() | nil,
          tags: [String.t()],
          value: Evaluator.value() | nil,
          formatted: String.t() | nil,
          error: term() | nil,
          tree: Tree.t() | nil,
          depends_on: MapSet.t(non_neg_integer())
        }

  defstruct [
    :index,
    :source,
    :kind,
    :label,
    :name,
    :aggregate,
    :expression,
    :value,
    :formatted,
    :error,
    :tree,
    tags: [],
    depends_on: MapSet.new()
  ]

  # A trailing `// ...` comment is stripped from every line before anything
  # else looks at it.
  @trailing_comment ~r{//.*$}u

  @heading ~r/^\s*#/u
  @comment ~r{^\s*//}u

  # A tag is `#` and a word, anywhere but the start of a line — where a `#` is
  # a heading, and stays one. Letters rather than `\w` so `#comida` and `#食費`
  # tag a sheet as readily as `#food`.
  #
  # Tags are lifted out before anything else reads the line, which is what lets
  # `Calamari: 18 #ann` keep its label and its arithmetic, and `sum #ann` still
  # look like the word `sum` to the aggregate table.
  @tag ~r/(?<=\s)#(\p{L}[\p{L}\p{N}_-]*)/u

  # A name is a word or phrase: starts with a letter, then letters, digits,
  # spaces and underscores. Requiring a letter first keeps `2 + 2 = 4` from
  # being read as a declaration.
  @declaration ~r/^\s*(\p{L}[\p{L}\p{N}_ ]*?)\s*=\s*(.+)$/u

  # The label runs to the first colon, and the colon must be followed by
  # whitespace. At least one letter is required so that `14:45 ` is a time
  # rather than a label. A full-width colon has its space inside it, and
  # `Reckon.Plain` has made a plain one of any that is between digits.
  @label ~r/^\s*([^:：\n]*\p{L}[^:：\n]*)(?::\s+|：\s*)(\S.*)$/u

  # Errors that say the units disagreed, rather than that the line was
  # malformed. Only these are worth a second reading — a missing operand will
  # still be missing however the words are read.
  @disagreements [:incompatible, :unsupported_operation]

  # The most characters a line is read with, leaving out its comment and its
  # tags. The time a line takes grows with its length, and a line people write
  # is well under this.
  @longest 500

  # A value of two operands, or of one and what it is converted to.
  @operations [:add, :sub, :mul, :div, :mod, :pow, :at_price, :both, :convert, :span]

  # What a line has that names a year and no more.
  @years [:year, :decade, :approximate]

  @doc """
  Classifies a line of source text.

  Classification is purely syntactic — it does not evaluate anything. The
  resulting line has its `:kind`, and where applicable the `:label`, `:name`,
  `:aggregate` and `:expression` it was split into.

  ### Arguments

  * `index` is the zero-based position of the line in the sheet.

  * `source` is the line's text.

  ### Returns

  * A `t:Reckon.Line.t/0` with no value yet. A line of more than 500
    characters, not counting its comment and tags, is an expression with the
    error `{:too_long, 500}` and is not read any further.

  ### Examples

      iex> Reckon.Line.classify(0, "# Trip costs").kind
      :heading

      iex> line = Reckon.Line.classify(0, "cost = 550")
      iex> {line.kind, line.name, line.expression}
      {:declaration, "cost", "550"}

      iex> line = Reckon.Line.classify(0, "Breakfast: 19 + 22")
      iex> {line.kind, line.label, line.expression}
      {:expression, "Breakfast", "19 + 22"}

      iex> line = Reckon.Line.classify(0, "median")
      iex> {line.kind, line.aggregate}
      {:aggregate, :median}

  """
  @spec classify(non_neg_integer(), String.t(), Locales.locale() | nil) :: t()
  def classify(index, source, locale \\ nil) when is_integer(index) and is_binary(source) do
    locale = Locales.from(locale: locale)
    source = Text.scrub(source)
    line = %__MODULE__{index: index, source: source}

    plain = Plain.plain(source)

    stripped =
      plain
      |> String.replace(@trailing_comment, "")
      |> String.trim()

    {tags, body} = extract_tags(stripped)

    # Three kinds are decided by the whole line, before anything looks at what
    # it says — and two of them carry no tags, because a `#` that opens a line
    # is a heading and a `#` inside a comment is part of the comment.
    cond do
      Regex.match?(@comment, plain) -> %{line | kind: :comment}
      Regex.match?(@heading, plain) -> %{line | kind: :heading}
      body == "" -> %{line | kind: :blank, tags: tags}
      too_long?(body) -> %{line | kind: :expression, tags: tags, error: {:too_long, @longest}}
      true -> classify_body(%{line | tags: tags}, body, locale)
    end
  end

  # A character is at least a byte, so most lines need no counting.
  defp too_long?(body) do
    byte_size(body) > @longest and String.length(body) > @longest
  end

  # The rest are decided by the shape of what is left, most particular first: a
  # word that names a function, then the lines of a trip, then a declaration,
  # then a label. Anything that is none of those is an expression, which is
  # most lines.
  defp classify_body(line, body, locale) do
    cond do
      function = aggregate_function(body, locale) ->
        %{line | kind: :aggregate, aggregate: function, expression: body}

      kind = trip_kind(body, locale) ->
        %{line | kind: kind, expression: body}

      captures = Regex.run(@declaration, body) ->
        [_whole, name, expression] = captures
        %{line | kind: :declaration, name: normalize_name(name), expression: expression}

      captures = Regex.run(@label, body) ->
        [_whole, label, expression] = captures
        %{line | kind: :expression, label: String.trim(label), expression: expression}

      true ->
        %{line | kind: :expression, expression: body}
    end
  end

  @doc """
  The pattern that finds a tag in a line.

  Exposed so `Reckon.Highlight` can colour tags without keeping a second
  copy of the rule. One regex, one definition of what a tag is — the editor
  cannot come to disagree with the engine about which words are tags.

  ### Returns

  * A `t:Regex.t/0` whose whole match is the tag as written, `#` included, and
    whose one capture is the name.

  ### Example

      iex> Regex.run(Reckon.Line.tag_pattern(), " 18 #food")
      ["#food", "food"]

  """
  @spec tag_pattern() :: Regex.t()
  def tag_pattern do
    @tag
  end

  @doc """
  Evaluates a classified line against the sheet's current state.

  ### Arguments

  * `line` is a line from `classify/2`.

  * `context` is a map with `:variables` (name to value), `:answers` (line
    index to value), `:declared_at` (name to the index of the line declaring
    it) and `:locale`. It may also have `:zone` and `:prefer_local`, as
    `Reckon.Sheet.new/2` takes, and `:clock`, the `:reference_date` and
    `:reference_datetime` options of `Reckon.Evaluator.eval/3`.

  ### Returns

  * The line with `:value`, `:formatted`, `:error` and `:depends_on` filled
    in. A line that cannot be evaluated carries an `:error` and no value; it
    never raises.

  ### Example

      iex> line = Reckon.Line.classify(0, "19 + 22")
      iex> context = %{variables: %{}, answers: %{}, declared_at: %{}, locale: :en}
      iex> Reckon.Line.evaluate(line, context).formatted
      "41"

  """
  @spec evaluate(t(), map()) :: t()
  def evaluate(%__MODULE__{kind: kind} = line, _context)
      when kind in [:blank, :heading, :comment] do
    line
  end

  def evaluate(%__MODULE__{kind: :aggregate} = line, _context) do
    # Aggregates are filled in by the sheet, which is the only thing that knows
    # what range they cover.
    line
  end

  def evaluate(%__MODULE__{kind: kind} = line, _context)
      when kind in [:trip, :trip_stop, :trip_end] do
    # So are the lines of a trip, for the same reason: a stop's dates depend on
    # every stop above it, and the sheet is what holds them.
    line
  end

  # What `classify/3` refused to read has its error already.
  def evaluate(%__MODULE__{error: {:too_long, _longest}} = line, _context) do
    line
  end

  def evaluate(%__MODULE__{expression: expression} = line, context) do
    locale = Locales.from(locale: Map.get(context, :locale))
    context = Map.put(context, :locale, locale)
    variables = Map.fetch!(context, :variables)

    case attempt(expression, context) do
      {:ok, value, tree} ->
        %{
          line
          | value: value,
            formatted: format(value, locale, prefer_local(context, tree)),
            error: nil,
            tree: named_tree(tree, line, context)
        }
        |> put_dependencies(tree, variables, context)

      {:error, reason} ->
        %{line | value: nil, formatted: nil, error: reason, tree: nil}
        |> put_dependencies(nil, variables, context)
    end
  end

  # `19 + 22 in cash` parses as twenty-two inches, because that is what `in`
  # after a number usually means and the parser has nothing else to go on. It
  # is only when inches meet a dimensionless number that the reading is
  # revealed as wrong, at which point the ambiguous words are stripped of their
  # unit readings and the line is read again as prose.
  #
  # The retry is skipped when there was nothing ambiguous to demote, so an
  # real type error is reported once and not chased.
  defp today(context) do
    context
    |> Map.get(:clock, [])
    |> Keyword.get_lazy(:reference_date, &Date.utc_today/0)
  end

  defp attempt(expression, context) do
    locale = Map.fetch!(context, :locale)

    variables = Map.fetch!(context, :variables)

    options = [
      locale: locale,
      zone: Map.get(context, :zone),
      variables: Map.keys(variables),
      reference_date: today(context)
    ]

    with {:ok, tokens} <- Tokenizer.tokenize(expression, options),
         {:ok, counted} <- counted(tokens, expression, options) do
      answer = answer(tokens, expression, options, context)

      in_figures = counted != tokens and answer(counted, expression, options, context)

      answer
      |> with_counts(in_figures)
      |> or_refused(in_figures, {tokens, counted}, locale)
      |> report(tokens, locale)
    end
  end

  defp counted(tokens, expression, options) do
    if Tokenizer.counts_in_words?(expression, options) do
      Tokenizer.tokenize(expression, [{:spelled, :everywhere} | options])
    else
      {:ok, tokens}
    end
  end

  # `split €90 between two people` is €90 with its `two` a word, and €45 with it a
  # number. An answer that has read more of the line is the line's.
  # A number alone is a word of prose: `Two Rivers`.
  defp with_counts(answer, {:ok, _value, {:number, _number}}) do
    answer
  end

  defp with_counts(_answer, {:ok, _value, _tree} = counted) do
    counted
  end

  # `every Monday for two hours` is refused where `for 2 hours` is.
  defp with_counts(
         {:ok, _value, {:repeat, _every, _which, _bounds}},
         {:error, _reason} = refusal
       ) do
    refusal
  end

  defp with_counts(answer, _no_answer) do
    answer
  end

  # `twelve o'clock tomorrow night` is at no time, and is refused as `12 o'clock` is: a number
  # that makes a day or an hour is no word of a remark, as it is in `dinner for four on Friday`.
  defp or_refused(
         {:ok, _value, _tree} = answer,
         {:error, _reason} = refusal,
         {tokens, counted},
         locale
       ) do
    if Enum.empty?(times(counted, locale) -- times(tokens, locale)) do
      answer
    else
      refusal
    end
  end

  defp or_refused(answer, _counted_answer, _readings, _locale) do
    answer
  end

  # The days and times of a line, and the hours after `at` and on both sides of `to`.
  defp times(tokens, locale) do
    alone =
      for %Token{kind: :temporal, value: value} <- tokens do
        value
      end

    beside =
      tokens
      |> Enum.chunk_every(2, 1, :discard)
      |> Enum.flat_map(&hour(&1, locale))

    spans =
      tokens
      |> Enum.chunk_every(3, 1, :discard)
      |> Enum.flat_map(&span/1)

    alone ++ beside ++ spans
  end

  # `eleven to one`, and not the two of `45 € en deux`
  defp span([%Token{kind: from}, %Token{value: :to}, %Token{kind: to}] = said)
       when from in [:number, :temporal] and to in [:number, :temporal] do
    for %Token{kind: :number, value: hour} <- said do
      hour
    end
  end

  defp span(_tokens) do
    []
  end

  defp hour([%Token{source: source}, %Token{kind: :number, value: hour}], locale) do
    if [String.downcase(source)] in Lexicon.at(locale) do
      [hour]
    else
      []
    end
  end

  defp hour(_tokens, _locale) do
    []
  end

  defp answer(tokens, expression, options, context) do
    {:ok, valued} = valued(tokens, expression, context.variables, options)

    by_name = read(tokens, context)

    answer =
      by_name
      |> by_value(valued != tokens and read(valued, context), valued)
      |> with_dates(expression, options, context)

    with_lengths(answer, answer == by_name, expression, options, context)
  end

  # `Monday to Friday until launch`, whose words are read before a name has its day.
  defp with_dates({:error, _reason} = refusal, expression, options, context) do
    written = NamedValues.with_dates(expression, context.variables)

    if written == expression do
      refusal
    else
      {:ok, tokens} = valued([], written, context.variables, options)
      or_date(read(tokens, context), refusal)
    end
  end

  defp with_dates(answer, _expression, _options, _context) do
    answer
  end

  defp or_date({:ok, _value, _tree} = answer, _refusal) do
    answer
  end

  defp or_date(_still_refused, refusal) do
    refusal
  end

  # `every Monday at 9am for shift` and `in shift`, where `shift` is 8 hours. A line whose
  # length cannot be read is refused where it is a repeat, and else has the name for a
  # remark.
  defp with_lengths(answer, by_name?, expression, options, context) do
    written = NamedValues.with_lengths(expression, context.variables, options)

    if written == expression do
      answer
    else
      {:ok, tokens} = valued([], written, context.variables, options)
      or_length(answer, read(tokens, context), {by_name?, context.variables})
    end
  end

  defp or_length({:ok, value, _tree} = answer, {:ok, value, _by_length}, _named) do
    answer
  end

  # `finish - start - lunch`, whose two times are written as times beside the length.
  defp or_length({:ok, _value, tree} = answer, {:ok, _length, _tree} = by_length, {_, variables})
       when elem(tree, 0) != :repeat do
    if between_names?(tree, variables) do
      answer
    else
      by_length
    end
  end

  # `9h` is a length and a time in French, and `start tous les lundis` has a time.
  defp or_length(
         {:ok, _value, {:repeat, every, which, bounds}} = answer,
         {:ok, _by_length, {:repeat, every, which, fewer}} = by_length,
         {false, _variables}
       ) do
    if stated(bounds) > stated(fewer) do
      answer
    else
      by_length
    end
  end

  defp or_length(_answer, {:ok, _value, _tree} = by_length, _named) do
    by_length
  end

  defp or_length({:ok, _value, {:repeat, _every, _which, _bounds}}, refusal, {true, _variables}) do
    refusal
  end

  defp or_length(answer, _refusal, _named) do
    answer
  end

  # `avant start et après 17h` has two spans under one name.
  defp stated(bounds) do
    bounds
    |> Enum.flat_map(fn {_name, said} -> List.wrap(said) end)
    |> length()
  end

  defp valued(tokens, _expression, variables, _options) when map_size(variables) == 0 do
    {:ok, tokens}
  end

  defp valued(tokens, expression, variables, options) do
    expression
    |> NamedValues.with_times(tokens, variables, Keyword.fetch!(options, :locale))
    |> Tokenizer.tokenize([{:values, NamedValues.tokens(variables)} | options])
  end

  defp read(tokens, context) do
    tokens
    |> compute_or_retry(context)
    |> or_noted(tokens, context)
  end

  # `2 hours at home` with `home = 5` is not two hours, which `2 hours at 5` is. A name for
  # a time is one after `at`.
  defp by_value({:error, {:unsupported_operation, :at, _of, rate}} = refusal, _by_value, _valued)
       when rate not in [:temporal, "hour"] do
    refusal
  end

  # What a line says with its names is what it says with their values. Where the
  # two are the same the tree has the names.
  defp by_value(answer, false, _valued) do
    answer
  end

  defp by_value({:ok, value, tree} = answer, {:ok, value, _valued_tree} = by_value, _valued) do
    if there?(tree) do
      by_value
    else
      answer
    end
  end

  defp by_value({:ok, _value, tree} = answer, {:ok, _by_value, _tree} = by_value, _valued) do
    if between_names?(tree) do
      answer
    else
      by_value
    end
  end

  defp by_value(_refusal, {:ok, _value, _tree} = by_value, _valued) do
    by_value
  end

  # `3 m` multiplies with `m = 5`, and `3 5` is nothing.
  defp by_value({:ok, _value, _tree} = answer, refusal, valued) do
    if Enum.any?(Enum.flat_map(valued, &parts/1), &named_number?/1) do
      answer
    else
      refusal
    end
  end

  defp by_value(refusal, _by_value, _valued) do
    refusal
  end

  # `start in Berlin` puts the time there or takes it there, which only its value says.
  defp there?({:in_zone, {kind, _name}, _place}) when kind in [:variable, :line] do
    true
  end

  defp there?({kind, left, right}) when kind in @operations do
    there?(left) or there?(right)
  end

  defp there?(_expression) do
    false
  end

  # `finish - start` with names for 8 PM and 6 PM is two hours, and the values say it only
  # where their times are the nearer way around.
  defp between_names?(tree) do
    tree
    |> Tree.nodes()
    |> Enum.any?(&between_two?/1)
  end

  # `lunch before Christmas`, whose name is a length, is a day and not between two.
  defp between_names?(tree, variables) do
    tree
    |> Tree.nodes()
    |> Enum.any?(&(between_two?(&1) and not length?(&1, variables)))
  end

  defp length?({:sub, _finish, {:variable, start}}, variables) do
    match?(%Localize.Unit{}, Map.get(variables, start))
  end

  defp length?(_node, _variables) do
    false
  end

  defp between_two?({:sub, finish, {:variable, _start}}) do
    match?({:variable, _name}, finish) or Fields.whole?(finish)
  end

  # And not `Monday before launch`, which is told apart as `10 days before launch` is.
  defp between_two?({:sub, {:variable, _finish}, start}) do
    match?({:time, _hour, _minute, _second}, start)
  end

  defp between_two?(_node) do
    false
  end

  # `2k` is one token until the parser knows that the sheet has a `k`.
  defp parts(%Token{alternatives: alternatives} = token) do
    Keyword.get(alternatives, :apart, [token])
  end

  # A number whose place has a word in it.
  defp named_number?(%Token{kind: :number, source: source}) when is_binary(source) do
    Regex.match?(~r/^\p{L}/u, source)
  end

  defp named_number?(_token) do
    false
  end

  # `Monday 3 hours` is refused for the 3, and is read again with its day a
  # remark.
  defp compute_or_retry(tokens, context) do
    case compute(tokens, context) do
      {:error, reason} when reason == :not_a_day or elem(reason, 0) == :unexpected ->
        without_days(tokens, context, reason)

      {:error, reason} when elem(reason, 0) in @disagreements ->
        retry(tokens, context, reason)

      result ->
        result
    end
  end

  # The 13 of `tous les lundis vendredi dernier 13` is no amount beside a remark.
  defp without_days(tokens, context, reason) do
    if reason == :not_a_day and Unread.beside_a_day?(tokens, context.locale) do
      {:error, reason}
    else
      again(Token.demote_days(tokens), tokens, context, reason)
    end
  end

  # `dinner €45 at 8pm`
  defp or_noted({:error, reason} = refusal, tokens, context) do
    case Notes.aside(tokens, reason, Map.keys(Map.fetch!(context, :variables))) do
      {:ok, noted} ->
        noted
        |> compute(context)
        |> with_its_ending(tokens, context, reason)
        |> or_refusal(refusal)

      :error ->
        refusal
    end
  end

  defp or_noted(answer, _tokens, _context) do
    answer
  end

  defp or_refusal({:ok, _value, _tree} = answer, _refusal) do
    answer
  end

  defp or_refusal(_no_answer, refusal) do
    refusal
  end

  # A refused line is the only signal there is about which phrasings people
  # expect to work, so it is reported — as a shape, never as text. See
  # `Reckon.Telemetry`, which is where the promise not to record anyone's
  # sheet is actually kept.
  defp report({:error, reason}, tokens, locale) do
    Telemetry.refused(reason, tokens, locale)

    {:error, reason}
  end

  defp report(result, _tokens, _locale) do
    result
  end

  defp retry(tokens, context, reason) do
    demoted =
      tokens
      |> Token.demote_days()
      |> Enum.map(&Token.demote/1)

    again(demoted, tokens, context, reason)
  end

  defp again(demoted, tokens, context, reason) do
    if demoted == tokens do
      {:error, reason}
    else
      case compute(demoted, context) do
        # A repeat without a day that it was refused for is another repeat.
        {:ok, _value, {:repeat, _every, _which, _bounds}} ->
          {:error, reason}

        # `erster Montag im circa 1955` is no year either.
        {:ok, _value, {kind, _year}} when reason == :not_a_day and kind in @years ->
          {:error, reason}

        {:ok, value, tree} ->
          value
          |> unless_of_the_sky(tree, reason)
          |> with_its_ending(tokens, context, reason)

        {:error, _second_reason} ->
          {:error, reason}
      end
    end
  end

  # `sunset in Berlin next week` without its week is the sunset of today.
  # `6pm Berlin in Tokyo on Monday` without its Monday is the clock of today, and `next Friday
  # in 2027` without its Friday is a year.
  defp unless_of_the_sky(value, tree, reason) do
    if of_the_sky?(tree) or of_the_clock?(tree) do
      {:error, reason}
    else
      {:ok, value, tree}
    end
  end

  # `next Friday 3 times` without its Friday is no three.
  defp with_its_ending({:ok, _value, tree} = answer, tokens, context, reason) do
    if is_nil(Endings.lost(tokens, tree, Map.fetch!(context, :locale))) do
      answer
    else
      {:error, reason}
    end
  end

  defp with_its_ending(refused, _tokens, _context, _reason) do
    refused
  end

  defp of_the_clock?({:number, year}) do
    is_integer(year) and year in 1901..2199
  end

  defp of_the_clock?({:convert, _time, {:zone, _place}}) do
    true
  end

  defp of_the_clock?(tree) do
    is_tuple(tree) and elem(tree, 0) in [:time, :in_zone]
  end

  defp of_the_sky?({:sky, _event, _day, _zone}) do
    true
  end

  defp of_the_sky?({:together, _one, _another}) do
    true
  end

  defp of_the_sky?({kind, _unit, moment}) when kind in [:until, :since] do
    of_the_sky?(moment)
  end

  defp of_the_sky?({kind, one, other}) when kind in @operations do
    of_the_sky?(one) or of_the_sky?(other)
  end

  defp of_the_sky?(_node) do
    false
  end

  defp compute(tokens, context) do
    locale = Map.fetch!(context, :locale)
    variables = Map.fetch!(context, :variables)
    answers = Map.fetch!(context, :answers)

    clock = Map.get(context, :clock, [])

    options =
      [
        variables: Map.keys(variables),
        locale: locale,
        zone: Map.get(context, :zone)
      ] ++ clock

    with {:ok, tree} <- Parser.parse(tokens, options),
         {:ok, value} <-
           Evaluator.eval(
             Evaluation.whole(tree),
             with_answers(variables, tree, answers),
             [{:locale, locale} | clock]
           ) do
      {:ok, value, tree}
    end
  end

  # The names of the sheet, and the answers of the lines that the tree refers to.
  defp with_answers(variables, tree, answers) do
    for {:line, line} <- Tree.nodes(tree),
        {:ok, value} <- [Map.fetch(answers, line - 1)],
        into: variables do
      {{:line, line}, value}
    end
  end

  defp format(value, locale, prefer_local) do
    case Value.format(value, locale: locale, prefer_local: prefer_local) do
      {:ok, formatted} -> formatted
      {:error, _reason} -> nil
    end
  end

  @doc false
  # A value as a line has it for its answer.
  @spec answer_of(Evaluator.value(), Tree.t(), map()) :: {:ok, String.t()} | {:error, term()}
  def answer_of(value, tree, %{locale: locale} = context) do
    Value.format(value, locale: locale, prefer_local: prefer_local(context, tree))
  end

  # The always-in-my-units setting yields to a line that named its own unit.
  # `3 meters to feet` asked for feet, and answering in metres because the
  # reader is Australian would override the question with a preference — which
  # is the opposite of what the setting is for.
  #
  # What is done to something converted leaves it in that unit, so
  # `10 inches in cm + 3 cm` asked for centimetres too. A conversion on the
  # right of an operator says nothing about the answer.
  defp prefer_local(context, tree) do
    Map.get(context, :prefer_local, false) and not unit_named?(tree)
  end

  defp unit_named?({:convert, _expression, _target}) do
    true
  end

  defp unit_named?({kind, left, _right}) when kind in @operations do
    unit_named?(left)
  end

  defp unit_named?(_tree) do
    false
  end

  defp put_dependencies(line, nil, _variables, _context) do
    %{line | depends_on: MapSet.new()}
  end

  defp put_dependencies(line, tree, variables, context) do
    declared_at = Map.fetch!(context, :declared_at)
    named = named(line, variables, declared_at)

    dependencies =
      tree
      |> Tree.nodes()
      |> Enum.reduce(MapSet.new(), fn
        {:line, line_number}, accumulated ->
          MapSet.put(accumulated, line_number - 1)

        {:variable, name}, accumulated ->
          case Map.fetch(declared_at, name) do
            {:ok, index} -> MapSet.put(accumulated, index)
            :error -> accumulated
          end

        _another, accumulated ->
          accumulated
      end)

    %{line | depends_on: MapSet.union(dependencies, named)}
  end

  # A line that was read by the values of its names has the names in its tree.
  defp named_tree(tree, line, context) do
    context
    |> Map.fetch!(:variables)
    |> NamedValues.nodes()
    |> Enum.filter(fn {name, _node} -> NamedValues.mentions?(line.expression, name) end)
    |> Enum.reduce(tree, fn {name, node}, tree ->
      Tree.put_name(tree, name, node)
    end)
  end

  # The lines of the names in this one that its tree has as their values.
  defp named(%__MODULE__{expression: expression}, variables, declared_at) do
    for name <- Map.keys(NamedValues.nodes(variables)),
        NamedValues.mentions?(expression, name),
        {:ok, index} <- [Map.fetch(declared_at, name)],
        into: MapSet.new() do
      index
    end
  end

  # Every tag on the line, lowercased so `#Ann` and `#ann` are one tag, and the
  # line with them taken out. Order is kept and duplicates are not, because a
  # tag written twice is still one tag.
  defp extract_tags(body) do
    tags =
      @tag
      |> Regex.scan(" " <> body)
      |> Enum.map(fn [_whole, name] -> String.downcase(name) end)
      |> Enum.uniq()

    {tags,
     (" " <> body)
     |> String.replace(@tag, "")
     |> String.trim()}
  end

  # `nil` rather than `:error`, for the same reason as the aggregate below it:
  # the `cond` binds the kind and tests it in one clause.
  defp trip_kind(body, locale) do
    case Trip.classify(body, locale) do
      {:ok, kind} -> kind
      :error -> nil
    end
  end

  # `nil` rather than `:error`, so the classifying `cond` can bind the function
  # and test it in one clause, the way it does with a regex's captures.
  defp aggregate_function(body, locale) do
    case Lexicon.aggregate(body, locale) do
      {:ok, function} -> function
      :error -> nil
    end
  end

  defp normalize_name(name) do
    name
    |> String.split()
    |> Enum.join(" ")
  end
end
