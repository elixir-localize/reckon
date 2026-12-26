defmodule Reckon.Temporal.Recurrence.MonthDays do
  @moduledoc false

  # The days of a month a line repeats on: `last day of every month`, `every
  # month on the 15th`, `毎月15日`, `毎月末`, `every December 25`.

  alias Reckon.{Lexicon, Locales, Token}

  @directions [:after, :before]

  @doc false
  # Japanese writes a day of the month as a number and `日`, and the last one as
  # `末` or `最終日`. `日` is Sunday as well, so it is emptied where it is a day.
  @spec mark([Token.t()], Locales.locale()) :: [Token.t()]
  def mark(tokens, locale) do
    if Locales.language(locale) == :ja do
      japanese(tokens, locale)
    else
      tokens
    end
  end

  defp japanese(
         [%Token{kind: :number, value: day} = number, %Token{source: "日"} = unit | rest],
         locale
       )
       when day in 1..31 do
    if length?(rest) do
      [number, unit | japanese(rest, locale)]
    else
      [%{number | kind: :ordinal}, %{unit | source: ""} | japanese(rest, locale)]
    end
  end

  defp japanese([%Token{source: "末"} = last | rest], locale) do
    [%{last | kind: :ordinal, value: -1} | japanese(rest, locale)]
  end

  defp japanese([%Token{} = position, %Token{source: "日"} = unit | rest], locale) do
    if ordinal?(position, locale) do
      [position, %{unit | source: ""} | japanese(rest, locale)]
    else
      [position | japanese([unit | rest], locale)]
    end
  end

  defp japanese([token | rest], locale) do
    [token | japanese(rest, locale)]
  end

  defp japanese([], _locale) do
    []
  end

  # `3日後` and `3日間` are three days.
  defp length?([%Token{kind: :keyword, value: value} | _rest]) do
    value in @directions
  end

  defp length?([%Token{source: source} | _rest]) do
    source == "間"
  end

  defp length?([]) do
    false
  end

  @doc false
  # Whether the position in the line is a day of the month: one in digits, or
  # one with the word for a day or for `of` after it.
  @spec named?([Token.t()], Locales.locale()) :: boolean()
  def named?(tokens, locale) do
    Enum.any?(tokens, &(&1.kind == :ordinal)) or
      tokens
      |> Enum.zip(Enum.drop(tokens, 1))
      |> Enum.any?(fn {position, next} -> day?(next) and ordinal?(position, locale) end)
  end

  defp day?(%Token{kind: :unit, value: value}) do
    value == "day"
  end

  defp day?(%Token{kind: :keyword, value: value}) do
    value == :of
  end

  defp day?(_token) do
    false
  end

  defp ordinal?(%Token{source: source}, locale) do
    source
    |> String.downcase()
    |> Lexicon.ordinal(locale)
    |> then(&match?({:ok, _position}, &1))
  end

  @doc false
  # The month and day of the one date in the line, if there is one.
  @spec date([Token.t()]) :: {1..12, 1..31} | nil
  def date(tokens) do
    dates =
      for %Token{kind: :temporal, value: %{month: month, day: day}} <- tokens do
        {month, day}
      end

    case dates do
      [date] -> date
      _none_or_several -> nil
    end
  end
end
