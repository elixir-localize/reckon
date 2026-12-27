defmodule Reckon.Inversion do
  @moduledoc """
  Questions with a hole in them: `180 is what % off 200`, `20 is 10% of what`,
  `6 is to 60 as 8 is to what`.

  ## Why these are worth their own module

  Every other line in a sheet states an expression and asks for its value.
  These state the *value* and ask for a piece of the expression, and that is a
  different shape: `what` marks the unknown, and which unknown it is decides
  which arithmetic solves for it.

  They are also the forms people reach for when they cannot remember which way
  round the operation goes. Nobody is unsure how to divide; plenty of people
  are unsure whether "20% off" means multiplying by 0.8 or by 1.25, which is
  exactly why `180 is what % off 200` is worth being able to type.

  ## Off, of, and more than are three different questions

  * `180 is what % of 200` — 180 is 90% of 200.

  * `180 is what % off 200` — taking 10% off 200 gives 180.

  * `220 is what % more than 200` — 220 is 10% above 200.

  The same two numbers, three answers. Guessing which was meant is exactly the
  error the phrasing exists to avoid, so each is matched separately and a line
  that names none of them is refused rather than assigned a default.

  ## Word order

  What each of these has in every language is the hole, the word that compares and
  the two values. The value that follows the word is the whole, `what % of 200 is
  20` as well as `20 is what % of 200`, and Japanese has it before its particle:
  `20は200の何%`.

  """

  alias Localize.Unit
  alias Reckon.{Lexicon, Locales, Percentage, Rate, Token}

  # The word between the two halves of a proportion.
  @proportions %{en: ["as"], de: ["wie"], fr: ["que"], es: ["como"]}

  @type node_type :: {:inversion, atom(), map()}

  @doc """
  Recognises a question with a hole in it.

  ### Arguments

  * `tokens` are the tokens for one line.

  * `options` is a keyword list of options.

  ### Options

  * `:locale` is the locale whose vocabulary applies. It is a
    `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, {:inversion, kind, slots}}` when the line asks one of these
    questions.

  * `:error` otherwise, including for a line that says `what` but asks nothing
    this can solve.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("180 is what % off 200", locale: english)
      iex> {:ok, {:inversion, kind, _slots}} = Reckon.Inversion.match(tokens, locale: english)
      iex> kind
      :percent_off

  """
  @spec match([Token.t()], keyword()) :: {:ok, node_type()} | :error
  def match(tokens, options) when is_list(tokens) do
    locale = Keyword.fetch!(options, :locale)
    tokens = without_question_mark(tokens)
    words = Enum.map(tokens, &String.downcase(&1.source))
    question = Lexicon.question(locale)

    case split_at(tokens, words, question.holes) do
      {:ok, before, after_hole} ->
        solve(tokens, words, {before, after_hole}, Map.put(question, :locale, locale))

      :error ->
        expressed(tokens, words, Map.put(question, :locale, locale))
    end
  end

  # The mark may be a token of its own or the end of the last word.
  defp without_question_mark(tokens) do
    tokens
    |> Enum.map(&%{&1 | source: String.trim_trailing(&1.source, "?")})
    |> Enum.reject(&(&1.source == ""))
  end

  # The tokens on either side of the first of some phrases.
  defp split_at(tokens, words, phrases) do
    Enum.find_value(0..max(length(words) - 1, 0), :error, fn index ->
      following = Enum.drop(words, index)

      case Enum.find(phrases, &List.starts_with?(following, &1)) do
        nil -> nil
        phrase -> {:ok, Enum.take(tokens, index), Enum.drop(tokens, index + length(phrase))}
      end
    end)
  end

  # Ordered most specific first. `as` marks a proportion and would otherwise be
  # read as the conversion keyword it also is.
  defp solve(tokens, words, sides, question) do
    with :error <- proportion(tokens, words, sides, question.locale),
         :error <- whole(tokens, sides, question),
         :error <- rate(tokens, sides, question) do
      percentage(sides, question)
    end
  end

  # `30 out of 120`, which `Reckon.Tokenizer.OutOf` has found, and `20 as a
  # percentage of 200`, which has no hole.
  defp expressed(tokens, words, question) do
    case Enum.split_while(tokens, &(&1.value != :out_of)) do
      {_tokens, []} -> in_percent(tokens, words, question)
      {first, [_out_of | second]} -> part_of(first, second, question)
    end
  end

  # In Japanese the whole is first.
  defp part_of(first, second, question) do
    with {:ok, first} <- only_value(first),
         {:ok, second} <- only_value(second) do
      {part, whole} =
        if Locales.language(question.locale) == :ja do
          {second, first}
        else
          {first, second}
        end

      {:ok, {:inversion, :percent_of, %{part: part, whole: whole, locale: question.locale}}}
    end
  end

  defp in_percent(tokens, words, question) do
    with {:ok, before, rest} <- split_at(tokens, words, question.expressed),
         {:ok, part} <- only_value(before),
         {:ok, whole} <- only_value(rest) do
      {:ok, {:inversion, :percent_of, %{part: part, whole: whole, locale: question.locale}}}
    end
  end

  defp only_value(tokens) do
    case values(tokens) do
      [value] -> {:ok, value}
      _none_or_several -> :error
    end
  end

  # `6 is to 60 as 8 is to what` — the fourth term of a proportion.
  defp proportion(tokens, words, {before, _after}, locale) do
    numbers = Enum.filter(tokens, &(&1.kind == :number))
    measured? = Enum.any?(tokens, &(&1.kind in [:unit, :money]))

    if length(numbers) == 3 and not measured? and proportion?(words, Locales.language(locale)) do
      hole = Enum.count(before, &(&1.kind == :number))
      {a, b, c} = fourth_last(hole, Enum.map(numbers, & &1.value))

      {:ok, {:inversion, :proportion, %{a: a, b: b, c: c, locale: locale}}}
    else
      :error
    end
  end

  defp proportion?(words, language) do
    Enum.any?(Map.get(@proportions, language, []), &(&1 in words))
  end

  # The same proportion with what is asked for at its end: `5 is to 10 as what is
  # to 20` is `10 is to 5 as 20 is to what`.
  defp fourth_last(3, [a, b, c]) do
    {a, b, c}
  end

  defp fourth_last(2, [a, b, d]) do
    {b, a, d}
  end

  defp fourth_last(1, [a, c, d]) do
    {c, a, d}
  end

  defp fourth_last(0, [b, c, d]) do
    {d, b, c}
  end

  # `20 is 10% of what` and `10% of what is 20` — the whole a known percentage
  # was taken from. In Japanese the hole is before the particle: `20は何の10%`.
  defp whole(tokens, {before, after_hole}, question) do
    compared? =
      case question.compared do
        :before -> match?([%Token{value: :of_reversed} | _rest], after_hole)
        :after -> match?(%Token{value: :of}, List.last(before))
      end

    if compared? do
      whole_question(values(tokens), find(tokens, :percentage), question.locale)
    else
      :error
    end
  end

  defp whole_question([part], %Percentage{} = percentage, locale) do
    {:ok, {:inversion, :whole, %{part: part, percentage: percentage, locale: locale}}}
  end

  defp whole_question(_values, _percentage, _locale) do
    :error
  end

  # `$30/day is what per year` — the same amount stated over a different period.
  # Nothing is asked for where the amount comes after the question, as in `what
  # is €20/day per month` and the `que` of `20 más que 30 €/hora`.
  defp rate(tokens, {_before, after_hole}, question) do
    if amount_first?(after_hole) do
      :error
    else
      rate_question(find(tokens, :rate_value), first_unit(after_hole), question.locale)
    end
  end

  defp amount_first?(tokens) do
    case Enum.find(tokens, &(&1.kind in [:money, :number, :unit])) do
      %Token{kind: kind} when kind in [:money, :number] -> true
      _unit_or_nothing -> false
    end
  end

  defp rate_question(%Rate{} = value, {:ok, target}, locale) do
    {:ok, {:inversion, :rate, %{rate: value, target: target, locale: locale}}}
  end

  defp rate_question(_value, _target, _locale) do
    :error
  end

  # `180 is what % of 200`, and its two siblings. The preposition is the whole
  # question, so a line with none of them is refused.
  defp percentage({before, [sign | rest]}, question) do
    if percent?(sign, question.locale) do
      sides = compared(before, rest, question)

      percentage_question(sides, question.locale)
    else
      :error
    end
  end

  defp percentage(_no_sign, _question) do
    :error
  end

  defp percent?(%Token{value: value, source: source}, locale) do
    value in [:percent, "percent"] or Lexicon.percent?(String.downcase(source), locale)
  end

  # `20は200の何%` has the whole before its particle.
  defp compared(before, rest, %{compared: :before}) do
    case Enum.split_while(before, &(&1.value != :of_reversed)) do
      {values, [_of]} -> japanese_ends(values(values), values(rest))
      _no_particle -> :error
    end
  end

  defp compared(before, rest, %{comparisons: comparisons}) do
    index = Enum.find_index(rest, &is_map_key(comparisons, String.downcase(&1.source)))

    if is_nil(index) do
      :error
    else
      kind = Map.fetch!(comparisons, String.downcase(Enum.at(rest, index).source))

      case values(before) ++ [:of | values(Enum.drop(rest, index + 1))] do
        [part, :of, whole] -> {:ok, kind, part, whole}
        [:of, whole, part] -> {:ok, kind, part, whole}
        _other -> :error
      end
    end
  end

  defp japanese_ends([part, whole], []) do
    {:ok, :percent_of, part, whole}
  end

  # `200の何%が20`
  defp japanese_ends([whole], [part]) do
    {:ok, :percent_of, part, whole}
  end

  defp japanese_ends(_before, _after) do
    :error
  end

  defp percentage_question({:ok, kind, part, whole}, locale) do
    {:ok, {:inversion, kind, %{part: part, whole: whole, locale: locale}}}
  end

  defp percentage_question(:error, _locale) do
    :error
  end

  # The unit named after the hole — the `year` in `is what per year`.
  defp first_unit(tokens) do
    case Enum.drop_while(tokens, &(&1.kind != :unit)) do
      [%Token{value: unit} | _rest] -> {:ok, unit}
      [] -> :error
    end
  end

  # Money, numbers and quantities in the order they were written. Percentages are
  # excluded because they are the *known* part of these questions, never the
  # operands.
  defp values([%Token{kind: :number, value: value}, %Token{kind: :unit, value: unit} | rest]) do
    case Unit.new(value, unit) do
      {:ok, quantity} -> [quantity | values(rest)]
      {:error, _reason} -> [value | values(rest)]
    end
  end

  defp values([%Token{kind: kind, value: value} | rest]) when kind in [:number, :money] do
    [value | values(rest)]
  end

  defp values([_token | rest]) do
    values(rest)
  end

  defp values([]) do
    []
  end

  defp find(tokens, :percentage) do
    Enum.find_value(tokens, fn token ->
      if token.kind == :percentage do
        %Percentage{value: token.value}
      end
    end)
  end

  # A rate is written as an amount over a unit, so it is assembled here rather
  # than looked up: the tokenizer has no reason to join them when the line is
  # not yet known to be a rate question. The unit is the one divided by: that of
  # `€20 is what percent of €80` is what is asked for.
  defp find(tokens, :rate_value) do
    case Enum.drop_while(tokens, &(&1.kind != :money)) do
      [amount, %Token{value: divided}, unit | _rest] when divided in [:divide, :per] ->
        rate_value(amount, unit)

      _no_rate ->
        nil
    end
  end

  defp rate_value(%{kind: :money, value: amount}, %{kind: :unit, value: per}) do
    case Localize.Unit.new(1, per) do
      {:ok, unit} -> %Rate{amount: amount, per: unit}
      _not_a_unit -> nil
    end
  end

  defp rate_value(_money, _unit) do
    nil
  end

  @doc """
  Solves a matched question.

  ### Arguments

  * `kind` is which question it is.

  * `slots` are the values the matcher extracted.

  ### Returns

  * `{:ok, value}`, or `{:error, reason}` when the numbers do not permit an
    answer — dividing by a whole of zero, most obviously.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Inversion.evaluate(:percent_off, %{part: 180, whole: 200, locale: english})
      {:ok, %Reckon.Percentage{value: 10.0}}

  """
  @spec evaluate(atom(), map()) :: {:ok, term()} | {:error, term()}
  def evaluate(:percent_of, %{part: part, whole: whole}) do
    share(part, whole, fn part, whole -> part / whole end)
  end

  # `180 is what % off 200` — the fall from the whole, as a share of the whole.
  def evaluate(:percent_off, %{part: part, whole: whole}) do
    share(part, whole, fn part, whole -> (whole - part) / whole end)
  end

  # `220 is what % more than 200` — the rise above it, on the same base. Note
  # the base is the *smaller* number here and the larger one in `off`, which is
  # the whole reason these are separate questions.
  def evaluate(:percent_more, %{part: part, whole: whole}) do
    share(part, whole, fn part, whole -> (part - whole) / whole end)
  end

  def evaluate(:percent_less, %{part: part, whole: whole}) do
    share(part, whole, fn part, whole -> (whole - part) / whole end)
  end

  # `the difference between 50 and 60`, which is never less than nothing.
  def evaluate(:difference, %{part: a, whole: b}) do
    difference(a, b)
  end

  # `20 is 10% of what` — the whole that a known share was taken from.
  def evaluate(:whole, %{part: part, percentage: %Percentage{value: share}}) do
    cond do
      share == 0 -> {:error, :indeterminate}
      match?(%Money{}, part) -> {:ok, Money.mult!(part, 100 / share)}
      is_number(part) -> {:ok, part * 100 / share}
      match?(%Unit{}, part) -> Unit.new(part.value * 100 / share, part.name)
      true -> {:error, {:incompatible, :whole, part}}
    end
  end

  # `6 is to 60 as 8 is to what` — the fourth term.
  def evaluate(:proportion, %{a: a, b: b, c: c}) do
    if a == 0 do
      {:error, :indeterminate}
    else
      {:ok, b * c / a}
    end
  end

  # `$30/day is what per year`. Conversion already knows how to restate a rate
  # over a different period, so this only has to ask it.
  def evaluate(:rate, %{rate: rate, target: target}) do
    with {:ok, unit} <- Localize.Unit.new(1, target) do
      Rate.convert(rate, unit)
    end
  end

  def evaluate(kind, _slots) do
    {:error, {:unsupported_question, kind}}
  end

  defp difference(a, b) when is_number(a) and is_number(b) do
    {:ok, abs(a - b)}
  end

  defp difference(%Money{} = a, %Money{} = b) do
    with {:ok, difference} <- Money.sub(a, b) do
      {:ok, %{difference | amount: Decimal.abs(difference.amount)}}
    end
  end

  defp difference(%Unit{} = a, %Unit{} = b) do
    with {:ok, difference} <- Unit.Math.sub(a, b) do
      if Unit.compare(a, b) == :lt do
        Unit.Math.negate(difference)
      else
        {:ok, difference}
      end
    end
  end

  defp difference(a, _b) do
    {:error, {:incompatible, :difference, a}}
  end

  # The three comparisons differ only in the fraction they form, so the
  # arithmetic that turns one into an answer is written once.
  defp share(part, whole, fraction) do
    with {:ok, part} <- alike(part, whole),
         {:ok, part} <- as_number(part),
         {:ok, whole} <- as_number(whole) do
      if whole == 0 do
        {:error, :indeterminate}
      else
        {:ok, %Percentage{value: fraction.(part, whole) * 100}}
      end
    end
  end

  # `500 m is what % of 2 km`
  defp alike(%Unit{} = part, %Unit{} = whole) do
    Unit.convert(part, whole.name)
  end

  defp alike(%Money{currency: currency} = part, %Money{currency: currency}) do
    {:ok, part}
  end

  defp alike(part, whole) when is_struct(part, Money) or is_struct(whole, Money) do
    {:error, {:incompatible, :question, part}}
  end

  defp alike(part, whole) when is_struct(part, Unit) or is_struct(whole, Unit) do
    {:error, {:incompatible, :question, part}}
  end

  defp alike(part, _whole) do
    {:ok, part}
  end

  # A percentage of two money amounts is a plain percentage, so the currency
  # falls away — but only when both sides agree, because the ratio of dollars
  # to euros is not a number this can produce.
  defp as_number(%Money{} = money) do
    {:ok,
     money
     |> Money.to_decimal()
     |> Decimal.to_float()}
  end

  defp as_number(%Unit{value: value}) do
    as_number(value)
  end

  defp as_number(value) when is_number(value) do
    {:ok, value}
  end

  defp as_number(%Decimal{} = value) do
    {:ok, Decimal.to_float(value)}
  end

  defp as_number(other) do
    {:error, {:incompatible, :question, other}}
  end
end
