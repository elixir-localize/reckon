defmodule Reckon.Tokenizer.Shares do
  @moduledoc false

  # A share written in words: `half of 50`, `zwei Drittel von 90`, `la moitié du
  # prix`, and the `90の3分の1` and `50の半分` of Japanese, which has the whole
  # first.
  #
  # The noun is a share only where `of` comes after it, since `half past 2` and
  # `the third` are none. A position is none either: the `second half of 2026` is
  # not half of a number, and `the third of next month` is a day.

  alias Reckon.{Lexicon, Locales, Token}

  # `3分の1`, one third.
  @japanese ~r/^分の$/u

  @doc false
  @spec join([Token.t()], Locales.locale()) :: [Token.t()]
  def join(tokens, locale) do
    cond do
      Locales.language(locale) == :ja -> join_reversed(tokens, locale)
      Enum.any?(tokens, &Lexicon.every?(&1.source, locale)) -> tokens
      true -> join(tokens, [], locale)
    end
  end

  # What has been passed is held last first, for the number before the noun.
  defp join([], passed, _locale) do
    Enum.reverse(passed)
  end

  defp join([%Token{kind: kind} = noun, of | rest], passed, locale)
       when kind in [:word, :unit, :ordinal] do
    case share(noun, of, rest, passed, locale) do
      {:ok, share, of, passed} -> join(rest, [of, share | passed], locale)
      :error -> join([of | rest], [noun | passed], locale)
    end
  end

  defp join([token | rest], passed, locale) do
    join(rest, [token | passed], locale)
  end

  defp share(noun, of, rest, passed, locale) do
    with {:ok, denominator} <- Lexicon.share(noun.source, locale),
         {:ok, of} <- of(of, rest, locale),
         {:ok, numerator, counted, passed} <- numerator(passed, locale) do
      covered = counted ++ [noun]
      source = Enum.map_join(covered, " ", & &1.source)
      share = Token.new(:share, {numerator, denominator}, source)

      {:ok, Token.covering(share, covered), of, passed}
    end
  end

  defp of(%Token{source: source} = token, rest, locale) do
    if Lexicon.genitive?(source, locale) and not dated?(rest) do
      {:ok, %{token | kind: :keyword, value: :of, alternatives: []}}
    else
      :error
    end
  end

  # A date is reached before anything else that has a value.
  defp dated?(tokens) do
    case Enum.drop_while(tokens, &(&1.kind in [:word, :keyword])) do
      [%Token{kind: :temporal} | _rest] -> true
      _value -> false
    end
  end

  defp numerator([%Token{kind: :number, value: value} = number | passed], _locale)
       when is_integer(value) and value > 0 do
    {:ok, value, [number], passed}
  end

  defp numerator([%Token{kind: :ordinal} | _passed], _locale) do
    :error
  end

  defp numerator([%Token{source: source} = token | rest] = passed, locale) do
    word = String.downcase(source)

    case {Lexicon.count(word, locale), Lexicon.ordinal(word, locale)} do
      {{:ok, count}, _ordinal} -> {:ok, count, [token], rest}
      {:error, {:ok, _position}} -> :error
      {:error, :error} -> {:ok, 1, [], passed}
    end
  end

  defp numerator([], _locale) do
    {:ok, 1, [], []}
  end

  defp join_reversed(
         [
           %Token{kind: :number, value: denominator} = first,
           %Token{source: source} = middle,
           %Token{kind: :number, value: numerator} = last | rest
         ] = tokens,
         locale
       )
       when is_integer(denominator) and denominator > 0 and is_integer(numerator) do
    if Regex.match?(@japanese, source) do
      share =
        :share
        |> Token.new({numerator, denominator}, "#{denominator}分の#{numerator}")
        |> Token.covering([first, middle, last])

      [share | join_reversed(rest, locale)]
    else
      [first | join_reversed(tl(tokens), locale)]
    end
  end

  defp join_reversed(
         [%Token{kind: :keyword, value: :of_reversed} = of, %Token{} = noun | rest],
         locale
       ) do
    case Lexicon.share(noun.source, locale) do
      {:ok, denominator} ->
        share = Token.covering(Token.new(:share, {1, denominator}, noun.source), [noun])

        [of, share | join_reversed(rest, locale)]

      :error ->
        [of | join_reversed([noun | rest], locale)]
    end
  end

  defp join_reversed([token | rest], locale) do
    [token | join_reversed(rest, locale)]
  end

  defp join_reversed([], _locale) do
    []
  end
end
