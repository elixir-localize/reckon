defmodule Reckon.Tokenizer.CityCapitals do
  @moduledoc false

  # `ore 18 palermo a tokyo` as `ore 18 Palermo a tokyo`. A language looks for the capital
  # of a name after an hour, and not every reader types one, so a city that is in small
  # letters has its capital back before any pattern sees the line.
  #
  # Only a name after a number or after the language's own `in` is looked up, in a line
  # that has a number, and never one that is another word as well (`:city_words`) or that
  # the sheet has declared.

  alias Almanac.Units
  alias Reckon.{Lexicon, Locales}
  alias Reckon.Sky.Place

  # A word, and what is between two of them, which the `d'` of `heure d'amiens` is as well.
  @between ~r/(?:[^\p{L}\p{N}'’-]|(?<!\p{L})\p{L}['’](?=\p{L}))+/u
  @small ~r/^\p{Ll}/u
  @number ~r/\p{N}$/u
  @hour ~r/^(?:\d{1,2}\p{L}+|h)$/u

  # `new york city` is three words and the two spaces between them.
  @lengths [5, 3, 1]

  @doc false
  @spec put(String.t(), Locales.tag(), Enumerable.t()) :: String.t()
  def put(text, locale, declared) do
    if text =~ ~r/\d/ do
      names = Enum.map(declared, &String.downcase/1)

      @between
      |> Regex.split(text, include_captures: true)
      |> capitals([], {locale, names})
      |> same_length(text)
    else
      text
    end
  end

  # What follows has the places of its characters from the line as it was written.
  defp same_length(parts, text) do
    written = IO.iodata_to_binary(parts)

    if byte_size(written) == byte_size(text) do
      written
    else
      text
    end
  end

  defp capitals([], _before, _reader) do
    []
  end

  defp capitals([word | rest] = parts, before, reader) do
    case Enum.split(parts, named(parts, before, reader)) do
      {[], _parts} -> [word | after_space(rest, [word | before], reader)]
      {name, rest} -> Enum.map(name, &String.capitalize/1) ++ region(rest, reader)
    end
  end

  # `athens, georgia` is no other city, and `Athens` of Greece is.
  defp region([comma | rest], {locale, _names} = reader) do
    count =
      if comma =~ ~r/^,\s*$/ do
        Enum.find(@lengths, 0, &region?(Enum.take(rest, &1), locale))
      else
        0
      end

    {name, others} = Enum.split(rest, count)

    after_space([comma | Enum.map(name, &String.capitalize/1) ++ others], [], reader)
  end

  defp region([], _reader) do
    []
  end

  defp region?([], _locale) do
    false
  end

  defp region?(parts, locale) do
    parts |> IO.iodata_to_binary() |> Place.state_or_country?(locale)
  end

  defp after_space([], _before, _reader) do
    []
  end

  defp after_space([space | rest], before, reader) do
    [space | capitals(rest, Enum.take(before, 2), reader)]
  end

  # How many of the parts are the name of a city.
  defp named([word | _rest] = parts, before, {locale, names}) do
    if word =~ @small and place_after?(before, locale) do
      Enum.find(@lengths, 0, &city?(Enum.take(parts, &1), locale, names))
    else
      0
    end
  end

  # The words before a name, the last first: `18`, `18h`, `à`, `9 heures` and `heure de`.
  defp place_after?([last | earlier], locale) do
    last =~ @number or last =~ @hour or
      Lexicon.role(String.downcase(last), locale) == {:ok, :to} or
      (hour?(last, locale) and Enum.any?(earlier, &(&1 =~ @number or &1 =~ @hour))) or
      (Lexicon.role(String.downcase(last), locale) == {:ok, :of} and
         Enum.any?(earlier, &hour?(&1, locale)))
  end

  defp place_after?([], _locale) do
    false
  end

  defp hour?(word, locale) do
    match?({:ok, "hour"}, Units.resolve(word, locale))
  end

  defp city?(parts, locale, names) do
    name = IO.iodata_to_binary(parts)

    # `6th of october` in small letters is the day, and not the city in Egypt.
    name not in names and not (name =~ ~r/\d/) and Place.without_capital?(name, locale)
  end
end
