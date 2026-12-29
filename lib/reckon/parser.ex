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

  ## The AST

  Deliberately small. A unit is an ordinary operand meaning "one of these", so
  `3 meters` needs no special node — it is `3 × meter`, exactly as GNU `units`
  models it. That one decision removes quantity, compound-unit and
  juxtaposition nodes from the tree:

  * `{:number, value}`

  * `{:unit, cldr_name}` — one of that unit.
  * `{:unit_or_currency, cldr_name, code}` — a conversion target such as
    `pounds`, which is money or a weight by what is converted to it.

  * `{:variable, name}`

  * `{:line_ref, line_number}` — `@3`, the answer on line 3.

  * `{:temporal, fields}` — a date, a time or a period: a map of the fields the
    line gave, or a tuple for one that depends on today, such as
    `{:deictic, :tomorrow}`. `Reckon.Temporal.resolve/2` lists them.

  * `{:duration, parts}` — a length of time in months and days, as a keyword
    list.

  * `{:zone, zone}` — a time zone, only meaningful next to a temporal value.

  * `{:money, money}`, `{:currency, code}`, `{:tax, tax}` — an amount, a currency
    to convert to, and a sales tax.

  * `{:percentage, value}` and `{:share, numerator, denominator}` — `20%`, and
    the third of `a third of 90`.

  * `{:calendar, module}` and `{:preference, usage, system}` — conversion
    targets, `in Hebrew` and `in local units`.

  * `{:neg, expr}`, and `{:factorial, expr}`.

  * `{:binary, operator, left, right}` where operator is `:add`, `:sub`,
    `:mul`, `:div`, `:mod` or `:pow`, or one that joins dates and spans of time: `:to`,
    `:after`, `:before` or `:intersect`.

  * `{:convert, expr, target}` — `3 m to ft`.

  * `{:phrase, preposition, left, right}` — `10% of 200`, `VAT on $300`.

  * `{:finance, kind, slots}`, `{:workdays, kind, slots}`,
    `{:occasions, weekday, days}`,
    `{:countdown, :between, slots}`, `{:inversion, kind, slots}`,
    `{:recurrence, rule, from, stated}` and `{:uncertain, units}` — a phrase that is
    recognised whole, with what it names.

  This is the engine's own. `Reckon.Tree` is what other code is given.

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

  alias Reckon.Temporal.Recurrence.CountedDay

  alias Reckon.Tokenizer.{
    AtRate,
    BesideBrackets,
    Brackets,
    CityNames,
    DatedRates,
    EveryOther,
    Factorials,
    FromUntil,
    JapaneseKilos,
    LetterTimes,
    MixedUnits,
    Moments,
    MovedDates,
    OutOf,
    Places,
    Remainders,
    Scales,
    SeveralDays,
    SeveralPlaces,
    SeveralPrices,
    SeveralTimes,
    SharedCurrencies,
    SpanYears,
    SpokenSums,
    TimesEach,
    TimesThere,
    ToldSums,
    UncountedLengths,
    UnknownTargets,
    UnreadPeriods,
    UnreadSums,
    WayThere
  }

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
    # `10% of 200` and its siblings. Loose, so the whole expression on either
    # side is the operand.
    of: {3, 4},
    off: {3, 4},
    on: {3, 4},
    # Same binding as the roles they mirror; only the operand order differs.
    of_reversed: {3, 4},
    off_reversed: {3, 4},
    on_reversed: {3, 4},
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
    :preference,
    :variable,
    :line_ref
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

  @type ast ::
          {:number, number() | Decimal.t()}
          | {:unit, String.t()}
          | {:unit_or_currency, String.t(), atom()}
          | {:variable, String.t()}
          | {:line_ref, pos_integer()}
          | {:temporal, map()}
          | {:lasting, ast(), pos_integer()}
          | {:zone, Reckon.Temporal.Zones.t()}
          | {:percentage, number()}
          | {:share, pos_integer(), pos_integer()}
          | {:duration, keyword(integer())}
          | {:money, Money.t()}
          | {:currency, atom()}
          | {:tax, Reckon.SalesTax.t()}
          | {:calendar, module()}
          | {:preference, term(), atom()}
          | {:neg, ast()}
          | {:factorial, ast()}
          | {:binary, atom(), ast(), ast()}
          | {:convert, ast(), ast()}
          | {:phrase, :of | :off | :on | :after | :before, ast(), ast()}
          | {:aggregate, Reckon.Lexicon.aggregate(), [ast()] | {:through, integer(), integer()}}
          | {:weekday_of, ast()}
          | {:place_in_year, :week | :iso_week | :day, ast()}
          | {:leap_year, integer()}
          | {:at_time, ast(), ast()}
          | {:finance, atom(), map()}
          | {:zone_difference, Reckon.Temporal.Zones.t(), Reckon.Temporal.Zones.t()}
          | {:recurrence, Reckon.Temporal.Recurrence.rule() | tuple(), Date.t(), keyword()}
          | {:workdays, atom(), map()}
          | {:countdown, :between, map()}
          | {:occasions, 1..7, map()}
          | {:uncertain, Uncertain.units()}
          | {:sky, atom(), map()}
          | {:inversion, atom(), map()}

  @doc """
  Parses a token stream into an AST.

  ### Arguments

  * `tokens` are the tokens produced by `Reckon.Tokenizer.tokenize/2`.

  * `options` is a keyword list of options.

  ### Options

  * `:variables` are the names currently bound in the sheet, as a list or
    `MapSet`. A bare word matching one of these parses as a variable
    reference; every other bare word is discarded as prose. Defaults to `[]`.

  ### Returns

  * `{:ok, ast}` when the tokens describe a calculation.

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
      {:ok, {:binary, :add, {:number, 2}, {:number, 3}}}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("3 meters", locale: english)
      iex> Reckon.Parser.parse(tokens, locale: english)
      {:ok, {:binary, :mul, {:number, 3}, {:unit, "meter"}}}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("just a thought", locale: english)
      iex> Reckon.Parser.parse(tokens, locale: english)
      {:error, :no_expression}

  """
  @spec parse([Token.t()], keyword()) :: {:ok, ast()} | {:error, atom()}
  def parse(tokens, options) when is_list(tokens) do
    # A year that is not certain has no days to count, so that is asked first.
    case Uncertain.match(tokens, Keyword.fetch!(options, :locale)) do
      {:error, _reason} = refused -> refused
      _not_refused -> parse_line(tokens, options)
    end
  end

  defp parse_line(tokens, options) do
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
      {:lasting, lines, minutes} -> lasting(lines, minutes, options)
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
  defp lasting([line | rest], minutes, options) do
    with {:ok, moment} <- parse_sum(line, options),
         {:ok, others} <- lasting(rest, minutes, options) do
      {:ok, with_others({:lasting, moment, minutes}, others)}
    end
  end

  defp lasting([], _minutes, _options) do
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
    {:ok, {:place_in_year, part, {:temporal, {:deictic, :today}}}}
  end

  # `week number of June 5, 2027`
  defp calendar_fact({:place_in_year, part, day}, options) do
    with {:ok, day} <- parse_sum(day, options) do
      {:ok, {:place_in_year, part, day}}
    end
  end

  # `is 2028 a leap year`
  defp calendar_fact({:leap_year, year}, _options) do
    {:ok, {:leap_year, year}}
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
         :ok <- CityNames.check(tokens, locale),
         tokens = with_prices(tokens, variables, locale),
         :ok <- numbers_read(UnreadSums.mark(tokens, locale), names),
         :ok <- JapaneseKilos.check(tokens, variables),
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

  # `3 hours` is a length on a sheet with `hours = 6.5`. Shorter names multiply,
  # as `3 m` does with `m = 5`.
  defp measured([%Token{kind: :number} = number, %Token{kind: :unit} = unit | rest], variables) do
    if MapSet.member?(variables, unit.source) and String.length(unit.source) > 2 do
      [number, %{unit | source: ""} | measured(rest, variables)]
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

    if match?(%Token{source: end_mark} when end_mark in [".", "は"], last) or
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
  defp placed?(%Token{value: %{day_of_week: weekday}}, {:recurrence, _rule, _from, stated}) do
    stated
    |> Keyword.get(:except, [])
    |> Enum.any?(&match?({:weekday, _position, ^weekday}, &1))
  end

  # `sunset in Berlin tomorrow - sunrise in Berlin tomorrow` says its day twice.
  defp placed?(value, {:countdown, :between, %{from: {:sky, _, one}, to: {:sky, _, other}}}) do
    day_of_both?(value, one, other)
  end

  defp placed?(value, {:together, {:sky, _, one}, {:sky, _, other}}) do
    day_of_both?(value, one, other)
  end

  defp placed?(value, {:binary, _way, {:sky, _, one}, {:sky, _, other}}) do
    day_of_both?(value, one, other)
  end

  defp placed?(value, {:convert, node, _target}) do
    placed?(value, node)
  end

  # `3 hours before every Monday at midnight` is from where the day begins without it.
  defp placed?(%Token{value: %{hour: 0}}, {:recurrence, _rule, _from, stated}) do
    Keyword.has_key?(stated, :at)
  end

  defp placed?(_value, _node) do
    false
  end

  defp day_of_both?(%Token{kind: kind, value: value}, %{date: date}, %{date: date}) do
    value == date or (kind == :number and match?({:counted, _, _, ^value, _}, date))
  end

  defp day_of_both?(_value, _one, _other) do
    false
  end

  # Financial phrases have three or four slots and no fixed word order, so they
  # are recognised whole rather than assembled from infix operators. See
  # `Reckon.Finance`.
  defp recognise(tokens, variables, options) do
    options = Keyword.take(options, [:locale, :reference_date, :zone])
    locale = Keyword.fetch!(options, :locale)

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
        if not placed?(value, node) and Enum.any?(before, &Unread.same?(read.(&1), node)) do
          {:error, {:unexpected, value.source}}
        else
          {:ok, node}
        end

      :error ->
        {:ok, node}
    end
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
         :error <- Recurrence.match(written, options),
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
    {:ok, {:convert, node, {:zone, zone}}}
  end

  defp relative_there(refusal, _zone) do
    refusal
  end

  # `2時間後を東京で`
  defp without_particle(tokens) do
    if match?(%Token{source: "で"}, List.last(tokens)) do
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
         {:ok, ast, rest} <- parse_expression(expression, 0, variables) do
      ast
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
  defp leftover(ast, rest, variables) do
    case skip_noise(rest, variables) do
      [] -> {:ok, ast}
      ^rest -> {:error, {:unexpected, hd(rest).source}}
      remaining -> discard_or_refuse(ast, remaining)
    end
  end

  # `5 apples 3 pears` is two counts, and the line does not say which is wanted.
  defp discard_or_refuse({:number, _count} = ast, remaining) do
    case Enum.find(remaining, &(&1.kind == :number)) do
      nil -> refuse_meaningful(ast, remaining)
      another -> {:error, {:unexpected, another.source}}
    end
  end

  defp discard_or_refuse(ast, remaining) do
    refuse_meaningful(ast, remaining)
  end

  defp refuse_meaningful(ast, remaining) do
    unread = Enum.find(remaining, &(&1.kind in @meaningful))

    if is_nil(unread) do
      {:ok, ast}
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
    {:ok, {:number, value}, rest}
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
    {:ok, {:line_ref, line}, rest}
  end

  defp parse_prefix([%Token{kind: :temporal, value: fields} | rest], _variables, _binding_power) do
    {:ok, {:temporal, fields}, rest}
  end

  defp parse_prefix([%Token{kind: :zone, value: zone} | rest], _variables, _binding_power) do
    {:ok, {:zone, zone}, rest}
  end

  defp parse_prefix([%Token{kind: :percentage, value: value} | rest], _variables, _binding_power) do
    {:ok, {:percentage, value}, rest}
  end

  # `half of 50`. A share takes all that a percentage would, `half of 50 + 10`
  # as `50% of 50 + 10` does, and nothing before it: `10 + half of 50`.
  defp parse_prefix(
         [%Token{kind: :share, value: {part, parts}}, %Token{kind: :keyword, value: :of} | rest],
         variables,
         _binding_power
       ) do
    {_left, right_binding_power} = Map.fetch!(@binding_powers, :of)

    with {:ok, whole, rest} <- parse_expression(rest, right_binding_power, variables) do
      {:ok, share_of(whole, part, parts), rest}
    end
  end

  defp parse_prefix([%Token{kind: :share, value: {part, parts}} | rest], _variables, _power) do
    {:ok, {:share, part, parts}, rest}
  end

  defp parse_prefix([%Token{kind: :duration, value: parts} | rest], _variables, _power) do
    {:ok, {:duration, parts}, rest}
  end

  defp parse_prefix([%Token{kind: :money, value: money} | rest], _variables, _binding_power) do
    {:ok, {:money, money}, rest}
  end

  defp parse_prefix([%Token{kind: :currency, value: code} | rest], _variables, _binding_power) do
    {:ok, {:currency, code}, rest}
  end

  defp parse_prefix([%Token{kind: :tax, value: tax} | rest], _variables, _binding_power) do
    {:ok, {:tax, tax}, rest}
  end

  defp parse_prefix(
         [%Token{kind: :preference, value: {locale, usage}} | rest],
         _variables,
         _binding_power
       ) do
    {:ok, {:preference, locale, usage}, rest}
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
      [%Token{kind: :preference, value: {locale, usage}} | rest] ->
        {:convert, left, {:preference, locale, usage}}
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
       when kind in [:variable, :line_ref] do
    {:binary, :there, left, place}
  end

  # `(5pm + 1 hour) in Berlin` is a time there, as `6pm in Berlin` is.
  defp converted(left, {:zone, _zone} = place, true) do
    if of_no_place?(left) do
      {:binary, :mul, left, place}
    else
      combine(left, :to, place)
    end
  end

  defp converted(left, target, _there?) do
    combine(left, :to, target)
  end

  defp of_no_place?({:temporal, {:at, _day, time}}) do
    of_no_place?({:temporal, time})
  end

  defp of_no_place?({:temporal, fields}) do
    is_map(fields) and is_map_key(fields, :hour) and not is_map_key(fields, :time_zone) and
      not is_map_key(fields, :of_now)
  end

  defp of_no_place?({:binary, way, time, {:binary, :mul, {:number, _count}, {:unit, _unit}}})
       when way in [:add, :sub] do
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

  defp target?({:binary, _operator, left, _right}) do
    target?(left)
  end

  defp target?(target) do
    elem(target, 0) in @targets
  end

  # A unit with no number to it, which may be a power of one.
  defp measure?({:binary, :pow, unit, _power}) do
    measure?(unit)
  end

  defp measure?({:binary, _operator, left, right}) do
    measure?(left) and measure?(right)
  end

  defp measure?({kind, _name}) do
    kind == :unit
  end

  defp measure?(ast) do
    elem(ast, 0) == :unit_or_currency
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
  defp counts?({:binary, _operator, left, right}) do
    counts?(left) and counts?(right)
  end

  defp counts?({:neg, operand}) do
    counts?(operand)
  end

  defp counts?({kind, _value}) do
    kind in [:number, :variable, :line_ref]
  end

  defp counts?(_ast) do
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

  defp quantity?({:binary, _operator, left, right}) do
    quantity?(left) or quantity?(right)
  end

  defp quantity?({:neg, operand}) do
    quantity?(operand)
  end

  defp quantity?(ast) do
    elem(ast, 0) in [:unit, :unit_or_currency, :money]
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
  defp combine(left, role, {:binary, :at, {:temporal, _fields} = far, rate})
       when role in [:to, :minus] do
    {:binary, :at, combine(left, role, far), rate}
  end

  defp combine(left, :at, right) do
    {:binary, :at, left, right}
  end

  defp combine(left, :to, right) do
    {:convert, left, right}
  end

  defp combine(left, :intersect, right) do
    {:binary, :intersect, left, right}
  end

  # Both of these need a point on the right — a date, a time — for the left to
  # be after or before, and a bare unit is not one. It must not be added
  # either: a unit on its own evaluates to one of itself, so `10 Meter nach
  # Fuß` became `10 m + 1 foot` and answered 33,808399 Fuß, a foot more than
  # the conversion the reader asked for and close enough to it to be believed.
  #
  # Which is a German reader's whole difficulty with this word: `nach` is both
  # "after" and "to", and it is "after" here by decision — one word cannot
  # carry both roles, and German has `in` for conversion. So the line cannot be
  # answered, and a refusal is the only right thing it can do. A bare
  # currency and a bare zone refuse already, in the evaluator.
  defp combine(left, role, {:unit, _name} = right) when role in [:after, :before] do
    {:phrase, role, left, right}
  end

  # `9 till 5` is nothing taken from anything.
  defp combine({:number, _one} = left, role, {:number, _other} = right)
       when role in [:after, :before] do
    {:phrase, role, left, right}
  end

  # `€20 from €100`, `Rest von 100 € nach 37,50 €`. An amount of money is not
  # moved, and nothing is moved from an amount.
  defp combine({kind, _amount} = left, role, right)
       when role in [:after, :before] and kind in [:money, :percentage] do
    {:phrase, role, left, right}
  end

  defp combine(left, role, {kind, _amount} = right)
       when role in [:after, :before] and kind in [:money, :number, :percentage] do
    {:phrase, role, left, right}
  end

  defp combine(left, role, {:binary, operator, _one, _other} = right)
       when role in [:after, :before] and operator in [:mul, :div] do
    {:phrase, role, left, right}
  end

  # `3 weeks after March 14` is `March 14 + 3 weeks` with the operands
  # reversed, and `3 days before` is the same with a subtraction.
  defp combine(left, :after, right) do
    {:binary, :add, right, left}
  end

  #
  # Before a week or a weekend is before its first day, as before a month is.
  defp combine({:binary, :mul, _count, {:unit, "day"}} = left, :before, {:temporal, period})
       when is_tuple(period) and elem(period, 0) in [:week, :weekend] do
    {:binary, :sub, {:temporal, {:period_day, first_day_of(period), 1}}, left}
  end

  defp combine(left, :before, right) do
    {:binary, :sub, right, left}
  end

  # `10% of 200`, `VAT on $300`. The preposition is kept in the tree rather
  # than lowered to arithmetic here, because it carries meaning the operands
  # cannot recover: `VAT on $300` treats $300 as a net price and `VAT of $300`
  # treats it as a gross one, and the two give different answers.
  defp combine(left, role, right) when role in [:of, :off, :on] do
    {:phrase, role, left, right}
  end

  defp combine(left, :per, right) do
    {:binary, :div, left, right}
  end

  # A postpositional particle puts its operands the other way round: `700の20%`
  # is "20% of 700" and `1日あたり100` is "100 per day". Swapping here keeps one
  # evaluator for both word orders — the alternative was a second set of
  # arithmetic clauses that differ only in which side they read first.
  defp combine(left, :of_reversed, {:share, part, parts}) do
    share_of(left, part, parts)
  end

  defp combine(left, :of_reversed, right) do
    {:phrase, :of, right, left}
  end

  # `€300の25%引き`
  defp combine(left, :off_reversed, right) do
    {:phrase, :off, right, left}
  end

  defp combine(left, :on_reversed, right) do
    {:phrase, :on, right, left}
  end

  defp combine(left, :per_reversed, right) do
    {:binary, :div, right, left}
  end

  defp combine(left, :juxtapose, right) do
    {:binary, :mul, left, right}
  end

  defp combine(left, operator, right) do
    {:binary, @operator_nodes[operator], left, right}
  end

  defp first_day_of({:week, offset, first_day}) do
    {{:week, first_day}, offset}
  end

  defp first_day_of(weekend) do
    weekend
  end

  # Multiplied before it is divided, so that a third of 90 is 30 exactly.
  defp share_of(whole, part, parts) do
    {:binary, :div, {:binary, :mul, whole, {:number, part}}, {:number, parts}}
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
    {:ok, {:neg, operand}, rest}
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
