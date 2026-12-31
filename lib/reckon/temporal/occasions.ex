defmodule Reckon.Temporal.Occasions do
  @moduledoc false

  # How many of a weekday, or of weekends, there are in a period or up to a day:
  # `how many Mondays in 2027`, `wie viele Wochenenden bis Juni`, `combien de
  # lundis y a-t-il en juin`, `6月の月曜日の数`.
  #
  # A weekend is counted by the day it begins on, so that one which runs over the
  # end of a month is counted once. What is left of a period begins today.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Sky.Phases
  alias Reckon.Temporal.Recurrence.WeekdayList
  alias Reckon.Temporal.{Week, Within}
  alias Reckon.Tree.Build

  @marks ["?", "？"]

  @doc false
  @spec match([Token.t()], keyword()) ::
          {:ok, Reckon.Tree.t()} | {:error, term()} | :error
  def match(tokens, options) do
    locale = Keyword.fetch!(options, :locale)
    today = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)
    tokens = Enum.reject(tokens, &(&1.source in @marks))

    context = %{language: Locales.language(locale), locale: locale}

    with :ok <- of_no_hour(tokens, locale),
         {:ok, day, rest} <- asked(tokens, Map.put(context, :options, options)),
         {:ok, days} <- within(rest, tokens, locale, today) do
      {from, to} = days.said

      {:ok, {between(day), day, Build.moment(from), Build.moment(to)}}
    end
  end

  defp between(phase) when is_atom(phase) do
    :phases_between
  end

  defp between(_weekday) do
    :weekdays_between
  end

  # The day and the hour of `cuántos viernes a las 9:00` are one token.
  defp of_no_hour(tokens, locale) do
    case question(tokens, locale) do
      {:ok, [%Token{kind: :temporal, value: %{day_of_week: _day, hour: _hour}} | _rest]} ->
        if asked?(tokens) do
          {:error, :not_a_day}
        else
          :ok
        end

      _no_hour ->
        :ok
    end
  end

  # The `de` of `combien de lundis` asks nothing in `de lundi à vendredi`.
  defp asked?([%Token{kind: kind} | _rest]) do
    kind == :word
  end

  defp asked?([]) do
    false
  end

  # `how many Fridays at 9am` is of no period, and was 9:00 AM.
  defp within(rest, tokens, locale, today) do
    days = Within.days(rest, locale, today)

    if days == :error and asked?(tokens) and Enum.any?(rest, &(&1.kind == :temporal)) do
      {:error, :not_a_day}
    else
      days
    end
  end

  @doc false
  @spec count(1..7, Date.t(), Date.t()) :: non_neg_integer()
  def count(weekday, first, last) do
    to_first = Integer.mod(weekday - Date.day_of_week(first), 7)

    max(Integer.floor_div(Date.diff(last, first) - to_first, 7) + 1, 0)
  end

  # `2027年6月に月曜日は何回`, `6月の月曜日の数`: the days are between the period and
  # the question.
  defp asked(tokens, %{language: language} = context) when trait?(language, :particles) do
    text = Enum.map_join(tokens, & &1.source)

    if String.contains?(text, Language.fetch!(:occasions_asked, language)) do
      with :error <- phase(tokens, context) do
        tokens
        |> Enum.with_index()
        |> Enum.find_value(:error, &named_at(&1, tokens, context))
      end
    else
      :error
    end
  end

  defp asked(tokens, context) do
    with {:ok, rest} <- question(tokens, context.locale),
         :error <- phase(rest, context),
         {:ok, weekday, taken} <- weekday(rest, context) do
      {:ok, weekday, Enum.drop(rest, taken)}
    end
  end

  # `how many full moons in 2027`, `2027年の満月の数`
  defp phase(tokens, %{language: language, options: options}) do
    case Phases.name_in(tokens, options) do
      {before, phase, _plural?, rest} ->
        if Enum.empty?(before) or trait?(language, :particles) do
          {:ok, phase, before ++ rest}
        else
          :error
        end

      nil ->
        :error
    end
  end

  defp named_at({_token, index}, tokens, context) do
    {before, rest} = Enum.split(tokens, index)

    case weekday(rest, context) do
      {:ok, weekday, taken} -> {:ok, weekday, before ++ Enum.drop(rest, taken)}
      :error -> nil
    end
  end

  defp question(tokens, locale) do
    rest = Within.asked(tokens, locale)

    if rest == tokens do
      :error
    else
      {:ok, rest}
    end
  end

  defp weekday([token | _rest] = tokens, context) do
    words = Enum.map(tokens, &word/1)

    case Lexicon.weekend(words, context.locale) do
      nil -> one_weekday(token, context)
      taken -> {:ok, elem(Week.weekend(context.locale), 0), taken}
    end
  end

  defp weekday([], _context) do
    :error
  end

  defp one_weekday(%Token{kind: :temporal, value: %{day_of_week: weekday} = fields}, _context) do
    plain = Map.drop(fields, [:calendar, :day_of_week, :relative])

    if Enum.empty?(plain) do
      {:ok, weekday, 1}
    else
      :error
    end
  end

  defp one_weekday(%Token{kind: :word} = token, context) do
    case WeekdayList.find([singular(word(token), context.language)], context.locale) do
      {[weekday], _position} -> {:ok, weekday, 1}
      _no_weekday -> :error
    end
  end

  defp one_weekday(_token, _context) do
    :error
  end

  # `Montage` and `Montagen`.
  defp singular(word, language) do
    case Language.fetch(:occasions_plural_ending, language) do
      {:ok, ending} -> String.replace(word, ending, "")
      :error -> word
    end
  end

  defp word(%Token{source: source}) do
    String.downcase(source)
  end
end
