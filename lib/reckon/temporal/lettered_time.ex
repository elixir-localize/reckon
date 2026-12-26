defmodule Reckon.Temporal.LetteredTime do
  @moduledoc false

  # Reads a time whose minutes follow an `h`, `9h30` and `18h00`, which is how
  # France writes one and much of Spain.
  #
  # The date and time parser reads only a colon, so the `h` is made one before
  # a line is scanned. It is as long, so everything in the line stays where it
  # was.
  #
  # `2h30` is as often a length of time as a time, so it is one of the clock
  # only where something says so: an hour of the afternoon, a nought before the
  # hour or for the minutes, `à` before it, a day or a meeting beside it, or a
  # range that it is one end of. Anything else is a length: `8h30 - 1h` ends
  # before it starts, and so takes one length from another.

  alias Almanac.Weekdays
  alias Reckon.{Lexicon, Locales}

  @languages [:fr, :es]

  @lettered ~r/(?<![\p{L}\p{N}.,:])([01]?\d|2[0-4])(h)([0-5]\d)(?![\p{L}\p{N}:]|[.,]\d)/u

  @hour "(?<!\\d)([01]?\\d|2[0-4])h([0-5]\\d)?(?![\\p{L}\\p{N}])"

  @afternoon 13

  @word_before ~r/([\p{L}-]+)\s+$/u
  @word_after ~r/^\s+(?:(?:le|el)\s+)?(\p{L}+)/u

  @last_words ~r/((?:\p{L}+\s+)?\p{L}+)\s+$/u

  @doc false
  @spec with_colons(String.t(), Locales.locale()) :: String.t()
  def with_colons(text, locale) do
    if Locales.language(locale) in @languages do
      @lettered
      |> Regex.scan(text, return: :index)
      |> Enum.filter(&clock?(&1, text, locale))
      |> Enum.reduce(text, fn [_time, _hour, {letter, 1}, _minutes], text ->
        with_colon(text, letter)
      end)
    else
      text
    end
  end

  defp clock?([{start, length}, hour, _letter, minutes], text, locale) do
    hour = slice(text, hour)
    before = binary_part(text, 0, start)
    rest = binary_part(text, start + length, byte_size(text) - start - length)

    String.to_integer(hour) >= @afternoon or match?("0" <> <<_digit>>, hour) or
      slice(text, minutes) == "00" or said_when?(before, locale) or
      beside_day?(before, rest, locale) or
      in_a_range?(before, rest, {hour, slice(text, minutes)}, locale)
  end

  defp said_when?(before, locale) do
    case Regex.run(@last_words, before) do
      [_whole, words] ->
        words = String.split(String.downcase(words))

        Enum.any?(Lexicon.at(locale), &(Enum.take(words, -length(&1)) == &1))

      nil ->
        false
    end
  end

  # `lundi 9h30`, `9h30 demain`, `rendez-vous 9h30`.
  defp beside_day?(before, rest, locale) do
    word = match(@word_before, before)

    day?(word, locale) or Lexicon.appointment?(word, locale) or
      day?(match(@word_after, rest), locale)
  end

  defp match(pattern, text) do
    case Regex.run(pattern, text) do
      [_whole, word] -> word
      nil -> ""
    end
  end

  defp day?(word, locale) do
    match?({:ok, _moment}, Lexicon.deictic(word, locale)) or
      match?({:ok, _weekday}, Weekdays.resolve(word, locale))
  end

  # `9h30-17h` and `de 9h30 à 17h`.
  defp in_a_range?(before, rest, time, locale) do
    joiner = joiner(locale)

    follows?(time, Regex.run(Regex.compile!("^#{joiner}#{@hour}", "u"), rest)) or
      follows?(Regex.run(Regex.compile!("#{@hour}#{joiner}$", "u"), before), time)
  end

  defp follows?(nil, _to) do
    false
  end

  defp follows?(_from, nil) do
    false
  end

  defp follows?(from, to) do
    minutes(from) < minutes(to)
  end

  defp minutes({hour, minutes}) do
    String.to_integer(hour) * 60 + String.to_integer(minutes)
  end

  defp minutes([_whole, hour]) do
    minutes({hour, "0"})
  end

  defp minutes([_whole, hour, minutes]) do
    minutes({hour, minutes})
  end

  defp joiner(locale) do
    words =
      locale
      |> Lexicon.until()
      |> Enum.map_join("|", &Regex.escape/1)

    "(?:\\s*[-–—−]\\s*|\\s+(?:#{words})\\s+)"
  end

  defp slice(text, {start, length}) do
    binary_part(text, start, length)
  end

  defp with_colon(text, letter) do
    <<before::binary-size(^letter), "h", rest::binary>> = text

    before <> ":" <> rest
  end
end
