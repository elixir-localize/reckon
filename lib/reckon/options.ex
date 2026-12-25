defmodule Reckon.Options do
  @moduledoc """
  The options a caller passed, where they are ones that can be read.

  A sheet is read on the render path of a live document, and its options may
  come from a browser or a saved file. So what cannot be read is left out, as
  a locale nobody has heard of is, and the default is used in its place.

  """

  @doc """
  The named options out of a caller's list.

  ### Arguments

  * `options` is what the caller passed, which should be a keyword list.

  * `names` is a list of the option names wanted.

  ### Returns

  * A keyword list. It is empty when `options` is not a keyword list.

  ### Examples

      iex> Reckon.Options.take([locale: :de, colour: :red], [:locale])
      [locale: :de]

      iex> Reckon.Options.take(nil, [:locale])
      []

  """
  @spec take(term(), [atom()]) :: Keyword.t()
  def take(options, names) do
    if Keyword.keyword?(options) do
      Keyword.take(options, names)
    else
      []
    end
  end
end
