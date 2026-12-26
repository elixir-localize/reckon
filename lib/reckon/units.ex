defmodule Reckon.Units do
  @moduledoc """
  Which unit names are also ordinary words.

  What a unit is called in each language is `Almanac.Units`, and
  the English abbreviations and aliases are Unity's. This is the part that is
  about reading a line: whether a word that could be a unit was meant as one.

  """

  # Real units whose names are also ordinary English words. `cup` is a cooking
  # measure and a thing you drink from; `stone` weighs fourteen pounds and sits
  # in a garden; `point` is 1/72 inch and is also what somebody scores.
  #
  # Unity is right to have every one of them — `2 cups to mL` and `11 stone to
  # kg` are real conversions, and narrowing its vocabulary would break those
  # for every consumer. The problem is only ever in prose: `hotel * 3 nights`
  # answered `360 nights`, and `500 + 300 points` refused outright, because a
  # notepad line mixes arithmetic with words and these words lost the toss.
  #
  # So the reading is decided per line rather than per word — see
  # `Reckon.Tokenizer`. This list is what that decision applies to.
  #
  # English only. The ambiguity is a property of the language, not of the unit:
  # a German writes `Nächte`, which is nothing like `Nacht` the unit, and the
  # CLDR display-name index is not consulted for English at all.
  @everyday ~w(
    bar bars
    bit bits
    cup cups
    drop drops
    item items
    knot knots
    night nights
    part parts
    point points
    stone stones
  )

  # The ones that only measure. The others also count, and a count is a number:
  # `3 nights` is what a room rate is multiplied by.
  @measures ~w(cup cups knot knots stone stones)

  @doc """
  Whether a unit name is also an ordinary English word.

  ### Arguments

  * `name` is the word to test.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> Reckon.Units.everyday?("nights")
      true

      iex> Reckon.Units.everyday?("kilometer")
      false

  """
  @spec everyday?(String.t()) :: boolean()
  def everyday?(name) when is_binary(name) do
    String.downcase(name) in @everyday
  end

  @doc """
  Whether an everyday word measures something and does not count it.

  ### Arguments

  * `name` is the word to test.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> Reckon.Units.measure?("cups")
      true

      iex> Reckon.Units.measure?("nights")
      false

  """
  @spec measure?(String.t()) :: boolean()
  def measure?(name) when is_binary(name) do
    String.downcase(name) in @measures
  end
end
