defmodule Reckon.Magnitude do
  @moduledoc """
  The sizes of number a line is answered with, and the powers that stay within
  them.

  A float holds nothing over about `1.8e308`, and arithmetic that goes past it
  raises. An integer has no such limit, and a power of one can take minutes to
  work out and fill memory while it does. A line can ask for either in a few
  characters, as `1e308 * 10` and `9 ^ 9 ^ 9` do.

  So every number is held between `1.0e-100` and `1.0e100`, or is zero.
  `Reckon.Evaluator` passes each value it reads or works out through `check/1`,
  and two numbers within the range can be multiplied, divided or added without
  leaving what a float holds. A power is the one operation that can, so
  `power/2` looks at the size of the answer before working it out.

  """

  alias Localize.Unit
  alias Reckon.{Percentage, Rate, Token}

  @largest 1.0e100
  @smallest 1.0e-100

  @largest_decimal Decimal.new("1e100")
  @smallest_decimal Decimal.new("1e-100")

  # The powers of ten an answer may be between, with one to spare: a logarithm
  # is rounded, and `check/1` has the last word on the answer itself.
  @most_digits 101

  # 70! is over 1e100.
  @largest_factorial 69

  @doc """
  Whether a value is one a line can be answered with.

  ### Arguments

  * `value` is anything `Reckon.Evaluator.eval/3` can answer with. The numbers
    in a quantity, an amount of money, a percentage and a rate are looked at.
    Everything else is within range.

  ### Returns

  * `{:ok, value}`, or

  * `{:error, :out_of_range}` when a number in it is too large, too close to
    zero, or infinite.

  ### Examples

      iex> Reckon.Magnitude.check(42)
      {:ok, 42}

      iex> Reckon.Magnitude.check(1.0e200)
      {:error, :out_of_range}

  """
  @spec check(value) :: {:ok, value} | {:error, :out_of_range} when value: term()
  def check(value) do
    if within?(value) do
      {:ok, value}
    else
      {:error, :out_of_range}
    end
  end

  @doc """
  Whether the numbers in a line's tokens are ones it can be answered with.

  A phrase about a loan or a percentage does some of its arithmetic while it is
  being recognised, which is before there is a value to look at.

  ### Arguments

  * `tokens` is a list of `t:Reckon.Token.t/0`.

  ### Returns

  * `:ok`, or

  * `{:error, :out_of_range}`.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("2 + 2", locale: english)
      iex> Reckon.Magnitude.check_tokens(tokens)
      :ok

  """
  @spec check_tokens([Token.t()]) :: :ok | {:error, :out_of_range}
  def check_tokens(tokens) when is_list(tokens) do
    if Enum.all?(tokens, &within?(&1.value)) do
      :ok
    else
      {:error, :out_of_range}
    end
  end

  @doc """
  The product of the whole numbers from one to a number.

  ### Arguments

  * `value` is anything `Reckon.Evaluator.eval/3` can answer with.

  ### Returns

  * `{:ok, integer}`, or

  * `{:error, :out_of_range}` when the answer is too large, or

  * `{:error, {:unexpected, "!"}}` for what is not a whole number from zero up.

  ### Examples

      iex> Reckon.Magnitude.factorial(5)
      {:ok, 120}

      iex> Reckon.Magnitude.factorial(70)
      {:error, :out_of_range}

      iex> Reckon.Magnitude.factorial(2.5)
      {:error, {:unexpected, "!"}}

  """
  @spec factorial(term()) ::
          {:ok, pos_integer()} | {:error, :out_of_range | {:unexpected, String.t()}}
  def factorial(value) when is_number(value) and value > @largest_factorial do
    {:error, :out_of_range}
  end

  def factorial(value) when is_number(value) and value >= 0 and trunc(value) == value do
    {:ok, Enum.product(1..trunc(value)//1)}
  end

  def factorial(_value) do
    {:error, {:unexpected, "!"}}
  end

  @doc """
  One number raised to the power of another.

  ### Arguments

  * `base` is a number.

  * `exponent` is a number.

  ### Returns

  * `{:ok, number}`, or

  * `{:error, :division_by_zero}` for zero to a negative power, or

  * `{:error, :not_a_real_number}` for a negative number to a power that is not
    a whole number, such as the square root of `-8`, or

  * `{:error, :out_of_range}` when the answer is too large or too close to zero.

  ### Examples

      iex> Reckon.Magnitude.power(2, 10)
      {:ok, 1024}

      iex> Reckon.Magnitude.power(9, 387_420_489)
      {:error, :out_of_range}

  """
  @spec power(number(), number()) ::
          {:ok, number()} | {:error, :division_by_zero | :not_a_real_number | :out_of_range}
  def power(base, exponent) when base == 0 and exponent < 0 do
    {:error, :division_by_zero}
  end

  def power(base, exponent) when base < 0 and is_float(exponent) do
    if trunc(exponent) == exponent do
      sized_power(base, exponent)
    else
      {:error, :not_a_real_number}
    end
  end

  def power(base, exponent) when is_number(base) and is_number(exponent) do
    sized_power(base, exponent)
  end

  defp sized_power(base, exponent) do
    if within?(base) and within?(exponent) and digits(base, exponent) < @most_digits do
      base
      |> raise_to(exponent)
      |> check()
    else
      {:error, :out_of_range}
    end
  end

  # How many powers of ten the answer is away from one, in either direction.
  # Zero has no logarithm, and zero to any power is zero or one.
  defp digits(base, _exponent) when base == 0 do
    0
  end

  defp digits(base, exponent) do
    abs(:math.log10(abs(base)) * exponent)
  end

  defp raise_to(base, exponent)
       when is_integer(base) and is_integer(exponent) and exponent >= 0 do
    Integer.pow(base, exponent)
  end

  defp raise_to(base, exponent) do
    :math.pow(base, exponent)
  end

  defp within?(value) when is_number(value) do
    value == 0 or (abs(value) >= @smallest and abs(value) <= @largest)
  end

  # An infinite amount of money is what a loan of enough years comes to.
  defp within?(%Decimal{coef: coefficient}) when not is_integer(coefficient) do
    false
  end

  defp within?(%Decimal{coef: 0}) do
    true
  end

  defp within?(%Decimal{} = value) do
    size = Decimal.abs(value)

    not Decimal.gt?(size, @largest_decimal) and not Decimal.lt?(size, @smallest_decimal)
  end

  defp within?(%Unit{value: value}) do
    within?(value)
  end

  defp within?(%Money{amount: amount}) do
    within?(amount)
  end

  defp within?(%Percentage{value: value}) do
    within?(value)
  end

  defp within?(%Rate{amount: amount, per: per}) do
    within?(amount) and within?(per)
  end

  defp within?([_ | _] = values) do
    Enum.all?(values, &within?/1)
  end

  defp within?(_not_a_number) do
    true
  end
end
