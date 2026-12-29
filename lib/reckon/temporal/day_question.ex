defmodule Reckon.Temporal.DayQuestion do
  @moduledoc false

  # Which day it is or was so long from today, asked in so many words: `what day
  # is it in 100 days`, `welcher Tag war vor 100 Tagen`, `100日後は何日`.
  #
  # The question goes and what is left is the day. `what day is June 5` asks which
  # weekday it is, and is read elsewhere. `what day of the week is it in 100 days`
  # asks for the weekday of such a day.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Locales, Token}
  alias Reckon.Temporal.Relative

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
    rest = without_question(tokens, language, Language.fetch!(:day_question_weekdays, language))

    if is_nil(rest) or not Enum.any?(rest, &(&1.kind == :unit)) do
      :error
    else
      {:ok, rest}
    end
  end

  @doc false
  # The weekday of a day, from 1, a Monday, to 7. The first day there is was a Saturday.
  @spec weekday(term()) :: {:ok, {:weekday, 1..7}} | {:error, term()}
  def weekday(%Tempo{} = day) do
    case Tempo.to_date(day) do
      {:ok, date} -> {:ok, {:weekday, Integer.mod(Date.to_gregorian_days(date) + 5, 7) + 1}}
      {:error, _longer_than_a_day} -> {:error, :not_a_day}
    end
  end

  def weekday(_time) do
    {:error, :not_a_day}
  end

  defp questions(language) when trait?(language, :particles) do
    @japanese
  end

  defp questions(language) do
    Language.fetch!(:day_question_questions, language)
  end

  defp without_question(tokens, language, questions) when trait?(language, :particles) do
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
