defmodule Reckon.Tokenizer.DayRanges do
  @moduledoc false

  # Two days of one month, whose name is said once: `June 1-5`, `vom 1. bis 5.
  # Juni`, `du 1er au 5 juin`, `6月1日から5日まで`. The month is written with each, so
  # that they are read as any two dates are.
  #
  # The first day has to come before the second, and what follows the second may
  # not make another thing of it: `June 5 to 9 pm`, `6月1日から5日間`.

  alias Almanac.Months
  alias Reckon.{Locales, Plain}
  alias Reckon.Tokenizer.Spelled

  # `June 1-5`: a month, a day, what joins them and the other day.
  @month_first %{
    en:
      ~r/(?<![\p{L}\p{N}])(?<month>\p{L}{3,9})\.? (?<first>\d{1,2})(?:st|nd|rd|th)?(?: ?[-–—] ?| (?:to|through|thru|until|till) (?:the )?)(?<last>\d{1,2})(?:st|nd|rd|th)?(?=\s*(?:$|[?!;)]|,(?!\d)|\.(?!\d)|\d{4}(?!\d)|(?:in(?! the (?:morning|afternoon|evening))|minus|plus|without|excluding)(?!\p{L})))/iu,
    ja:
      ~r/(?<month>\d{1,2}月)(?<first>\d{1,2})日(?:(?:から)(?=\d{1,2}日(?:まで|の|\s*$))|[-–—~〜～])(?<last>\d{1,2})(?=日(?!間|後|前|目))/u
  }

  # `between June 1 and 5`
  @between_month_first %{
    en:
      ~r/(?<![\p{L}\p{N}])between (?<month>\p{L}{3,9})\.? (?<first>\d{1,2})(?:st|nd|rd|th)? and (?:the )?(?<last>\d{1,2})(?:st|nd|rd|th)?(?=\s*(?:$|[?!;)]|,(?!\d)|\.(?!\d)|\d{4}(?!\d)))/iu
  }

  # `1. bis 5. Juni`, where the month comes last.
  @month_last %{
    en: [
      ~r/(?<![\p{L}\p{N}.,:\/-])(?<first>\d{1,2})(?:st|nd|rd|th)?(?: ?[-–—] ?| (?:to|through|until|till) (?:the )?)(?<last>\d{1,2})(?:st|nd|rd|th)? (?:of )?(?<month>\p{L}{3,9})(?!\p{L})/iu,
      ~r/(?<![\p{L}\p{N}])between (?:the )?(?<first>\d{1,2})(?:st|nd|rd|th)? and (?:the )?(?<last>\d{1,2})(?:st|nd|rd|th)? (?:of )?(?<month>\p{L}{3,9})(?!\p{L})/iu
    ],
    de: [
      ~r/(?<![\p{L}\p{N}.,:\/-])(?<first>\d{1,2})\.(?: ?[-–—] ?| bis (?:zum |einschließlich )?)(?<last>\d{1,2})\. (?<month>\p{L}{3,9})(?!\p{L})/iu,
      ~r/(?<![\p{L}\p{N}])zwischen (?:dem )?(?<first>\d{1,2})\. und (?:dem )?(?<last>\d{1,2})\. (?<month>\p{L}{3,9})(?!\p{L})/iu
    ],
    fr: [
      ~r/(?<![\p{L}\p{N}.,:\/-])(?<first>\d{1,2})(?:er)?(?: ?[-–—] ?| (?:au|jusqu['’]au) )(?<last>\d{1,2})(?:er)? (?<month>\p{L}{3,9})(?!\p{L})/iu,
      ~r/(?<![\p{L}\p{N}])entre le (?<first>\d{1,2})(?:er)? et (?:le )?(?<last>\d{1,2})(?:er)? (?<month>\p{L}{3,9})(?!\p{L})/iu
    ],
    es: [
      ~r/(?<![\p{L}\p{N}.,:\/-])(?<first>\d{1,2})(?: ?[-–—] ?| (?:al|hasta el|a) )(?<last>\d{1,2}) de (?<month>\p{L}{3,10})(?!\p{L})/iu,
      ~r/(?<![\p{L}\p{N}])entre el (?<first>\d{1,2}) y (?:el )?(?<last>\d{1,2}) de (?<month>\p{L}{3,10})(?!\p{L})/iu
    ]
  }

  # What joins the days where it is no word for `to`, and the word that is.
  @unlike_to ~r/^\s*(?:[-–—~〜～]|(?:through|thru|until|till)(?!\p{L}).*|jusqu.*)\s*$/iu
  @to %{en: " to ", de: " bis ", fr: " au ", es: " al ", ja: "から"}

  @doc false
  @spec digits(String.t(), Locales.tag()) :: {String.t(), [Plain.replacement()]}
  def digits(text, locale) do
    language = Locales.language(locale)

    first =
      [Map.get(@month_first, language), Map.get(@between_month_first, language)]
      |> Enum.reject(&is_nil/1)
      |> Enum.flat_map(&found(&1, text, language, locale))
      |> Enum.flat_map(&said_again(&1, :last, text, language))

    last =
      @month_last
      |> Map.get(language, [])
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
        first > month or not after_month?(text, first, language, locale) do
      {month, first, last}
    end
  end

  # The 5 of `every June 5 until 30 December 2028` has a month of its own.
  defp after_month?(_text, _first, :ja, _locale) do
    false
  end

  defp after_month?(text, {start, _length}, language, locale) do
    case Regex.run(~r/(\p{L}{3,9})\.? $/u, binary_part(text, 0, start)) do
      [_all, word] -> language == :en and month?(word, language, locale)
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
      [{start, length, Map.fetch!(@to, language)}]
    else
      []
    end
  end

  defp in_order?(first, last) do
    first = String.to_integer(first)
    last = String.to_integer(last)

    first in 1..31 and last in 1..31 and first < last
  end

  defp month?(_month, :ja, _locale) do
    true
  end

  defp month?(month, _language, locale) do
    match?({:ok, _month}, Months.resolve(month, locale))
  end

  # The day with its month, as its language writes the two.
  defp with_month(text, month, {_first, {start, length} = last}, :last, language) do
    if language == :ja do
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

    cond do
      language == :de -> 1
      language == :fr and String.starts_with?(rest, "er") -> 2
      language == :en and Regex.match?(~r/^(?:st|nd|rd|th)/i, rest) -> 2
      true -> 0
    end
  end

  defp written(:de, day, month) do
    "#{day}. #{month}"
  end

  defp written(:es, day, month) do
    "#{day} de #{month}"
  end

  defp written(_language, day, month) do
    "#{day} #{month}"
  end

  defp slice(text, {start, length}) do
    binary_part(text, start, length)
  end
end
