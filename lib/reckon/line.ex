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
  alias Reckon.Tree.{Evaluation, Lowering}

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
      {:ok, value, ast} ->
        %{
          line
          | value: value,
            formatted: format(value, locale, prefer_local(context, ast)),
            error: nil,
            tree: tree(ast, line, context)
        }
        |> put_dependencies(ast, variables, context)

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
    options = [locale: locale, variables: Map.keys(variables), reference_date: today(context)]

    with {:ok, tokens} <- Tokenizer.tokenize(expression, options),
         {:ok, counted} <- counted(tokens, expression, options) do
      answer = answer(tokens, expression, options, context)

      answer
      |> with_counts(counted != tokens and answer(counted, expression, options, context))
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

  defp with_counts(_answer, {:ok, _value, _ast} = counted) do
    counted
  end

  defp with_counts(answer, _no_answer) do
    answer
  end

  defp answer(tokens, expression, options, context) do
    {:ok, valued} = valued(tokens, expression, context.variables, options)

    by_name = read(tokens, context)
    answer = by_value(by_name, valued != tokens and read(valued, context), valued)

    with_lengths(answer, answer == by_name, expression, options, context)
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
      or_length(answer, read(tokens, context), by_name?)
    end
  end

  defp or_length({:ok, value, _ast} = answer, {:ok, value, _by_length}, _by_name?) do
    answer
  end

  defp or_length(_answer, {:ok, _value, _ast} = by_length, _by_name?) do
    by_length
  end

  defp or_length({:ok, _value, {:recurrence, _rule, _from, _stated}}, refusal, true) do
    refusal
  end

  defp or_length(answer, _refusal, _by_name?) do
    answer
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

  defp by_value({:ok, value, ast} = answer, {:ok, value, _valued_ast} = by_value, _valued) do
    if there?(ast) do
      by_value
    else
      answer
    end
  end

  defp by_value({:ok, _value, ast} = answer, {:ok, _by_value, _ast} = by_value, _valued) do
    if between_names?(ast) do
      answer
    else
      by_value
    end
  end

  defp by_value(_refusal, {:ok, _value, _ast} = by_value, _valued) do
    by_value
  end

  # `3 m` multiplies with `m = 5`, and `3 5` is nothing.
  defp by_value({:ok, _value, _ast} = answer, refusal, valued) do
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
  defp there?({:binary, :there, _name, _place}) do
    true
  end

  defp there?({:binary, _operator, left, right}) do
    there?(left) or there?(right)
  end

  defp there?({:convert, expression, _target}) do
    there?(expression)
  end

  defp there?(_expression) do
    false
  end

  # `finish - start` with names for 8 PM and 6 PM is two hours, where `8pm - 6pm` runs to
  # the next day.
  defp between_names?({:binary, :sub, {kind, _finish}, {:variable, _start}})
       when kind in [:variable, :temporal] do
    true
  end

  defp between_names?({:binary, _operator, left, right}) do
    between_names?(left) or between_names?(right)
  end

  defp between_names?({:convert, expression, _target}) do
    between_names?(expression)
  end

  defp between_names?(_expression) do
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
      {:ok, noted} -> or_refusal(compute(noted, context), refusal)
      :error -> refusal
    end
  end

  defp or_noted(answer, _tokens, _context) do
    answer
  end

  defp or_refusal({:ok, _value, _ast} = answer, _refusal) do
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
        {:ok, _value, {:recurrence, _rule, _from, _stated}} -> {:error, reason}
        # `erster Montag im circa 1955` is no year either.
        {:ok, _value, {:uncertain, _units}} when reason == :not_a_day -> {:error, reason}
        {:ok, value, ast} -> unless_of_the_sky(value, ast, reason)
        {:error, _second_reason} -> {:error, reason}
      end
    end
  end

  # `sunset in Berlin next week` without its week is the sunset of today.
  defp unless_of_the_sky(value, ast, reason) do
    if of_the_sky?(ast) do
      {:error, reason}
    else
      {:ok, value, ast}
    end
  end

  defp of_the_sky?({kind, _one, _other}) when kind in [:sky, :together] do
    true
  end

  defp of_the_sky?({:convert, node, _target}) do
    of_the_sky?(node)
  end

  defp of_the_sky?({:binary, _way, one, other}) do
    of_the_sky?(one) or of_the_sky?(other)
  end

  defp of_the_sky?({:countdown, :between, %{from: from, to: to}}) do
    of_the_sky?(from) or of_the_sky?(to)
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

    with {:ok, ast} <- Parser.parse(tokens, options),
         {:ok, resolved} <- resolve_line_references(from_tree(ast, context), answers),
         {:ok, value} <- Evaluator.eval(resolved, variables, [{:locale, locale} | clock]) do
      {:ok, value, ast}
    end
  end

  # What is worked out is the tree of the line and nothing that the tree leaves out, so
  # that the answer is the one `Reckon.evaluate/2` gives. A line that has no tree has no
  # answer, and what was read of it says why. Nor has a tree the reader's clock, which the
  # value of `start = now + 2 hours` is on: that line has the name in its tree.
  defp from_tree(ast, context) do
    today = today(context)
    tree = Tree.from_ast(ast, today)

    if Tree.valid?(tree) and not of_now?(ast) do
      tree
      |> Evaluation.whole()
      |> Lowering.to_ast(%{locale: Map.fetch!(context, :locale), today: today})
    else
      ast
    end
  end

  defp of_now?(%{of_now: true}) do
    true
  end

  defp of_now?(node) when is_tuple(node) do
    node
    |> Tuple.to_list()
    |> Enum.any?(&of_now?/1)
  end

  defp of_now?(%{} = slots) when not is_struct(slots) do
    slots
    |> Map.values()
    |> Enum.any?(&of_now?/1)
  end

  defp of_now?(_leaf) do
    false
  end

  defp format(value, locale, prefer_local) do
    case Value.format(value, locale: locale, prefer_local: prefer_local) do
      {:ok, formatted} -> formatted
      {:error, _reason} -> nil
    end
  end

  @doc false
  # A value as a line has it for its answer.
  @spec answer_of(Evaluator.value(), Parser.ast(), map()) :: {:ok, String.t()} | {:error, term()}
  def answer_of(value, ast, %{locale: locale} = context) do
    Value.format(value, locale: locale, prefer_local: prefer_local(context, ast))
  end

  # The always-in-my-units setting yields to a line that named its own unit.
  # `3 meters to feet` asked for feet, and answering in metres because the
  # reader is Australian would override the question with a preference — which
  # is the opposite of what the setting is for.
  #
  # What is done to something converted leaves it in that unit, so
  # `10 inches in cm + 3 cm` asked for centimetres too. A conversion on the
  # right of an operator says nothing about the answer.
  defp prefer_local(context, ast) do
    Map.get(context, :prefer_local, false) and not unit_named?(ast)
  end

  defp unit_named?({:convert, _expression, _target}) do
    true
  end

  defp unit_named?({:binary, _operator, left, _right}) do
    unit_named?(left)
  end

  defp unit_named?(_ast) do
    false
  end

  # A line reference is resolved against answers already computed. References
  # only ever point upward, so by the time this runs the answer either exists
  # or the reference is dangling.
  defp resolve_line_references({:line_ref, line_number}, answers) do
    case Map.fetch(answers, line_number - 1) do
      {:ok, value} -> {:ok, {:number, value}}
      :error -> {:error, {:dangling_line_reference, line_number}}
    end
  end

  defp resolve_line_references({:binary, operator, left, right}, answers) do
    with {:ok, left} <- resolve_line_references(left, answers),
         {:ok, right} <- resolve_line_references(right, answers) do
      {:ok, {:binary, operator, left, right}}
    end
  end

  # `10% of @3`, `VAT on @5`. A phrase holds two expressions like any binary
  # node, and was the one shape this walk did not descend into — so a line
  # reference inside one survived unresolved and the evaluator refused it.
  defp resolve_line_references({:phrase, preposition, left, right}, answers) do
    with {:ok, left} <- resolve_line_references(left, answers),
         {:ok, right} <- resolve_line_references(right, answers) do
      {:ok, {:phrase, preposition, left, right}}
    end
  end

  defp resolve_line_references({:convert, expression, target}, answers) do
    with {:ok, expression} <- resolve_line_references(expression, answers),
         {:ok, target} <- resolve_line_references(target, answers) do
      {:ok, {:convert, expression, target}}
    end
  end

  defp resolve_line_references({:neg, expression}, answers) do
    with {:ok, expression} <- resolve_line_references(expression, answers) do
      {:ok, {:neg, expression}}
    end
  end

  defp resolve_line_references({:factorial, expression}, answers) do
    with {:ok, expression} <- resolve_line_references(expression, answers) do
      {:ok, {:factorial, expression}}
    end
  end

  defp resolve_line_references(node, _answers) do
    {:ok, node}
  end

  # The graph records which *lines* a line depends on, whether the dependency
  # was written as `@3` or as a variable that line 3 declared. Both are edges;
  # the difference is only in how the user wrote it.
  defp put_dependencies(line, nil, _variables, _context) do
    %{line | depends_on: MapSet.new()}
  end

  defp put_dependencies(line, ast, variables, context) do
    declared_at = Map.fetch!(context, :declared_at)
    named = named(line, variables, declared_at)

    dependencies =
      ast
      |> references()
      |> Enum.reduce(MapSet.new(), fn
        {:line_ref, line_number}, accumulated ->
          MapSet.put(accumulated, line_number - 1)

        {:variable, name}, accumulated ->
          case Map.fetch(declared_at, name) do
            {:ok, index} -> MapSet.put(accumulated, index)
            :error -> accumulated
          end
      end)

    %{line | depends_on: MapSet.union(dependencies, named)}
  end

  # A line that was read by the values of its names has the names in its tree.
  defp tree(ast, line, context) do
    today = today(context)

    context
    |> Map.fetch!(:variables)
    |> NamedValues.nodes()
    |> Enum.filter(fn {name, _node} -> NamedValues.mentions?(line.expression, name) end)
    |> Enum.reduce(Tree.from_ast(ast, today), fn {name, node}, tree ->
      Tree.put_name(tree, name, Tree.from_ast(node, today))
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

  defp references({:binary, _operator, left, right}) do
    references(left) ++ references(right)
  end

  defp references({:phrase, _preposition, left, right}) do
    references(left) ++ references(right)
  end

  defp references({:convert, expression, target}) do
    references(expression) ++ references(target)
  end

  defp references({:neg, expression}) do
    references(expression)
  end

  defp references({:factorial, expression}) do
    references(expression)
  end

  defp references({:line_ref, _line} = node) do
    [node]
  end

  defp references({:variable, _name} = node) do
    [node]
  end

  defp references(_node) do
    []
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
