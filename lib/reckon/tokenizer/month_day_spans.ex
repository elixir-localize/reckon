defmodule Reckon.Tokenizer.MonthDaySpans do
  @moduledoc false

  # `every month from the 1st to the 5th` is on each of the five days. The days are
  # written out, `on the 1st, 2nd, 3rd, 4th and 5th`, which a repeat is read from
  # already.
  #
  # Nothing but the repeat and its days may be on the line, since `every month from
  # the 1st to the 5th of June` is something else.

  alias Reckon.{Locales, Plain}
  alias Reckon.Tokenizer.Spelled

  @spans %{
    en:
      ~r/^\s*(?:every|each) month(?<span> (?:from|between) the (?<first>\d{1,2})(?:st|nd|rd|th)? (?:to|through|until|till|and) the (?<last>\d{1,2})(?:st|nd|rd|th)?)(?=[\s.?!]*$)/iu,
    de:
      ~r/^\s*(?:jeden Monat|jeweils)(?<span> (?:vom|von dem) (?<first>\d{1,2})\. bis (?:zum )?(?<last>\d{1,2})\.)(?=[\s.?!]*$)/iu,
    fr:
      ~r/^\s*(?:tous les mois|chaque mois)(?<span> du (?<first>\d{1,2})(?:er)? au (?<last>\d{1,2}))(?=[\s.?!]*$)/iu,
    es:
      ~r/^\s*(?:cada mes|todos los meses)(?<span> del (?<first>\d{1,2}) al (?<last>\d{1,2}))(?=[\s.?!]*$)/iu,
    ja:
      ~r/^\s*毎月(?<span>(?<first>\d{1,2})日(?:から|[-–—~〜～])(?<last>\d{1,2})日(?:まで)?)(?=[\s。.?!？！]*$)/u
  }

  @doc false
  @spec digits(String.t(), Locales.tag()) :: {String.t(), [Plain.replacement()]}
  def digits(text, locale) do
    language = Locales.language(locale)
    pattern = Map.fetch!(@spans, language)

    replacements =
      for [{start, length}, first, last] <-
            Regex.scan(pattern, text, return: :index, capture: ["span", "first", "last"]),
          first = number(text, first),
          last = number(text, last),
          first in 1..31 and last in 1..31 and first < last do
        {start, length, written(Enum.to_list(first..last), language)}
      end

    Spelled.written(replacements, text)
  end

  defp number(text, {start, length}) do
    text
    |> binary_part(start, length)
    |> String.to_integer()
  end

  defp written(days, :en) do
    " on the " <> listed(days, &"#{&1}#{ending(&1)}", " and the ")
  end

  defp written(days, :de) do
    " am " <> listed(days, &"#{&1}.", " und ")
  end

  defp written(days, :fr) do
    " le " <> listed(days, &Integer.to_string/1, " et le ")
  end

  defp written(days, :es) do
    " el " <> listed(days, &Integer.to_string/1, " y el ")
  end

  defp written(days, :ja) do
    Enum.map_join(days, "と", &"#{&1}日")
  end

  defp listed(days, write, joiner) do
    Enum.map_join(days, joiner, write)
  end

  defp ending(day) when day in [1, 21, 31] do
    "st"
  end

  defp ending(day) when day in [2, 22] do
    "nd"
  end

  defp ending(day) when day in [3, 23] do
    "rd"
  end

  defp ending(_day) do
    "th"
  end
end
