defmodule Reckon.Sky.Day do
  @moduledoc false

  # The day that the sun or the moon is asked about, where it is counted from another:
  # `sunset in Munich in 5 weeks`, `moon phase 2 days after Christmas`, `5日後の日の入り`.
  #
  # It is taken out of the line before a place is looked for, since `in 5 weeks` begins
  # as `in Munich` does.

  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Temporal.Relative
  alias Reckon.Tree.Build

  @type t :: {:counted, :add | :sub, term(), pos_integer(), String.t()}

  # What `Date.shift/2` calls each length, and how many of it there are.
  @ago Language.words(:sky_day_ago)
  @lengths %{
    "day" => {:day, 1},
    "week" => {:week, 1},
    "fortnight" => {:week, 2},
    "month" => {:month, 1},
    "quarter" => {:month, 3},
    "year" => {:year, 1},
    "decade" => {:year, 10}
  }

  @most %{day: 100_000, week: 14_000, month: 3_300, year: 270}

  @longest 6
  @shortest 2

  @today {:deictic, :today}
  @beginnings [@today, {:deictic, :tomorrow}, {:deictic, :yesterday}]

  @doc false
  # The day, and the line without it.
  @spec take([Token.t()], Locales.tag()) :: {:ok, Reckon.Tree.t(), [Token.t()]} | :error
  def take(tokens, locale) do
    if Enum.any?(tokens, &(&1.kind == :unit)) do
      with :error <- find(tokens, @longest..@shortest//-1, &from_day(&1, locale)) do
        find(tokens, @shortest..@longest, &from_today(&1, locale))
      end
    else
      :error
    end
  end

  @doc false
  @spec shift(Date.t(), t()) :: Date.t()
  def shift(date, {:counted, side, _from, count, unit}) do
    {length, each} = Map.fetch!(@lengths, unit)

    Date.shift(date, [{length, signed(side, count * each)}])
  end

  defp signed(:add, count) do
    count
  end

  defp signed(:sub, count) do
    -count
  end

  defp find(tokens, sizes, read) do
    places = for size <- sizes, start <- 0..length(tokens)//1, do: {start, size}

    Enum.find_value(places, :error, fn {start, size} ->
      {before, rest} = Enum.split(tokens, start)
      {run, left} = Enum.split(rest, size)

      if length(run) == size do
        taken(ends?(run, before, left) && read.(run), before, left)
      end
    end)
  end

  defp taken({_side, _from, {:quantity, _count, _unit}} = day, before, left) do
    {:ok, day, before ++ left}
  end

  defp taken(_no_day, _before, _left) do
    nil
  end

  # The `2 days before` of `2 days before sunset` is of the sunset, where `2 days ago`
  # is of today. In Japanese it is of what is before it, and `2日前の日の入り` has nothing.
  defp ends?(run, before, left) do
    %Token{value: way, source: source} = List.last(run)

    cond do
      way not in [:before, :after] or String.downcase(source) in @ago -> true
      String.match?(source, ~r/\p{Han}/u) -> Enum.empty?(before) or match?([_ | _], left)
      true -> not match?([%Token{kind: kind} | _] when kind in [:word, :keyword], left)
    end
  end

  # `2 days after June 1`, `2 Tage nach dem 1. Juni`, `a week on Friday`
  defp from_day([count, %Token{kind: :unit} = unit, %Token{value: way}, day], locale) do
    counted(way, day, count, unit, locale)
  end

  defp from_day([count, %Token{kind: :unit} = unit, %Token{value: way}, the, day], locale) do
    if the.kind == :word and way in [:after, :before] do
      counted(way, day, count, unit, locale)
    end
  end

  # `6月1日の2日後`
  defp from_day([day, %Token{said: :of}, count, %Token{kind: :unit} = unit, side], locale) do
    if side.value in [:after, :before] do
      counted(side.value, day, count, unit, locale)
    end
  end

  # `heute in einer Woche`
  defp from_day([%Token{value: from} | [_, _ | _] = run], locale) when from in @beginnings do
    with {side, {:relative, :day, 0}, length} <- from_today(run, locale) do
      {side, Build.moment(from), length}
    end
  end

  defp from_day(_run, _locale) do
    nil
  end

  defp counted(:after, day, count, unit, locale) do
    counted_from(:add, day, count, unit, locale)
  end

  defp counted(:before, day, count, unit, locale) do
    counted_from(:sub, day, count, unit, locale)
  end

  defp counted(:on, day, count, %Token{value: "week"} = unit, locale) do
    counted_from(:add, day, count, unit, locale)
  end

  defp counted(_way, _day, _count, _unit, _locale) do
    nil
  end

  defp counted_from(side, %Token{kind: :temporal, value: from}, count, unit, locale) do
    day(side, Build.moment(from), number(count, locale), unit.value)
  end

  defp counted_from(_side, _no_day, _count, _unit, _locale) do
    nil
  end

  defp number(%Token{kind: :number, value: count}, _locale) do
    count
  end

  defp number(%Token{source: source}, locale) do
    if Lexicon.article?(String.downcase(source), locale) do
      1
    end
  end

  # `in 5 weeks`, `2 days ago`, `il y a 2 jours`
  defp from_today(run, locale) do
    case Relative.match(run, locale: locale) do
      {:ok, {side, from, {:quantity, count, unit}}} ->
        day(side, from, count, unit)

      _no_day ->
        nil
    end
  end

  defp day(side, from, count, unit) when is_integer(count) and count > 0 do
    with {length, each} <- Map.get(@lengths, unit) do
      if count * each <= Map.fetch!(@most, length) do
        {side, from, {:quantity, count, unit}}
      end
    end
  end

  defp day(_side, _from, _count, _unit) do
    nil
  end
end
