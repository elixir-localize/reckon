defmodule Reckon.Tokenizer.ShortDates do
  @moduledoc false

  # Dates with a shortened month or weekday, written out for the date parser,
  # which knows the forms that CLDR has and no others: `5. Jun 2027`, `5 sept
  # 2027`, `Mo, 7. Juni` and `5.6.`, whose month is a number.
  #
  # A month is shortened only after a day or before a year, since `mar` and
  # `Sep` are words of their own.

  alias Reckon.{Language, Locales, Plain}
  alias Reckon.Tokenizer.Spelled

  @before_day ~r/(?<![\p{L}\p{N}])(#{Language.pattern(:short_dates_before_day)})\.? (?=\d{1,2}(?!\d))/iu
  @before_year ~r/(?<![\p{L}\p{N}])(\p{L}{3,4})\.? (?=[12]\d{3}(?!\d))/iu

  # `2027/06/05`, which is a date in every language. `2027/6` is a fraction.
  @year_first ~r/(?<![\p{N}\/.,])([12]\d{3})\/(0?[1-9]|1[0-2])\/(0?[1-9]|[12]\d|3[01])(?![\p{N}\/]|[.,]\d)/u

  @figures ~r/(?<![\p{N}.,])(0?[1-9]|[12]\d|3[01])\.(0?[1-9]|1[0-2])\.(?![\p{N}])([-–]?)/u

  # The far end of `5.6.-10.6.2027`.
  @far_end ~r/(?<=[-–])(0?[1-9]|[12]\d|3[01])\.(0?[1-9]|1[0-2])\.(?=\d{4}(?!\d))/u

  @doc false
  @spec digits(String.t(), Locales.tag()) :: {String.t(), [Plain.replacement()]}
  def digits(text, locale) do
    language = Locales.language(locale)

    [
      months(Language.get(:short_dates_after_day, language), text, language, ""),
      months(@before_day, text, language, " "),
      months(@before_year, text, language, " "),
      year_first(text),
      figures(language, text),
      weekdays(language, text)
    ]
    |> Enum.concat()
    |> Enum.sort()
    |> Enum.dedup_by(fn {start, _length, _month} -> start end)
    |> Spelled.written(text)
  end

  defp months(nil, _text, _language, _gap) do
    []
  end

  defp months(pattern, text, language, gap) do
    names = Language.get(:short_dates_months, language, %{})

    for [{start, length}, word] <- Regex.scan(pattern, text, return: :index),
        name = names[String.downcase(slice(text, word))],
        not is_nil(name) do
      {start, length, name <> gap}
    end
  end

  defp year_first(text) do
    for [{start, length} | parts] <- Regex.scan(@year_first, text, return: :index) do
      written = Enum.map_join(parts, "-", &String.pad_leading(slice(text, &1), 2, "0"))

      {start, length, written}
    end
  end

  defp figures(language, text) do
    case Language.fetch(:short_dates_month_names, language) do
      {:ok, months} -> far_ends(text, months) ++ near_ends(text, months)
      :error -> []
    end
  end

  defp far_ends(text, months) do
    for [{start, length}, day, month] <- Regex.scan(@far_end, text, return: :index) do
      {start, length, "#{slice(text, day)}. #{named(text, month, months)} "}
    end
  end

  defp near_ends(text, months) do
    for [{start, length}, day, month, dash] <- Regex.scan(@figures, text, return: :index) do
      # `5.6.-10.6.` is a span, and in `Juni-10` it is no month and a sign.
      gap =
        if elem(dash, 1) > 0 do
          " - "
        else
          ""
        end

      {start, length, "#{slice(text, day)}. #{named(text, month, months)}#{gap}"}
    end
  end

  defp named(text, month, months) do
    Enum.at(months, String.to_integer(slice(text, month)) - 1)
  end

  defp weekdays(language, text) do
    for {:ok, {pattern, ending}} <- [Language.fetch(:short_dates_weekdays, language)],
        [{start, length}, day] <- Regex.scan(pattern, text, return: :index) do
      {start, length, slice(text, day) <> ending}
    end
  end

  defp slice(text, {start, length}) do
    binary_part(text, start, length)
  end
end
