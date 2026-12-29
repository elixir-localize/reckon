defmodule Reckon.Tokenizer.PeriodDays do
  @moduledoc false

  # A day inside a period as Japanese writes it, with the period first:
  # `6月の最終日`, `今月の15日`, `2026年6月末`, `今月の初日`.
  #
  # The other order, `last day of June`, is the tokenizer's own.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token}

  @periods [:month, :quarter, :year]
  @directions [:after, :before]

  # One word each, where the others are a position and `日`.
  @days Language.entries(:period_days_in_one_word)

  # A line that is nothing but one of these is about the period it is said in.
  @ends Language.entries(:period_days_ends)

  @doc false
  # A line that says `every` is asking for a series and not for one day.
  @spec recurring?([Token.t()], Locales.tag()) :: boolean()
  def recurring?(tokens, locale) do
    Enum.any?(tokens, &Lexicon.every?(String.downcase(&1.source), locale))
  end

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    if trait?(Locales.language(locale), :particles) and not recurring?(tokens, locale) do
      dated(tokens, locale)
    else
      tokens
    end
  end

  defp dated([%Token{kind: :word, source: source} = word], _locale)
       when is_map_key(@ends, source) do
    [%{word | kind: :temporal, value: {:period_day, {Map.fetch!(@ends, source), 0}, -1}}]
  end

  defp dated(tokens, locale) do
    joined(tokens, locale)
  end

  defp joined([%Token{kind: :temporal} = token | rest], locale) do
    case dated_period(token, rest, locale) do
      {:ok, dated, rest} -> [dated | joined(rest, locale)]
      :error -> [token | joined(rest, locale)]
    end
  end

  defp joined([token | rest], locale) do
    [token | joined(rest, locale)]
  end

  defp joined([], _locale) do
    []
  end

  defp dated_period(%Token{value: period} = token, rest, locale) do
    {possessive, after_period} = possessive(rest)

    with {:ok, day, count} <- day(after_period, locale),
         {:ok, value} <- within(period, day) do
      {named, rest} = Enum.split(after_period, count)
      taken = [token | possessive] ++ named
      source = Enum.map_join(taken, & &1.source)

      {:ok, Token.covering(Token.new(:temporal, value, source), taken), rest}
    end
  end

  defp possessive([%Token{kind: :keyword, value: :of_reversed} = possessive | rest]) do
    {[possessive], rest}
  end

  defp possessive(tokens) do
    {[], tokens}
  end

  # The day, and how many tokens name it. `6月の3日後` and `6月の3日間` are
  # three days and not the third.
  defp day([%Token{source: source} | _rest], _locale) when is_map_key(@days, source) do
    {:ok, Map.fetch!(@days, source), 1}
  end

  defp day([%Token{kind: :number, value: day}, %Token{said: :day} | rest], _locale)
       when day in 1..31 do
    if length?(rest) do
      :error
    else
      {:ok, day, 2}
    end
  end

  defp day([position, %Token{said: :day} | _rest], locale) do
    position(position, 2, locale)
  end

  defp day([position, %Token{value: :of_reversed}, %Token{said: :day} | _rest], locale) do
    position(position, 3, locale)
  end

  defp day(_tokens, _locale) do
    :error
  end

  defp length?([%Token{kind: :keyword, value: value} | _rest]) do
    value in @directions
  end

  defp length?([%Token{said: said} | _rest]) do
    said == :between
  end

  defp length?([]) do
    false
  end

  defp position(%Token{source: source}, count, locale) do
    with {:ok, position} <- Lexicon.ordinal(source, locale) do
      if position == -1 or position in 1..31 do
        {:ok, position, count}
      else
        :error
      end
    end
  end

  defp within(%{month: _month} = fields, day) when not is_map_key(fields, :day) do
    {:ok, Map.put(fields, :day, day)}
  end

  # `1999年第1四半期の最終日` is a day of the quarter, and none of the year.
  defp within(fields, day) when is_map_key(fields, :quarter) or is_map_key(fields, :half) do
    {:ok, {:period_day, fields, day}}
  end

  defp within({kind, _period, _position, _week} = week, day) when kind == :week_of do
    {:ok, {:period_day, week, day}}
  end

  defp within(%{year: year} = fields, 1) when not is_map_key(fields, :month) do
    {:ok, %{calendar: fields.calendar, year: year, month: 1, day: 1}}
  end

  defp within(%{year: year} = fields, -1) when not is_map_key(fields, :month) do
    {:ok, %{calendar: fields.calendar, year: year, month: 12, day: -1}}
  end

  defp within({:deictic, {period, offset}}, day) when period in @periods do
    {:ok, {:period_day, {period, offset}, day}}
  end

  defp within({:week, offset, first}, day) when day in 1..7 or day == -1 do
    {:ok, {:period_day, {{:week, first}, offset}, day}}
  end

  defp within(_period, _day) do
    :error
  end
end
