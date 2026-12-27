defmodule Reckon.SalesTax do
  @moduledoc """
  VAT, GST, sales tax — a percentage that does not behave like one.

  ## Why this is not just a `Reckon.Percentage`

  Taking tax *off* a price is not subtracting a percentage. A gross price of
  £300 that includes 15% VAT had a net price of £260.87, because £300 is
  115% of the net — so the operation is division by 1.15, not subtraction of
  15%. Subtracting would give £255, which is wrong by £5.87 and wrong in a way
  nobody notices until an invoice disagrees.

  That single asymmetry is why sales tax is its own type. Everything else
  follows from which side of the phrase the tax appears on:

  | Phrase | Answer at 15% | Meaning |
  |---|---|---|
  | `$300 + VAT` | `$345.00` | add tax to a net price |
  | `$300 - VAT` | `$260.87` | recover the net price from a gross one |
  | `VAT on $300` | `$45.00` | the tax a net price attracts |
  | `VAT off $300` | `$260.87` | the net price inside a gross one |
  | `VAT of $300` | `$39.13` | the tax already inside a gross price |

  Note that `VAT on $300` and `VAT of $300` differ: the first treats $300 as
  net, the second as gross. Both readings are in use, and Soulver documents
  both, so the preposition has to carry the distinction.

  ## The rate is declared in the sheet

      VAT = 25%
      VAT on $300

  There is no default rate and no configured one. Rates vary by country and,
  in the United States, by state, so any value picked here would be wrong
  for most people — and wrong silently, since `$0.00` reads like an answer
  rather than like a missing setting.

  Nor does the rate belong in application config, which would make the same
  sheet mean different things on different deployments. A pad is shared by
  URL and opened by somebody else; it has to carry everything its answers
  depend on. Until a line declares the rate, tax phrases refuse.

  """

  alias Reckon.{Lexicon, Locales}

  alias Reckon.Percentage

  defstruct [:name, :rate]

  @type t :: %__MODULE__{name: String.t(), rate: Percentage.t() | nil}

  @doc """
  Returns the tax a word names, with no rate until the sheet declares one.

  ### Arguments

  * `word` is the word naming the tax, as written.

  ### Returns

  * A `t:Reckon.SalesTax.t/0` whose `:rate` is `nil`.

  ### Example

      iex> Reckon.SalesTax.named("VAT")
      %Reckon.SalesTax{name: "VAT", rate: nil}

  """
  @spec named(String.t()) :: t()
  def named(word) when is_binary(word) do
    %__MODULE__{name: word, rate: nil}
  end

  @doc """
  Whether a word names a sales tax.

  ### Arguments

  * `word` is the word to test.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> Reckon.SalesTax.names_tax?("VAT")
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.SalesTax.names_tax?("MwSt", german)
      true

      iex> Reckon.SalesTax.names_tax?("breakfast")
      false

  """
  @spec names_tax?(String.t(), Locales.tag()) :: boolean()
  def names_tax?(word, locale) when is_binary(word) do
    Lexicon.tax?(word, locale)
  end

  @doc """
  The multiplier a net price is scaled by to include tax — 1.15 at 15%.

  ### Arguments

  * `tax` is the sales tax.

  ### Returns

  * A number.

  ### Example

      iex> Reckon.SalesTax.gross_multiplier(%Reckon.SalesTax{
      ...>   name: "VAT",
      ...>   rate: Reckon.Percentage.new(15)
      ...> })
      1.15

  """
  @spec gross_multiplier(t()) :: float()
  def gross_multiplier(%__MODULE__{rate: %Percentage{} = rate}) do
    1 + Percentage.to_decimal(rate)
  end
end
