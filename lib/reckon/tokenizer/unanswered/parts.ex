defmodule Reckon.Tokenizer.Unanswered.Parts do
  @moduledoc false

  # A part of the day that the answer has not. `every Monday of the afternoon` is no Monday,
  # `the evenings of June` are no month, `every evening of the 5th` is on no other day, and
  # `tomorrow evening from 9 to 17` does not end on the next afternoon.

  alias Reckon.{Lexicon, Locales, Token, Tree}
  alias Reckon.Temporal.Recurrence.DayParts

  @noon 12

  @doc false
  @spec lost([Token.t()], Tree.t(), Locales.tag()) :: String.t() | nil
  def lost(tokens, {:repeat, _every, _which, bounds}, locale) do
    if Keyword.has_key?(bounds, :part) do
      of_a_day(tokens, locale)
    else
      part_of(tokens, locale)
    end
  end

  def lost(tokens, {:month, _which, _month}, locale) do
    part_before(tokens, locale)
  end

  def lost(tokens, {:month, _month}, locale) do
    part_before(tokens, locale)
  end

  def lost(tokens, {:number, number}, locale) when is_integer(number) do
    every_nth(tokens, locale)
  end

  def lost(tokens, {:span, {:at, _day, {:time, from, _, _}}, {:time, to, _, _}}, _locale)
      when to in @noon..23//1 and to < from do
    Enum.find_value(tokens, &(in_a_part?(&1) && &1.source))
  end

  def lost(_tokens, _tree, _locale) do
    nil
  end

  # The `de mañana` of `cada lunes después de mañana` is tomorrow.
  defp part_of([%Token{value: side}, _of | rest], locale) when side in [:before, :after] do
    part_of(rest, locale)
  end

  # `du soir`, `of the afternoon`
  defp part_of([opening, next | rest], locale) do
    if of?(opening, locale) and (part?(next, locale) or part_after?(next, rest, locale)) do
      opening.source
    else
      part_of([next | rest], locale)
    end
  end

  defp part_of(_tokens, _locale) do
    nil
  end

  defp part_after?(article, [%Token{} = part | _rest], locale) do
    article.kind == :word and spoken(article) in Lexicon.date_articles(locale) and
      part?(part, locale)
  end

  defp part_after?(_last, [], _locale) do
    false
  end

  # `chaque soir du 5`
  defp of_a_day([part, opening, %Token{kind: kind} = day | rest], locale) do
    if kind in [:number, :ordinal] and part?(part, locale) and of?(opening, locale) do
      day.source
    else
      of_a_day([opening, day | rest], locale)
    end
  end

  defp of_a_day(_tokens, _locale) do
    nil
  end

  # `les soirs de juin`, `Nachmittage im Juni`
  defp part_before([part, _link, %Token{kind: :temporal} | _rest], locale) do
    if part?(part, locale) do
      part.source
    end
  end

  defp part_before([_token | rest], locale) do
    part_before(rest, locale)
  end

  defp part_before([], _locale) do
    nil
  end

  # `chaque 15 soir`
  defp every_nth([every, %Token{kind: :number}, part | _rest], locale) do
    if Lexicon.every?(spoken(every), locale) and part?(part, locale) do
      every.source
    end
  end

  defp every_nth(_tokens, _locale) do
    nil
  end

  # The part of `demain soir de 9h` is in the one token, or in that of the day beside it.
  defp in_a_part?(%Token{kind: kind, source: source}) do
    kind == :temporal and length(String.split(source)) > 1
  end

  defp of?(token, locale) do
    token.value == :of or Lexicon.genitive?(token.source, locale)
  end

  defp part?(token, locale) do
    not is_nil(DayParts.named_by(token, locale))
  end

  defp spoken(%Token{source: source}) do
    String.downcase(source)
  end
end
