defmodule Reckon.Parser do
  @moduledoc """
  A precedence-climbing (Pratt) parser over `Reckon.Token` streams.

  ## Why not a parser combinator

  Unity parses the same arithmetic with NimbleParsec, and for a strict grammar
  that is the better tool. This language is not strict. It has to skip words it
  does not understand, resolve `in` differently depending on where it appears,
  and swap its operator vocabulary at runtime when the sheet's locale changes —
  none of which sit comfortably with committed-choice combinators built at
  compile time. Precedence climbing over a token list gives all three for less
  code, and phrase rules can pattern-match the same list directly.

  ## The tree

  What comes out is a `t:Reckon.Tree.t/0`, which is the same for a line in every language
  that says the same, and is what `Reckon.Evaluator.eval/3` works out. There is no other
  tree in between: a phrase that is recognised whole is a node as soon as it is read, and
  so are the operands of a sum.

  Whatever a word means in its own language is settled here. The evaluator is never told
  which language a line was in.

  ## Noise

  Words that name no variable are skipped wherever they appear, which is what
  makes `$19 for breakfast + $22 for the uber` evaluate to 41. Because a
  variable reference is also a bare word, the parser needs to know which names
  are bound; pass them with the `:variables` option.

  """

  alias Reckon.{
    Compared,
    Finance,
    HowMany,
    Inversion,
    Listed,
    Magnitude,
    Sky,
    Token,
    Tree,
    Unread
  }

  alias Reckon.Temporal.{
    CalendarFact,
    Countdown,
    DayQuestion,
    NestedWeekday,
    Occasions,
    Recurrence,
    Relative,
    Remaining,
    Uncertain,
    Workdays,
    ZoneQuestion
  }

  alias Reckon.Temporal.Recurrence.{CountedDay, DayParts}

  alias Reckon.Tokenizer.{
    AskedMoney,
    AtRate,
    BareHours,
    BesideBrackets,
    Brackets,
    CityNames,
    DatedRates,
    EndsFirst,
    EveryOther,
    Factorials,
    FromUntil,
    Kilos,
    LetterTimes,
    MixedUnits,
    Moments,
    MovedDates,
    Negated,
    OutOf,
    Places,
    Remainders,
    Scales,
    SeveralDays,
    SeveralEvents,
    SeveralPlaces,
    SeveralPrices,
    SeveralTimes,
    SharedCurrencies,
    SpanYears,
    SpokenSums,
    TimeRanges,
    TimesEach,
    TimesThere,
    ToldSums,
    Unanswered,
    UncountedLengths,
    UnknownTargets,
    UnreadPeriods,
    UnreadSums,
    WayThere
  }

  alias Reckon.Tree.Build

  @functions ~w(cbrt sin cos tan asin acos atan log ln exp abs round floor ceil)

  # {left, right} binding powers. Right < left makes an operator
  # right-associative, which is why `:pow` is {11, 10}.
  @binding_powers %{
    # Loosest of all, so both operands are complete spans:
    # `9am to 5pm London and 9am to 5pm New York`.
    intersect: {1, 2},
    # `9:00-12:00, 13:00-17:00`, where the comma lists the spans.
    list: {1, 2},
    to: {3, 4},
    plus: {5, 6},
    minus: {5, 6},
    times: {7, 8},
    divide: {7, 8},
    modulo: {7, 8},
    per: {7, 8},
    # `8 hours at $20/hour`.
    at: {7, 8},
    power: {13, 12},
    # Relative-date phrases bind as loosely as `to`, so the whole expression
    # on either side is the operand: `3 weeks + 2 days after March 14`.
    after: {3, 4},
    before: {3, 4},
    # `10% of 200` and its siblings, between a sum and a product: `10% of 250 + 5` is
    # thirty, and `1/2 of 90` and `20% off 3 * $15` have the whole of each side.
    of: {6, 7},
    off: {6, 7},
    on: {6, 7},
    # Same binding as the roles they mirror; only the operand order differs.
    of_reversed: {6, 7},
    off_reversed: {6, 7},
    on_reversed: {6, 7},
    per_reversed: {7, 8}
  }

  # Juxtaposition binds tighter than explicit `*` and `/`, so `kg m / s` parses
  # as `(kg × m) / s` — matching GNU `units`, and matching what people mean.
  @juxtaposition {9, 10}

  # A factorial has nothing after it, and is of the number before it alone:
  # `2^3!` is 2^6.
  @factorial_binding_power 14

  # Unary minus binds tighter than any infix operator except exponentiation.
  @prefix_binding_power 11

  # What joins the parts of a unit such as `kg*m/s^2`, all of which bind alike.
  @compounding [:times, :divide, :per]

  # What a conversion can be to. Anything else after `to` is the far end of a
  # span, as in `9am to 5pm + 30 minutes`.
  @targets [
    :unit,
    :unit_or_currency,
    :currency,
    :zone,
    :calendar,
    :preferred,
    :variable,
    :line
  ]

  @operator_nodes %{
    list: :add,
    plus: :add,
    minus: :sub,
    times: :mul,
    divide: :div,
    modulo: :mod,
    power: :pow
  }

  # A node of two operands, neither of which is of the other.
  @operations [:add, :sub, :mul, :div, :mod, :pow, :at_price, :both]

  # What only a conversion takes.
  @only_targets [:zone, :currency, :calendar, :preferred]

  # What nothing is before or after.
  @no_point [:unit, :money, :number, :percent, :quantity, :mul, :div]

  # Commentary is text with no quantity in it. A trailing *unit* is not
  # commentary — `99 EUR per week` on a German sheet is somebody asking for a
  # rate in a word this locale does not know, and answering `99 €` would drop
  # what they asked for and look like agreement. That refuses, where
  # `19 + 22 for 2 coffees` answers forty-one: the coffees carry no reading, so
  # there is nothing to lose by ignoring them.
  #
  # A bare number is not enough to count. Numbers appear in prose all the time
  # — two coffees, three of us — and it is the *unit* that says the writer
  # meant a quantity rather than a remark.
  #
  # An *operator* counts for the same reason. `1.234,5 + 1` on a French sheet
  # scans as `1`, a stray `.`, then `234,5 + 1`, because a French reader does
  # not write thousands that way. Swallowing the tail there answered `1` — the
  # first number of a sum the reader plainly meant, with the rest discarded as
  # though it were a remark about coffee.
  @meaningful [
    :unit,
    :money,
    :percentage,
    :temporal,
    :currency,
    :zone,
    :calendar,
    :preference,
    :operator
  ]

  @doc """
  Parses the tokens of a line into a `t:Reckon.Tree.t/0`.

  ### Arguments

  * `tokens` are the tokens produced by `Reckon.Tokenizer.tokenize/2`.

  * `options` is a keyword list of options.

  ### Options

  * `:variables` are the names currently bound in the sheet, as a list or
    `MapSet`. A bare word matching one of these parses as a variable
    reference; every other bare word is discarded as prose. Defaults to `[]`.

  ### Returns

  * `{:ok, tree}` when the tokens describe a calculation.

  * `{:error, :no_expression}` when the line carries no arithmetic at all —
    an empty line, or pure prose. This is an ordinary outcome, not a fault.

  * `{:error, :out_of_range}` when the line holds a number too large or too
    close to zero to work with.

  * `{:error, reason}` for a malformed expression, such as an operator with
    nothing to its right.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("2 + 3", locale: english)
      iex> Reckon.Parser.parse(tokens, locale: english)
      {:ok, {:add, {:number, 2}, {:number, 3}}}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("3 meters", locale: english)
      iex> Reckon.Parser.parse(tokens, locale: english)
      {:ok, {:quantity, 3, "meter"}}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("just a thought", locale: english)
      iex> Reckon.Parser.parse(tokens, locale: english)
      {:error, :no_expression}

  """
  @spec parse([Token.t()], keyword()) :: {:ok, Tree.t()} | {:error, term()}
  def parse(tokens, options) when is_list(tokens) do
    # A year that is not certain has no days to count, so that is asked first.
    case Uncertain.match(tokens, Keyword.fetch!(options, :locale)) do
      {:error, _reason} = refused ->
        refused

      _not_refused ->
        tokens
        |> parse_sound(options)
        |> or_events(tokens, options)
        |> or_hours(tokens, options)
        |> or_ends_first(tokens, options)
        |> not_negated(tokens, options)
    end
  end

  defp parse_sound(tokens, options) do
    with {:ok, tree} <- parse_line(tokens, options) do
      tree
      |> DayParts.with_hours(Keyword.fetch!(options, :locale))
      |> sound()
    end
  end

  # `meeting at 9am and dinner at 6pm` is two times, and what is done then is a remark.
  defp or_events({:error, {:unexpected, _source}} = refused, tokens, options) do
    events(refused, tokens, options)
  end

  # `riunione alle 14 per 90 minuti`, whose word is also the one of a rate.
  defp or_events({:ok, {:div, moment, {:quantity, _count, unit}}} = answer, tokens, options)
       when unit in ["hour", "minute"] do
    if time?(moment) do
      events(answer, tokens, options)
    else
      answer
    end
  end

  # `riunione dalle 14 per 90 minuti`
  defp or_events(
         {:error, {:unsupported_operation, :div, :temporal, unit}} = refused,
         tokens,
         options
       )
       when unit in ["hour", "minute"] do
    events(refused, tokens, options)
  end

  defp or_events({:ok, {:both, _one, _another} = tree} = answer, tokens, options) do
    if Enum.any?(joined(tree), &time?/1) do
      events(answer, tokens, options)
    else
      answer
    end
  end

  defp or_events(answer, _tokens, _options) do
    answer
  end

  # `open 9 to 5`, whose numbers are hours.
  defp or_hours({:error, _reason} = refused, tokens, options) do
    hours(refused, tokens, options)
  end

  # A number is in no other, so `9 to 5 on Monday` has no answer either.
  defp or_hours({:ok, tree} = answer, tokens, options) do
    numbers = &match?({:convert, {:number, _one}, _another}, &1)

    if Enum.any?(Tree.nodes(tree), numbers) do
      hours(answer, tokens, options)
    else
      answer
    end
  end

  defp hours(answer, tokens, options) do
    case BareHours.alone(tokens, Keyword.fetch!(options, :locale)) do
      {:ok, hours} -> hours |> parse_sound(options) |> or_refused(answer)
      :error -> answer
    end
  end

  # `at 9am, closed Mondays` is `closed Mondays at 9am`.
  defp or_ends_first(answer, tokens, options) do
    case EndsFirst.split(tokens, Keyword.fetch!(options, :locale)) do
      {first, rest} -> ends_first(answer, parse_sound(rest, options), first, rest, options)
      :error -> answer
    end
  end

  # `in June, Friday the 13th` is the one of June.
  defp ends_first(answer, {:ok, {:named_day, _weekday, _day} = day}, first, rest, options) do
    if match?({:ok, {:repeat, _every, _which, _bounds}}, answer) or answer == {:ok, day} do
      first
      |> EndsFirst.of_the_month(rest)
      |> parse_sound(options)
      |> or_refused(without_any(answer, first))
    else
      answer
    end
  end

  # `6月5日からローマの日没` is on no day from then.
  defp ends_first(
         {:ok, {:sky, event, day, _place}} = answer,
         _alone,
         [first | _] = said,
         _,
         options
       )
       when not is_nil(day) do
    locale = Keyword.fetch!(options, :locale)

    if EndsFirst.bound?(said, locale) and not String.starts_with?("#{event}", ["next_", "last_"]) do
      {:error, {:unexpected, first.source}}
    else
      answer
    end
  end

  # `9:00, June 5`, whose hour is lost.
  defp ends_first({:ok, {_, _, _} = tree} = answer, {:ok, tree}, [lost | _first], _rest, _options) do
    # `今日から2日後` is two days from now, said or not.
    if amount?(tree) or match?({:add, {:relative, :day, 0}, _length}, tree) do
      answer
    else
      {:error, {:unexpected, lost.source}}
    end
  end

  defp ends_first(answer, {:ok, repeat}, first, rest, options) do
    if EndsFirst.more_than_a_period?(repeat) and not whole?(answer, repeat) do
      case parse_sound(rest ++ first, options) do
        {:ok, tree} -> only_of(tree, repeat, answer, rest)
        {:error, _reason} -> without_any(answer, rest)
      end
    else
      answer
    end
  end

  defp ends_first(answer, _no_repeat, _first, _rest, _options) do
    answer
  end

  defp whole?({:ok, tree}, repeat) do
    EndsFirst.of?(tree, repeat) or amount?(tree)
  end

  defp whole?(_refused, _repeat) do
    false
  end

  # `9am for 8 hours at $20/hour`, whose hour says when.
  defp amount?(tree) do
    Enum.any?(Tree.nodes(tree), &(is_tuple(&1) and elem(&1, 0) in [:money, :percent]))
  end

  defp only_of(tree, repeat, answer, rest) do
    if EndsFirst.of?(tree, repeat) do
      {:ok, tree}
    else
      without_any(answer, rest)
    end
  end

  defp without_any({:ok, _tree}, [%Token{source: source} | _rest]) do
    {:error, {:unexpected, source}}
  end

  defp without_any(refused, _rest) do
    refused
  end

  # `not at 9am` is not nine o'clock, and neither is `how many meetings at 9am`.
  defp not_negated({:ok, tree} = answer, tokens, options) do
    locale = Keyword.fetch!(options, :locale)

    left_out =
      Negated.word(tokens, tree, locale) || Unanswered.word(tokens, tree, locale) ||
        without_an_end(answer, tokens, options)

    case left_out do
      nil -> answer
      word -> {:error, {:unexpected, word}}
    end
  end

  defp not_negated(refused, _tokens, _options) do
    refused
  end

  # What the line says as well without.
  defp without_an_end({:ok, tree} = answer, tokens, options) do
    tokens
    |> Unanswered.at_the_ends(tree, Keyword.fetch!(options, :locale))
    |> Enum.find_value(fn {source, rest} ->
      if parse_sound(rest, options) == answer do
        source
      end
    end)
  end

  defp events(answer, tokens, options) do
    case without_remarks(tokens, Keyword.fetch!(options, :locale)) do
      {:ok, times} -> times |> parse_sound(options) |> or_refused(answer)
      :error -> answer
    end
  end

  defp without_remarks(tokens, locale) do
    with :error <- SeveralEvents.without_words(tokens, locale) do
      SeveralEvents.without_first_words(tokens, locale)
    end
  end

  defp joined({:both, one, another}) do
    joined(one) ++ joined(another)
  end

  defp joined(node) do
    [node]
  end

  defp time?({kind, moment, _place_or_time}) when kind in [:at, :in_zone] do
    kind == :at or time?(moment)
  end

  defp time?(node) do
    match?({:time, _hour, _minute, _second}, node)
  end

  defp or_refused({:ok, tree}, _refused) do
    {:ok, tree}
  end

  defp or_refused(_error, refused) do
    refused
  end

  # A place, a currency or a system of units says what something else is in, and is no
  # value: `flight to Paris`, `€ * 3`. So a line that has one alone, or in a sum, has no
  # tree.
  defp sound(tree) do
    if Tree.valid?(tree) do
      {:ok, tree}
    else
      {:error, unsound(tree)}
    end
  end

  defp unsound({kind, _name}) when kind in @only_targets do
    :no_expression
  end

  defp unsound(tree) do
    refused(tree) || :no_expression
  end

  # The first part that is refused, of the innermost.
  defp refused(node) when is_tuple(node) do
    parts =
      node
      |> Tuple.to_list()
      |> Enum.filter(&(is_tuple(&1) and tuple_size(&1) > 1))

    Enum.find_value(parts, &refused/1) || refusal(node)
  end

  defp refused(_leaf) do
    nil
  end

  # `3rd Friday` is no day where no month is said.
  defp refusal({:repeats, _day}) do
    :not_a_day
  end

  defp refusal({role, left, right}) when role in [:after, :before] do
    {:unsupported_phrase, role, kind(left), kind(right)}
  end

  defp refusal({preposition, left, right}) when preposition in [:of, :on, :off] do
    if kind(left) in @only_targets or kind(right) in @only_targets do
      {:unsupported_phrase, preposition, kind(left), kind(right)}
    end
  end

  # `June 1 July 5` is no product.
  defp refusal({:mul, left, right}) do
    if of_no_product?(left) or of_no_product?(right) do
      {:unsupported_operation, :mul, kind(left), kind(right)}
    end
  end

  defp refusal({operation, left, right}) when operation in @operations do
    if kind(left) in @only_targets or kind(right) in @only_targets do
      {:unsupported_operation, operation, kind(left), kind(right)}
    end
  end

  defp refusal(_node) do
    nil
  end

  defp of_no_product?(node) do
    kind(node) in @only_targets or Build.moment?(node)
  end

  defp parse_line(tokens, options) do
    locale = Keyword.fetch!(options, :locale)

    case SeveralTimes.sides(tokens, locale) do
      {:lasting, lines} -> lasting(lines, options)
      :error -> parse_moments(tokens, options)
    end
  end

  defp parse_moments(tokens, options) do
    locale = Keyword.fetch!(options, :locale)

    tokens =
      tokens
      |> EveryOther.arrange(locale)
      |> Moments.join(locale)
      |> WayThere.without_place(locale)

    case CalendarFact.match(tokens, locale) do
      {:ok, fact} -> calendar_fact(fact, options)
      :error -> one_or_more(tokens, options)
    end
  end

  # `3 days before Christmas and Easter` is two answers.
  defp one_or_more(tokens, options) do
    locale = Keyword.fetch!(options, :locale)

    case several(tokens, locale) do
      {:ok, lines} -> together(lines, options)
      {:lasting, lines} -> lasting(lines, options)
      :error -> parse_sum(tokens, options)
    end
  end

  defp several(tokens, locale) do
    with :error <- SeveralPlaces.split(tokens, locale),
         :error <- SeveralTimes.split(tokens, locale) do
      SeveralDays.split(tokens, locale)
    end
  end

  defp together([last], options) do
    parse_sum(last, options)
  end

  defp together([line | rest], options) do
    with {:ok, one} <- parse_sum(line, options),
         {:ok, others} <- together(rest, options) do
      {:ok, {:together, one, others}}
    end
  end

  # `Monday at 9am and 5pm for 2 hours`
  defp lasting([{line, minutes} | rest], options) do
    with {:ok, moment} <- parse_sum(line, options),
         {:ok, others} <- lasting(rest, options) do
      {:ok, with_others(Build.lasting(moment, minutes), others)}
    end
  end

  defp lasting([], _options) do
    {:ok, nil}
  end

  defp with_others(one, nil) do
    one
  end

  defp with_others(one, others) do
    {:together, one, others}
  end

  # `what week is it`
  defp calendar_fact({:place_in_year, part, []}, _options) do
    {:ok, {:place_in_year, part, {:relative, :day, 0}}}
  end

  # `week number of June 5, 2027`
  defp calendar_fact({:place_in_year, part, day}, options) do
    with {:ok, day} <- parse_sum(day, options) do
      {:ok, {:place_in_year, part, day}}
    end
  end

  # `is 2028 a leap year`
  defp calendar_fact({:leap_year, year}, _options) do
    {:ok, {:leap_year?, {:year, year}}}
  end

  defp parse_sum(tokens, options) do
    variables =
      options
      |> Keyword.get(:variables, [])
      |> MapSet.new()

    names = Enum.map(variables, &String.downcase/1)
    locale = Keyword.fetch!(options, :locale)

    tokens =
      tokens
      |> without_stop()
      |> Brackets.without_remarks(variables)
      |> Remainders.arrange(variables, locale)
      |> Factorials.arrange(variables, locale)
      |> BesideBrackets.arrange(variables)
      |> OutOf.arrange(locale)
      |> ToldSums.arrange(locale)
      |> CountedDay.join(locale, today(options))

    # `100 EUR in francs` is refused before its last words are a remark.
    with :ok <- SharedCurrencies.check(tokens, variables, locale),
         :ok <- UnknownTargets.check(tokens, variables, locale),
         :ok <- UnreadPeriods.check(tokens, locale),
         :ok <- CityNames.check(tokens, options),
         tokens = with_prices(tokens, variables, locale),
         :ok <- numbers_read(UnreadSums.mark(tokens, locale), names),
         :ok <- Kilos.check(tokens, variables),
         :ok <- Magnitude.check_tokens(tokens),
         {:ok, tokens} <- NestedWeekday.arrange(tokens, options),
         :none <- DatedRates.match(tokens, locale) do
      tokens
      |> measured(variables)
      |> Scales.apart(variables)
      |> mixed_units(variables, locale)
      |> MovedDates.arrange()
      |> Places.arrange(locale)
      |> DayQuestion.arrange(locale)
      |> SpanYears.join(locale)
      |> LetterTimes.mark(variables)
      |> AtRate.mark(variables, locale)
      |> SpokenSums.apart(locale)
      |> TimeRanges.group(locale)
      |> portions_named(variables)
      |> recognise(variables, options)
    end
  end

  defp today(options) do
    Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)
  end

  defp with_prices(tokens, variables, locale) do
    tokens
    |> SeveralPrices.arrange(variables, locale)
    |> TimesEach.arrange(locale)
  end

  # `90 € plus 20 % de pourboire plus 5 €`, whose percentage is named and is of nothing.
  defp portions_named(
         [
           %Token{kind: :operator, value: sign} = operator,
           %Token{kind: :percentage} = share,
           %Token{value: :of} = of,
           %Token{kind: :word} = name | rest
         ],
         variables
       )
       when sign in [:plus, :minus] do
    if a_name?([name | rest], variables) do
      named = %{of | kind: :word, value: of.source}

      [operator, share, named, name | portions_named(rest, variables)]
    else
      [operator, share, of, name | portions_named(rest, variables)]
    end
  end

  defp portions_named([token | rest], variables) do
    [token | portions_named(rest, variables)]
  end

  defp portions_named([], _variables) do
    []
  end

  defp a_name?(tokens, variables) do
    {words, rest} = Enum.split_while(tokens, &(&1.kind == :word))

    match?([%Token{kind: :operator} | _more], rest) and
      not Enum.any?(words, &MapSet.member?(variables, &1.source))
  end

  # `3 hours` is a length on a sheet with `hours = 6.5`. Shorter names multiply,
  # as `3 m` does with `m = 5`.
  defp measured([%Token{kind: :number} = number, %Token{kind: :unit} = unit | rest], variables) do
    if MapSet.member?(variables, unit.source) and String.length(unit.source) > 2 do
      [number, %{unit | source: "", said: nil} | measured(rest, variables)]
    else
      [number | measured([unit | rest], variables)]
    end
  end

  defp measured([token | rest], variables) do
    [token | measured(rest, variables)]
  end

  defp measured([], _variables) do
    []
  end

  # The point that ends `die Summe von 4 und 5.`, which is a word where the
  # tokenizer could not tell it from that of an ordinal.
  #
  # `5 + 6 =` ends as a sum on paper does.
  defp without_stop(tokens) do
    last = List.last(tokens)

    if match?(%Token{source: "."}, last) or match?(%Token{said: :topic}, last) or
         (match?(%Token{source: "="}, last) and match?([_, _ | _], tokens)) do
      Enum.drop(tokens, -1)
    else
      counted_last(tokens)
    end
  end

  # `7 * 2.`, whose 2 is no second of anything.
  defp counted_last(tokens) do
    case Enum.split(tokens, -2) do
      {before, [%Token{kind: :operator} = operator, %Token{kind: :ordinal} = last]} ->
        before ++ [operator, %{last | kind: :number}]

      _no_ordinal ->
        tokens
    end
  end

  defp mixed_units(tokens, variables, locale) do
    if Listed.listed?(tokens, locale) do
      MixedUnits.join_adjacent(tokens, variables, locale)
    else
      MixedUnits.join(tokens, variables, locale)
    end
  end

  # `1.2.3` is no number, and a line that has it answers with nothing rather
  # than with the part of it that would be one.
  defp numbers_read(tokens, variables) do
    case Enum.find(tokens, &(&1.kind == :malformed)) do
      nil ->
        with :ok <- codes_read(tokens, variables) do
          marks_read(tokens)
        end

      %Token{source: source} ->
        {:error, {:unexpected, source}}
    end
  end

  # `WD-40` is a name with a number in it, and not a minus sign.
  defp codes_read(
         [%Token{kind: :word} = word, %Token{value: :minus} = dash, number | rest],
         names
       ) do
    if number.kind == :number and Token.flush?(word, dash) and Token.flush?(dash, number) and
         word.source =~ ~r/\p{L}$/u and String.downcase(word.source) not in names do
      {:error, {:unexpected, word.source <> dash.source <> number.source}}
    else
      codes_read([dash, number | rest], names)
    end
  end

  defp codes_read([_token | rest], names) do
    codes_read(rest, names)
  end

  defp codes_read([], _names) do
    :ok
  end

  # `1'00` is no number and no length, and is not 1 either.
  defp marks_read([
         %Token{kind: :number, start: start, length: length},
         %Token{kind: :word, source: mark, start: mark_start} = word,
         %Token{kind: :number, source: digits, start: next} | _rest
       ])
       when mark in ["'", "’"] and start + length == mark_start and
              mark_start + word.length == next do
    {:error, {:unexpected, mark <> digits}}
  end

  # What a calculator with those keys would work out, and this one does not. The
  # number beside it is no answer: `sin(16)` is not 16, nor `2 pi` two.
  defp marks_read([
         %Token{kind: :word, source: name} = function,
         %Token{value: :lparen} = bracket | rest
       ]) do
    if String.downcase(name) in @functions and Token.flush?(function, bracket) do
      {:error, {:unexpected, name}}
    else
      marks_read([bracket | rest])
    end
  end

  defp marks_read([%Token{kind: :number} = number, %Token{kind: :word} = word | rest]) do
    if keyed?(number, word, rest) do
      {:error, {:unexpected, word.source}}
    else
      marks_read([word | rest])
    end
  end

  defp marks_read([_token | rest]) do
    marks_read(rest)
  end

  defp marks_read([]) do
    :ok
  end

  # `5!` in a line of prose, `2 pi` and `0x1F`.
  defp keyed?(number, %Token{source: "!"} = mark, rest) do
    Token.flush?(number, mark) and not match?([%Token{kind: :word} | _more], rest)
  end

  defp keyed?(_number, %Token{source: source}, []) do
    String.downcase(source) in ["pi", "π"]
  end

  defp keyed?(number, %Token{source: "x"} = hexadecimal, [next | _rest]) do
    number.source == "0" and Token.flush?(number, hexadecimal) and
      Token.flush?(hexadecimal, next)
  end

  defp keyed?(_number, _word, _rest) do
    false
  end

  # `every Monday except the first Monday` says its Monday twice, and means the same
  # when it says it once.
  defp placed?(%Token{value: %{day_of_week: weekday}}, {:repeat, _every, _which, bounds}) do
    bounds
    |> Keyword.get(:except, [])
    |> Enum.any?(&match?({:weekday, _position, ^weekday}, &1))
  end

  # `3 hours before every Monday at midnight` is from where the day begins without it.
  # `every Monday evening from 7 to 9` is until nine as the evening is, and `every Monday from
  # 5pm to midnight` as the day is.
  defp placed?(%Token{} = value, {:repeat, _every, _which, bounds}) do
    case value do
      %Token{value: %{hour: 0}} -> Keyword.has_key?(bounds, :at) or until?(bounds[:during], 0)
      %Token{value: %{hour: hour}} -> until?(bounds[:during], hour)
      %Token{kind: :number, value: hour} when is_integer(hour) -> until?(bounds[:during], hour)
      _no_hour -> false
    end
  end

  # `sunset in Berlin tomorrow - sunrise in Berlin tomorrow` says its day twice.
  defp placed?(value, {_kind, {:sky, _, day, _}, {:sky, _, day, _}}) when not is_nil(day) do
    day_of_both?(value, day)
  end

  defp placed?(value, {:convert, node, _target}) do
    placed?(value, node)
  end

  defp placed?(_value, _node) do
    false
  end

  # The golden hour of a repeat has no hour that is said.
  defp until?(during, hour) do
    during
    |> List.wrap()
    |> Enum.any?(fn span ->
      match?({_from, {:time, _hour, _minute, _second}}, span) and
        same_hour?(elem(span, 1), hour)
    end)
  end

  defp same_hour?({:time, one, _minute, _second}, another) do
    is_integer(another) and rem(one, 12) == rem(another, 12)
  end

  defp day_of_both?(%Token{kind: :number, value: count}, day) do
    match?({_side, _from, {:quantity, ^count, _unit}}, day)
  end

  defp day_of_both?(%Token{kind: kind, value: value}, day) do
    kind == :temporal and Build.moment(value) == day
  end

  # Financial phrases have three or four slots and no fixed word order, so they
  # are recognised whole rather than assembled from infix operators. See
  # `Reckon.Finance`.
  defp recognise(tokens, variables, options) do
    options = Keyword.take(options, [:locale, :reference_date, :zone])
    locale = Keyword.fetch!(options, :locale)
    tokens = AskedMoney.turned(tokens, locale)

    case whole_line(tokens, variables, options) do
      {:ok, node} -> all_read(node, tokens, locale, &whole_line(&1, variables, options))
      :error -> sum(tokens, variables, locale)
      refused -> refused
    end
  end

  defp sum(tokens, variables, locale) do
    tokens
    |> FromUntil.join(locale)
    |> TimesThere.join(locale)
    |> UncountedLengths.refuse(variables, locale)
    |> parse_expression_tokens(variables)
  end

  # A phrase takes the whole line, so what follows it has to be part of it:
  # `every Monday * 2` is refused where it means the same without the 2.
  defp all_read(node, tokens, locale, read) do
    case Unread.last_value(tokens, locale) do
      {:ok, value, before} ->
        placed? = placed?(value, node) and not summed?(value, tokens, node)

        if not placed? and Enum.any?(before, &Unread.same?(read.(&1), node)) do
          {:error, {:unexpected, value.source}}
        else
          {:ok, node}
        end

      :error ->
        {:ok, node}
    end
  end

  # The 5 of `every Monday from 9am to 5pm plus 5` is not the hour that they end at. A dash is
  # between two hours only where the first of them is before it.
  defp summed?(value, tokens, {:repeat, _every, _which, bounds}) do
    before = Enum.take_while(tokens, &(&1.start < value.start))

    case Enum.take(before, -2) do
      [from, %Token{kind: :operator, value: :minus}] -> not from?(bounds[:during], from)
      [_from, %Token{kind: :operator}] -> true
      _no_sum -> false
    end
  end

  defp summed?(_value, _tokens, _node) do
    false
  end

  defp from?(during, %Token{value: value}) do
    hour =
      case value do
        %{hour: hour} -> hour
        {:at, _day, %{hour: hour}} -> hour
        hour -> hour
      end

    during
    |> List.wrap()
    |> Enum.any?(fn span ->
      match?({{:time, _hour, _minute, _second}, _to}, span) and same_hour?(elem(span, 0), hour)
    end)
  end

  # A question about two places and a repeat read their own, so they have the line before a
  # place is made part of its time.
  defp whole_line(written, variables, options) do
    tokens = TimesThere.join(written, Keyword.fetch!(options, :locale))

    with :error <- Finance.match(tokens, Keyword.fetch!(options, :locale)),
         :error <- Inversion.match(tokens, options),
         :error <- ZoneQuestion.match(written, options),
         :error <- Compared.match(tokens, options),
         :error <- Listed.match(tokens, options),
         :error <- HowMany.match(tokens, options),
         :error <- Remaining.match(tokens, options),
         :error <- Occasions.match(tokens, options),
         :error <- weekday_of(tokens, variables, options),
         :error <- Workdays.match(tokens, options),
         :error <- Countdown.match(tokens, options),
         :error <- Uncertain.match(tokens, Keyword.fetch!(options, :locale)),
         :error <- repeated(written, options),
         # Last, so that a line which is a recurrence *and* names an event —
         # `sunrise every Monday` — keeps the reading it already had rather
         # than quietly losing its `every`.
         :error <- Sky.match(written, options) do
      # Last of all, because a duration counted from today is what is left
      # when nothing else claims the line: the word that makes it a date
      # sits outside the duration rather than between two operands, so the
      # expression parser below steps over it as noise and answers with the
      # duration. See `Reckon.Temporal.Relative`.
      relative(tokens, options)
    end
  end

  defp repeated(tokens, options) do
    case Recurrence.match(tokens, options) do
      {:ok, {:recurrence, rule, _from, stated}} -> {:ok, Build.repeat(rule, stated)}
      {:ok, {:temporal, day}} -> {:ok, Build.moment(day)}
      not_a_repeat -> not_a_repeat
    end
  end

  # `in 2 hours in Berlin`, `2 hours ago in Berlin`
  defp relative(tokens, options) do
    with :error <- Relative.match(tokens, options) do
      case Enum.split(without_particle(tokens), -2) do
        {[_ | _] = length, [%Token{value: :to}, %Token{kind: :zone, value: zone}]} ->
          relative_there(Relative.match(length, options), zone)

        _no_place ->
          :error
      end
    end
  end

  defp relative_there({:ok, node}, zone) do
    {:ok, {:convert, node, Build.zone(zone)}}
  end

  defp relative_there(refusal, _zone) do
    refusal
  end

  # `2時間後を東京で`
  defp without_particle(tokens) do
    if match?(%Token{said: :by}, List.last(tokens)) do
      Enum.drop(tokens, -1)
    else
      tokens
    end
  end

  # `what day of the week is it in 100 days`
  defp weekday_of(tokens, variables, options) do
    with {:ok, day} <- DayQuestion.match(tokens, options),
         {:ok, day} <- day(day, variables, options) do
      {:ok, {:weekday_of, day}}
    end
  end

  defp day(tokens, variables, options) do
    with :error <- Relative.match(tokens, options) do
      parse_expression_tokens(tokens, variables)
    end
  end

  defp parse_expression_tokens(tokens, variables) do
    expression = skip_label(tokens, variables)

    with :ok <- something_added(expression, tokens),
         {:ok, tree, rest} <- parse_expression(expression, 0, variables) do
      tree
      |> leftover(rest, variables)
      |> quantified()
    end
  end

  # `prev + 1` adds to something that this sheet does not have. `Phone +61` has a
  # number with its sign.
  defp something_added([%Token{kind: :operator, value: :plus} = plus, next | _rest], tokens) do
    before =
      tokens
      |> Enum.take_while(&(&1 != plus))
      |> List.last()

    if apart?(before, plus) and apart?(plus, next) do
      {:error, {:unexpected, plus.source}}
    else
      :ok
    end
  end

  defp something_added(_expression, _tokens) do
    :ok
  end

  # A unit on its own is a word, not a question.
  #
  # `{:unit, name}` means one of that unit, which is what lets `3 meters`
  # parse as `3 × meter` with no quantity node anywhere in the tree. At the
  # *root* of a line that implicit one answered for any word that happens to
  # name a unit: `week` answered "1 week", `Woche` "1 Woche" and `時間`
  # "1 時間", while `next week` and `this year` answered "1 week" and "1 year"
  # because the word in front of the unit is prose the parser steps over.
  #
  # Nobody asks a calculator what one week is, so this is prose and refuses as
  # prose does, with no message. It is a locale-independent defect that
  # Japanese felt hardest, its unit names being short enough to end an
  # ordinary sentence: `分からない` — "I don't understand" — answered "1 分".
  #
  # A conversion is a `{:convert, _, _}` node rather than a bare unit, so it
  # keeps the reading that makes the implicit one worth having: `metres to
  # feet` is the factor, 3.28084 feet, and so is `キロメートルをマイルで`. So is a
  # compound the reader built themselves, `m/s` being a division of two units
  # rather than one of them.
  defp quantified({:ok, {:unit, _name}}) do
    {:error, :no_expression}
  end

  defp quantified({:ok, {:unit_or_currency, _name, _code}}) do
    {:error, :no_expression}
  end

  defp quantified(parsed) do
    parsed
  end

  # What is left after a complete expression. Prose ends the sum: `19 + 22 for
  # 2 coffees` is forty-one and a remark, and the `2` in the remark is part of
  # the remark. Once a word we cannot read has been stepped over, everything
  # past it is commentary — which is the rule the whole tokenizer runs on,
  # applied to the tail of the line rather than the middle.
  #
  # Leftovers that start *without* prose are a genuine parse failure and still
  # report one, so `2 (1 + 1)` is an error rather than a silent `2`.
  defp leftover(tree, rest, variables) do
    case skip_noise(rest, variables) do
      [] -> {:ok, tree}
      ^rest -> {:error, {:unexpected, hd(rest).source}}
      remaining -> discard_or_refuse(tree, remaining)
    end
  end

  # `5 apples 3 pears` is two counts, and the line does not say which is wanted.
  defp discard_or_refuse({:number, _count} = tree, remaining) do
    case Enum.find(remaining, &(&1.kind == :number)) do
      nil -> refuse_meaningful(tree, remaining)
      another -> {:error, {:unexpected, another.source}}
    end
  end

  defp discard_or_refuse(tree, remaining) do
    refuse_meaningful(tree, remaining)
  end

  defp refuse_meaningful(tree, remaining) do
    unread = Enum.find(remaining, &(&1.kind in @meaningful))

    if is_nil(unread) do
      {:ok, tree}
    else
      {:error, {:unexpected, unread.source}}
    end
  end

  # ── Expression parsing ──────────────────────────────────────────────────

  defp parse_expression(tokens, minimum_binding_power, variables) do
    with {:ok, left, rest} <-
           tokens
           |> skip_to_operand(variables)
           |> parse_prefix(variables, minimum_binding_power) do
      parse_infix(left, rest, minimum_binding_power, variables)
    end
  end

  # `-2^2` is what is taken from nothing, so it is -4, where `(-2)^2` is 4. The
  # sign is part of the number to the scanner.
  defp parse_prefix(
         [%Token{kind: :number, value: value} = number, %Token{value: role} = power | rest],
         variables,
         binding_power
       )
       when is_number(value) and value < 0 and role in [:power, :factorial] do
    minus = %{number | kind: :operator, value: :minus}

    parse_prefix([minus, %{number | value: -value}, power | rest], variables, binding_power)
  end

  # A prefix position is where an operand is expected. `in` read here means the
  # unit `inch`, not the conversion keyword — position is what disambiguates.
  defp parse_prefix([], _variables, _binding_power) do
    {:error, :no_expression}
  end

  # `2nd quarter` is one quarter and no two of them.
  defp parse_prefix([%Token{kind: :ordinal}, %Token{kind: :unit} | _rest], _variables, _power) do
    {:error, :no_expression}
  end

  defp parse_prefix([%Token{kind: kind, value: value} | rest], _variables, _binding_power)
       when kind in [:number, :ordinal] do
    {:ok, Build.number(value), rest}
  end

  # A name the sheet declared beats the unit dictionary. `week = 5` says what
  # `week` means on the lines below it, and reading the next one as five weeks
  # ignores the only statement of intent on the page.
  #
  # It bites hardest outside English, where the commonest words are units:
  # `año`, `Jahr`, `Tag`, `semaine`, `heure`. A reader naming a variable after
  # an everyday noun is doing the ordinary thing, and `año = 12` followed by
  # `año * 2` answered `2 años`.
  #
  # Only in operand position. A unit *reading* is still what `3 semaines`
  # wants, and that is settled by the token to its left rather than here.
  defp parse_prefix(
         [%Token{kind: :unit, source: source} = token | rest],
         variables,
         _binding_power
       ) do
    if MapSet.member?(variables, source) do
      {:ok, {:variable, source}, rest}
    else
      {:ok, unit(token), rest}
    end
  end

  defp parse_prefix([%Token{kind: :line_ref, value: line} | rest], _variables, _binding_power) do
    {:ok, {:line, line}, rest}
  end

  defp parse_prefix([%Token{kind: :temporal, value: fields} | rest], _variables, _binding_power) do
    {:ok, Build.moment(fields), rest}
  end

  defp parse_prefix([%Token{kind: :zone, value: zone} | rest], _variables, _binding_power) do
    {:ok, Build.zone(zone), rest}
  end

  defp parse_prefix([%Token{kind: :percentage, value: value} | rest], _variables, _binding_power) do
    {:ok, Build.percent(value), rest}
  end

  # `half of 50`. A share takes what a percentage would: `half of 50 + 10` is
  # `50% of 50 + 10`.
  defp parse_prefix(
         [%Token{kind: :share, value: {part, parts}}, %Token{kind: :keyword, value: :of} | rest],
         variables,
         _binding_power
       ) do
    {_left, right_binding_power} = Map.fetch!(@binding_powers, :of)

    with {:ok, whole, rest} <- parse_expression(rest, right_binding_power, variables) do
      {:ok, {:of, Build.share(part, parts), whole}, rest}
    end
  end

  defp parse_prefix([%Token{kind: :share, value: {part, parts}} | rest], _variables, _power) do
    {:ok, Build.share(part, parts), rest}
  end

  defp parse_prefix([%Token{kind: :duration, value: parts} | rest], _variables, _power) do
    {:ok, {:length, parts}, rest}
  end

  defp parse_prefix([%Token{kind: :money, value: money} | rest], _variables, _binding_power) do
    {:ok, Build.money(money), rest}
  end

  defp parse_prefix([%Token{kind: :currency, value: code} | rest], _variables, _binding_power) do
    {:ok, {:currency, code}, rest}
  end

  defp parse_prefix([%Token{kind: :tax, value: tax} | rest], _variables, _binding_power) do
    {:ok, Build.tax(tax), rest}
  end

  defp parse_prefix(
         [%Token{kind: :preference, value: {_locale, usage}} | rest],
         _variables,
         _binding_power
       ) do
    {:ok, {:preferred, usage}, rest}
  end

  defp parse_prefix([%Token{kind: :calendar, value: calendar} | rest], _variables, _binding_power) do
    {:ok, {:calendar, calendar}, rest}
  end

  defp parse_prefix([%Token{kind: :operator, value: :minus} | rest], variables, _binding_power) do
    with {:ok, operand, rest} <- parse_expression(rest, @prefix_binding_power, variables) do
      negated(operand, rest)
    end
  end

  defp parse_prefix([%Token{kind: :operator, value: :plus} | rest], variables, _binding_power) do
    parse_expression(rest, @prefix_binding_power, variables)
  end

  defp parse_prefix([%Token{kind: :operator, value: :lparen} | rest], variables, _binding_power) do
    with {:ok, inner, rest} <- parse_expression(rest, 0, variables) do
      case skip_noise(rest, variables) do
        [%Token{kind: :operator, value: :rparen} | rest] -> {:ok, inner, rest}
        _other -> {:error, :unclosed_parenthesis}
      end
    end
  end

  # A bare unit is not an expression. `inch` on its own is not a value, so the
  # unit reading is only available where something can multiply it — as the
  # right operand of an operation, which is the `3 in` case and is what a
  # non-zero binding power means here.
  #
  # Without that condition a line-leading `in 3 weeks` reads its `in` as inch
  # and answers "3 inch-weeks", which is worse than refusing: the reader has to
  # already know the answer to notice it is wrong.
  defp parse_prefix([%Token{kind: :keyword} = token | rest], _variables, binding_power)
       when binding_power > 0 do
    case Token.as(token, :unit) do
      {:ok, unit} -> {:ok, {:unit, unit}, rest}
      :error -> {:error, {:unexpected, token.source}}
    end
  end

  defp parse_prefix([%Token{kind: :keyword} = token | _rest], _variables, _binding_power) do
    {:error, {:unexpected, token.source}}
  end

  defp parse_prefix([%Token{kind: :word} | _rest] = tokens, variables, _binding_power) do
    case Token.take_name(tokens, variables) do
      {:ok, name, rest} -> {:ok, {:variable, name}, rest}
      :error -> {:error, :no_expression}
    end
  end

  defp parse_prefix([token | _rest], _variables, _binding_power) do
    {:error, {:unexpected, token.source}}
  end

  defp parse_infix(
         left,
         [%Token{kind: :operator, value: :factorial} | rest],
         minimum_binding_power,
         variables
       )
       when minimum_binding_power <= @factorial_binding_power do
    parse_infix({:factorial, left}, rest, minimum_binding_power, variables)
  end

  # An infix position is where an operator is expected. `in` read here is the
  # conversion keyword.
  # `42 km locally` and `70 kg lokal`. The target follows the value with no
  # operator between them, which is the natural word order in every locale this
  # ships — `in local units` reads well in English and `in lokal` does not, so
  # the postfix form is what makes the vocabulary usable rather than a phrase
  # that only parses in one language.
  #
  # It binds as loosely as `to`, being the same conversion, so the whole
  # expression to its left is the operand: `40 km + 2 km locally`.
  defp parse_infix(left, tokens, minimum_binding_power, variables)
       when minimum_binding_power <= 3 do
    case skip_noise(tokens, variables) do
      [%Token{kind: :preference, value: {_locale, usage}} | rest] ->
        left
        |> Build.converted({:preferred, usage})
        |> parse_infix(rest, minimum_binding_power, variables)

      remaining ->
        infix(left, remaining, minimum_binding_power, variables, tokens)
    end
  end

  defp parse_infix(left, tokens, minimum_binding_power, variables) do
    infix(left, skip_noise(tokens, variables), minimum_binding_power, variables, tokens)
  end

  # `original` is the token list before prose was stepped over, and the only
  # thing that cares is juxtaposition. `19 + 22 for 2 coffees` is one sum and a
  # remark about coffee, not `22 × 2` — implicit multiplication means two
  # operands written *next to each other*, and words in between are exactly the
  # evidence that they were not. `3 meters` still multiplies, because nothing
  # separates them.
  #
  # Stopping hands back `original` rather than the skipped list, so the words
  # are still there for the caller to treat as trailing prose. Returning the
  # skipped list instead lets a looser level juxtapose the very operand this
  # clause just refused, which is how `19 + 22 for 2 coffees` became 82.
  #
  # An inch is one of a number, so the `in` of `3 hours in total` is none. It is
  # a word, and what follows is the remark it begins.
  defp infix(left, tokens, minimum_binding_power, variables, original) do
    operator =
      tokens
      |> infix_operator(variables)
      |> unit_of_number(left)
      |> of_something(left, tokens != original, variables)

    case operator do
      {:ok, :juxtapose, _binding_powers, _rest} when tokens != original ->
        {:ok, left, original}

      {:word, remark} ->
        parse_infix(left, remark, minimum_binding_power, variables)

      {:ok, :to, {left_binding_power, right_binding_power}, rest}
      when left_binding_power >= minimum_binding_power ->
        with {:ok, target, operation, rest} <-
               parse_target(rest, right_binding_power, variables) do
          left
          |> converted(target, TimesThere.there?(hd(tokens)))
          |> operate(operation)
          |> parse_infix(rest, minimum_binding_power, variables)
        end

      {:ok, :at, {left_binding_power, _right}, rest}
      when left_binding_power >= minimum_binding_power ->
        with {:ok, rate, operation, rest} <- parse_rate(rest, variables) do
          left
          |> combine(:at, rate)
          |> operate(operation)
          |> parse_infix(rest, minimum_binding_power, variables)
        end

      {:ok, operator, {left_binding_power, right_binding_power}, rest}
      when left_binding_power >= minimum_binding_power ->
        with {:ok, right, rest} <- parse_expression(rest, right_binding_power, variables),
             :ok <- one_target(left, operator, right, hd(tokens)) do
          left
          |> combine(operator, right)
          |> parse_infix(rest, minimum_binding_power, variables)
        end

      # Nothing here continues the expression, so the prose that was stepped
      # over on the way in was never consumed. Hand back the tokens as they
      # arrived, or the caller sees a leftover starting mid-remark and reports
      # the wrong word — `19 + 22 for 2 coffees` blamed the `2`.
      _stop ->
        {:ok, left, original}
    end
  end

  # `hours in Berlin` and `@1 in Berlin`, whose values say whether they have a place.
  defp converted({kind, _name} = left, {:zone, _zone} = place, true)
       when kind in [:variable, :line] do
    Build.operation(:mul, left, place)
  end

  # `(5pm + 1 hour) in Berlin` is a time there, as `6pm in Berlin` is.
  defp converted(left, {:zone, _zone} = place, true) do
    if of_no_place?(left) do
      Build.operation(:mul, left, place)
    else
      combine(left, :to, place)
    end
  end

  defp converted(left, target, _there?) do
    combine(left, :to, target)
  end

  defp of_no_place?({:time, _hour, _minute, _second}) do
    true
  end

  defp of_no_place?({:at, _day, time}) do
    of_no_place?(time)
  end

  defp of_no_place?({way, time, {:quantity, _count, _unit}}) when way in [:add, :sub] do
    of_no_place?(time)
  end

  defp of_no_place?(_node) do
    false
  end

  # What is converted to is a unit, a currency or a place, and ends where that
  # does. The sum in `10 inches in cm + 3 cm` is of what was converted, as the
  # `* 2` of `10 inches in cm * 2` is, where the `/` of `60 mph in m/s` is part
  # of the unit.
  #
  # Which of the two an operator is shows only when what follows it has been
  # read. So that is returned with the target rather than read again, which in
  # one bracket inside another would be twice as often for each.
  defp parse_target(tokens, binding_power, variables) do
    {tight_binding_power, _right} = @juxtaposition

    with {:ok, target, rest} <- parse_expression(tokens, tight_binding_power, variables) do
      if target?(target) do
        compound_target(target, rest, variables)
      else
        target
        |> parse_infix(rest, binding_power, variables)
        |> whole_target()
      end
    end
  end

  # The `$20/hour` that comes after `at`, and what is done with the answer.
  defp parse_rate(tokens, variables) do
    {tight_binding_power, _right} = @juxtaposition

    with {:ok, rate, rest} <- parse_expression(tokens, tight_binding_power, variables) do
      compound_target(rate, rest, variables)
    end
  end

  defp whole_target({:ok, target, rest}) do
    {:ok, target, nil, rest}
  end

  defp whole_target(error) do
    error
  end

  defp compound_target(target, tokens, variables) do
    operator =
      tokens
      |> skip_noise(variables)
      |> infix_operator(variables)

    case operator do
      {:ok, role, {_left, right_binding_power}, rest} when role in @compounding ->
        with {:ok, part, rest} <- parse_expression(rest, right_binding_power, variables) do
          compound(target, role, part, rest, variables)
        end

      _no_more ->
        {:ok, target, nil, tokens}
    end
  end

  defp compound(target, role, part, rest, variables) do
    if measure?(part) do
      target
      |> combine(role, part)
      |> compound_target(rest, variables)
    else
      {:ok, target, {role, part}, rest}
    end
  end

  defp operate(converted, nil) do
    converted
  end

  defp operate(converted, {role, part}) do
    combine(converted, role, part)
  end

  # `178 cm in ft + in` asks for two units at once, which nothing here answers
  # in, and is not a sum with one inch.
  defp one_target({:convert, _converted, target}, operator, right, token)
       when operator in [:plus, :minus] do
    if measure?(target) and measure?(right) do
      {:error, {:unexpected, token.source}}
    else
      :ok
    end
  end

  defp one_target(_left, _operator, _right, _token) do
    :ok
  end

  # A length is moved from a day or a time, `3 weeks after March 14`, and that needs a
  # point on the right. A bare unit is none, and must not be added either: a unit on its
  # own is one of itself, so `10 Meter nach Fuß` became `10 m + 1 foot` and answered
  # 33,808399 Fuß, a foot more than the conversion the reader asked for and close enough
  # to it to be believed.
  #
  # Which is a German reader's whole difficulty with this word: `nach` is both "after" and
  # "to", and it is "after" here by decision, since German has `in` for conversion. So the
  # line cannot be answered, and is refused by `sound/1`.
  #
  # `9 till 5` is nothing taken from anything, and an amount of money is not moved, nor is
  # anything moved from one: `€20 from €100`.
  defp moved(left, role, right) do
    refused? =
      kind(right) in @no_point or kind(left) in [:money, :percent] or
        (kind(left) == :number and kind(right) == :number)

    cond do
      refused? -> {role, left, right}
      role == :after -> Build.operation(:add, right, left)
      true -> before(left, right)
    end
  end

  # Before a week or a weekend is before its first day, as before a month is.
  defp before({:quantity, _count, "day"} = left, {:relative, period, _offset} = right)
       when period in [:week, :weekend] do
    {:sub, {:nth, 1, :day, right}, left}
  end

  defp before(left, right) do
    Build.operation(:sub, right, left)
  end

  defp kind(node) when is_atom(node) do
    node
  end

  defp kind(node) do
    elem(node, 0)
  end

  defp target?({operation, left, _right}) when operation in @operations do
    target?(left)
  end

  defp target?(target) do
    kind(target) in @targets
  end

  # A unit with no number to it, which may be a power of one.
  defp measure?({:pow, unit, _power}) do
    measure?(unit)
  end

  defp measure?({operation, left, right}) when operation in @operations do
    measure?(left) and measure?(right)
  end

  defp measure?({kind, _name}) do
    kind == :unit
  end

  defp measure?(node) do
    kind(node) == :unit_or_currency
  end

  defp unit_of_number(
         {:ok, :juxtapose, _binding_powers, [%Token{kind: :keyword} = token | rest]} = operator,
         left
       ) do
    if counts?(left) do
      operator
    else
      {:word, [Token.demote(token) | rest]}
    end
  end

  defp unit_of_number(operator, _left) do
    operator
  end

  # Whether an expression can be a number. A variable and a line may be one.
  defp counts?({operation, left, right}) when operation in @operations do
    counts?(left) and counts?(right)
  end

  # `half of 50`
  defp counts?({:of, {:div, _part, _parts}, whole}) do
    counts?(whole)
  end

  defp counts?({:neg, operand}) do
    counts?(operand)
  end

  defp counts?({kind, _value}) do
    kind in [:number, :variable, :line]
  end

  defp counts?(_node) do
    false
  end

  # `14 hours of work` is fourteen hours and a remark, as `14 hours at work` is.
  # Only a share is *of* a value, so after a quantity `of` is a word where words
  # alone follow it. `$5 of $20` has a value there and is still refused.
  #
  # A number has to count a thing, `3 bottles of wine`, because `1/2 of the
  # price` asks for something this cannot see.
  defp of_something({:ok, role, _binding_powers, rest} = operator, left, noun?, variables)
       when role in [:of, :of_reversed] do
    if (quantity?(left) or (noun? and match?({:number, _value}, left))) and
         remark?(rest, variables) do
      {:word, after_article(rest)}
    else
      operator
    end
  end

  defp of_something(operator, _left, _noun?, _variables) do
    operator
  end

  defp quantity?({operation, left, right}) when operation in @operations do
    quantity?(left) or quantity?(right)
  end

  defp quantity?({:of, {:div, _part, _parts}, whole}) do
    quantity?(whole)
  end

  defp quantity?({:neg, operand}) do
    quantity?(operand)
  end

  defp quantity?(node) do
    kind(node) in [:quantity, :unit, :unit_or_currency, :money]
  end

  # Words, and then nothing or what goes on with the sum.
  defp remark?(tokens, variables) do
    words = after_article(tokens)

    case skip_noise(words, variables) do
      ^words -> false
      [%Token{kind: kind} | _rest] -> kind in [:operator, :keyword]
      [] -> true
    end
  end

  # `a` is read as `per`, as in `$24 a day`.
  defp after_article([%Token{kind: :keyword, value: :per} | rest]) do
    rest
  end

  defp after_article(tokens) do
    tokens
  end

  # `9am to 5pm at $20/hour` is the whole shift at that rate, not its end.
  defp combine(left, role, {:at_price, far, rate} = right) when role in [:to, :minus] do
    if Build.named_moment?(far) do
      {:at_price, combine(left, role, far), rate}
    else
      Build.operation(Map.get(@operator_nodes, role, :convert), left, right)
    end
  end

  defp combine(left, :at, right) do
    {:at_price, left, right}
  end

  defp combine(left, :to, right) do
    Build.converted(left, right)
  end

  defp combine(left, :intersect, right) do
    {:both, left, right}
  end

  # `3 weeks after March 14` is `March 14 + 3 weeks` with the operands
  # reversed, and `3 days before` is the same with a subtraction.
  defp combine(left, role, right) when role in [:after, :before] do
    moved(left, role, right)
  end

  # `10% of 200`, `VAT on $300`. The preposition is kept in the tree rather
  # than lowered to arithmetic here, because it carries meaning the operands
  # cannot recover: `VAT on $300` treats $300 as a net price and `VAT of $300`
  # treats it as a gross one, and the two give different answers.
  defp combine(left, role, right) when role in [:of, :off, :on] do
    {role, left, right}
  end

  defp combine(left, :per, right) do
    Build.operation(:div, left, right)
  end

  # A postpositional particle puts its operands the other way round: `700の20%`
  # is "20% of 700" and `1日あたり100` is "100 per day". Swapping here keeps one
  # evaluator for both word orders — the alternative was a second set of
  # arithmetic clauses that differ only in which side they read first.
  defp combine(left, :of_reversed, right) do
    {:of, right, left}
  end

  # `€300の25%引き`
  defp combine(left, :off_reversed, right) do
    {:off, right, left}
  end

  defp combine(left, :on_reversed, right) do
    {:on, right, left}
  end

  defp combine(left, :per_reversed, right) do
    Build.operation(:div, right, left)
  end

  defp combine(left, :juxtapose, right) do
    Build.operation(:mul, left, right)
  end

  defp combine(left, operator, right) do
    Build.operation(@operator_nodes[operator], left, right)
  end

  defp infix_operator([%Token{kind: :operator, value: :rparen} | _rest], _variables) do
    :none
  end

  defp infix_operator([%Token{kind: :operator, value: operator} | rest], _variables) do
    binding(operator, rest)
  end

  defp infix_operator([%Token{kind: :keyword, value: role} = token | rest] = tokens, variables) do
    if keyword_reading(token, rest, variables) == :unit do
      {:ok, :juxtapose, @juxtaposition, tokens}
    else
      binding(role, rest)
    end
  end

  # `5 –3`. The tokenizer makes an operator of a sign that has something before
  # it, but the number scanner knows more dashes than it does, and what they
  # leave is two numbers, the second negative. Adding a negative is the
  # subtraction the reader wrote.
  #
  # Only when the number is *negative*: `19 22` stays two numbers, which is
  # what lets a space-grouped `1 234,5` be one and `19 22` be two.
  defp infix_operator([%Token{kind: :number, value: value} | _rest] = tokens, _variables)
       when is_number(value) and value < 0 do
    {:ok, :plus, Map.fetch!(@binding_powers, :plus), tokens}
  end

  # Anything that could begin an operand, sitting next to the previous operand,
  # is implicit multiplication: `3 meters`, `kg m`, `2 (1 + 1)`.
  #
  # A bare number is deliberately absent. Two numbers side by side is a reading
  # nobody writes — `2 3` is not how anyone means six — and it was actively
  # harmful: `5 000` answered `0`, and `19 22` answered `418`. Both are far
  # likelier to be a number written with a space between its groups, which is
  # how French and a dozen other locales group thousands.
  #
  # `3 meters` still multiplies. The juxtaposition there is triggered by the
  # *unit*, not by the number before it, so removing numbers from this list
  # costs none of the cases the rule exists for.
  defp infix_operator([%Token{kind: kind} | _rest] = tokens, _variables)
       when kind in [:unit, :line_ref, :temporal, :zone, :money] do
    {:ok, :juxtapose, @juxtaposition, tokens}
  end

  defp infix_operator([%Token{kind: :operator, value: :lparen} | _rest] = tokens, _variables) do
    {:ok, :juxtapose, @juxtaposition, tokens}
  end

  defp infix_operator([%Token{kind: :word} | _rest] = tokens, variables) do
    case Token.take_name(tokens, variables) do
      {:ok, _name, _rest} -> {:ok, :juxtapose, @juxtaposition, tokens}
      :error -> :none
    end
  end

  defp infix_operator(_tokens, _variables) do
    :none
  end

  defp binding(operator, rest) do
    case Map.fetch(@binding_powers, operator) do
      {:ok, binding_powers} -> {:ok, operator, binding_powers, rest}
      :error -> :none
    end
  end

  # A keyword that also names a unit, with nothing after it to operate on, is
  # the unit. `12 ft + 3 in` ends in three inches; reading `in` as conversion
  # would leave the line malformed for want of a target.
  #
  # That guess is sometimes wrong — `19 + 22 in cash` is not about inches — but
  # nothing here can tell, because both readings parse. What distinguishes them
  # is whether the units agree, which only evaluation knows. See
  # `Reckon.Line`, which retries with the reading demoted when they do not.
  defp keyword_reading(token, rest, variables) do
    cond do
      not Token.is?(token, :unit) -> :keyword
      converted_next?(rest, variables) -> :unit
      operand_follows?(rest, variables) -> :keyword
      true -> :unit
    end
  end

  # `10 in in cm` and `10 in to cm`. The first is what is converted, as there is
  # a conversion right after it that has something to convert to.
  defp converted_next?([%Token{kind: :keyword, value: :to} | rest], variables) do
    operand_follows?(rest, variables)
  end

  defp converted_next?(_rest, _variables) do
    false
  end

  # Whether anything ahead could serve as an operand, once prose is skipped.
  # Used to decide between the two readings of an ambiguous keyword.
  defp operand_follows?(tokens, variables) do
    case skip_to_operand(tokens, variables) do
      [] ->
        false

      [%Token{kind: kind} | _rest]
      when kind in [
             :number,
             :unit,
             :word,
             :line_ref,
             :temporal,
             :zone,
             :percentage,
             :share,
             :money,
             :currency,
             :tax,
             :calendar,
             :preference
           ] ->
        true

      # A parenthesis can open a conversion target; a sign cannot. Nothing is
      # ever converted *to* a signed number, and counting `+` here read the
      # `in` of `3 in + 2 in` as a conversion — which asked to convert three of
      # nothing into two inches and refused the line.
      [%Token{kind: :operator, value: operator} | _rest] ->
        operator == :lparen

      [%Token{kind: :keyword} = token | _rest] ->
        Token.is?(token, :unit)

      _other ->
        false
    end
  end

  # ── Noise and variables ─────────────────────────────────────────────────

  # Drop leading words that name no variable. Everything else — including a
  # word that *does* name a variable — is left in place.
  #
  # Used in infix position, where a keyword is an operator and must survive.
  defp skip_noise([%Token{kind: :word} | rest] = tokens, variables) do
    case Token.take_name(tokens, variables) do
      {:ok, _name, _remaining} -> tokens
      :error -> skip_noise(rest, variables)
    end
  end

  defp skip_noise(tokens, _variables) do
    tokens
  end

  # A unit on its own is a word, and a hyphen before a word is part of one:
  # `light-year` is split in Japanese, and is not a year less than nothing.
  defp negated({:unit, _name}, _rest) do
    {:error, :no_expression}
  end

  defp negated({:unit_or_currency, _name, _code}, _rest) do
    {:error, :no_expression}
  end

  defp negated(operand, rest) do
    {:ok, Build.negated(operand), rest}
  end

  # `Lunch-$12`, with no spaces at all.
  defp price?(%Token{} = before, dash, %Token{kind: :money} = price) do
    Token.flush?(before, dash) and Token.flush?(dash, price)
  end

  defp price?(_before, _dash, _next) do
    false
  end

  # `Lunch - $12` is a label and its price, as `Lunch – $12` is. The hyphen is
  # punctuation when words came before it that name nothing and it has a space on
  # both sides; `Lunch -$12` is a negative amount. The words may be operators
  # elsewhere, as `to` is in `Taxi to the airport - $30`.
  defp skip_label(tokens, variables) do
    operand = skip_to_operand(tokens, variables)

    if label_dash?(tokens, operand) do
      tl(operand)
    else
      skip_noise(tokens, variables)
    end
  end

  # The word is a sign: `the balance is minus $30`.
  defp label_dash?(_tokens, [%Token{kind: :operator, source: <<_, _, _, _, _::binary>>} | _]) do
    false
  end

  defp label_dash?(tokens, [%Token{kind: :operator, value: :minus} = dash, next | _rest]) do
    before =
      tokens
      |> Enum.take_while(&(&1 != dash))
      |> List.last()

    (apart?(before, dash) and apart?(dash, next)) or price?(before, dash, next)
  end

  defp label_dash?(_tokens, _operand) do
    false
  end

  defp apart?(%Token{start: start, length: length}, %Token{start: following})
       when is_integer(start) and is_integer(length) and is_integer(following) do
    start + length < following
  end

  defp apart?(_token, _following) do
    false
  end

  # Used in prefix position, where an operand is expected. Drops the same
  # non-variable words, and additionally drops keywords that carry no unit
  # reading — in that position they are prose, not operators.
  #
  # This matters more than it looks: `a` is a surface form of the `:per` role
  # (as in "$24 a day"), so without this `just a thought` would fail as a
  # malformed expression rather than being recognised as an ordinary sentence.
  defp skip_to_operand([%Token{kind: :keyword} = token | rest] = tokens, variables) do
    if Token.is?(token, :unit) do
      tokens
    else
      skip_to_operand(rest, variables)
    end
  end

  defp skip_to_operand([%Token{kind: :word} | rest] = tokens, variables) do
    case Token.take_name(tokens, variables) do
      {:ok, _name, _remaining} -> tokens
      :error -> skip_to_operand(rest, variables)
    end
  end

  defp skip_to_operand(tokens, _variables) do
    tokens
  end

  defp unit(%Token{value: unit} = token) do
    case Token.as(token, :currency) do
      {:ok, code} -> {:unit_or_currency, unit, code}
      :error -> {:unit, unit}
    end
  end
end
