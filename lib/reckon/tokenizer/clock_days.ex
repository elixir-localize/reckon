defmodule Reckon.Tokenizer.ClockDays do
  @moduledoc false

  # A time that is said in words beside the day it is on, `halb 8 morgen Abend`, `twenty to
  # eight on June 5` and `a las 7 mañana por la noche`, as the day and then the time in
  # figures: `morgen Abend um 7:30`. That is read in every language, and the words between
  # the two have each been taken for something else: the `8 morgen` of the first is eight
  # o'clock, and the `mañana por` of the last is no day.
  #
  # The language says which in its table `:clock_days`: the patterns, with the groups `day`,
  # `hour`, `amount` and `way`, what is put between the two, and the amounts that are no
  # number, such as a quarter. An amount may take from its hour by itself, as `halb` does.
  #
  # The two ends of `von halb zehn bis halb elf morgen` stay where they are, in figures, and
  # are found by its `:ranges`.

  alias Reckon.{Language, Lexicon, Locales, Plain, Units}
  alias Reckon.Tokenizer.Spelled

  # The words for an hour that is still to come.
  @before_hour Language.words(:clock_words_before_hour)

  @names ["day", "hour", "amount", "way", "range"]

  # What is between the two ends of a range, `to` and `hasta las`.
  # `half past ten pm to` has said which half of the day it is.
  @joint ~r/^(?!\s?[ap]\.?m)(?:\s\p{L}[\p{L}'’]*(?:\s\p{L}+)?\s|\s?[-–—]\s?)$/u
  @hour_before ~r/(?<![\d:.,])(\d{1,2})(?:[:.h]\d\d)?(?:\s?h)?(?!\s?[ap]\.?m)(?:\s\p{L}[\p{L}'’]*){1,2}\s$|(?<![\d:.,])(\d{1,2})(?::\d\d)?\s?[-–—]\s?$/u

  @doc false
  @spec replacements(String.t(), Locales.tag()) :: [Plain.replacement()]
  def replacements(text, locale) do
    case Language.fetch(:clock_days, Locales.language(locale)) do
      {:ok, said} ->
        turned = turned(said.turned, text, said, locale)
        beside_days = turned ++ apart(found(said.patterns, text, said, locale), turned)

        # What is an hour beside its day is not one of a range as well.
        beside_days ++ apart(of_ranges(text, said, locale), beside_days)

      :error ->
        []
    end
  end

  # `von halb zehn bis elf morgen`, whose `elf morgen` is in the morning, as `morgen von 9:30
  # bis 11`.
  defp turned(nil, _text, _said, _locale) do
    []
  end

  defp turned(pattern, text, said, locale) do
    for match <- matches(pattern, text),
        range = in_figures(match["range"], said, locale),
        String.contains?(range, ":") or (said.bare? and range =~ ~r/^\p{L}.*\d/u) do
      {match.start, match.length, "#{match["day"]} #{range}"}
    end
  end

  defp in_figures(range, said, locale) do
    {figures, _replaced} =
      range
      |> of_ranges(said, locale)
      |> Spelled.written(range)

    figures
  end

  # The two ends of each range, of which one at least is in words.
  defp of_ranges(text, said, locale) do
    ends = found(said.ranges, text, said, locale)
    bare = found(List.wrap(said.ends), text, said, locale)

    openings = found(List.wrap(said[:starts]), text, said, locale)
    in_words = found(List.wrap(said[:bare]), text, said, locale)

    (ends ++
       in_words ++
       Enum.filter(apart(bare, ends), &after_words?(&1, ends, locale, text)) ++
       Enum.filter(apart(openings, ends), &before_words?(&1, ends, text)))
    |> Enum.uniq()
    |> Enum.sort()
    |> to_afternoon(nil, text)
  end

  # The five of `half past nine to five`, and not the one of `half past nine - 1 hour`.
  defp after_words?({start, length, _time}, ends, locale, text) do
    not measure?(binary_slice(text, (start + length)..-1//1), locale) and
      Enum.any?(ends, fn {from, length, _time} -> joined?(text, from + length, start) end)
  end

  # The nine of `from nine until half past five`.
  defp before_words?({start, length, _time}, ends, text) do
    Enum.any?(ends, fn {from, _length, _time} -> joined?(text, start + length, from) end)
  end

  defp measure?(rest, locale) do
    case Regex.run(~r/^\s?(\p{L}+)/u, rest) do
      [_all, word] -> String.length(word) > 2 and Units.named?(word, locale)
      nil -> false
    end
  end

  defp joined?(text, finish, start) do
    finish < start and Regex.match?(@joint, binary_part(text, finish, start - finish))
  end

  # `half past nine to half past five` ends in the afternoon, as `9 to 5` does.
  defp to_afternoon([{start, length, time} = last | rest], before, text) do
    from = hour_before(before, text, start)
    [hour, minute] = String.split(time, ":")
    hour = String.to_integer(hour)

    if is_integer(from) and hour < from and from <= 12 do
      [{start, length, "#{hour + 12}:#{minute}"} | to_afternoon(rest, last, text)]
    else
      [last | to_afternoon(rest, last, text)]
    end
  end

  defp to_afternoon([], _before, _text) do
    []
  end

  defp hour_before({from, length, time}, text, start) do
    if joined?(text, from + length, start) do
      time
      |> String.split(":")
      |> hd()
      |> String.to_integer()
    else
      hour_before(nil, text, start)
    end
  end

  defp hour_before(nil, text, start) do
    case Regex.run(@hour_before, binary_part(text, 0, start), capture: :all_but_first) do
      [_ | _] = found -> found |> List.last() |> String.to_integer()
      nil -> nil
    end
  end

  defp apart(found, others) do
    Enum.reject(found, &within?(&1, others))
  end

  defp found(patterns, text, said, locale) do
    for pattern <- patterns,
        match <- matches(pattern, text),
        {:ok, time} <- [time(match, said, locale)] do
      {match.start, match.length, time}
    end
  end

  defp within?({start, _length, _time}, others) do
    Enum.any?(others, fn {from, length, _time} -> start >= from and start < from + length end)
  end

  # The groups by their names, and where the whole is.
  defp matches(pattern, text) do
    names = Regex.names(pattern)

    pattern
    |> Regex.scan(text, capture: :first, return: :index)
    |> Enum.zip(Regex.scan(pattern, text, capture: names))
    |> Enum.map(fn {[{start, length}], groups} ->
      @names
      |> Map.new(&{&1, ""})
      |> Map.merge(Map.new(Enum.zip(names, groups)))
      |> Map.merge(%{start: start, length: length})
    end)
  end

  defp time(match, said, locale) do
    with {:ok, hour} <- number(match["hour"], locale),
         {:ok, minutes} <- minutes(match, said, locale),
         :ok <- in_an_hour(hour, minutes) do
      time = Integer.mod(hour * 60 + minutes, 1440)

      {:ok, on_day(match["day"], said.at) <> figures(div(time, 60), rem(time, 60), hour)}
    end
  end

  defp on_day("", _at) do
    ""
  end

  defp on_day(day, at) do
    day <> at
  end

  defp in_an_hour(hour, minutes) do
    if hour in 0..23 and minutes in -59..59 do
      :ok
    else
      :error
    end
  end

  # Ten to one is ten to one after noon as well, and on no clock is it nought.
  defp figures(0, minute, hour) when hour <= 12 do
    figures(12, minute, 0)
  end

  defp figures(hour, minute, _said) do
    "#{hour}:#{String.pad_leading(Integer.to_string(minute), 2, "0")}"
  end

  defp minutes(%{"amount" => ""}, _said, _locale) do
    {:ok, 0}
  end

  defp minutes(%{"amount" => amount, "way" => way}, said, locale) do
    with {:ok, minutes} <- amount(String.downcase(amount), said, locale) do
      if String.downcase(way) in @before_hour do
        {:ok, -minutes}
      else
        {:ok, minutes}
      end
    end
  end

  defp amount(amount, said, locale) do
    with :error <- Map.fetch(said.amounts, amount) do
      number(amount, locale)
    end
  end

  defp number(word, locale) do
    case Integer.parse(word) do
      {number, ""} -> {:ok, number}
      _in_words -> spelled(word, locale)
    end
  end

  # `twenty-five` is two of the words that a locale has for numbers.
  defp spelled(word, locale) do
    if Lexicon.article?(String.downcase(word), locale) do
      {:ok, 1}
    else
      with :error <- Lexicon.number(word, locale) do
        Lexicon.number(String.replace(word, "-", " "), locale)
      end
    end
  end
end
