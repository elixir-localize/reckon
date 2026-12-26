defmodule Reckon.Plain do
  @moduledoc """
  Reads the many ways of typing a character as the one on a plain keyboard.

  A Japanese or Chinese keyboard types `＄２＋＄３`, with each character as wide
  as the letters around it. A phone has `➕` beside its smileys, and a textbook
  sets a quotient as `10 ∕ 2`. Pasted text has other spaces in it: CLDR writes a
  no-break space between an amount and its currency in German, and a
  spreadsheet puts a tab between its cells. None of them means anything
  different to the reader of a line.

  So a line is read from a copy in which each is the plain character, and
  whatever is read there is placed in the text as it was written by
  `original_position/2`.

  ## What is left as it is

  * **Full-width punctuation** — `，`, `．`, `：`, `；`, `！`, `？` and `～` belong
    to the prose around them. The first three are plain between two digits, as
    in `９：３０`, and a colon is before a space, where it ends a label.

  * **Full-width letters that begin a word** — the `Ｔ` of `Ｔシャツ` is not a
    unit, and `T` by itself is one.

  * **A middle dot between words** — `étudiant·e·s` is French. Between numbers,
    `2 · 3`, it multiplies.

  """

  # What a character is to be read as is one byte long, which is what
  # `original_position/2` counts on.
  @lookalikes %{
    "∕" => "/",
    "⁄" => "/",
    "➗" => "/",
    "∗" => "*",
    "⋅" => "*",
    "·" => "*",
    "∙" => "*",
    "✕" => "*",
    "✖" => "*",
    "⨯" => "*",
    "﹡" => "*",
    "➕" => "+",
    "﹢" => "+",
    "➖" => "-",
    "﹣" => "-",
    "‐" => "-",
    "‑" => "-",
    "﹦" => "=",
    "﹪" => "%",
    "﹙" => "(",
    "﹚" => ")"
  }

  # How far each full-width form is from the ASCII character it is a form of.
  @full_width_offset 0xFEE0

  # The full-width forms are `！` to `～`, in the order of ASCII. The emoji may
  # carry the variation selector that asks for a picture, and one that begins a
  # line is a bullet.
  #
  # Everything Unicode calls white space is here too, except the space itself
  # and the newline, which separates one line from the next.
  @written ~r/
    [^\S\x20\n]
    | [＂-＋－／-９＜-＞＠［-｀｛-｝]
    | (?<=\p{N})[：，．](?=\p{N})
    | (?<=\p{N})，(?=\s\p{N})
    | ：(?=\s)
    | (?<=\p{N})[Ａ-Ｚａ-ｚ]++
    | (?<![Ａ-Ｚａ-ｚ])[Ａ-Ｚａ-ｚ]++(?![\p{Han}\p{Katakana}])
    | [∕⁄∗⋅⨯﹡﹢﹣‐‑﹦﹪﹙﹚]
    | (?<=\p{N}|\p{N}\s)[·∙](?=\s*\p{N})
    | (?<!^|^\s)[✕✖➕➖➗]\x{FE0F}?
  /xmu

  @doc """
  Replaces each character that is another way of typing a plain one.

  ### Arguments

  * `text` is a valid string.

  ### Returns

  * The text with those characters replaced, each by one that is a single byte
    long, and everything else as it was.

  ### Examples

      iex> Reckon.Plain.plain("99,00\\u00A0€")
      "99,00 €"

      iex> Reckon.Plain.plain("＄２＋＄３")
      "$2+$3"

  """
  @spec plain(String.t()) :: String.t()
  def plain(text) do
    Regex.replace(@written, text, &plain_characters/1)
  end

  @doc """
  Finds the characters that `plain/1` replaces.

  ### Arguments

  * `text` is a valid string.

  ### Returns

  * A list of `{start, length}` in bytes, in order, one for each character that
    is replaced.

  ### Example

      iex> Reckon.Plain.replaced("99,00\\u00A0€")
      [{5, 2}]

  """
  @spec replaced(String.t()) :: [{non_neg_integer(), pos_integer()}]
  def replaced(text) do
    @written
    |> Regex.scan(text, return: :index)
    |> Enum.flat_map(fn [{start, length}] ->
      text
      |> binary_part(start, length)
      |> spans(start)
    end)
  end

  @doc """
  Turns a position in the plain copy of a text into the one in the text.

  ### Arguments

  * `position` is a byte offset into what `plain/1` returned.

  * `replaced` is what `replaced/1` returned for the same text.

  ### Returns

  * The byte offset of the same place in the text as it was written.

  ### Example

      iex> Reckon.Plain.original_position(6, [{5, 2}])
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

  # Only full-width letters are matched several at a time. An emoji and its
  # variation selector are one grapheme, and are replaced as one.
  defp plain_characters(written) do
    written
    |> String.graphemes()
    |> Enum.map_join(&plain_character/1)
  end

  defp spans(written, start) do
    {spans, _finish} =
      written
      |> String.graphemes()
      |> Enum.map_reduce(start, fn grapheme, start ->
        length = byte_size(grapheme)

        {{start, length}, start + length}
      end)

    spans
  end

  defp plain_character(<<codepoint::utf8>>) when codepoint in 0xFF01..0xFF5E do
    <<codepoint - @full_width_offset>>
  end

  defp plain_character(<<first::utf8, _selector::binary>>) do
    Map.get(@lookalikes, <<first::utf8>>, " ")
  end
end
