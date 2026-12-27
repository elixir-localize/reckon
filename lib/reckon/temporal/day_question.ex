defmodule Reckon.Temporal.DayQuestion do
  @moduledoc false

  # Which day it is or was so long from today, asked in so many words: `what day
  # is it in 100 days`, `welcher Tag war vor 100 Tagen`, `100日後は何日`.
  #
  # The question goes and what is left is the day. `what day is June 5` asks which
  # weekday it is, and is read elsewhere. `what day of the week is it in 100 days`
  # asks for the weekday of such a day.

  alias Reckon.{Locales, Token}
  alias Reckon.Temporal.Relative

  @questions %{
    en: [
      "what day is it",
      "what day is",
      "what day was it",
      "what day was",
      "what day will it be",
      "what date is it",
      "what date is",
      "what date was it",
      "what date was",
      "what date will it be",
      "what is the date",
      "what's the date",
      "what will the date be",
      "what was the date"
    ],
    de: [
      "welcher tag ist es",
      "welcher tag ist",
      "welcher tag war es",
      "welcher tag war",
      "welches datum ist",
      "welches datum war",
      "welches datum haben wir",
      "welches datum hatten wir"
    ],
    fr: [
      "quel jour serons-nous",
      "quel jour sera-t-on",
      "quel jour étions-nous",
      "quel jour était-on",
      "quelle est la date",
      "quelle date sera-t-on",
      "quelle date serons-nous",
      "quelle date était-ce",
      "quelle sera la date",
      "quelle était la date"
    ],
    es: [
      "qué día es",
      "qué día será",
      "qué día fue",
      "qué día era",
      "qué fecha es",
      "qué fecha será",
      "qué fecha fue",
      "qué fecha era"
    ]
  }

  @weekdays %{
    en: [
      "what day of the week is it",
      "what day of the week is",
      "what day of the week will it be",
      "what day of the week was it",
      "what day of the week was",
      "what weekday is it",
      "what weekday is",
      "what weekday will it be",
      "what weekday was it",
      "which day of the week is it",
      "which weekday is it",
      "day of the week"
    ],
    de: [
      "welcher wochentag ist es",
      "welcher wochentag ist",
      "welcher wochentag war es",
      "welcher wochentag war"
    ],
    fr: [
      "quel jour de la semaine",
      "quel jour de la semaine sera-t-on",
      "quel jour de la semaine serons-nous",
      "quel jour de la semaine était-on",
      "quel jour de la semaine étions-nous"
    ],
    es: [
      "qué día de la semana es",
      "qué día de la semana será",
      "qué día de la semana fue",
      "qué día de la semana era"
    ],
    ja: ["は何曜日", "は何曜日ですか"]
  }

  @japanese ["は何日", "は何日ですか", "は何月何日", "は何月何日ですか", "の日付"]
  @longest 7

  @doc false
  @spec arrange([Token.t()], Locales.tag()) :: [Token.t()]
  def arrange(tokens, locale) do
    tokens = Enum.reject(tokens, &(&1.source in ["?", "？"]))
    language = Locales.language(locale)
    rest = without_question(tokens, language, questions(language))

    if not is_nil(rest) and Relative.match(rest, locale: locale) != :error do
      rest
    else
      tokens
    end
  end

  @doc false
  # The tokens of the day whose weekday is asked for.
  @spec match([Token.t()], keyword()) :: {:ok, [Token.t()]} | :error
  def match(tokens, options) do
    locale = Keyword.fetch!(options, :locale)
    language = Locales.language(locale)
    tokens = Enum.reject(tokens, &(&1.source in ["?", "？"]))
    rest = without_question(tokens, language, Map.fetch!(@weekdays, language))

    if is_nil(rest) or not Enum.any?(rest, &(&1.kind == :unit)) do
      :error
    else
      {:ok, rest}
    end
  end

  @doc false
  @spec weekday(term(), Locales.tag()) :: {:ok, String.t()} | {:error, term()}
  def weekday(%Tempo{} = day, locale) do
    with {:ok, date} <- Tempo.to_date(day) do
      Localize.Calendar.localize(date, :day_of_week, locale: locale)
    end
  end

  def weekday(_time, _locale) do
    {:error, :not_a_day}
  end

  defp questions(:ja) do
    @japanese
  end

  defp questions(language) do
    Map.get(@questions, language, @questions.en)
  end

  defp without_question(tokens, :ja, questions) do
    Enum.find_value(2..@longest, fn length ->
      {rest, question} = Enum.split(tokens, -length)

      if Enum.map_join(question, & &1.source) in questions do
        rest
      end
    end)
  end

  defp without_question(tokens, _language, questions) do
    Enum.find_value(7..2//-1, fn length ->
      {question, rest} = Enum.split(tokens, length)

      if Enum.map_join(question, " ", &spoken/1) in questions do
        rest
      end
    end)
  end

  defp spoken(%Token{source: source}) do
    source
    |> String.downcase()
    |> String.replace("’", "'")
  end
end
