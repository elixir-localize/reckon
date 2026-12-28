defmodule Reckon.Temporal.Recurrence.Distance do
  @moduledoc false

  # What a line says that a day is from another: `3 days`, `the day`, `the third
  # day`, `a month`, `2 workdays`, `half an hour`.

  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.{CountedDay, Moved}

  @days %{day: 1, week: 7}
  @minutes %{"hour" => 60, "minute" => 1}

  @most_minutes 100 * 24 * 60
  @most_workdays 100
  @most_hours 1000
  @half 30

  # `une demi-heure` is one word.
  @half_hour "demi-heure"

  @joining ~w(and und et y e と)

  @one %{
    en: ~w(a an one),
    de: ~w(ein eine einen einer),
    fr: ~w(un une),
    es: ~w(un una),
    ja: []
  }

  @working_day "day"

  @type t :: {:day | :month | :year | :workday | :minute, pos_integer()}

  @doc false
  # The distance that the tokens open with, `:error` where there is none, and an error
  # where it is one that no day is counted by.
  @spec read([Token.t()], Locales.tag()) ::
          {:ok, t(), [Token.t()]} | {:error, :not_a_day} | :error
  def read(tokens, locale) do
    with :error <- several_units(tokens, locale) do
      one_unit(tokens, locale)
    end
  end

  # `an hour and a half`, `1 hour 30 minutes`, `half an hour`
  defp several_units(tokens, locale) do
    with {:ok, minutes, rest} <- hours(tokens, locale) do
      case further(rest, locale) do
        {:ok, further, rest} -> {:ok, {:minute, minutes + further}, rest}
        :error -> half_or_none(minutes, tokens, rest, locale)
      end
    end
  end

  # One hour on its own is read as any one unit is.
  defp half_or_none(minutes, tokens, rest, locale) do
    if half_hour?(tokens, locale) do
      {:ok, {:minute, minutes}, rest}
    else
      :error
    end
  end

  defp hours(tokens, locale) do
    case tokens do
      [count, _and, _a, _half, %Token{value: "hour"} | rest] ->
        and_half(count, tokens, rest, locale)

      [_half, _an, %Token{value: "hour"} | rest] ->
        half_an_hour(tokens, rest, locale)

      [_half, %Token{value: "hour"} | rest] ->
        half_or_whole(tokens, rest, locale)

      [_a, %Token{source: @half_hour} | rest] ->
        {:ok, @half, rest}

      _no_hours ->
        :error
    end
  end

  # `two and a half hours`
  defp and_half(count, [_count, joining, _a, half | _hours], rest, locale) do
    hours = count(count, locale)

    if is_integer(hours) and hours <= @most_hours and word(joining) in @joining and
         half?(half, locale) do
      {:ok, hours * 60 + @half, rest}
    else
      :error
    end
  end

  defp half_an_hour(tokens, rest, locale) do
    if half_hour?(tokens, locale) do
      {:ok, @half, rest}
    else
      :error
    end
  end

  defp half_or_whole([count | _rest] = tokens, rest, locale) do
    hours = count(count, locale)

    cond do
      half_hour?(tokens, locale) -> {:ok, @half, rest}
      is_integer(hours) and hours <= @most_hours -> {:ok, hours * 60, rest}
      true -> :error
    end
  end

  defp half_hour?([_count, _and, _a, _half, %Token{value: "hour"} | _rest], _locale) do
    true
  end

  defp half_hour?([_a, %Token{source: @half_hour} | _rest], _locale) do
    true
  end

  # `half an hour`, `media hora`, `eine halbe Stunde`
  defp half_hour?([one, other | rest], locale) do
    (half?(one, locale) and (other.value == "hour" or next_is_hour?(rest))) or
      (word(one) in Map.fetch!(@one, Locales.language(locale)) and half?(other, locale) and
         next_is_hour?(rest))
  end

  defp half_hour?(_tokens, _locale) do
    false
  end

  defp next_is_hour?(tokens) do
    match?([%Token{value: "hour"} | _rest], tokens)
  end

  # What is added to the hours, after `and` or without it.
  defp further(tokens, locale) do
    {_and, rest} = Enum.split_while(tokens, &(word(&1) in @joining))

    case rest do
      [%Token{kind: :number, value: count}, %Token{value: "minute"} | rest]
      when is_integer(count) and count in 1..59 ->
        {:ok, count, rest}

      [one, other | rest] ->
        and_a_half({one, other, rest}, locale)

      _no_more ->
        :error
    end
  end

  # `et demie`, `y media`, and `and a half`
  defp and_a_half({one, other, rest}, locale) do
    cond do
      half?(one, locale) -> {:ok, @half, [other | rest]}
      half?(other, locale) -> {:ok, @half, rest}
      true -> :error
    end
  end

  defp half?(token, locale) do
    Lexicon.half?(word(token), locale)
  end

  defp one_unit([%Token{} = first, %Token{} = second | rest] = tokens, locale) do
    case count(first, locale) do
      nil -> days(tokens, locale)
      count -> counted(count, second, rest, {tokens, locale})
    end
  end

  defp one_unit(_tokens, _locale) do
    :error
  end

  defp counted(count, second, rest, {tokens, locale}) do
    cond do
      working?(second, locale) -> workdays(count, without_day(rest))
      working_day?(second, rest, locale) -> workdays(count, tl(rest))
      is_map_key(@minutes, second.value) -> minutes(count, second, rest)
      second.value == "second" -> {:error, :not_a_day}
      true -> days(tokens, locale)
    end
  end

  defp count(%Token{kind: :number, value: count}, _locale) do
    count
  end

  defp count(%Token{} = token, locale) do
    case CountedDay.in_words(word(token), locale) do
      {:ok, count} -> count
      :error -> nil
    end
  end

  # `2 workdays`, `2 working days`
  defp working?(token, locale) do
    token.kind != :unit and Lexicon.weekday?(word(token), locale)
  end

  defp without_day([%Token{kind: :unit, value: @working_day} | rest]) do
    rest
  end

  defp without_day(rest) do
    rest
  end

  # `2 jours ouvrés`
  defp working_day?(%Token{value: @working_day}, [next | _rest], locale) do
    working?(next, locale)
  end

  defp working_day?(_unit, _rest, _locale) do
    false
  end

  defp workdays(count, rest) when is_integer(count) and count in 1..@most_workdays do
    {:ok, {:workday, count}, rest}
  end

  defp workdays(_count, _rest) do
    {:error, :not_a_day}
  end

  defp minutes(count, %Token{value: unit}, rest) do
    minutes = whole(count, Map.fetch!(@minutes, unit))

    if minutes in 1..@most_minutes do
      {:ok, {:minute, minutes}, rest}
    else
      {:error, :not_a_day}
    end
  end

  defp whole(count, each) when is_integer(count) do
    count * each
  end

  defp whole(count, each) do
    minutes = Decimal.mult(decimal(count), each)

    if Decimal.integer?(minutes) do
      Decimal.to_integer(minutes)
    end
  end

  defp decimal(count) when is_float(count) do
    Decimal.from_float(count)
  end

  defp decimal(%Decimal{} = count) do
    count
  end

  defp days([first | rest] = tokens, locale) do
    case CountedDay.amount(tokens, locale) do
      {:ok, amount, rest} -> {:ok, in_days(amount), rest}
      :error -> one(first, rest, locale)
    end
  end

  # `day before`, where `days before` asks how many there are, and `third day after`.
  defp one(%Token{kind: :unit} = token, rest, locale) do
    if Locales.language(locale) == :ja or Lexicon.plural_unit?(word(token), locale) do
      :error
    else
      with {:ok, amount, []} <- CountedDay.amount([Token.new(:number, 1, "1"), token], locale) do
        {:ok, in_days(amount), rest}
      end
    end
  end

  defp one(%Token{} = token, [%Token{kind: :unit, value: "day"} | rest], locale) do
    case place(token, locale) do
      {:ok, count} when count > 0 -> {:ok, {:day, count}, rest}
      _no_place -> :error
    end
  end

  defp one(_token, _rest, _locale) do
    :error
  end

  defp place(%Token{kind: :ordinal, value: count}, _locale) do
    {:ok, count}
  end

  defp place(token, locale) do
    Lexicon.ordinal(word(token), locale)
  end

  defp in_days({unit, count}) when is_map_key(@days, unit) do
    {:day, count * Map.fetch!(@days, unit)}
  end

  defp in_days(amount) do
    amount
  end

  @doc false
  # The same, on one side of a day.
  @spec away(t(), 1 | -1, Locales.tag()) :: Moved.away() | {:minute, integer()}
  def away({:day, count}, sign, _locale) when is_integer(count) and sign in [1, -1] do
    sign * count
  end

  def away({:workday, count}, sign, locale) do
    {:workday, sign * count, territory(locale)}
  end

  def away({unit, count}, sign, _locale) do
    {unit, sign * count}
  end

  defp territory(locale) do
    case Localize.Territory.territory_from_locale(locale) do
      {:ok, territory} -> territory
      _no_territory -> :"001"
    end
  end

  defp word(%Token{source: source}) do
    String.downcase(source)
  end
end
