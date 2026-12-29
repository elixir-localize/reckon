defmodule Reckon.Tree.Amounts do
  @moduledoc false

  # The value of a number, a percentage, an amount or a rate of a tree, which is all that a
  # question with an unknown has beside its unknown.

  alias Localize.Unit
  alias Reckon.{Percentage, Rate, Tree}

  @type value :: number() | Decimal.t() | Percentage.t() | Money.t() | Rate.t() | Unit.t()

  @doc false
  @spec value(Tree.t()) :: value()
  def value({:number, number}) do
    number
  end

  def value({:percent, number}) do
    Percentage.new(number)
  end

  def value({:money, code, number}) do
    money(code, number)
  end

  def value({:div, {:money, code, number}, {:unit, unit}}) do
    %Rate{amount: money(code, number), per: Unit.new!(1, unit)}
  end

  def value({:quantity, number, unit}) do
    Unit.new!(number, unit)
  end

  @doc false
  @spec money(atom(), number() | Decimal.t()) :: Money.t()
  def money(code, number) when is_float(number) do
    Money.new!(code, Decimal.from_float(number))
  end

  def money(code, number) do
    Money.new!(code, number)
  end

  @doc false
  # The amounts of a loan or a deposit. How often interest is added is a name.
  @spec financial(map()) :: map()
  def financial(amounts) do
    amounts
    |> Map.new(fn {name, amount} -> {name, named_or_worth(amount)} end)
    |> Map.put_new(:frequency, nil)
  end

  defp named_or_worth(name) when is_atom(name) do
    name
  end

  defp named_or_worth(amount) do
    value(amount)
  end
end
