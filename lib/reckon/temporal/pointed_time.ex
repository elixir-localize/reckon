defmodule Reckon.Temporal.PointedTime do
  @moduledoc false

  # Reads a time whose minutes follow a point, `14.30 Uhr` and `2.30 pm`.
  #
  # It is how much of Europe writes one, and the date and time parser reads
  # only a colon. So the point is made a colon before a line is scanned, which
  # is as long, so that everything in the line stays where it was.
  #
  # `14.30` on its own is a number and stays one. It is a time with `Uhr`, `時`,
  # `am` or `pm` after it, or where it is one end of a range that says so at the
  # other: `9.00-17.00 Uhr`, `9am to 5.30`.
  #
  # The German `um` says when as well, `um 14.30`, because a German amount has a
  # comma. It also says by how much, `um 2.50 € teurer`, so the number is an
  # amount where what follows measures it. The English `at 2.30` is as likely
  # to be a price, and stays a number.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.Units, as: UnitNames
  alias Reckon.{Currency, Language, Lexicon, Locales, Units}

  # An hour of the clock, a point and two digits that can be minutes. Not the
  # end of a longer number, a date, or a price such as `£2.30 pm`.
  @pointed ~r/(?<![\p{N}.:,])(?<!\p{Sc})(?<!\p{Sc}\s)(?:[01]?\d|2[0-4])(\.)[0-5]\d(?![.:,]?\p{N})/u

  @alone ~r/^([01]?\d|2[0-3])\.([0-5]\d)$/

  # The word after a time, which `am` and `pm` are however they are spaced.
  # `時半` is half past, and `時間` a length of time.
  @word ~r/^\s?([ap]\.?\s?m\b\.?|#{Language.pattern(:time_range_hour)}|\p{L}+)/iu

  @half ~r/^[ap]\.?\s?m\.?$/iu

  # What says when, before a time and before a range that ends in one.
  @said_when ~r/(?<![\p{L}\p{N}])(\p{L}+)\s+$/u

  @joiner "(?:\\s*[-–—−~〜～]\\s*|\\s+(\\p{L}+)\\s+)"

  # What joins a time to the one after it, and the digits of that one.
  @range_after Regex.compile!("^#{@joiner}\\d{1,2}(?:[:.]\\d{2})?(?![.:,]?\\d)", "u")

  # The time before, with its word, and what joins them.
  @range_before Regex.compile!(
                  "(?<![\\p{N}.,])\\d{1,2}(?:[:.]\\d{2})?(\\s?(?:[ap]\\.?\\s?m\\.?|\\p{L}+))#{@joiner}$",
                  "iu"
                )

  @range_said_when Regex.compile!(
                     "(?<![\\p{L}\\p{N}])(\\p{L}+)\\s+\\d{1,2}(?:[:.]\\d{2})?#{@joiner}$",
                     "u"
                   )

  # The end of a range whose amount may be written once, `um 2.50 bis 3.00 €`.
  # A dash before a whole number takes that many away: `um 14.30 - 30 Minuten`.
  @far_end Regex.compile!(
             "^(?:#{@joiner}\\d{1,2}[:.]\\d{2}|\\s+(\\p{L}+)\\s+\\d{1,2})(?![.:,]?\\d)",
             "u"
           )

  # An amount by what is written against it, and the sum that a label names:
  # `um 14.30: 5 + 3`.
  @amount ~r/^(?:\s*[\p{Sc}%°*\/×÷^]|:.*\p{N})/u

  @letters ~r/^\p{L}+/u

  # What makes a number after a range an amount of something: `5pm - 2.30 hours`.
  @measured ~r/^\s*[\p{L}\p{Sc}%°*\/×÷^]/u

  # The German `am` is a word of its own before another: `12.50 am Montag`.
  @on_a_day ~r/^\s?am\s+(\p{L}+)/u

  @doc false
  @spec with_colons(String.t(), Locales.tag()) :: String.t()
  def with_colons(text, locale) do
    @pointed
    |> Regex.scan(text, return: :index)
    |> Enum.filter(fn [time, _point] -> time?(time, text, locale) end)
    |> Enum.reduce(text, fn [_time, {point, 1}], text -> with_colon(text, point) end)
  end

  # What `14.30` is as a time, for where something other than the text around it
  # says that it is one.
  @doc false
  @spec fields(String.t()) :: {:ok, %{hour: 0..23, minute: 0..59}} | :error
  def fields(source) do
    case Regex.run(@alone, source) do
      [_source, hour, minute] ->
        {:ok, %{hour: String.to_integer(hour), minute: String.to_integer(minute)}}

      nil ->
        :error
    end
  end

  defp time?({start, length}, text, locale) do
    finish = start + length
    before = binary_part(text, 0, start)
    rest = binary_part(text, finish, byte_size(text) - finish)

    marked?(rest, locale) or opens_range?(rest, locale) or closes_range?(before, rest, locale) or
      (said_when?(before, locale) and
         match?({:ok, _fields}, fields(binary_part(text, start, length))) and
         not amount?(rest, locale))
  end

  defp marked?(rest, locale) do
    case Regex.run(@word, rest) do
      [_matched, word] -> marker?(word, locale) and not on_a_day?(rest, locale)
      nil -> false
    end
  end

  defp marker?(word, locale) do
    Regex.match?(@half, word) or Lexicon.hour_word?(word, locale)
  end

  defp on_a_day?(rest, locale) do
    case Regex.run(@on_a_day, rest) do
      [_matched, word] ->
        trait?(Locales.language(locale), :on_is_am) and
          String.downcase(word) not in Lexicon.until(locale)

      nil ->
        false
    end
  end

  # Where nothing but the other end of a range has the word.
  defp opens_range?(rest, locale) do
    case Regex.run(@range_after, rest) do
      [joined | word] ->
        joins?(word, locale) and
          marked?(
            binary_part(rest, byte_size(joined), byte_size(rest) - byte_size(joined)),
            locale
          )

      nil ->
        false
    end
  end

  defp closes_range?(before, rest, locale) do
    case Regex.run(@range_before, before) do
      [_matched, marker | word] ->
        marker?(String.trim(marker), locale) and joins?(word, locale) and
          not Regex.match?(@measured, rest)

      nil ->
        false
    end
  end

  defp said_when?(before, locale) do
    trait?(Locales.language(locale), :point_after_at) and
      (says_when?(Regex.run(@said_when, before), locale) or
         says_when?(Regex.run(@range_said_when, before), locale))
  end

  defp says_when?([_matched, word | joiner], locale) do
    [String.downcase(word)] in Lexicon.at(locale) and joins?(joiner, locale)
  end

  defp says_when?(nil, _locale) do
    false
  end

  defp amount?(rest, locale) do
    measured?(rest, locale) or measured?(after_far_end(rest, locale), locale)
  end

  defp after_far_end(rest, locale) do
    case Regex.run(@far_end, rest) do
      [joined | words] ->
        if joins?(Enum.reject(words, &(&1 == "")), locale) do
          binary_part(rest, byte_size(joined), byte_size(rest) - byte_size(joined))
        else
          ""
        end

      nil ->
        ""
    end
  end

  defp measured?(rest, locale) do
    Regex.match?(@amount, rest) or measure_named?(String.split(rest), locale)
  end

  defp measure_named?([], _locale) do
    false
  end

  # `kg/m` opens with a unit, and `US-Dollar` is a name only as a whole. The
  # longest name is a number of characters.
  defp measure_named?([first | _rest] = words, locale) do
    letters = List.first(Regex.run(@letters, first) || [""])
    longest = max(Currency.maximum_name_length(locale), UnitNames.maximum_length(locale))

    names =
      words
      |> Enum.scan(fn word, name -> name <> " " <> word end)
      |> Enum.map(&String.trim_trailing(&1, ","))
      |> Enum.take_while(&(String.length(&1) <= longest))

    Lexicon.amount?(letters, locale) or
      Enum.any?(Enum.uniq([letters | names]), &measure?(&1, locale))
  end

  defp measure?("", _locale) do
    false
  end

  defp measure?(name, locale) do
    Units.named?(name, locale) or Currency.currency?(name, locale) or
      match?({:ok, _code}, Currency.resolve_name(name, locale))
  end

  # A dash has no word.
  defp joins?([], _locale) do
    true
  end

  defp joins?([word], locale) do
    String.downcase(word) in Lexicon.until(locale)
  end

  defp with_colon(text, point) do
    <<before::binary-size(^point), ".", rest::binary>> = text

    before <> ":" <> rest
  end
end
