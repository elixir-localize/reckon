defmodule Reckon.Tokenizer.LengthMarks do
  @moduledoc false

  # The marks for feet and inches, put into words before a line is scanned:
  # `5'3"`, `6'2`, `8' x 10'`, and the same with the typographic marks.
  #
  # The apostrophe of a Swiss thousand, `1'234'567`, is taken out here as well.
  # Nobody means anything else by one before three digits, so it is read on
  # every sheet.
  #
  # They are quotation marks and apostrophes far more often. One is a unit only
  # straight after a number, where no quotation is open, and where no letter
  # comes next: not in `"5" + 3`, `the '90s` or `the 5's`. The
  # marks after a degree sign are parts of a degree.

  alias Reckon.Plain

  @mark ~r/['’‘′"“”„″]/u
  @feet ~w(' ’ ‘ ′)

  @opens ~r/(?:^|[\s(\[])$/u

  # A number, and what may be in front of it, which is not a letter, a currency
  # sign or a point.
  @after_number ~r/(?:^|[\s(+\-*\/×x=:'’‘′])[\d.,\/]*[\d½¼¾⅛⅜⅝⅞]$/u
  @after_degrees ~r/°[\d\s.,'’′]*$/u

  @before_more ~r/^(?:$|[\s)+*\/×÷,;.:=^–−-]|x\s*\d)/u

  @thousands_before ~r/(?:^|[^\d.,'’\p{L}])\d{1,3}(?:['’]\d{3})*$/u
  @thousands_after ~r/^\d{3}(?:['’]\d{3})*(?!\d|['’]\d)/u

  # `5'-3"` is how a builder writes five foot three.
  @hyphenated ~r/^-(?=\d+(?:[.\/]\d+|\s+\d+\/\d+)?["”″])/u
  @marked_inches ~r/^\s*\d+(?:[.\/]\d+|\s+\d+\/\d+)?["”″]/u

  # `3 1/2"`. The slash would divide by the inches.
  @fraction ~r/(?:(\d{1,4})\s+)?(\d{1,3})\/([1-9]\d{0,2})$/

  # `6'2`, short of a whole foot.
  @bare_inches ~r/^(?:\d|1[01])(?=$|[\s)+*\/×,;])(?!\s+\d+\/\d)/u

  @doc false
  @spec words(String.t()) :: {String.t(), [Plain.replacement()]}
  def words(text) do
    {replacements, _open} =
      @mark
      |> Regex.scan(text, return: :index)
      |> Enum.flat_map_reduce(MapSet.new(), fn [{start, length}], open ->
        mark(binary_part(text, start, length), start, text, open)
      end)

    written(replacements, text)
  end

  # What the mark is replaced by, and which quotations are open after it.
  defp mark(mark, start, text, open) do
    before = binary_part(text, 0, start)
    finish = start + byte_size(mark)
    rest = binary_part(text, finish, byte_size(text) - finish)

    if mark in ["'", "’"] and thousands?(before, rest) do
      {[{start, byte_size(mark), ""}], open}
    else
      quotation_or_unit(kind(mark), before, byte_size(mark), rest, open)
    end
  end

  defp quotation_or_unit(kind, before, length, rest, open) do
    cond do
      Regex.match?(@opens, before) and Regex.match?(~r/^\S/u, rest) ->
        {[], MapSet.put(open, kind)}

      MapSet.member?(open, kind) and not letters_around?(before, rest) ->
        {[], MapSet.delete(open, kind)}

      Regex.match?(@after_number, before) and not Regex.match?(@after_degrees, before) ->
        {unit(kind, before, length, rest), open}

      true ->
        {[], open}
    end
  end

  defp thousands?(before, rest) do
    Regex.match?(@thousands_after, rest) and Regex.match?(@thousands_before, before)
  end

  defp kind(mark) when mark in @feet do
    :feet
  end

  defp kind(_mark) do
    :inches
  end

  # The apostrophe of `John's` closes nothing.
  defp letters_around?(before, rest) do
    Regex.match?(~r/\p{L}$/u, before) and Regex.match?(~r/^\p{L}/u, rest)
  end

  defp unit(:feet, before, length, rest) do
    start = byte_size(before)

    cond do
      Regex.match?(@hyphenated, rest) ->
        [{start, length + 1, "feet "}]

      Regex.match?(@marked_inches, rest) or Regex.match?(@before_more, rest) ->
        [{start, length, "feet "}]

      true ->
        bare_inches(Regex.run(@bare_inches, rest), start, length)
    end
  end

  defp unit(:inches, before, length, rest) do
    if Regex.match?(@before_more, rest) do
      fraction(Regex.run(@fraction, before), before) ++ [{byte_size(before), length, "inches "}]
    else
      []
    end
  end

  defp fraction([written, whole, part, parts], before) do
    amount = whole_inches(whole) + String.to_integer(part) / String.to_integer(parts)
    length = byte_size(written)

    [{byte_size(before) - length, length, Float.to_string(Float.round(amount, 6))}]
  end

  defp fraction(nil, _before) do
    []
  end

  defp whole_inches("") do
    0
  end

  defp whole_inches(whole) do
    String.to_integer(whole)
  end

  defp bare_inches([inches], start, length) do
    [{start, length, "feet "}, {start + length, byte_size(inches), inches <> "inches "}]
  end

  defp bare_inches(nil, _start, _length) do
    []
  end

  defp written(replacements, text) do
    {parts, last} =
      Enum.map_reduce(replacements, 0, fn {start, length, word}, cursor ->
        {[binary_part(text, cursor, start - cursor), word], start + length}
      end)

    rest = binary_part(text, last, byte_size(text) - last)
    replaced = Enum.map(replacements, fn {at, length, word} -> {at, length, byte_size(word)} end)

    {IO.iodata_to_binary([parts, rest]), replaced}
  end
end
