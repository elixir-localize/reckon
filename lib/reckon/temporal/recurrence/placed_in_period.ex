defmodule Reckon.Temporal.Recurrence.PlacedInPeriod do
  @moduledoc false

  # `every first Monday of the quarter` is the first Monday of every quarter, and so it is
  # with a year: `jeden letzten Werktag im Jahr`. The words are put in that order, which is
  # the one that the rest of the matcher reads.

  alias Reckon.{Language, Lexicon, Locales, Token}

  @periods ~w(quarter year)

  @doc false
  @spec arrange([Token.t()], Locales.tag()) :: [Token.t()]
  def arrange(tokens, locale) do
    {before, rest} = Enum.split_while(tokens, &(not every?(&1, locale)))

    case arranged(rest, locale) do
      {:ok, arranged} -> before ++ arranged
      :error -> tokens
    end
  end

  defp arranged([every, place | rest], locale) do
    {day, period} = Enum.split_while(rest, &(&1.value not in @periods))

    if match?([_ | _], period) and place?(place, locale) do
      with {:ok, day} <- opened(Enum.reverse(day), locale) do
        {:ok, [place | day] ++ [every | period]}
      end
    else
      :error
    end
  end

  defp arranged(_no_repeat, _locale) do
    :error
  end

  # The day, and the `of` before the period without its article.
  defp opened([%Token{} = last, %Token{value: joined} = before | day], locale)
       when joined in [:of, :to] do
    if word(last) in Lexicon.date_articles(locale) do
      in_order([before | day], locale)
    else
      opened_in_one_word([last, before | day], locale)
    end
  end

  defp opened(day, locale) do
    opened_in_one_word(day, locale)
  end

  # `im Quartal`, `du trimestre`
  defp opened_in_one_word([%Token{} = last | day], locale) do
    if Lexicon.genitive?(last.source, locale) or
         Language.word?(:placed_in_period_opens, word(last), locale) do
      in_order([last | day], locale)
    else
      :error
    end
  end

  defp opened_in_one_word([], _locale) do
    :error
  end

  defp in_order(day, locale) do
    if Enum.any?(day, &every?(&1, locale)) do
      :error
    else
      {:ok, Enum.reverse(day)}
    end
  end

  defp place?(token, locale) do
    token.kind == :ordinal or match?({:ok, _place}, Lexicon.ordinal(word(token), locale))
  end

  defp every?(token, locale) do
    Lexicon.every?(word(token), locale)
  end

  defp word(%Token{source: source}) do
    String.downcase(source)
  end
end
