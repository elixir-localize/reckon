defmodule Reckon.Tokenizer.MonthDaySpans do
  @moduledoc false

  # `every month from the 1st to the 5th` is on each of the five days. The days are
  # written out, `on the 1st, 2nd, 3rd, 4th and 5th`, which a repeat is read from
  # already.
  #
  # What follows them has to be an hour, a part of the day or an end of the repeat, since
  # `every month from the 1st to the 5th of June` is something else.

  alias Reckon.{Language, Locales, Plain}
  alias Reckon.Tokenizer.{Spelled, WeekHours}

  @doc false
  @spec digits(String.t(), Locales.tag()) :: {String.t(), [Plain.replacement()]}
  def digits(text, locale) do
    language = Locales.language(locale)
    pattern = Language.fetch!(:month_day_spans_spans, language)

    replacements =
      for [{start, length}, first, last] <-
            Regex.scan(pattern, text, return: :index, capture: ["span", "first", "last"]),
          first = number(text, first),
          last = number(text, last),
          first in 1..31 and last in 1..31 and first < last,
          WeekHours.of_a_repeat?(after_it(text, start + length), locale) do
        {start, length, written(Enum.to_list(first..last), language)}
      end

    Spelled.written(replacements, text)
  end

  defp after_it(text, finish) do
    binary_part(text, finish, byte_size(text) - finish)
  end

  defp number(text, {start, length}) do
    text
    |> binary_part(start, length)
    |> String.to_integer()
  end

  defp written(days, language) do
    {opening, endings, ending, joiner} = Language.fetch!(:month_day_spans_written, language)

    opening <> Enum.map_join(days, joiner, &"#{&1}#{Map.get(endings, &1, ending)}")
  end
end
