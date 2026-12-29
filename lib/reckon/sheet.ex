defmodule Reckon.Sheet do
  @moduledoc """
  A sheet: an ordered list of lines, evaluated top to bottom, with a running
  total and a dependency graph.

  ## Why top to bottom is enough

  A name must be declared before it is used, and a line reference may only
  point upward. Together those two rules make a single forward pass correct —
  there is no fixed point to iterate to and no cycle to detect, which is a
  large simplification over a spreadsheet.

  ## The dependency graph

  Every line records the lines it depends on, whether the dependency was
  written as `@3` or as a variable that line 3 declared. Recalculation still
  re-runs the whole sheet, which takes some tens of milliseconds for ten lines
  and cannot leave an answer out of date. The graph exists for the things a full pass
  cannot give: knowing which answers actually changed so the editor can
  re-render only those, finding what a rename must rewrite, and telling the
  user what a line would break if they deleted it.

  ## Totals

  `total/2` adds up the expression lines. Declarations are excluded — a
  declaration names a value for later use, and counting `cost = 550` as an
  entry as well as every line that uses `cost` would double it.

  A line reading `sum`, `average`, `median`, `count`, `min` or `max` does the
  same over the entries above it, back to the previous such line or heading.
  A `total` also has in it the subtotals above it and what was added to them, so
  that the items, `subtotal`, `15% tip on subtotal` and `total` are one bill.
  Several of them may sit one under the other, and each reports on the block
  the run as a whole follows rather than on the line above it — `sum` then
  `average` answers for the same entries twice, which is the point of writing
  both.

  Five of the six answer together or not at all. An average is a sum shared
  out, and a median, a minimum and a maximum are orderings, so each needs what
  the sum needs: values of one kind, converted into one unit or one currency.
  What the sum will not add, the others will not average or order either.

  `count` is the exception, because counting asks nothing of the values but
  that they be there. A page of metres and kilograms has no total and no
  middle, and still plainly has two entries on it. It counts what the others
  use, so the sum shared out by the count is always the average.

  Three sheets have a total, and they are the three where one exists to be had:

  * every answer is a number, and they add.

  * every answer is a quantity of one category, so they convert into a common
    unit and add. The result takes the first answer's unit — the sheet's own
    way of writing this measure.

  * every answer is money, and `Money.sum/2` converts them into one currency.
    Where the sheet used several, the total is restated in the reader's own
    currency, since which of the sheet's currencies to report in would
    otherwise be settled by whichever line was typed first.

  Anything else is a page of unlike things, and a page of unlike things has no
  sum. A date or a set of dates is passed over rather than counted against the
  sheet — those were never candidates, so a date beside a shopping list does
  not stop the list having a total.

  Both this and the rule about declarations replaced a tolerant version of
  themselves, and tolerance was the wrong instinct in each. Adding what would
  add and skipping the rest produced a total in whatever unit the topmost line
  happened to use, having silently dropped most of the page — reorder the sheet
  and both the unit and the number changed. Counting a line that reuses another
  line's answer put that answer in twice, and had no repair that was not a
  guess: dropping the referenced line and dropping the line referencing it give
  different totals, both arguable. So the sheet gets neither.

  """

  alias Almanac.Text
  alias Reckon.{Aggregate, Evaluator, Lexicon, Line, Locales, Options, RunningTotal, Trip, Value}
  alias Reckon.Tree.Evaluation

  @options [:locale, :prefer_local, :zone, :reference_datetime]

  @exported_answer ~r/[ ]{3}\/\/ .*$/

  @type t :: %__MODULE__{
          locale: Locales.tag(),
          prefer_local: boolean(),
          zone: String.t() | nil,
          lines: [Line.t()]
        }

  defstruct locale: Locales.english(), prefer_local: false, zone: nil, lines: []

  @doc """
  Builds and evaluates a sheet from its source text.

  ### Arguments

  * `source` is the whole sheet as text, one line per line.

  * `options` is a keyword list of options.

  ### Options

  * `:locale` is the locale that governs how numbers and units are read and
    written. Defaults to `Localize.get_locale/0`, which also stands in for one that
    `Reckon.Locales.resolve/1` refuses, so ask that first. Changing it and rebuilding
    re-reads the sheet, which is the point: `1.234,5` is a different number in
    `:de` than in `:en`.

  * `:zone` is the reader's own IANA time zone. It is the clock `today` and
    `now` are read on, and where `sunrise` is asked about when the line names
    no place. Defaults to `nil`: the clock is then UTC, and a line that needs a
    place says so rather than being answered for one picked here.
    See `Reckon.Sky`.

  * `:prefer_local` is whether a quantity is answered in the units the reader's
    territory uses. Defaults to `false`.

  * `:reference_datetime` is the moment the sheet is read at. Defaults to
    `DateTime.utc_now/0`.

  An option that cannot be read is given its default.

  ### Returns

  * A `t:Reckon.Sheet.t/0` with every line evaluated. It has one blank line
    when `source` is not text.

  ### Example

      iex> sheet = Reckon.Sheet.new("2 + 2\\n3 meters to feet", locale: :en)
      iex> Enum.map(sheet.lines, & &1.formatted)
      ["4", "9.84252 feet"]

  """
  @spec new(String.t(), keyword()) :: t()
  def new(source, options \\ [])

  def new(source, options) when is_binary(source) do
    options = Options.take(options, @options)

    # A pasted line may carry bytes that are not valid UTF-8, and everything
    # below reads text with Unicode patterns, which raise on them rather than
    # failing. See `Almanac.Text`.
    source = Text.scrub(source)

    locale = Locales.from(options)

    prefer_local = Keyword.get(options, :prefer_local) == true
    zone = Keyword.get(options, :zone)

    source
    |> String.split("\n")
    |> Enum.with_index()
    |> Enum.map(fn {text, index} -> Line.classify(index, text, locale) end)
    |> then(&%__MODULE__{locale: locale, prefer_local: prefer_local, zone: zone, lines: &1})
    |> evaluate(Keyword.take(options, [:reference_datetime]))
  end

  def new(_not_text, options) do
    new("", options)
  end

  @doc """
  Re-evaluates a sheet.

  ### Arguments

  * `sheet` is the sheet to evaluate.

  * `options` is a keyword list of options.

  ### Options

  * `:reference_datetime` is the moment the sheet is read at. Defaults to
    `DateTime.utc_now/0`.

  ### Returns

  * The sheet with every line's value, formatted answer, error and
    dependencies brought up to date.

  ### Example

      iex> sheet = Reckon.Sheet.new("today", locale: :en)
      iex> sheet = Reckon.Sheet.evaluate(sheet, reference_datetime: ~U[2026-06-01 12:00:00Z])
      iex> hd(sheet.lines).formatted
      "June 1, 2026"

  """
  @spec evaluate(t(), keyword()) :: t()
  def evaluate(%__MODULE__{} = sheet, options \\ []) do
    initial = %{
      variables: %{},
      answers: %{},
      declared_at: %{},
      locale: sheet.locale,
      prefer_local: sheet.prefer_local,
      zone: sheet.zone,
      clock: clock(sheet.zone, options),
      # The whole classified document, so the line that opens a trip can read
      # the stops written below it. It reads their *text*, never their answers,
      # which is what keeps a single forward pass enough — see
      # `Reckon.Trip`.
      document: sheet.lines,
      trip: %{},
      lines: []
    }

    state = Enum.reduce(sheet.lines, initial, &evaluate_line/2)

    %{sheet | lines: Enum.reverse(state.lines)}
  end

  # What time it is for the reader, asked once so that every line of the sheet
  # agrees. `today` is a different day either side of the dateline, and the
  # server's own is right for nobody in particular: until this existed a reader
  # in Sydney was told yesterday's date until eleven in the morning.
  @doc false
  # The answer to a tree, on the clock and in the language that a sheet is read in.
  @spec tree_answer(term(), keyword()) :: {:ok, String.t()} | {:error, term()}
  def tree_answer(tree, options) do
    options = Options.take(options, @options)
    locale = Locales.from(options)
    clock = clock(Keyword.get(options, :zone), options)

    with {:ok, value, tree} <- Evaluation.value(tree, locale, clock) do
      Line.answer_of(value, tree, %{
        locale: locale,
        prefer_local: Keyword.get(options, :prefer_local) == true
      })
    end
  end

  defp clock(zone, options) do
    options
    |> Options.take([:reference_datetime])
    |> Keyword.get(:reference_datetime)
    |> moment()
    |> on_clock_of(zone)
    |> then(&[reference_datetime: &1, reference_date: DateTime.to_date(&1)])
  end

  defp moment(%DateTime{} = moment) do
    moment
  end

  defp moment(_unstated) do
    DateTime.utc_now()
  end

  # The zone may come from a browser, so one nobody has heard of is possible. The
  # moment is still the moment, and is read on the clock it arrived with.
  defp on_clock_of(moment, zone) when is_binary(zone) do
    case DateTime.shift_zone(moment, zone) do
      {:ok, shifted} -> shifted
      {:error, _reason} -> moment
    end
  end

  defp on_clock_of(moment, _no_zone) do
    moment
  end

  defp evaluate_line(%Line{kind: :aggregate} = line, state) do
    covered = reported(line, state)
    value = aggregate_of(line.aggregate, covered, state.locale, Aggregate.latest_rates())

    # An aggregate depends on every line it reaches back over, so editing any
    # of them marks the aggregate for re-render. Without this the graph would
    # say it depends on nothing, and an editor trusting it would leave a stale
    # answer on screen.
    line = %{
      line
      | value: value,
        formatted: value && format(value, state.locale, state.prefer_local),
        depends_on: MapSet.new(Enum.map(covered, & &1.index))
    }

    %{state | lines: [line | state.lines], answers: put_answer(state.answers, line)}
  end

  # The line that opens a trip plans the whole of it at once, and the stops
  # below simply read the answer that was worked out for them. Planning each
  # stop where it stands would mean re-walking the itinerary once per line.
  defp evaluate_line(%Line{kind: :trip} = line, state) do
    case Trip.plan(state.document, line.index, [locale: state.locale] ++ state.clock) do
      {:ok, summary, answers} ->
        line = %{line | value: summary, formatted: summary, depends_on: covers(answers)}

        %{state | lines: [line | state.lines], trip: Map.merge(state.trip, answers)}

      {:error, reason} ->
        length_of_trip(line, state) ||
          %{state | lines: [%{line | value: nil, formatted: nil, error: reason} | state.lines]}
    end
  end

  # `3 days at wage` has the words of a stop. With no trip above it and a `wage`
  # on the sheet, it is a sum.
  defp evaluate_line(%Line{kind: :trip_stop} = line, state)
       when not is_map_key(state.trip, line.index) do
    if at_a_name?(Trip.stop(line, state.locale), state.variables) do
      evaluate_expression(%{line | kind: :expression}, state)
    else
      planned(line, state, {:error, :no_trip})
    end
  end

  defp evaluate_line(%Line{kind: kind} = line, state)
       when kind in [:trip_stop, :trip_end] do
    planned(line, state, {:error, :no_trip})
  end

  defp evaluate_line(%Line{} = line, state) do
    # A stop written the label way — `Tokyo: 3 nights` — is an ordinary line
    # everywhere except inside a trip, so it is only claimed when the trip
    # above it planned an answer for this line.
    case Map.fetch(state.trip, line.index) do
      {:ok, _dates} -> planned(line, state, nil)
      :error -> evaluate_expression(line, state)
    end
  end

  # `trip of 3 hours to Tokyo` opens no trip and is how long it takes.
  defp length_of_trip(line, state) do
    %{lines: [answered | _]} = answer = evaluate_expression(%{line | kind: :expression}, state)

    if match?(%Localize.Unit{name: name} when name in ["hour", "minute"], answered.value) do
      answer
    end
  end

  defp at_a_name?({:ok, _nights, place}, variables) do
    Enum.any?(variables, fn {name, _value} ->
      place == name or String.starts_with?(place, name <> " ")
    end)
  end

  defp at_a_name?(:error, _variables) do
    false
  end

  defp evaluate_expression(%Line{} = line, state) do
    line = evaluate_with_total(line, state)

    state
    |> Map.update!(:lines, &[line | &1])
    |> Map.update!(:answers, &put_answer(&1, line))
    |> bind_variable(line)
  end

  # `10% of total`, where the total is what the word alone on a line would be.
  defp evaluate_with_total(line, state) do
    case running_total(line, state) do
      {word, total, covered} ->
        line = Line.evaluate(line, put_in(state.variables[word], total))

        %{line | depends_on: MapSet.union(line.depends_on, covers(covered))}

      {:none, word} ->
        without_total(line, word, state)

      :error ->
        Line.evaluate(line, state)
    end
  end

  # `total / 2` with nothing above to add up has no answer, and `€50 of total
  # budget` has the word in it and no sum.
  defp without_total(line, word, state) do
    wanted = Line.evaluate(line, put_in(state.variables[word], 1))

    if named?(wanted.tree, word) do
      %{line | value: nil, formatted: nil, error: :no_total}
    else
      Line.evaluate(line, state)
    end
  end

  defp named?({:variable, name}, word) do
    name == word
  end

  defp named?(tree, word) when is_tuple(tree) do
    tree
    |> Tuple.to_list()
    |> named?(word)
  end

  defp named?([first | rest], word) do
    named?(first, word) or named?(rest, word)
  end

  defp named?(_tree, _word) do
    false
  end

  defp running_total(line, state) do
    with {:ok, word} <-
           RunningTotal.word(line.expression || "", state.locale, Map.keys(state.variables)) do
      covered =
        word
        |> totalled(line.tags, state)
        |> apart(state.locale)

      total = aggregate_of(:sum, covered, state.locale, Aggregate.latest_rates())

      if is_nil(total) do
        {:none, word}
      else
        {word, total, Map.new(covered, &{&1.index, &1})}
      end
    end
  end

  # `10% of total` is worked out from the lines above it, and is no part of the
  # total that `total / 2` divides below. A tip on the subtotal is.
  defp apart(covered, locale) do
    indexes =
      covered
      |> Enum.filter(&(&1.kind == :expression))
      |> MapSet.new(& &1.index)

    Enum.filter(
      covered,
      &(MapSet.disjoint?(&1.depends_on, indexes) or on_subtotal?(&1, locale))
    )
  end

  # The lines of the last total that was written, or all of them so far. A
  # subtotal is no total, and a total no subtotal.
  defp totalled(word, [], %{lines: lines, locale: locale} = state) do
    subtotal? = Lexicon.subtotal?(word, locale)

    written =
      lines
      |> Enum.take_while(&(&1.kind != :heading))
      |> Enum.drop_while(&(&1.aggregate != :sum or subtotal_line?(&1, locale) != subtotal?))

    case written do
      [total | above] -> reported(total, %{state | lines: above})
      [] when subtotal? -> covered_by(lines, [])
      [] -> with_subtotals(lines, locale)
    end
  end

  defp totalled(_word, tags, %{lines: lines}) do
    covered_by(lines, tags)
  end

  # What a line that summarises reports on. A total has the subtotals above it in
  # it, and what was added to them: the items, a subtotal and a tip on that are
  # one bill.
  defp reported(%Line{aggregate: :sum, tags: []} = line, %{lines: lines, locale: locale}) do
    if subtotal_line?(line, locale) do
      covered_by(lines, [])
    else
      with_subtotals(lines, locale)
    end
  end

  defp reported(%Line{tags: tags}, %{lines: lines}) do
    covered_by(lines, tags)
  end

  defp with_subtotals(lines, locale) do
    lines
    |> Enum.drop_while(
      &(&1.kind in [:aggregate, :blank, :comment] and not subtotal_line?(&1, locale))
    )
    |> Enum.take_while(&(&1.kind not in [:aggregate, :heading] or subtotal_line?(&1, locale)))
    |> Enum.reverse()
  end

  defp subtotal_line?(%Line{kind: :aggregate, expression: word}, locale) when is_binary(word) do
    Lexicon.subtotal?(word, locale)
  end

  defp subtotal_line?(_line, _locale) do
    false
  end

  # `15% tip on subtotal` and `VAT on subtotal` are amounts of their own, where
  # `subtotal * 2` has the subtotal in it again.
  defp on_subtotal?(%Line{tree: {:of, {:percent, _rate}, {:variable, name}}}, locale) do
    Lexicon.subtotal?(name, locale)
  end

  defp on_subtotal?(%Line{tree: {:on, {:tax, _name, _place}, {:variable, name}}}, locale) do
    Lexicon.subtotal?(name, locale)
  end

  defp on_subtotal?(_line, _locale) do
    false
  end

  # A stop's answer is the dates it occupies, worked out when the trip was
  # planned. Outside a trip there is nothing to work them out from, and the
  # line says so rather than going quietly blank.
  defp planned(line, state, fallback) do
    line =
      case Map.fetch(state.trip, line.index) do
        {:ok, dates} -> %{line | value: dates, formatted: dates}
        :error -> %{line | value: nil, formatted: nil, error: error_of(fallback)}
      end

    %{state | lines: [line | state.lines], answers: put_answer(state.answers, line)}
  end

  defp error_of({:error, reason}) do
    reason
  end

  defp error_of(nil) do
    nil
  end

  defp covers(answers) do
    answers
    |> Map.keys()
    |> MapSet.new()
  end

  # The block an aggregate reports on, given the lines above it in the order
  # they were accumulated — most recent first.
  #
  # The leading run of aggregates is skipped rather than treated as a boundary,
  # which is what lets `sum` / `average` / `median` stand one under the other
  # and all three answer for the same entries. Reading `average` as a block
  # bounded by the `sum` above it would give it nothing to average, and the
  # obvious way to write two functions would produce one answer and one blank.
  #
  # Blanks and comments go with them, so a run may be spaced out and explained.
  # Neither separates anything anywhere else in a sheet — only a heading or an
  # aggregate bounds a block — and making them boundaries here alone would be a
  # rule with one instance. A sheet that wrote a line of prose between its
  # subtotal and its average had the average report on nothing at all.
  defp covered_by(lines, []) do
    lines
    |> Enum.drop_while(&(&1.kind in [:aggregate, :blank, :comment]))
    |> Enum.take_while(&(&1.kind not in [:aggregate, :heading]))
    |> Enum.reverse()
  end

  # A tagged aggregate reports on its tag rather than on its neighbours, so it
  # reaches back over the whole section — past blanks, past plain lines, and
  # past other aggregates. `sum #ann` and `sum #bob` under one another must
  # each see every tagged line above them, and a block boundary between them
  # would leave the second reporting on what the first had already passed.
  #
  # A heading still stops it. A tag means one thing per section of a sheet:
  # `#food` under `# Rome` and `#food` under `# Paris` are two answers, which
  # is what makes a heading worth typing.
  #
  # Naming several tags narrows rather than widens — `sum #ann #food` is what
  # Ann spent on food, not everything either word touches. Widening has a
  # spelling already, which is to tag the lines with one word.
  defp covered_by(lines, tags) do
    lines
    |> Enum.take_while(&(&1.kind != :heading))
    |> Enum.filter(&tagged?(&1, tags))
    |> Enum.reverse()
  end

  defp tagged?(%Line{tags: carried}, tags) do
    Enum.all?(tags, &(&1 in carried))
  end

  defp put_answer(answers, %Line{value: nil}) do
    answers
  end

  defp put_answer(answers, %Line{index: index, value: value}) do
    Map.put(answers, index, value)
  end

  # A declaration binds its name for the lines below, and re-declaring shadows
  # the earlier value from that point on.
  defp bind_variable(state, %Line{kind: :declaration, name: name, value: value, index: index})
       when not is_nil(name) and not is_nil(value) do
    state
    |> Map.update!(:variables, &Map.put(&1, name, value))
    |> Map.update!(:declared_at, &Map.put(&1, name, index))
  end

  defp bind_variable(state, _line) do
    state
  end

  @doc """
  Returns the total of the sheet's expression lines.

  ### Arguments

  * `sheet` is an evaluated sheet.

  * `rates` are the exchange rates used to total a sheet written in more than one
    currency, in the form `Money.sum/2` takes. Defaults to the latest retrieved
    rates.

  ### Returns

  * The total as a value.

  * `nil` when the sheet has no total: nothing in it can be added up, its
    answers are of kinds that will not combine, or one line's answer is already
    inside another's and counting both would double it.

  ### Examples

      iex> sheet = Reckon.Sheet.new("19\\n22\\n# a heading\\n1")
      iex> Reckon.Sheet.total(sheet)
      42

      iex> sheet = Reckon.Sheet.new("100 EUR\\n11 USD", locale: "en-AU")
      iex> rates = %{EUR: Decimal.new(1), USD: Decimal.new("1.1"), AUD: Decimal.new("1.7")}
      iex> Money.equal?(Reckon.Sheet.total(sheet, rates), Money.new(:AUD, 187))
      true

  """
  @spec total(t(), Money.ExchangeRates.t() | {:ok, Money.ExchangeRates.t()} | {:error, term()}) ::
          Evaluator.value() | nil
  def total(sheet, rates \\ Aggregate.latest_rates())

  def total(%__MODULE__{lines: lines, locale: locale}, rates) do
    aggregate_of(:sum, lines, locale, rates)
  end

  @doc """
  Returns the lines that depend on the given line, directly or transitively.

  ### Arguments

  * `sheet` is an evaluated sheet.

  * `index` is the zero-based index of the line to trace from.

  ### Returns

  * A sorted list of line indexes. The line itself is not included.

  ### Example

      iex> sheet = Reckon.Sheet.new("cost = 10\\ncost * 2\\n@2 + 1")
      iex> Reckon.Sheet.dependents(sheet, 0)
      [1, 2]

  """
  @spec dependents(t(), non_neg_integer()) :: [non_neg_integer()]
  def dependents(%__MODULE__{lines: lines}, index) do
    lines
    |> Enum.reduce(MapSet.new([index]), fn line, reached ->
      if MapSet.disjoint?(line.depends_on, reached) do
        reached
      else
        MapSet.put(reached, line.index)
      end
    end)
    |> MapSet.delete(index)
    |> Enum.sort()
  end

  @doc """
  Replaces one line's source and re-evaluates the sheet.

  ### Arguments

  * `sheet` is the sheet to update.

  * `index` is the zero-based index of the line to replace.

  * `source` is the line's new text.

  ### Returns

  * The re-evaluated sheet. An index outside the sheet returns it unchanged.

  ### Example

      iex> sheet = Reckon.Sheet.new("2 + 2")
      iex> sheet = Reckon.Sheet.put_line(sheet, 0, "3 + 3")
      iex> Reckon.Sheet.total(sheet)
      6

  """
  @spec put_line(t(), non_neg_integer(), String.t()) :: t()
  def put_line(%__MODULE__{lines: lines} = sheet, index, source)
      when is_integer(index) and is_binary(source) do
    if index in 0..(length(lines) - 1)//1 do
      updated = List.replace_at(lines, index, Line.classify(index, source, sheet.locale))
      evaluate(%{sheet | lines: updated})
    else
      sheet
    end
  end

  @doc """
  Renders the sheet as Markdown, with its answers.

  ## Round-tripping, for free

  The answers are written as `//` comments, which is the sheet's *own* syntax
  for text the engine ignores. So the exported block can be pasted straight
  back into a sheet and evaluates to exactly what it says — the answers are
  both readable and inert.

  That is worth more than a prettier table. A download is a save, and a save
  that cannot be reopened is a screenshot.

  ## The locale is part of the document

  `1.234,5` is a different number in `de` than in `en`, so a sheet without its
  locale is ambiguous rather than portable. It is recorded in the header.

  ### Arguments

  * `sheet` is an evaluated sheet.

  * `options` is a keyword list of options.

  ### Options

  * `:title` is the heading to put at the top. Defaults to `"Sheet"`.

  ### Returns

  * A Markdown string.

  ### Examples

      iex> markdown =
      ...>   Reckon.Sheet.to_markdown(Reckon.Sheet.new("19 + 22", locale: :en))
      iex> markdown =~ "19 + 22   // 41"
      true

      iex> markdown =
      ...>   Reckon.Sheet.to_markdown(Reckon.Sheet.new("19 + 22", locale: :de))
      iex> markdown =~ "Locale: `de`"
      true

  """
  @spec to_markdown(t(), keyword()) :: String.t()
  def to_markdown(%__MODULE__{} = sheet, options \\ []) do
    title = Keyword.get(options, :title, "Sheet")
    width = column_width(sheet)

    body = Enum.map_join(sheet.lines, "\n", &markdown_line(&1, width, sheet.locale))

    [
      "# #{title}",
      "",
      "Locale: `#{sheet.locale}`",
      "",
      "```",
      String.trim_trailing(body),
      "```",
      total_line(sheet)
    ]
    |> Enum.reject(&is_nil/1)
    |> Enum.join("\n")
    |> Kernel.<>("\n")
  end

  # Answers line up in a column, as they do on screen. The width is the longest
  # source line, so nothing is truncated and the block stays scannable.
  @doc """
  Reads a sheet back out of the Markdown `to_markdown/2` writes.

  ## What has to be undone

  The export writes each answer as a `//` comment aligned into a column, which
  is what makes it paste back in as a working sheet. It also makes it grow: a
  file imported and exported again would carry `// 41   // 41`, and once more
  after that. So the answer column is stripped on the way in.

  It is stripped by matching the separator the exporter writes — three spaces
  before the slashes. That is a convention, not a proof: a comment somebody
  typed by hand with exactly three spaces in front of it is indistinguishable
  from a generated one and will be absorbed. Comments written with one or two
  spaces survive, as does a whole line that is a comment. The alternative was
  keeping the answers, which compounds, or re-evaluating every line to see
  whether the comment matches its own answer, which is slower and still wrong
  for a line whose comment happens to be its answer.

  ## Anything else is a sheet already

  A file with no fenced block is taken whole. Someone pasting a plain list of
  sums into a `.txt` has made a sheet, and refusing it because it lacks a
  header this program wrote would be pedantry.

  ### Arguments

  * `markdown` is the file's contents.

  ### Returns

  * `{:ok, source, locale}`, where `locale` is `nil` when the file does not
    name one — the caller keeps whatever locale it is already using rather
    than having one guessed for it.

  * `{:error, :empty}` when there is nothing to read. Upload is untrusted
    input; this never raises.

  ### Examples

      iex> markdown = Reckon.Sheet.to_markdown(Reckon.Sheet.new("19 + 22", locale: :en))
      iex> {:ok, source, locale} = Reckon.Sheet.from_markdown(markdown)
      iex> {source, to_string(locale)}
      {"19 + 22", "en"}

      iex> Reckon.Sheet.from_markdown("2 + 2\\n3 * 3")
      {:ok, "2 + 2\\n3 * 3", nil}

      iex> Reckon.Sheet.from_markdown("   ")
      {:error, :empty}

  """
  @spec from_markdown(String.t()) :: {:ok, String.t(), Locales.tag() | nil} | {:error, :empty}
  def from_markdown(markdown) when is_binary(markdown) do
    source =
      markdown
      |> fenced_block()
      |> String.split("\n")
      |> Enum.map_join("\n", &strip_answer/1)
      |> String.trim_trailing()

    if String.trim(source) == "" do
      {:error, :empty}
    else
      {:ok, source, stated_locale(markdown)}
    end
  end

  def from_markdown(_markdown) do
    {:error, :empty}
  end

  # The first fenced block, or the whole document when there is none.
  defp fenced_block(markdown) do
    case String.split(markdown, ~r/^```.*$/m, parts: 3) do
      [_before, block, _after] -> String.trim(block, "\n")
      _no_fence -> markdown
    end
  end

  # The padding that aligned the answer column goes with the answer. Trailing
  # whitespace means nothing to a sheet — `Line.classify/2` trims it anyway —
  # so removing it is what makes an import and re-export stable rather than
  # slowly accumulating spaces.
  defp strip_answer(line) do
    line
    |> String.replace(@exported_answer, "")
    |> String.trim_trailing()
  end

  # The whole tag, so an exported `en-AU` sheet reopens as `en-AU` rather than
  # as some other English. A tag this cannot honour is treated as unstated —
  # the sheet then opens in the reader's own locale, which is visible in the
  # header, rather than in a language it silently substituted.
  defp stated_locale(markdown) do
    case Regex.run(~r/^Locale:\s*`([^`]+)`/m, markdown) do
      [_whole, name] -> resolved_locale(Locales.resolve(name))
      _unstated -> nil
    end
  end

  defp resolved_locale({:ok, tag}) do
    tag
  end

  defp resolved_locale(_unhonourable) do
    nil
  end

  defp column_width(%__MODULE__{lines: lines}) do
    lines
    |> Enum.filter(& &1.formatted)
    |> Enum.map(&String.length(String.trim_trailing(&1.source)))
    |> Enum.max(fn -> 0 end)
  end

  defp markdown_line(%Line{formatted: nil} = line, _width, _locale) do
    String.trim_trailing(line.source)
  end

  defp markdown_line(%Line{} = line, width, locale) do
    source = String.trim_trailing(line.source)

    String.pad_trailing(source, width) <> "   // " <> exported_answer(line, locale)
  end

  # The margin truncates a set of dates because it has one line; a file does
  # not, and an export that drops half its answer is not a save.
  defp exported_answer(%Line{value: value, formatted: formatted}, locale) do
    case Value.detail(value, locale: locale) do
      {:ok, parts} -> Enum.join(parts, ", ")
      {:error, _reason} -> formatted
    end
  end

  defp total_line(%__MODULE__{} = sheet) do
    total = total(sheet)

    if not is_nil(total) do
      written_total(Value.format(total, locale: sheet.locale))
    end
  end

  defp written_total({:ok, formatted}) do
    "\n**Total:** #{formatted}"
  end

  defp written_total({:error, _reason}) do
    nil
  end

  @doc """
  Renders the sheet as source text.

  ### Arguments

  * `sheet` is the sheet to render.

  ### Returns

  * The sheet's lines joined with newlines — the same text `new/2` was given.

  ### Example

      iex> Reckon.Sheet.to_source(Reckon.Sheet.new("2 + 2\\n3 + 3"))
      "2 + 2\\n3 + 3"

  """
  @spec to_source(t()) :: String.t()
  def to_source(%__MODULE__{lines: lines}) do
    Enum.map_join(lines, "\n", & &1.source)
  end

  # ── Aggregating ─────────────────────────────────────────────────────────

  # A sheet has an answer when its own answers are one kind of thing, each
  # standing on its own. `independent?/2` decides the second; `combine/4` the
  # first.
  #
  # Values that were never candidates are passed over rather than counted
  # against the sheet. A date beside a shopping list does not stop the list
  # having a total; it simply is not part of one. It is not part of the count
  # either, which is what keeps an average from being divided by the dates.
  defp aggregate_of(function, lines, locale, rates) do
    counted = Enum.filter(lines, &(&1.kind == :expression and not is_nil(&1.value)))

    if independent?(counted, transitive_dependencies(lines), locale) do
      counted
      |> Enum.map(& &1.value)
      |> Enum.filter(&summable?/1)
      |> Aggregate.combine(function, locale, rates)
    end
  end

  # A total adds up answers that stand on their own, and `@3 + 100` does not:
  # line 3's answer is already inside it, so adding both puts that answer into
  # the total twice. The sample sheet read `542` where its independent answers
  # come to `401`, and nothing on screen said which lines had been counted.
  #
  # There is no repair for it that is not a guess. Dropping the referenced line
  # and dropping the line that references it give different totals, both
  # defensible, so the sheet gets neither.
  #
  # Variables count as references. `hotel * 3` reuses line 4's answer exactly
  # as `@4 * 3` does; the graph records both as edges and the double count is
  # identical either way.
  #
  # A tip on the subtotal is worked out from the lines above and has none of
  # their answers in it.
  defp independent?(counted, reaches, locale) do
    indexes = MapSet.new(counted, & &1.index)

    counted
    |> Enum.reject(&on_subtotal?(&1, locale))
    |> Enum.all?(fn line ->
      reaches
      |> Map.get(line.index, MapSet.new())
      |> MapSet.disjoint?(indexes)
    end)
  end

  # Every line each line reaches back to, following the chain rather than the
  # single step. A declaration in the middle would otherwise hide the edge:
  # `total = @1` then `total + 5` depends directly on a line that is not itself
  # counted, and only the closure shows that line 1's answer is in there.
  #
  # One pass suffices because a line can only reference lines above it, so by
  # the time it is reached its dependencies are already resolved.
  defp transitive_dependencies(lines) do
    Enum.reduce(lines, %{}, fn line, reaches ->
      inherited =
        Enum.reduce(line.depends_on, line.depends_on, fn index, accumulated ->
          MapSet.union(accumulated, Map.get(reaches, index, MapSet.new()))
        end)

      Map.put(reaches, line.index, inherited)
    end)
  end

  defp summable?(value) do
    Value.kind(value) in [:number, :quantity, :money]
  end

  defp format(value, locale, prefer_local) do
    case Value.format(value, locale: locale, prefer_local: prefer_local) do
      {:ok, formatted} -> formatted
      {:error, _reason} -> nil
    end
  end
end
