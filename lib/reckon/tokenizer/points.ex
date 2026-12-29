defmodule Reckon.Tokenizer.Points do
  @moduledoc false

  # Reads the points the number scanner leaves between digits.
  #
  # The scanner stops a number where the locale's own way of writing one stops,
  # so `1.5` on a German sheet comes back as a 1, a point and a 5, and `1.2.3`
  # on an English one as 1.2, a point and a 3. The parser would take the point
  # for prose and answer with what was before it.
  #
  # A point that can only be a decimal one is read as it, whatever the locale
  # writes. Digits that are no number, or that could be two, are one token
  # which the parser refuses:
  #
  # * `1.2.3`, a version or a date with its year left out.
  #
  # * `1,234.56` where a comma is the decimal mark.
  #
  # * `1.234` where a point is neither mark, as in French. It is a thousand and
  #   more to one reader, and one and a bit to another.
  #
  # * `26.12.`, which is a day where a comma is the decimal mark.

  alias Reckon.Locales

  @type span :: {term(), non_neg_integer() | nil, non_neg_integer() | nil}

  # What the scanner has read before the point: digits, which may be in groups.
  @whole ~r/^\d+(?:\s\d{3})*$/u

  @thousands ~r/^[1-9]\d{0,2}\.\d{3}$/

  @day_and_month ~r/^(?:0?[1-9]|[12]\d|3[01])\.(?:0?[1-9]|1[0-2])$/

  # `0.125` is digits in a group too short to be one, and the scanner gives it
  # back as text.
  @ungrouped ~r/^\d+(?:\.\d+)+$/

  @doc false
  @spec join([span()], String.t()) :: [span()]
  def join([{element, start, length} = span | rest], text) when is_integer(start) do
    if digits?(element) do
      {finish, following} = continued(rest, start + length)
      source = binary_part(text, start, finish - start)

      [read_span(span, source, following) | join(following, text)]
    else
      [span | join(rest, text)]
    end
  end

  def join([span | rest], text) do
    [span | join(rest, text)]
  end

  def join([], _text) do
    []
  end

  defp digits?(element) do
    not is_binary(element) or Regex.match?(@ungrouped, element)
  end

  # Where the digits and points end that begin before `finish`.
  defp continued([{".", finish, 1}, {element, start, length} | rest] = spans, finish)
       when start == finish + 1 do
    if digits?(element) do
      continued(rest, start + length)
    else
      {finish, spans}
    end
  end

  defp continued(rest, finish) do
    {finish, rest}
  end

  # The scanner has read the number already when nothing follows it.
  defp read_span({element, start, length}, source, _following)
       when not is_binary(element) and byte_size(source) == length do
    {element, start, length}
  end

  defp read_span({_element, start, _length}, source, following) do
    {read(source, following), start, byte_size(source)}
  end

  defp read(source, following) do
    [whole | fractions] = String.split(source, ".")

    if match?([_one], fractions) and Regex.match?(@whole, whole) and
         not ambiguous?(source, following) do
      decimal(source)
    else
      {:malformed, source}
    end
  end

  defp ambiguous?(source, following) do
    Regex.match?(@thousands, source) or
      (Regex.match?(@day_and_month, source) and point_first?(following))
  end

  defp point_first?([{text, _start, _length} | _rest]) when is_binary(text) do
    String.starts_with?(text, ".")
  end

  defp point_first?(_following) do
    false
  end

  # Without its spaces it is a number as English writes one.
  defp decimal(source) do
    digits = String.replace(source, ~r/\s/u, "")

    case Localize.Number.Parser.scan(digits, locale: Locales.english()) do
      [number] when not is_binary(number) -> number
      _other -> {:malformed, source}
    end
  end
end
