defmodule Reckon.Finance do
  @moduledoc """
  The financial phrases: compound interest, present value, loan repayments.

  ## Matching by slot type, not by word order

  These phrases have three or four slots and a great many ways of joining them:

      $1,000 after 3 years at 7%
      interest on $1,000 for 3 years @ 7% compounding monthly
      monthly repayment on $10,000 over 6 years at 6%
      present value of $1,000 after 20 years at 10%

  Writing a grammar for `on`/`of`/`for`/`after`/`over`/`at`/`@` and every
  ordering would be a large table of near-duplicates. But the slots are
  unambiguous *by type*: there is exactly one money amount, one duration and
  one percentage, and no reading in which they could be confused. So this
  matcher identifies the phrase from its noun and then takes each slot by
  type, ignoring the connecting words entirely.

  That is the same forgiveness the rest of the language relies on, applied one
  level up — and it means `monthly repayment on $10,000 over 6 years at 6%` and
  `monthly repayment: $10,000, 6 years, 6%` both work without either being
  written down as a pattern.

  ## Which convention the answers use

  All of it — compound interest, interest earned, present value and loan
  repayment — agrees with Soulver to the cent, using the standard amortization
  formula through `Money.Financial.payment/3`: a periodic rate over a periodic
  count. `$10,000 over 6 years at 6%` repaid monthly is $165.73 either way.

  `total repayment` is the monthly payment across every month of the term,
  monthly being the cadence loans are actually repaid on, and `total interest`
  is that total less the principal. `monthly interest` is the *average* monthly
  interest over the life of the loan, which is what Soulver's own
  documentation says it means — real amortized interest falls as the principal
  is paid down.

  """

  alias Reckon.{Lexicon, Percentage, Token}
  alias Reckon.Tree.Build

  @periods_per_year %{
    daily: 365,
    weekly: 52,
    monthly: 12,
    quarterly: 4,
    annually: 1
  }

  @calendar_units ~w(year month week day)

  @type slots :: %{
          principal: Money.t(),
          rate: Percentage.t(),
          years: number(),
          compounding: atom(),
          frequency: atom() | nil
        }

  @doc """
  Recognises a financial phrase in a token stream.

  ### Arguments

  * `tokens` are the tokens for one line.

  ### Returns

  * `{:ok, {:finance, kind, slots}}` when the line names a financial
    calculation and supplies all three slots.

  * `:error` otherwise, which is the common case — the line is then parsed as
    an ordinary expression.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} =
      ...>   Reckon.Tokenizer.tokenize("$1,000 after 3 years at 7%", locale: english)
      iex> {:ok, {:finance, kind, _slots}} = Reckon.Finance.match(tokens, english)
      iex> kind
      :future_value

  """
  @spec match([Token.t()], Reckon.Locales.tag()) ::
          {:ok, Reckon.Tree.t()} | :error
  def match(tokens, locale) when is_list(tokens) do
    words = Enum.flat_map(tokens, &String.split(String.downcase(&1.source)))
    vocabulary = Lexicon.finance(locale)

    with :ok <- one_amount(tokens),
         {:ok, kind} <- kind(asked(tokens, words, vocabulary), vocabulary),
         {:ok, principal} <- take_money(tokens),
         {:ok, rate} <- take_percentage(tokens),
         {:ok, years} <- take_years(tokens) do
      slots = %{
        principal: principal,
        rate: rate,
        years: years,
        compounding: compounding(words, vocabulary),
        frequency: frequency(words, vocabulary) || paid(kind)
      }

      {:ok, Build.finance(kind, slots)}
    end
  end

  # The rate of `15% of $240 + $10 a day for 5 days` is of another amount than the one that
  # is paid by the day.
  defp one_amount(tokens) do
    if Enum.count(tokens, &(&1.kind == :money)) > 1 do
      :error
    else
      :ok
    end
  end

  # `interest` is asked for, `interest on €200,000`, or says what the percentage
  # is, `€200,000 interest 3.5%` and `4% interest`. It does the second beside the
  # percentage and after the amount.
  defp asked(tokens, words, vocabulary) do
    if rate_named?(tokens, words, vocabulary) do
      words -- vocabulary.interest
    else
      words
    end
  end

  defp rate_named?(tokens, words, vocabulary) do
    before = Enum.take_while(tokens, &(&1.kind != :percentage))

    names?(words, vocabulary.rates) or
      (Enum.any?(before, &(&1.kind == :money)) and
         (named_before?(Enum.reverse(before), vocabulary) or
            interest?(Enum.at(tokens, length(before) + 1), vocabulary)))
  end

  # `100万円の利息 2%` asks for the interest of the amount.
  defp named_before?([%Token{} = interest, %Token{said: said} | _before], vocabulary) do
    said != :of and interest?(interest, vocabulary)
  end

  defp named_before?(_amount, _vocabulary) do
    false
  end

  defp interest?(%Token{source: source}, vocabulary) do
    String.downcase(source) in vocabulary.interest
  end

  defp interest?(nil, _vocabulary) do
    false
  end

  # The noun decides the calculation; a frequency qualifier in front of
  # `interest` decides whether it is interest *earned* on savings or interest
  # *paid* on a loan.
  defp kind(words, vocabulary) do
    cond do
      names?(words, vocabulary.repayment) -> {:ok, :repayment}
      names?(words, vocabulary.interest) -> interest_kind(words, vocabulary)
      names?(words, vocabulary.present_value) -> {:ok, :present_value}
      names?(words, vocabulary.loans) -> {:ok, :repayment}
      names?(words, vocabulary.joins) -> {:ok, :future_value}
      true -> :error
    end
  end

  # Interest *earned* on savings, or interest *paid* on a loan. A frequency
  # qualifier — "monthly interest", "total interest" — marks the loan reading.
  defp interest_kind(words, vocabulary) do
    if frequency(words, vocabulary) || names?(words, vocabulary.loans) do
      {:ok, :loan_interest}
    else
      {:ok, :interest}
    end
  end

  # `interest on a $300,000 loan` is all of it, where no month or year is named.
  defp paid(:loan_interest) do
    :total
  end

  defp paid(_kind) do
    nil
  end

  # A form may be more than one word — `present value`, `valeur actuelle` — so
  # the line is searched as a phrase as well as word by word.
  defp names?(words, candidates) do
    phrase = Enum.join(words, " ")

    Enum.any?(candidates, fn candidate ->
      if String.contains?(candidate, " ") do
        String.contains?(phrase, candidate)
      else
        candidate in words
      end
    end)
  end

  defp frequency(words, vocabulary) do
    Enum.find_value(words, fn word ->
      if word in vocabulary.total do
        :total
      else
        Map.get(vocabulary.frequencies, word)
      end
    end)
  end

  # `compounding monthly` overrides the default of yearly compounding.
  defp compounding(words, vocabulary) do
    index = Enum.find_index(words, &(&1 in vocabulary.compounding))

    if is_nil(index) do
      :annually
    else
      Map.get(vocabulary.frequencies, Enum.at(words, index + 1), :annually)
    end
  end

  defp take_money(tokens) do
    case Enum.find(tokens, &(&1.kind == :money)) do
      %Token{value: money} -> {:ok, money}
      nil -> :error
    end
  end

  defp take_percentage(tokens) do
    case Enum.find(tokens, &(&1.kind == :percentage)) do
      %Token{value: value} -> {:ok, Percentage.new(value)}
      nil -> :error
    end
  end

  # A duration is a number beside a calendar unit. Everything is normalised to
  # years because that is the unit interest rates are quoted in.
  defp take_years(tokens) do
    tokens
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.find_value(:error, fn
      [%Token{kind: :number, value: count}, %Token{kind: :unit, value: unit}] ->
        if unit in @calendar_units do
          {:ok, count * years_per(unit)}
        end

      _other ->
        nil
    end)
  end

  defp years_per("year") do
    1
  end

  defp years_per("month") do
    1 / 12
  end

  defp years_per("week") do
    1 / 52
  end

  defp years_per("day") do
    1 / 365
  end

  @doc """
  Evaluates a matched financial phrase.

  ### Arguments

  * `kind` is the calculation, as a `{:finance, kind, amounts}` tree has it.

  * `slots` are the principal, rate, term and compounding frequency.

  ### Returns

  * `{:ok, money}` for the amount calculations.

  * `{:error, reason}` when the figures make no sense — a term of zero years,
    or a rate of zero where the formula divides by it.

  ### Example

      iex> slots = %{
      ...>   principal: Money.new(:USD, 1000),
      ...>   rate: Reckon.Percentage.new(5),
      ...>   years: 2,
      ...>   compounding: :annually
      ...> }
      iex> {:ok, money} = Reckon.Finance.evaluate(:future_value, slots)
      iex> Money.equal?(money, Money.new(:USD, "1102.50"))
      true

  """
  @spec evaluate(atom(), slots()) :: {:ok, Money.t()} | {:error, term()}
  def evaluate(kind, slots)

  def evaluate(:future_value, slots) do
    with {:ok, periods, rate} <- periodic(slots, slots.compounding) do
      {:ok, Money.Financial.future_value(slots.principal, rate, periods)}
    end
  end

  def evaluate(:interest, slots) do
    with {:ok, grown} <- evaluate(:future_value, slots) do
      Money.sub(grown, slots.principal)
    end
  end

  def evaluate(:present_value, slots) do
    with {:ok, periods, rate} <- periodic(slots, slots.compounding) do
      {:ok, Money.Financial.present_value(slots.principal, rate, periods)}
    end
  end

  def evaluate(:repayment, %{frequency: :total} = slots) do
    total_repayment(slots)
  end

  def evaluate(:repayment, slots) do
    with {:ok, periods, rate} <- periodic(slots, slots.frequency || :monthly) do
      {:ok, Money.Financial.payment(slots.principal, rate, periods)}
    end
  end

  def evaluate(:loan_interest, %{frequency: :total} = slots) do
    with {:ok, total} <- total_repayment(slots) do
      Money.sub(total, slots.principal)
    end
  end

  # The average over the life of the loan, not the interest in any particular
  # period — amortized interest falls as the principal is paid down.
  def evaluate(:loan_interest, slots) do
    with {:ok, total} <- total_repayment(slots),
         {:ok, interest} <- Money.sub(total, slots.principal),
         {:ok, periods, _rate} <- periodic(slots, slots.frequency || :monthly) do
      Money.div(interest, periods)
    end
  end

  defp total_repayment(slots) do
    with {:ok, periods, rate} <- periodic(slots, :monthly) do
      slots.principal
      |> Money.Financial.payment(rate, periods)
      |> Money.mult(periods)
    end
  end

  # `Money.Financial` wants a rate per period and a count of periods, so an
  # annual rate over a term in years is divided and multiplied accordingly.
  defp periodic(slots, frequency) do
    per_year = Map.get(@periods_per_year, frequency, 1)
    periods = slots.years * per_year
    rate = Percentage.to_decimal(slots.rate) / per_year

    cond do
      periods <= 0 -> {:error, :term_must_be_positive}
      rate <= 0 -> {:error, :rate_must_be_positive}
      true -> {:ok, whole(periods), rate}
    end
  end

  # The one payment of a term of a month is 1, and not the 1.0 that a twelfth of a year makes
  # of it.
  defp whole(periods) do
    if round(periods) == periods do
      round(periods)
    else
      periods
    end
  end
end
