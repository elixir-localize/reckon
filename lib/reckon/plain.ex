defmodule Reckon.Plain do
  @moduledoc """
  Reads the many ways of typing a character as the one on a plain keyboard.

  A Japanese or Chinese keyboard types `＄２＋＄３`, with each character as wide
  as the letters around it. A phone has `➕` beside its smileys, a textbook sets
  a quotient as `10 ∕ 2`, and `㎡` is one character. Pasted text has other
  spaces in it: CLDR writes a no-break space between an amount and its currency
  in German, and a spreadsheet puts a tab between its cells. None of them means
  anything different to the reader of a line.

  So a line is read from a copy in which each is plain, and whatever is read
  there is placed in the text as it was written by `original_position/2`.

  ## Where the characters come from

  * **Plus, minus, percent and the colon of a time** — CLDR's lenient parsing
    sets for the root locale, which are the characters `Localize` reads as each.

  * **Units in one character, and half-width katakana** — Unicode's compatibility
    forms: `㎞` is `km`, `℃` is `°C` and `ﾒｰﾄﾙ` is `メートル`.

  * **A raised digit is a power** — `m²` is `m^2`.

  * **An arrow to the right is `->`**, which converts — `5 km → miles`. One that
    begins a line is a bullet.

  * **Several spaces are one**, except those that begin a line.

  * **Multiply, divide, equals, brackets and arrows** — listed here, as CLDR has no set
    of them.

  ## What is left as it is

  * **An en dash** — CLDR has it for a minus, and `Lunch – $12` and
    `9:00 – 17:00` have it for a dash. Between two letters it is a hyphen,
    as in `week–end`.

  * **Full-width punctuation** — `，`, `．`, `：`, `；`, `！`, `？` and `～` belong
    to the prose around them. The first three are plain between two digits, as
    in `９：３０`. So are a colon before a space, where it ends a label, and the
    point of `．５`.

  * **Full-width letters that begin a word** — the `Ｔ` of `Ｔシャツ` is not a
    unit, and `T` by itself is one.

  * **A middle dot between words** — `étudiant·e·s` is French. Between numbers,
    `2 · 3`, it multiplies.

  """

  # The root locale is a file in the Localize package itself. It is read from
  # there and not with `Localize.Locale.load/1`, which looks first in the
  # folder of the application that uses this, and there is no such folder while
  # that application's dependencies compile.
  @root_locale Path.join(
                 Localize.Locale.Provider.default_locale_cache_dir(),
                 Localize.Locale.Provider.locale_file_name(:und)
               )

  @external_resource @root_locale

  %{lenient_parse: %{number: numbers, general: general, date: dates}} =
    @root_locale
    |> File.read!()
    |> :erlang.binary_to_term()

  # Each set is a flat list of characters between brackets.
  members = fn set, except ->
    ~r/[^\s\\\[\]]/u
    |> Regex.scan(set)
    |> List.flatten()
    |> Kernel.--(except)
  end

  # The two emoji are read as signs too, and only after something.
  @plus members.(numbers["+"], ["+", "➕"])
  @minus members.(numbers["_"], ["-", "–", "➖"])
  @percent members.(general["%"], ["%"])
  @colon members.(dates[":"], [":"])

  @times ["∗", "⋅", "·", "∙", "✕", "✖", "⨯", "﹡"]
  @divide ["∕", "⁄", "➗"]

  @arrows ["→", "⇒", "⟶", "⟹", "➔", "➙", "➜", "➝", "➞", "➡"]

  @lookalikes [
                {@arrows, "->"},
                {@plus ++ ["➕"], "+"},
                {@minus ++ ["➖"], "-"},
                {@percent, "%"},
                {@colon, ":"},
                {@times, "*"},
                {@divide, "/"},
                {["–"], "-"},
                {["﹦"], "="},
                {["﹙"], "("},
                {["﹚"], ")"}
              ]
              |> Enum.flat_map(fn {characters, plain} -> Enum.map(characters, &{&1, plain}) end)
              |> Map.new()

  # A character read as its sign wherever it is.
  @anywhere Enum.join(@plus ++ @minus ++ @percent)

  # How far each full-width form is from the ASCII character it is a form of.
  @full_width_offset 0xFEE0

  @raised %{
    "⁰" => "0",
    "¹" => "1",
    "²" => "2",
    "³" => "3",
    "⁴" => "4",
    "⁵" => "5",
    "⁶" => "6",
    "⁷" => "7",
    "⁸" => "8",
    "⁹" => "9",
    "⁺" => "+",
    "⁻" => "-"
  }

  # The full-width forms are `！` to `～`, in the order of ASCII. The emoji may
  # carry the variation selector that asks for a picture, and one that begins a
  # line is a bullet.
  #
  # Everything Unicode calls white space is here too, except the space itself
  # and the newline, which separates one line from the next.
  @written ~r/
    (?<=\S)[^\S\n]{2,}(?=\S)
    | [^\S\x20\n]
    | (?<=[\p{L}\p{N})])[⁺⁻]?[⁰¹²³⁴-⁹]++
    | (?<=\p{Ll})–(?=\p{Latin})
    | [\x{3300}-\x{33FF}℃℉ℓ]
    | [\x{FF61}-\x{FF9F}]++
    | [＂-＋－／-９＜-＞＠［-｀｛-｝]
    | (?<=\p{N})[#{Enum.join(@colon)}，．](?=\p{N})
    | (?<=\p{N})，(?=\s\p{N})
    | (?<![\p{L}\p{N}．])．(?=\p{N})
    | ：(?=\s)
    | (?<=\p{N})[Ａ-Ｚａ-ｚ]++
    | (?<![Ａ-Ｚａ-ｚ])[Ａ-Ｚａ-ｚ]++(?![\p{Han}\p{Katakana}ー])
    | [#{@anywhere}∕⁄∗⋅⨯﹡﹦﹙﹚]
    | (?<=\p{N}|\p{N}\s)[·∙](?=\s*\p{N})
    | (?<!^|^\s)[✕✖➕➖➗#{Enum.join(@arrows)}]\x{FE0F}?
  /xmu

  # `㎡` is written out as `m2`, and its digit is a power.
  @power ~r/(?<=[a-z])\d$/

  @typedoc """
  Where something was replaced, how long it was, and how long it is now, all in
  bytes.
  """
  @type replacement :: {non_neg_integer(), pos_integer(), non_neg_integer()}

  @doc """
  Replaces each character that is another way of typing a plain one.

  ### Arguments

  * `text` is a valid string.

  ### Returns

  * The text with those characters replaced and everything else as it was.

  ### Examples

      iex> Reckon.Plain.plain("99,00\\u00A0€")
      "99,00 €"

      iex> Reckon.Plain.plain("＄２＋＄３")
      "$2+$3"

      iex> Reckon.Plain.plain("5 ㎡")
      "5 m^2"

  """
  @spec plain(String.t()) :: String.t()
  def plain(text) do
    Regex.replace(@written, text, fn written ->
      written
      |> parts()
      |> Enum.map_join(&plain_part/1)
    end)
  end

  @doc """
  Finds what `plain/1` replaces.

  ### Arguments

  * `text` is a valid string.

  ### Returns

  * A list of `t:replacement/0`, in order.

  ### Examples

      iex> Reckon.Plain.replaced("99,00\\u00A0€")
      [{5, 2, 1}]

      iex> Reckon.Plain.replaced("5 ㎡")
      [{2, 3, 3}]

  """
  @spec replaced(String.t()) :: [replacement()]
  def replaced(text) do
    @written
    |> Regex.scan(text, return: :index)
    |> Enum.flat_map(fn [{start, length}] ->
      text
      |> binary_part(start, length)
      |> parts()
      |> replacements(start)
    end)
  end

  @doc """
  Turns a position in the plain copy of a text into the one in the text.

  A position inside what one character was written out as is the end of that
  character.

  ### Arguments

  * `position` is a byte offset into what `plain/1` returned.

  * `replaced` is what `replaced/1` returned for the same text.

  ### Returns

  * The byte offset of the same place in the text as it was written.

  ### Examples

      iex> Reckon.Plain.original_position(6, [{5, 2, 1}])
      7

      iex> Reckon.Plain.original_position(3, [{2, 3, 3}])
      5

  """
  @spec original_position(non_neg_integer(), [replacement()]) :: non_neg_integer()
  def original_position(position, replaced) do
    Enum.reduce(replaced, position, fn {start, written, plain}, position ->
      cond do
        position <= start -> position
        position < start + plain -> start + written
        true -> position + written - plain
      end
    end)
  end

  # A power is one part, however many digits it has, and so are the spaces between two
  # words, and anything else is
  # replaced a character at a time. An emoji and its variation selector are one
  # grapheme, and so are a half-width kana and its voicing mark.
  defp parts(<<first::utf8, _rest::binary>> = written) do
    if Map.has_key?(@raised, <<first::utf8>>) or String.trim(written) == "" do
      [written]
    else
      String.graphemes(written)
    end
  end

  defp replacements(parts, start) do
    {replacements, _finish} =
      Enum.map_reduce(parts, start, fn part, start ->
        length = byte_size(part)
        plain = plain_part(part)

        {{start, length, byte_size(plain)}, start + length}
      end)

    replacements
  end

  defp plain_part(<<codepoint::utf8>>) when codepoint in 0xFF01..0xFF5E do
    <<codepoint - @full_width_offset>>
  end

  defp plain_part(<<codepoint::utf8, _voicing::binary>> = part)
       when codepoint in 0x3300..0x33FF or codepoint in 0xFF61..0xFF9F or
              codepoint in [?℃, ?℉, ?ℓ] do
    part
    |> String.normalize(:nfkc)
    |> String.replace("∕", "/")
    |> String.replace(@power, "^\\0")
  end

  defp plain_part(<<first::utf8, _rest::binary>> = part) do
    first = <<first::utf8>>

    if Map.has_key?(@raised, first) and not Map.has_key?(@lookalikes, part) do
      "^" <> raised(part)
    else
      Map.get(@lookalikes, first, " ")
    end
  end

  defp raised(part) do
    part
    |> String.graphemes()
    |> Enum.map_join(&Map.fetch!(@raised, &1))
  end
end
