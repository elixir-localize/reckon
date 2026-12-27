defmodule Reckon.Aggregate do
  @moduledoc false

  # What several values come to together: the total, the average, the median, the
  # least and the greatest of the lines of a sheet, or of the values listed on one
  # line, `average of 10, 20 and 30`.

  alias Localize.Unit

  @type value :: number() | Decimal.t() | Unit.t() | Money.t()

  # The whole numbers from one to another, `sum of 1 to 100`, which are as far
  # apart as they are written and so are never listed.
  @doc false
  @spec through(Reckon.Lexicon.aggregate(), integer(), integer()) :: {:ok, number()}
  def through(:sum, from, to) do
    {:ok, div((from + to) * (to - from + 1), 2)}
  end

  def through(:minimum, from, _to) do
    {:ok, from}
  end

  def through(:maximum, _from, to) do
    {:ok, to}
  end

  def through(wanted, from, to) when wanted in [:average, :median] do
    {:ok, (from + to) / 2}
  end

  # Three shapes combine: numbers, quantities of one kind, and money. Anything
  # else is a page of unlike things, and a page of unlike things has no answer
  # — not a partial one taken over whichever values happened to agree with the
  # topmost line.
  @doc false
  @spec combine([value()], Reckon.Lexicon.aggregate(), Reckon.Locales.tag(), map()) ::
          value() | nil
  def combine([], _function, _locale, _rates) do
    nil
  end

  def combine(values, :sum, locale, rates) do
    add_together(values, locale, rates)
  end

  # The average is the sum shared out, so it is exactly as answerable as the
  # sum: a page that will not add will not average either, and one that adds
  # in the reader's currency averages in it too.
  def combine(values, :average, locale, rates) do
    mean(values, locale, rates)
  end

  # The median needs an order rather than a sum, and an order over money or
  # quantities means putting them in one currency or one unit first. An even
  # count has no middle value, so it takes the mean of the two either side —
  # which is the usual convention and the only one that does not silently
  # prefer the lower half.
  def combine(values, :median, locale, rates) do
    case ordered(values, locale, rates) do
      {:ok, sorted} -> middle(sorted, locale, rates)
      :error -> nil
    end
  end

  # The smallest and largest come out of the same ordering, and out of it
  # already converted — the smallest of a metre and 50 cm is half a metre,
  # written in the unit the sheet chose, exactly as the sum and the median
  # are.
  def combine(values, :minimum, locale, rates) do
    end_of(values, locale, rates, &List.first/1)
  end

  def combine(values, :maximum, locale, rates) do
    end_of(values, locale, rates, &List.last/1)
  end

  # Counting asks nothing of the values but that they be entries, so it
  # answers where the others refuse: a page of metres and kilograms has no
  # total and no middle, and still plainly has two things on it.
  #
  # What it counts is what the others use, which is what keeps the sum shared
  # out by the count equal to the average. A date is not an entry here for the
  # same reason it is not part of the total.
  def combine(values, :count, _locale, _rates) do
    length(values)
  end

  defp end_of(values, locale, rates, pick) do
    case ordered(values, locale, rates) do
      {:ok, sorted} -> pick.(sorted)
      :error -> nil
    end
  end

  defp middle(values, locale, rates) do
    count = length(values)
    above = div(count, 2)

    if rem(count, 2) == 1 do
      Enum.at(values, above)
    else
      values
      |> Enum.slice(above - 1, 2)
      |> mean(locale, rates)
    end
  end

  defp mean(values, locale, rates) do
    total = add_together(values, locale, rates)

    if not is_nil(total) do
      divide(total, length(values))
    end
  end

  # Dividing is how both an average and an even median are finished, and each
  # shape has its own arithmetic for it. Money keeps more decimal places than
  # its currency shows; the formatter rounds, so the sheet reports a currency
  # amount rather than a repeating fraction.
  defp divide(value, count) when is_number(value) do
    value / count
  end

  defp divide(%Unit{} = unit, count) do
    unwrap(Unit.Math.div(unit, count))
  end

  defp divide(%Money{} = money, count) do
    unwrap(Money.div(money, count))
  end

  defp unwrap({:ok, value}) do
    value
  end

  defp unwrap({:error, _reason}) do
    nil
  end

  # Sorting is only defined within a shape, and only once the values are
  # commensurable: euros and dollars compare after conversion, metres and
  # centimetres after conversion, and metres and kilograms not at all.
  defp ordered(values, locale, rates) do
    cond do
      Enum.all?(values, &is_number/1) -> {:ok, Enum.sort(values)}
      Enum.all?(values, &match?(%Unit{}, &1)) -> order_units(values)
      Enum.all?(values, &match?(%Money{}, &1)) -> order_money(values, locale, rates)
      true -> :error
    end
  end

  # Converted into the first answer's unit, for the same reason the sum is: it
  # is the sheet's own way of writing this measure. A unit whose value is a
  # list — `5 foot 10 inch` — has no single number to order by and refuses.
  defp order_units([first | _rest] = values) do
    case convert_each(values, &Unit.convert(&1, first.name)) do
      {:ok, converted} -> ordered_units(converted)
      _unconvertible -> :error
    end
  end

  defp ordered_units(converted) do
    if Enum.all?(converted, &comparable_amount?/1) do
      {:ok, Enum.sort_by(converted, &decimal(&1.value), {:asc, Decimal})}
    else
      :error
    end
  end

  # A page in one currency is ordered in it. A page in several is ordered in
  # the reader's own, which is the currency its median will be reported in —
  # ordering in one and answering in another could put the answer out of step
  # with the values it came from.
  defp order_money(values, locale, rates) do
    if one_currency?(values) do
      {:ok, sort_money(values)}
    else
      currency = reporting_currency(values, locale)

      case convert_each(values, &Money.to_currency(&1, currency, rates)) do
        {:ok, converted} -> {:ok, sort_money(converted)}
        :error -> :error
      end
    end
  end

  # The reader's own currency, or the topmost value's where the locale names
  # none — a page still has to be put in some one currency to be ordered.
  defp reporting_currency([first | _rest], locale) do
    case Localize.Currency.currency_from_locale(locale) do
      {:ok, currency} -> currency
      {:error, _reason} -> first.currency
    end
  end

  defp sort_money(values) do
    Enum.sort_by(values, & &1.amount, {:asc, Decimal})
  end

  # All or nothing. A median taken over the subset that happened to convert is
  # the median of a different page.
  defp convert_each(values, conversion) do
    Enum.reduce_while(values, {:ok, []}, fn value, {:ok, converted} ->
      case conversion.(value) do
        {:ok, value} -> {:cont, {:ok, converted ++ [value]}}
        {:error, _reason} -> {:halt, :error}
      end
    end)
  end

  defp comparable_amount?(%Unit{value: value}) do
    is_number(value) or match?(%Decimal{}, value)
  end

  defp decimal(%Decimal{} = value) do
    value
  end

  defp decimal(value) when is_integer(value) do
    Decimal.new(value)
  end

  defp decimal(value) when is_float(value) do
    Decimal.from_float(value)
  end

  defp add_together(values, locale, rates) do
    cond do
      Enum.all?(values, &is_number/1) -> Enum.sum(values)
      Enum.all?(values, &match?(%Unit{}, &1)) -> add_units(values)
      Enum.all?(values, &match?(%Money{}, &1)) -> add_money(values, locale, rates)
      true -> nil
    end
  end

  # Same category or no total. `Unit.Math.add/2` is the authority on that, and
  # it converts as it goes, so metres and centimetres come out as one length
  # and metres and kilograms come out as nothing.
  #
  # The result takes the first answer's unit, which is the sheet's own choice
  # of how to write this measure rather than one made for it.
  defp add_units([first | rest]) do
    Enum.reduce_while(rest, first, fn unit, total ->
      case Unit.Math.add(total, unit) do
        {:ok, sum} -> {:cont, sum}
        {:error, _reason} -> {:halt, nil}
      end
    end)
  end

  # No rates is an empty map rather than an error, because `Money.sum/2` refuses
  # outright when handed `{:error, _}` — including for a list in one currency,
  # which needs no rate at all. A sheet of dollars still totals on a machine
  # that has never fetched a rate; only a sheet of dollars *and* euros cannot.
  @doc false
  @spec latest_rates() :: %{atom() => Decimal.t()}
  def latest_rates do
    case Money.ExchangeRates.latest_rates() do
      {:ok, rates} -> rates
      {:error, _reason} -> %{}
    end
  end

  # `Money.sum/2` converts each amount into the first one's currency, using the
  # rates already cached for `EUR 200 in AUD`. With no rate for a currency on
  # the page it returns an error, and then there is no total.
  defp add_money(values, locale, rates) do
    case Money.sum(values, rates) do
      {:ok, sum} -> in_readers_currency(sum, values, locale, rates)
      {:error, _reason} -> nil
    end
  end

  # Where a sheet used one currency throughout, that is what it is about and
  # the sum is already in it — converting a page of euros into pounds would be
  # answering a question nobody asked, and would need a rate to do it.
  #
  # Where a sheet mixed them, `Money.sum/2` reports in whichever currency the
  # topmost line happened to use, and that is an accident of line order. The
  # reader's own currency is the one non-arbitrary answer.
  defp in_readers_currency(sum, values, locale, rates) do
    if one_currency?(values) do
      sum
    else
      convert(sum, Localize.Currency.currency_from_locale(locale), rates)
    end
  end

  defp one_currency?(values) do
    match?([_one], Enum.uniq_by(values, & &1.currency))
  end

  # A total that cannot be restated in the reader's currency is still a correct
  # total, so it is reported as it stands rather than withheld.
  defp convert(sum, {:ok, currency}, rates) do
    case Money.to_currency(sum, currency, rates) do
      {:ok, converted} -> converted
      {:error, _reason} -> sum
    end
  end

  defp convert(sum, _no_currency, _rates) do
    sum
  end
end
