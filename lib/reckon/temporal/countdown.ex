defmodule Reckon.Temporal.Countdown do
  @moduledoc false

  # How far it is to a day or from one, in the unit asked for: `days until June
  # 1`, `how many weeks to Friday`, `days since June 1`, `days from June 1 to
  # June 5`, `hours until 6 PM`.
  #
  # The unit has no number before it. `3 days before June 1` is a date, and so
  # is `day before June 1`, which has another word.
  #
  # A month and a year have no fixed length, so what is left over is in days:
  # `months until June 1` is 5 months and 5 days.
  #
  # `June 1 to June 5 in hours` asks the same of two days that are given first.

  alias Localize.{Duration, Unit}
  alias Reckon.{Lexicon, Temporal, Token}
  alias Reckon.Temporal.Moment

  @seconds %{"week" => 604_800, "day" => 86_400, "hour" => 3600, "minute" => 60, "second" => 1}
  @calendar_units ["month", "year"]
  @whole_days ["year", "month", "week", "day"]

  @type slots :: %{
          unit: String.t(),
          from: map() | tuple() | nil,
          to: map() | tuple() | nil,
          either?: boolean()
        }

  @doc false
  @spec match([Token.t()], keyword()) :: {:ok, {:countdown, :between, slots()}} | :error
  def match(tokens, options) do
    locale = Keyword.get_lazy(options, :locale, &Localize.get_locale/0)

    tokens
    |> Enum.reject(&(&1.source == "?"))
    |> Enum.drop_while(&Lexicon.how_many?(String.downcase(&1.source), locale))
    |> asked(locale)
  end

  defp asked(
         [
           %Token{kind: :temporal, value: from},
           %Token{value: joiner},
           %Token{kind: :temporal, value: to},
           %Token{value: :to},
           %Token{kind: :unit, value: unit}
         ],
         _locale
       )
       when joiner in [:to, :minus] and (is_map_key(@seconds, unit) or unit in @calendar_units) do
    if dated?(from) do
      {:ok, {:countdown, :between, %{unit: unit, from: from, to: to, either?: joiner == :minus}}}
    else
      :error
    end
  end

  defp asked([%Token{kind: :unit, value: unit}, %Token{} = word | rest], locale)
       when is_map_key(@seconds, unit) or unit in @calendar_units do
    word = String.downcase(word.source)

    Enum.find_value([:between, :until, :since], :error, fn kind ->
      if word in Lexicon.counting(kind, locale) do
        ends(kind, without_articles(rest, locale), unit, locale)
      end
    end)
  end

  defp asked(_tokens, _locale) do
    :error
  end

  defp ends(:until, [%Token{kind: :temporal, value: to}], unit, _locale) do
    slots(unit, nil, to)
  end

  defp ends(:since, [%Token{kind: :temporal, value: from}], unit, _locale) do
    slots(unit, from, nil)
  end

  defp ends(
         :between,
         [%Token{kind: :temporal} = from, joiner, %Token{kind: :temporal} = to],
         unit,
         locale
       ) do
    if String.downcase(joiner.source) in Lexicon.counting(:joining, locale) do
      slots(unit, from.value, to.value)
    end
  end

  defp ends(_kind, _tokens, _unit, _locale) do
    nil
  end

  defp slots(unit, from, to) do
    {:ok, {:countdown, :between, %{unit: unit, from: from, to: to, either?: false}}}
  end

  # `días hasta el viernes`
  defp without_articles(tokens, locale) do
    Enum.reject(tokens, &(String.downcase(&1.source) in Lexicon.counting(:article, locale)))
  end

  @doc false
  @spec evaluate(:between, slots(), keyword()) ::
          {:ok, Unit.t() | Duration.t()} | {:error, term()}
  def evaluate(:between, %{unit: unit} = slots, options) do
    with {:ok, from} <- start(slots, options),
         {:ok, to} <- finish(slots, from, options),
         {:ok, from} <- naive(from),
         {:ok, to} <- naive(to),
         {:ok, from, to} <- in_order(from, to, slots.either?) do
      count(from, to, unit)
    end
  end

  defp in_order(from, to, either?) do
    cond do
      not NaiveDateTime.before?(to, from) -> {:ok, from, to}
      either? -> {:ok, to, from}
      true -> {:error, {:interval, :order}}
    end
  end

  defp count(from, to, unit) when unit in @calendar_units do
    with {:ok, duration} <-
           Duration.new(NaiveDateTime.to_date(from), NaiveDateTime.to_date(to)) do
      in_calendar_units(duration, unit)
    end
  end

  defp count(from, to, unit) do
    from
    |> then(&NaiveDateTime.diff(to, &1))
    |> amount(@seconds[unit])
    |> Unit.new(unit)
  end

  defp in_calendar_units(%Duration{year: years, month: months, day: 0}, "month") do
    Unit.new(years * 12 + months, "month")
  end

  defp in_calendar_units(%Duration{year: years, month: months} = duration, "month") do
    {:ok, %{duration | year: 0, month: years * 12 + months}}
  end

  defp in_calendar_units(%Duration{year: years, month: 0, day: 0}, "year") do
    Unit.new(years, "year")
  end

  defp in_calendar_units(duration, "year") do
    {:ok, duration}
  end

  defp start(%{from: nil, unit: unit, to: to}, options) do
    if unit in @whole_days and not timed?(to) do
      Temporal.resolve({:deictic, :today}, options)
    else
      Temporal.resolve({:deictic, :now}, options)
    end
  end

  # `days since June 1` is since the one that has been.
  defp start(%{from: %{month: _month, day: _day} = from, to: nil}, options)
       when not is_map_key(from, :year) and not is_map_key(from, :relative) do
    from
    |> Map.put(:relative, :last)
    |> Temporal.resolve(options)
  end

  defp start(%{from: %{day_of_week: _weekday, relative: :this} = from, to: nil}, options) do
    Temporal.resolve(%{from | relative: :last}, options)
  end

  defp start(%{from: from}, options) do
    Temporal.resolve(from, options)
  end

  defp finish(%{to: nil, unit: unit, from: from}, _start, options) do
    if unit in @whole_days and not timed?(from) do
      Temporal.resolve({:deictic, :today}, options)
    else
      Temporal.resolve({:deictic, :now}, options)
    end
  end

  # A time with no day is on the day the count starts, or the next where that has
  # gone.
  defp finish(%{to: %{hour: _hour} = to}, start, options)
       when not is_map_key(to, :day) and not is_map_key(to, :day_of_week) do
    with {:ok, from} <- naive(start),
         {:ok, finish} <- Temporal.resolve(on(to, from), options),
         {:ok, at} <- naive(finish) do
      if NaiveDateTime.before?(at, from) do
        {:ok, NaiveDateTime.add(at, 1, :day)}
      else
        {:ok, at}
      end
    end
  end

  # `days until June` is to the first of it.
  defp finish(%{to: %{month: _month} = to} = slots, start, options)
       when not is_map_key(to, :day) do
    finish(%{slots | to: Map.put(to, :day, 1)}, start, options)
  end

  # In `June 5 - June 1` neither end says which comes first.
  defp finish(%{to: to, either?: true}, _start, options) when not is_map_key(to, :day_of_week) do
    Temporal.resolve(to, options)
  end

  defp finish(%{to: to}, start, options) when is_map(to) do
    with {:ok, from} <- naive(start) do
      Temporal.resolve_end(to, NaiveDateTime.to_date(from), options)
    end
  end

  defp finish(%{to: to}, _start, options) do
    Temporal.resolve(to, options)
  end

  defp on(time, day) do
    Map.merge(time, %{year: day.year, month: day.month, day: day.day})
  end

  # `9am to 5pm in minutes` is between two times of one day.
  defp dated?(fields) when is_map(fields) do
    is_map_key(fields, :day) or is_map_key(fields, :day_of_week)
  end

  defp dated?({:deictic, moment}) do
    is_atom(moment)
  end

  defp dated?(value) do
    match?({:at, _day, _time}, value)
  end

  defp timed?({:at, _day, _time}) do
    true
  end

  defp timed?({:deictic, :now}) do
    true
  end

  defp timed?(fields) do
    is_map(fields) and is_map_key(fields, :hour)
  end

  defp naive(%NaiveDateTime{} = at) do
    {:ok, at}
  end

  defp naive(%Moment{at: at}) do
    {:ok, DateTime.to_naive(at)}
  end

  defp naive(%DateTime{} = at) do
    {:ok, DateTime.to_naive(at)}
  end

  defp naive(%Tempo{} = value) do
    if is_nil(Tempo.hour(value)) do
      midnight(Tempo.to_date(value))
    else
      day(Tempo.to_naive_datetime(value))
    end
  end

  defp naive(_value) do
    {:error, :not_a_day}
  end

  defp midnight({:ok, date}) do
    NaiveDateTime.new(date, ~T[00:00:00])
  end

  defp midnight(_coarser) do
    {:error, :not_a_day}
  end

  defp day({:ok, %NaiveDateTime{}} = found) do
    found
  end

  defp day(_coarser) do
    {:error, :not_a_day}
  end

  defp amount(seconds, length) when rem(seconds, length) == 0 do
    div(seconds, length)
  end

  defp amount(seconds, length) do
    seconds / length
  end
end
