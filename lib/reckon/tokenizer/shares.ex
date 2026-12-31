defmodule Reckon.Tokenizer.Shares do
  @moduledoc false

  # A share written in words: `half of 50`, `zwei Drittel von 90`, `la moitié du
  # prix`, and the `90の3分の1` and `50の半分` of Japanese, which has the whole
  # first.
  #
  # The noun is a share only where `of` comes after it, since `half past 2` and
  # `the third` are none. A position is none either: the `second half of 2026` is
  # not half of a number, and `the third of next month` is a day.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token}

  # `3分の1`, one third.
  @between Language.entries(:shares_between)

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    cond do
      trait?(Locales.language(locale), :particles) -> join_reversed(tokens, locale)
      repeats?(tokens, locale) -> tokens
      true -> join(tokens, [], locale)
    end
  end

  # The `each` of `half of $80 + 2 tickets at $18 each` has nothing after it to repeat.
  defp repeats?([every, next | rest], locale) do
    (next.kind != :operator and Lexicon.every?(every.source, locale)) or
      repeats?([next | rest], locale)
  end

  defp repeats?(_tokens, _locale) do
    false
  end

  # What has been passed is held last first, for the number before the noun.
  defp join([], passed, _locale) do
    Enum.reverse(passed)
  end

  # `1/3 of 90`
  defp join(
         [%Token{kind: :number} = top, %Token{value: :divide} = line, bottom, of | rest],
         passed,
         locale
       ) do
    case slashed([top, line, bottom], of, rest, passed, locale) do
      {:ok, share, of} -> join(rest, [of, share | passed], locale)
      :error -> join([line, bottom, of | rest], [top | passed], locale)
    end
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

  defp slashed([top, line, bottom] = parts, of, rest, passed, locale) do
    if fraction?(top, bottom) and match?([], Enum.filter(passed, &(&1.kind == :operator))) and
         Token.flush?(top, line) and Token.flush?(line, bottom) do
      share = Token.new(:share, {top.value, bottom.value}, Enum.map_join(parts, & &1.source))

      with {:ok, of} <- of(of, rest, locale) do
        {:ok, Token.covering(share, parts), of}
      end
    else
      :error
    end
  end

  defp fraction?(%Token{value: above}, %Token{kind: :number, value: below}) do
    is_integer(above) and is_integer(below) and above in 1..64 and below in 1..64 and
      above < below
  end

  defp fraction?(_top, _bottom) do
    false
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

  # `45分の7.5%`
  defp join_reversed(
         [
           %Token{kind: :number} = first,
           %Token{source: source} = middle,
           %Token{kind: :number} = last,
           %Token{value: :percent} = percent | rest
         ],
         locale
       ) do
    if is_map_key(@between, source) do
      [first | minutes(middle)] ++ [last, percent | join_reversed(rest, locale)]
    else
      [first, middle, last, percent | join_reversed(rest, locale)]
    end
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
    cond do
      not is_map_key(@between, source) ->
        [first | join_reversed(tl(tokens), locale)]

      # As much as there is, or more, is no share of it: `45分の90分`.
      numerator >= denominator ->
        [first | minutes(middle)] ++ [last | join_reversed(rest, locale)]

      true ->
        share =
          :share
          |> Token.new({numerator, denominator}, "#{denominator}#{source}#{numerator}")
          |> Token.covering([first, middle, last])

        [share | join_reversed(rest, locale)]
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

  # `30分の50%` is half of thirty minutes.
  defp minutes(%Token{start: start} = word) do
    {minutes, of} = Map.fetch!(@between, word.source)
    size = byte_size(minutes)

    [
      %{word | kind: :unit, value: "minute", source: minutes, length: size},
      %{
        word
        | kind: :keyword,
          value: :of_reversed,
          source: of,
          said: :of,
          start: start + size,
          length: byte_size(of)
      }
    ]
  end
end
