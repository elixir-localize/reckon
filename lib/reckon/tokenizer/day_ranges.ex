defmodule Reckon.Tokenizer.DayRanges do
  @moduledoc false

  # Two days of one month, whose name is said once: `June 1-5`, `vom 1. bis 5.
  # Juni`, `du 1er au 5 juin`, `6月1日から5日まで`. The month is written with each, so
  # that they are read as any two dates are.
  #
  # The first day has to come before the second, and what follows the second may
  # not make another thing of it: `June 5 to 9 pm`, `6月1日から5日間`.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.{Months, Units}
  alias Reckon.{Language, Lexicon, Locales, Plain}
  alias Reckon.Temporal.Recurrence.Habits
  alias Reckon.Tokenizer.Spelled

  # What joins the days where it is no word for `to`, and the word that is.
  @unlike_to ~r/^\s*(?:[-–—~〜～]|#{Language.pattern(:day_ranges_unlike_to)})\s*$/iu

  @doc false
  @spec digits(String.t(), Locales.tag()) :: {String.t(), [Plain.replacement()]}
  def digits(text, locale) do
    language = Locales.language(locale)

    first =
      [
        Language.get(:day_ranges_month_first, language),
        Language.get(:day_ranges_between_month_first, language)
      ]
      |> Enum.reject(&is_nil/1)
      |> Enum.flat_map(&found(&1, text, language, locale))
      |> Enum.flat_map(&said_again(&1, :last, text, language))

    last =
      :day_ranges_month_last
      |> Language.get(language, [])
      |> Enum.flat_map(&found(&1, text, language, locale))
      |> Enum.flat_map(&said_again(&1, :first, text, language))

    [first, last]
    |> Enum.concat()
    |> Enum.sort()
    |> Enum.dedup_by(fn {start, _length, _written} -> start end)
    |> Spelled.written(text)
  end

  defp found(pattern, text, language, locale) do
    for [first, last, month] <-
          Regex.scan(pattern, text, return: :index, capture: ["first", "last", "month"]),
        in_order?(slice(text, first), slice(text, last)),
        month?(slice(text, month), language, locale),
        not an_hour?(text, first, locale),
        not ends?(text, {first, last}, locale),
        first > month or not after_month?(text, first, language, locale) do
      {month, first, last}
    end
  end

  # The 9 of `a las 9 hasta el 24 de diciembre` is no day.
  defp an_hour?(text, {start, _length}, locale) do
    before =
      text
      |> binary_part(0, start)
      |> String.downcase()
      |> String.split()

    Enum.any?(Lexicon.at(locale), &(Enum.take(before, -length(&1)) == &1))
  end

  # `réunion mensuelle le 5 jusqu'au 24 décembre`, whose 5 is one of every month. `du 5
  # jusqu'au 24 décembre` has its beginning said.
  defp ends?(text, {{start, length}, {last, _length}}, locale) do
    before =
      text
      |> binary_part(0, start)
      |> String.downcase()
      |> String.split()

    between = text |> slice({start + length, last - start - length}) |> String.downcase()
    bounds = Lexicon.bounds(locale).words

    (Enum.any?(before, &every_month?(&1, before, locale)) or hours?(text, start)) and
      Enum.any?(bounds, fn {[word | _more], kind} ->
        kind == :until and String.contains?(between, word)
      end) and
      not Enum.any?(bounds, fn {words, kind} ->
        kind in [:from, :pair] and words == Enum.take(before, -1)
      end)
  end

  # The 5 of `de 9 a 5 hasta el 24 de diciembre`, and the 20 of `14 e 20 fino al 24 dicembre`
  defp hours?(text, start) do
    binary_part(text, 0, start) =~ ~r/\d ?(?:\p{Pd}|\p{L}{1,3}) ?(?:\p{L}{1,3} )?$/u
  end

  defp every_month?(word, before, locale) do
    Habits.often(word, Locales.language(locale)) == {1, "month"} or
      (Units.resolve(word, locale) == {:ok, "month"} and
         Enum.any?(before, &Lexicon.every?(&1, locale)))
  end

  # The 5 of `every June 5 until 30 December 2028` has a month of its own.
  defp after_month?(_text, _first, language, _locale) when trait?(language, :particles) do
    false
  end

  defp after_month?(text, {start, _length}, language, locale) do
    case Regex.run(~r/(\p{L}{3,9})\.? $/u, binary_part(text, 0, start)) do
      [_all, word] -> trait?(language, :month_before_day) and month?(word, language, locale)
      nil -> false
    end
  end

  defp said_again({month, first, last}, which, text, language) do
    {from, length} = first
    from = from + length + ending(text, from + length, language)
    between = {from, elem(last, 0) - from}

    joins(slice(text, between), between, language) ++
      with_month(text, month, {first, last}, which, language)
  end

  # `1-5` and `1 through 5` are written as `1 to 5` is.
  defp joins(joined, {start, length}, language) do
    if Regex.match?(@unlike_to, joined) do
      [{start, length, Language.fetch!(:day_ranges_to, language)}]
    else
      []
    end
  end

  defp in_order?(first, last) do
    first = String.to_integer(first)
    last = String.to_integer(last)

    first in 1..31 and last in 1..31 and first < last
  end

  defp month?(_month, language, _locale) when trait?(language, :particles) do
    true
  end

  defp month?(month, _language, locale) do
    match?({:ok, _month}, Months.resolve(month, locale))
  end

  # The day with its month, as its language writes the two.
  defp with_month(text, month, {_first, {start, length} = last}, :last, language) do
    if trait?(language, :particles) do
      [{start, length, slice(text, month) <> slice(text, last)}]
    else
      [{start, length, "#{slice(text, month)} #{slice(text, last)}"}]
    end
  end

  defp with_month(text, month, {{start, length} = first, _last}, :first, language) do
    length = length + ending(text, start + length, language)

    [{start, length, written(language, slice(text, first), slice(text, month))}]
  end

  # What is written with the first day, which goes with it: `1st`, `1.`, `1er`.
  defp ending(text, from, language) do
    rest = binary_part(text, from, byte_size(text) - from)

    case Language.fetch(:day_ranges_ending, language) do
      {:ok, pattern} -> size(Regex.run(pattern, rest))
      :error -> 0
    end
  end

  defp size(nil) do
    0
  end

  defp size([ending]) do
    byte_size(ending)
  end

  defp written(language, day, month) do
    day <> Language.fetch!(:day_ranges_written, language) <> month
  end

  defp slice(text, {start, length}) do
    binary_part(text, start, length)
  end
end
