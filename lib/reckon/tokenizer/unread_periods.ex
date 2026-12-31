defmodule Reckon.Tokenizer.UnreadPeriods do
  @moduledoc false

  # Lines about a whole month or week that would be answered with a part of what they
  # say. `every June` does not say which day of it comes round, and `next week in the
  # evening` has seven evenings. They are refused, and not answered with the June or the
  # week alone.

  alias Almanac.Weekdays
  alias Reckon.{Language, Lexicon, Locales, Sky, Token}
  alias Reckon.Temporal.Recurrence.{DayParts, Habits, PeriodEnds}
  alias Reckon.Temporal.Workdays
  alias Reckon.Tokenizer.SeveralDays

  # The words of a repeat that name no day. `daily in June` is every day of it.
  @yearly Language.words(:unread_periods_yearly)
  @every_day Language.words(:unread_periods_every_day)
  @day_fields [:day, :day_of_week, :holiday, :hour]
  @periods [:week, :month, :quarter, :year]
  @quarters ~w(Q q T t)

  @doc false
  @spec check([Token.t()], Locales.tag()) :: :ok | {:error, {:unexpected, String.t()}}
  def check(tokens, locale) do
    unread = at_the_weekend(tokens, locale) || beside_a_phase(tokens, locale)

    if is_nil(unread) do
      check_periods(tokens, locale)
    else
      {:error, {:unexpected, unread.source}}
    end
  end

  # `full moon and Christmas` is two days, and the days between them are read.
  defp beside_a_phase(tokens, locale) do
    if Sky.phase?(tokens, locale) and not SeveralDays.repeats?(tokens, locale) and
         not Enum.any?(tokens, &(&1.kind == :money or between?(&1, locale))) do
      tokens
      |> Enum.zip(Enum.drop(tokens, 1))
      |> Enum.find_value(&and_a_day/1)
    end
  end

  defp and_a_day({%Token{value: :intersect}, %Token{kind: :temporal} = day}) do
    day
  end

  defp and_a_day(_others) do
    nil
  end

  defp between?(%Token{source: source}, locale) do
    Language.word?(:link_between, String.downcase(source), locale)
  end

  # `the weekend at 9am` has two of them, and `祝日の9時` one on each holiday.
  defp at_the_weekend(tokens, locale) do
    if Enum.any?(tokens, &time_alone?/1) and not Enum.any?(tokens, &(&1.kind == :money)) and
         not SeveralDays.repeats?(Habits.arrange(tokens, locale), locale) do
      Enum.find(tokens, &(&1.kind == :word and days?(&1, locale)))
    end
  end

  defp days?(%Token{source: source}, locale) do
    words =
      source
      |> String.downcase()
      |> String.split()

    not is_nil(Lexicon.weekend(Enum.take(words, -1), locale)) or
      Enum.any?(words, &Language.word?(:unread_periods_days, &1, locale))
  end

  defp time_alone?(%Token{kind: :temporal, value: %{hour: _hour} = fields}) do
    not is_map_key(fields, :day) and not is_map_key(fields, :day_of_week)
  end

  defp time_alone?(_token) do
    false
  end

  defp check_periods(tokens, locale) do
    if Enum.any?(tokens, &(amount?(&1) or day?(&1, locale))) or a_day_of_it?(tokens, locale) or
         PeriodEnds.of_a_month?(tokens, locale) or Sky.phase?(tokens, locale) or
         Workdays.placed?(tokens, locale) do
      :ok
    else
      refused(tokens, locale)
    end
  end

  # `the last day of every June`, `3 days before every June`, `毎年6月と7月の5日`
  defp a_day_of_it?(tokens, locale) do
    tokens
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.any?(fn [one, other] ->
      (one.value == "day" and other.value in [:before, :after]) or
        (one.kind == :number and other.said == :day) or
        (other.value == "day" and
           match?({:ok, _place}, Lexicon.ordinal(String.downcase(one.source), locale)))
    end)
  end

  defp refused(tokens, locale) do
    period = month_that_repeats(tokens, locale) || period_in_a_part(tokens, locale)

    if is_nil(period) do
      :ok
    else
      {:error, {:unexpected, period.source}}
    end
  end

  # `every June`, `yearly in June`, `every year in June`
  defp month_that_repeats(tokens, locale) do
    tokens
    |> Enum.with_index()
    |> Enum.find_value(fn {token, index} ->
      after_every(token, Enum.drop(tokens, index + 1), locale)
    end)
  end

  defp after_every(%Token{source: source}, rest, locale) do
    said = String.downcase(source)

    cond do
      Lexicon.every?(said, locale) and said not in @every_day -> month_next(rest, said)
      said in @yearly -> month_beside(rest)
      true -> nil
    end
  end

  # The 6月 of `毎年6月` is a number and a word, as `every Q1` is a word and a number.
  defp month_next([%Token{kind: :number, value: number} = month, %Token{said: :month} | _], _said)
       when number in 1..12 do
    month
  end

  defp month_next([%Token{source: source}, %Token{kind: :number, value: number} = quarter | _], _)
       when source in @quarters and number in 1..4 do
    quarter
  end

  defp month_next([%Token{kind: :unit, value: "year"}, _preposition | rest], _said) do
    first_month(rest)
  end

  defp month_next(rest, said) do
    first_month(rest) || (said in @yearly && month_beside(rest)) || nil
  end

  # `yearly in June`, `毎年の6月`
  defp month_beside([_preposition | after_it] = rest) do
    first_month(rest) || first_month(after_it)
  end

  defp month_beside([]) do
    nil
  end

  defp first_month([%Token{} = token | _rest]) do
    if month?(token) do
      token
    end
  end

  defp first_month([]) do
    nil
  end

  # `June evening`, `next week in the morning`
  defp period_in_a_part([%Token{} = token | rest], locale) do
    if period?(token) and not is_nil(DayParts.beside_day(rest, locale)) do
      hd(rest)
    else
      period_in_a_part(rest, locale)
    end
  end

  defp period_in_a_part([], _locale) do
    nil
  end

  defp month?(%Token{kind: :temporal, value: %{} = fields}) do
    (is_map_key(fields, :month) or is_map_key(fields, :quarter)) and without_day?(fields)
  end

  defp month?(_token) do
    false
  end

  defp period?(%Token{kind: :temporal, value: %{} = fields}) do
    Enum.any?(@periods, &is_map_key(fields, &1)) and without_day?(fields)
  end

  defp period?(%Token{kind: :temporal, value: {:deictic, {period, _offset}}}) do
    period in @periods
  end

  defp period?(%Token{kind: :temporal, value: {:week, _offset, _first}}) do
    true
  end

  defp period?(_token) do
    false
  end

  defp without_day?(fields) do
    not Enum.any?(@day_fields, &is_map_key(fields, &1))
  end

  defp day?(%Token{kind: :ordinal}, _locale) do
    true
  end

  defp day?(%Token{kind: :temporal, value: %{} = fields}, _locale) do
    is_map_key(fields, :day) or is_map_key(fields, :day_of_week)
  end

  defp day?(%Token{source: source}, locale) do
    String.length(source) > 1 and
      match?({:ok, _weekday}, Weekdays.resolve(String.downcase(source), locale))
  end

  defp amount?(%Token{kind: kind}) do
    kind in [:money, :percentage, :currency]
  end
end
