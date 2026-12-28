defmodule Reckon.Tokenizer.UnreadPeriods do
  @moduledoc false

  # Lines about a whole month or week that would be answered with a part of what they
  # say. `every June` does not say which day of it comes round, and `next week in the
  # evening` has seven evenings. They are refused, and not answered with the June or the
  # week alone. So is `every June 5 to July 10`, a stretch of days in each year.

  alias Almanac.Weekdays
  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.{DayParts, PeriodEnds}

  # The words of a repeat that name no day. `daily in June` is every day of it.
  @yearly ~w(yearly annually quarterly monthly fortnightly biweekly weekly
    jährlich vierteljährlich monatlich wöchentlich
    annuellement trimestriellement mensuellement hebdomadairement
    anualmente trimestralmente mensualmente quincenalmente semanalmente 毎年)
  @every_day ["毎日"]
  @day_fields [:day, :day_of_week, :holiday, :hour]
  @periods [:week, :month, :quarter, :year]
  @quarters ~w(Q q T t)
  @to ~w(to à au a al から)

  @doc false
  @spec check([Token.t()], Locales.tag()) :: :ok | {:error, {:unexpected, String.t()}}
  def check(tokens, locale) do
    case stretch_that_repeats(tokens, locale) do
      nil -> read(tokens, locale)
      %Token{source: source} -> {:error, {:unexpected, source}}
    end
  end

  defp stretch_that_repeats([every, from, %Token{source: to} = joining, last | rest], locale) do
    if String.downcase(to) in @to and date?(from) and date?(last) and
         Lexicon.every?(String.downcase(every.source), locale) do
      last
    else
      stretch_that_repeats([from, joining, last | rest], locale)
    end
  end

  defp stretch_that_repeats(_tokens, _locale) do
    nil
  end

  defp date?(%Token{kind: :temporal, value: %{month: _month, day: _day}}) do
    true
  end

  defp date?(_token) do
    false
  end

  defp read(tokens, locale) do
    if Enum.any?(tokens, &(amount?(&1) or day?(&1, locale))) or
         PeriodEnds.of_a_month?(tokens, locale) do
      :ok
    else
      refused(tokens, locale)
    end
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
  defp month_next([%Token{kind: :number, value: number} = month, %Token{source: "月"} | _], _said)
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
