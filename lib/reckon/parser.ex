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

  * `{:temporal, fields}` — a date or time, as the partial field map the
    scanner recovered.

  * `{:zone, zone}` — a time zone, only meaningful next to a temporal value.

  * `{:neg, expr}`

  * `{:binary, operator, left, right}` where operator is `:add`, `:sub`,
    `:mul`, `:div` or `:pow`.

  * `{:convert, expr, target}` — `3 m to ft`.

  * `{:phrase, preposition, left, right}` — `10% of 200`, `VAT on $300`.

  ## Noise

  Words that name no variable are skipped wherever they appear, which is what
  makes `$19 for breakfast + $22 for the uber` evaluate to 41. Because a
  variable reference is also a bare word, the parser needs to know which names
  are bound; pass them with the `:variables` option.

  """

  alias Reckon.{Finance, Inversion, Magnitude, Sky, Token}
  alias Reckon.Temporal.{Countdown, Recurrence, Relative, Uncertain, Workdays}

  alias Reckon.Tokenizer.{
    AtRate,
    JapaneseKilos,
    LetterTimes,
    MixedUnits,
    MovedDates,
    Scales,
    SharedCurrencies,
    SpanYears,
    UnknownTargets
  }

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
    per_reversed: {7, 8}
  }

  # Juxtaposition binds tighter than explicit `*` and `/`, so `kg m / s` parses
  # as `(kg × m) / s` — matching GNU `units`, and matching what people mean.
  @juxtaposition {9, 10}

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
          | {:binary, atom(), ast(), ast()}
          | {:convert, ast(), ast()}
          | {:phrase, :of | :off | :on, ast(), ast()}
          | {:finance, atom(), map()}
          | {:recurrence, String.t(), Date.t()}
          | {:workdays, atom(), map()}
          | {:countdown, :between, map()}
          | {:uncertain, String.t()}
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

      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("2 + 3", locale: :en)
      iex> Reckon.Parser.parse(tokens)
      {:ok, {:binary, :add, {:number, 2}, {:number, 3}}}

      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("3 meters", locale: :en)
      iex> Reckon.Parser.parse(tokens)
      {:ok, {:binary, :mul, {:number, 3}, {:unit, "meter"}}}

      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("just a thought", locale: :en)
      iex> Reckon.Parser.parse(tokens)
      {:error, :no_expression}

  """
  @spec parse([Token.t()], keyword()) :: {:ok, ast()} | {:error, atom()}
  def parse(tokens, options \\ []) when is_list(tokens) do
    variables =
      options
      |> Keyword.get(:variables, [])
      |> MapSet.new()

    locale = Keyword.get(options, :locale, :en)

    with :ok <- numbers_read(tokens),
         :ok <- SharedCurrencies.check(tokens, variables, locale),
         :ok <- UnknownTargets.check(tokens, variables, locale),
         :ok <- JapaneseKilos.check(tokens, variables),
         :ok <- Magnitude.check_tokens(tokens) do
      tokens
      |> Scales.apart(variables)
      |> MixedUnits.join(variables, locale)
      |> MovedDates.arrange()
      |> SpanYears.join()
      |> LetterTimes.mark(variables)
      |> AtRate.mark(variables, locale)
      |> recognise(variables, options)
    end
  end

  # `1.2.3` is no number, and a line that has it answers with nothing rather
  # than with the part of it that would be one.
  defp numbers_read(tokens) do
    case Enum.find(tokens, &(&1.kind == :malformed)) do
      nil -> marks_read(tokens)
      %Token{source: source} -> {:error, {:unexpected, source}}
    end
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

  defp marks_read([_token | rest]) do
    marks_read(rest)
  end

  defp marks_read([]) do
    :ok
  end

  # Financial phrases have three or four slots and no fixed word order, so they
  # are recognised whole rather than assembled from infix operators. See
  # `Reckon.Finance`.
  defp recognise(tokens, variables, options) do
    case Finance.match(tokens, Keyword.get(options, :locale, :en)) do
      {:ok, node} ->
        {:ok, node}

      :error ->
        phrase(tokens, variables, Keyword.take(options, [:locale, :reference_date, :zone]))
    end
  end

  # Each phrase matcher looks at the whole line and either claims it or passes.
  # Ordinary expression parsing is the fallback.
  defp phrase(tokens, variables, options) do
    with :error <- Inversion.match(tokens, options),
         :error <- Workdays.match(tokens, options),
         :error <- Countdown.match(tokens, options),
         :error <- Uncertain.match(tokens, Keyword.get(options, :locale, :en)),
         :error <- Recurrence.match(tokens, options),
         # Last, so that a line which is a recurrence *and* names an event —
         # `sunrise every Monday` — keeps the reading it already had rather
         # than quietly losing its `every`.
         :error <- Sky.match(tokens, options),
         # Last of all, because a duration counted from today is what is left
         # when nothing else claims the line: the word that makes it a date
         # sits outside the duration rather than between two operands, so the
         # expression parser below steps over it as noise and answers with the
         # duration. See `Reckon.Temporal.Relative`.
         :error <- Relative.match(tokens, options) do
      parse_expression_tokens(tokens, variables)
    end
  end

  defp parse_expression_tokens(tokens, variables) do
    expression = skip_label(tokens, variables)

    with {:ok, ast, rest} <- parse_expression(expression, 0, variables) do
      ast
      |> leftover(rest, variables)
      |> quantified()
    end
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

  defp discard_or_refuse(ast, remaining) do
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
          |> combine(:to, target)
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

  # `3 weeks after March 14` is `March 14 + 3 weeks` with the operands
  # reversed, and `3 days before` is the same with a subtraction.
  defp combine(left, :after, right) do
    {:binary, :add, right, left}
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

  defp combine(left, :per_reversed, right) do
    {:binary, :div, right, left}
  end

  defp combine(left, :juxtapose, right) do
    {:binary, :mul, left, right}
  end

  defp combine(left, operator, right) do
    {:binary, @operator_nodes[operator], left, right}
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
       when kind in [:unit, :line_ref, :temporal, :zone, :percentage, :money] do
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

  defp label_dash?(tokens, [%Token{kind: :operator, value: :minus} = dash, next | _rest]) do
    label = Enum.take_while(tokens, &(&1 != dash))

    apart?(List.last(label), dash) and apart?(dash, next)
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
