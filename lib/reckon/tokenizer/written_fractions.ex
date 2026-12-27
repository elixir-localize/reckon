defmodule Reckon.Tokenizer.WrittenFractions do
  @moduledoc false

  # Fractions written with a slash: `1/2 cup`, `3/4 kg`, `1/2 EUR`, `1 1/2 cups`.
  #
  # `1/2` alone is a division and has the same answer. Before a unit or a
  # currency it is not one, since `1/2 kg` is half a kilogram and not a half per
  # kilogram. A larger number below the line is more often a rate, as the `8/100
  # km` of a car is, and so is a larger number above it, as in `60/2 hours`.

  alias Reckon.{Currency, Lexicon, Locales, Token}

  @largest_below 64
  @largest_before 999

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    joined(tokens, nil, locale)
  end

  defp joined(
         [
           %Token{kind: :number, value: whole} = number,
           %Token{kind: :number, value: above} = top,
           %Token{value: :divide, source: "/"} = line,
           %Token{kind: :number, value: below} = bottom | rest
         ],
         previous,
         locale
       )
       when is_integer(whole) and whole in 1..@largest_before and is_integer(above) and
              is_integer(below) do
    if fraction?(top, line, bottom) and not Token.flush?(number, top) and
         not divides?(previous) and not divided?(rest) do
      fraction = written([number, top, line, bottom], whole + above / below)

      [fraction | joined(rest, fraction, locale)]
    else
      [number | joined([top, line, bottom | rest], number, locale)]
    end
  end

  defp joined(
         [
           %Token{kind: :number, value: above} = top,
           %Token{value: :divide, source: "/"} = line,
           %Token{kind: :number, value: below} = bottom | rest
         ],
         previous,
         locale
       )
       when is_integer(above) and is_integer(below) do
    if fraction?(top, line, bottom) and not divides?(previous) and counted?(rest, locale) do
      fraction = written([top, line, bottom], above / below)

      [fraction | joined(rest, fraction, locale)]
    else
      [top | joined([line, bottom | rest], top, locale)]
    end
  end

  defp joined([token | rest], _previous, locale) do
    [token | joined(rest, token, locale)]
  end

  defp joined([], _previous, _locale) do
    []
  end

  defp fraction?(top, line, bottom) do
    top.value > 0 and top.value < bottom.value and bottom.value <= @largest_below and
      Token.flush?(top, line) and Token.flush?(line, bottom)
  end

  # `$1/2 kg` is a price, `5/1/2` is a sum and `2 1/2` was read already.
  defp divides?(%Token{kind: kind, value: value}) do
    kind in [:number, :currency] or value == :divide
  end

  defp divides?(nil) do
    false
  end

  defp divided?([%Token{value: :divide} | _rest]) do
    true
  end

  defp divided?(_tokens) do
    false
  end

  defp counted?([%Token{kind: kind} | _rest], _locale) when kind in [:unit, :currency] do
    true
  end

  defp counted?([%Token{source: "%"} | _rest], _locale) do
    true
  end

  defp counted?([%Token{kind: :word, source: source} = word | rest], locale) do
    Token.is?(word, :unit) or match?({:ok, _scale}, Lexicon.scale(source, locale)) or
      match?({:ok, _code}, Currency.resolve(source, locale)) or
      named_currency?([word | rest], locale)
  end

  # `3 1/2 in`, where the word has nothing after it to convert to.
  defp counted?([%Token{kind: :keyword} = word], _locale) do
    Token.is?(word, :unit)
  end

  defp counted?(_tokens, _locale) do
    false
  end

  defp named_currency?(tokens, locale) do
    tokens
    |> Token.runs(Currency.maximum_name_length(locale))
    |> Enum.any?(fn {name, _count} ->
      match?({:ok, _code}, Currency.resolve_amount_name(name, locale))
    end)
  end

  defp written(tokens, value) do
    :number
    |> Token.new(value, Enum.map_join(tokens, & &1.source))
    |> Token.covering(tokens)
  end
end
