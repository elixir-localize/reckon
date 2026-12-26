defmodule Reckon.Spaces do
  @moduledoc """
  Reads every kind of space as the one on the keyboard.

  Text that is pasted rather than typed has other spaces in it. CLDR writes a
  no-break space between an amount and its currency in German and a narrow one
  between the digits of a French number, so an answer copied from a sheet holds
  both, and a spreadsheet puts a tab between its cells. None of them means
  anything different to the reader of a line.

  So a line is read from a copy in which each is a plain space, and whatever is
  read there is placed in the text as it was written by `original_position/2`.

  """

  # Everything Unicode calls white space, except the space itself and the
  # newline, which separates one line from the next.
  @other_space ~r/[^\S \n]/u

  @doc """
  Replaces each space that is not a plain one with a plain one.

  ### Arguments

  * `text` is a valid string.

  ### Returns

  * The text with as many characters as before, of which only spaces differ.

  ### Example

      iex> Reckon.Spaces.plain("99,00\\u00A0€")
      "99,00 €"

  """
  @spec plain(String.t()) :: String.t()
  def plain(text) do
    Regex.replace(@other_space, text, " ")
  end

  @doc """
  Finds the spaces that `plain/1` replaces.

  ### Arguments

  * `text` is a valid string.

  ### Returns

  * A list of `{start, length}` in bytes, in order.

  ### Example

      iex> Reckon.Spaces.replaced("99,00\\u00A0€")
      [{5, 2}]

  """
  @spec replaced(String.t()) :: [{non_neg_integer(), pos_integer()}]
  def replaced(text) do
    @other_space
    |> Regex.scan(text, return: :index)
    |> Enum.map(fn [span] -> span end)
  end

  @doc """
  Turns a position in the plain copy of a text into the one in the text.

  ### Arguments

  * `position` is a byte offset into what `plain/1` returned.

  * `replaced` is what `replaced/1` returned for the same text.

  ### Returns

  * The byte offset of the same place in the text as it was written.

  ### Example

      iex> Reckon.Spaces.original_position(6, [{5, 2}])
      7

  """
  @spec original_position(non_neg_integer(), [{non_neg_integer(), pos_integer()}]) ::
          non_neg_integer()
  def original_position(position, replaced) do
    Enum.reduce(replaced, position, fn {start, length}, position ->
      if start < position do
        position + length - 1
      else
        position
      end
    end)
  end
end
