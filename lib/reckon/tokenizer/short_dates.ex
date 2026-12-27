defmodule Reckon.Tokenizer.ShortDates do
  @moduledoc false

  # Dates with a shortened month or weekday, written out for the date parser,
  # which knows the forms that CLDR has and no others: `5. Jun 2027`, `5 sept
  # 2027`, `Mo, 7. Juni` and `5.6.`, whose month is a number.
  #
  # A month is shortened only after a day or before a year, since `mar` and
  # `Sep` are words of their own.

  alias Reckon.{Locales, Plain}
  alias Reckon.Tokenizer.Spelled

  @months %{
    # American English has `Sep` and British English `Sept`.
    en: %{"sep" => "September", "sept" => "September"},
    de: %{
      "jan" => "Januar",
      "feb" => "Februar",
      "mrz" => "März",
      "mär" => "März",
      "apr" => "April",
      "jun" => "Juni",
      "jul" => "Juli",
      "aug" => "August",
      "sep" => "September",
      "sept" => "September",
      "okt" => "Oktober",
      "nov" => "November",
      "dez" => "Dezember"
    },
    fr: %{
      "janv" => "janvier",
      "jan" => "janvier",
      "fév" => "février",
      "févr" => "février",
      "avr" => "avril",
      "juil" => "juillet",
      "sept" => "septembre",
      "sep" => "septembre",
      "oct" => "octobre",
      "nov" => "novembre",
      "déc" => "décembre"
    },
    es: %{
      "ene" => "enero",
      "feb" => "febrero",
      "mar" => "marzo",
      "abr" => "abril",
      "may" => "mayo",
      "jun" => "junio",
      "jul" => "julio",
      "ago" => "agosto",
      "sep" => "septiembre",
      "sept" => "septiembre",
      "oct" => "octubre",
      "nov" => "noviembre",
      "dic" => "diciembre"
    }
  }

  @german_months ~w(Januar Februar März April Mai Juni Juli August September Oktober November Dezember)

  # The word with the point that it may have. In German the day has one too.
  @after_day %{
    en: ~r/(?<=\d )(\p{L}{3,4})(?![\p{L}\p{N}])\.?/iu,
    de: ~r/(?<=\d\. )(\p{L}{3,4})(?![\p{L}\p{N}])\.?/iu,
    fr: ~r/(?<=\d )(\p{L}{3,4})(?![\p{L}\p{N}])\.?/iu,
    es: ~r/(?<=\d )(\p{L}{3,4})(?![\p{L}\p{N}])\.?/iu
  }
  @before_day ~r/(?<![\p{L}\p{N}])(sept?)\.? (?=\d{1,2}(?!\d))/iu
  @before_year ~r/(?<![\p{L}\p{N}])(\p{L}{3,4})\.? (?=[12]\d{3}(?!\d))/iu

  # `2027/06/05`, which is a date in every language. `2027/6` is a fraction.
  @year_first ~r/(?<![\p{N}\/.,])([12]\d{3})\/(0?[1-9]|1[0-2])\/(0?[1-9]|[12]\d|3[01])(?![\p{N}\/]|[.,]\d)/u

  @figures ~r/(?<![\p{N}.,])(0?[1-9]|[12]\d|3[01])\.(0?[1-9]|1[0-2])\.(?![\p{N}])([-–]?)/u

  # The far end of `5.6.-10.6.2027`.
  @far_end ~r/(?<=[-–])(0?[1-9]|[12]\d|3[01])\.(0?[1-9]|1[0-2])\.(?=\d{4}(?!\d))/u
  @weekday ~r/(?<![\p{L}\p{N}])((?:Mo|Di|Mi|Do|Fr|Sa|So)),?(?= \d{1,2}\. ?\p{L})/u
  @french_weekday ~r/(?<![\p{L}\p{N}])(lun|mar|mer|jeu|ven|sam|dim)(?= \d{1,2} \p{L})/iu

  @doc false
  @spec digits(String.t(), Locales.tag()) :: {String.t(), [Plain.replacement()]}
  def digits(text, locale) do
    language = Locales.language(locale)

    [
      months(Map.get(@after_day, language), text, language, ""),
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
    names = Map.get(@months, language, %{})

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

  defp figures(:de, text) do
    far_ends =
      for [{start, length}, day, month] <- Regex.scan(@far_end, text, return: :index) do
        name = Enum.at(@german_months, String.to_integer(slice(text, month)) - 1)

        {start, length, "#{slice(text, day)}. #{name} "}
      end

    far_ends ++ near_ends(text)
  end

  defp figures(_language, _text) do
    []
  end

  defp near_ends(text) do
    for [{start, length}, day, month, dash] <- Regex.scan(@figures, text, return: :index) do
      name = Enum.at(@german_months, String.to_integer(slice(text, month)) - 1)

      # `5.6.-10.6.` is a span, and in `Juni-10` it is no month and a sign.
      gap =
        if elem(dash, 1) > 0 do
          " - "
        else
          ""
        end

      {start, length, "#{slice(text, day)}. #{name}#{gap}"}
    end
  end

  defp weekdays(:de, text) do
    for [{start, length}, day] <- Regex.scan(@weekday, text, return: :index) do
      {start, length, "#{slice(text, day)}.,"}
    end
  end

  defp weekdays(:fr, text) do
    for [{start, length}, day] <- Regex.scan(@french_weekday, text, return: :index) do
      {start, length, "#{slice(text, day)}."}
    end
  end

  defp weekdays(_language, _text) do
    []
  end

  defp slice(text, {start, length}) do
    binary_part(text, start, length)
  end
end
