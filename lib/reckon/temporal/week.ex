defmodule Reckon.Temporal.Week do
  @moduledoc """
  Days in a row, which is what `this week` names, and `next weekend` and `the
  first half of 2027`.

  The week a reader means begins on the day their own locale begins it, Sunday
  in `en` and Monday in `de`. A `Tempo` written to a week is the ISO week,
  which is a different seven days for many readers, so a week is kept as the
  day it begins on and how many days it has.

  """

  alias Localize.Unit
  alias Reckon.Locales

  defstruct [:first, days: 7]

  @type t :: %__MODULE__{first: Date.t(), days: pos_integer()}

  @doc """
  Builds the week that a day is in, or one some weeks from it.

  ### Arguments

  * `date` is the day to count from.

  * `offset` is how many weeks after that day's own week, or before it where
    negative.

  * `first_day` is the day of the week that a week begins on, from 1 for Monday
    to 7 for Sunday.

  ### Returns

  * A `t:Reckon.Temporal.Week.t/0`.

  ### Examples

      iex> Reckon.Temporal.Week.new(~D[2026-06-17], 0, 7).first
      ~D[2026-06-14]

      iex> Reckon.Temporal.Week.new(~D[2026-06-17], 1, 1).first
      ~D[2026-06-22]

  """
  @spec new(Date.t(), integer(), 1..7) :: t()
  def new(%Date{} = date, offset, first_day) do
    into = Integer.mod(Date.day_of_week(date) - first_day, 7)

    %__MODULE__{first: Date.add(date, 7 * offset - into)}
  end

  @doc """
  Finds a week by its place in a longer period, as `the second week of March`
  has it.

  Weeks are the reader's own, and one that is only partly in the period is the
  period's where enough of its days are. How many that is depends on the
  territory: one in the United States, whose first week of March is the one with
  March 1 in it, and four in most of Europe.

  ### Arguments

  * `period` is the days of the period, a `t:Date.Range.t/0`.

  * `position` is which week, from 1, or -1 for the last.

  * `first_day` is the day of the week that a week begins on, from 1 for Monday
    to 7 for Sunday.

  * `least_days` is how many of a week's days have to be in the period.

  ### Returns

  * `{:ok, week}`, or

  * `{:error, {:no_such_week, position}}` where the period has no such week.

  ### Examples

      iex> march = Date.range(~D[2027-03-01], ~D[2027-03-31])
      iex> {:ok, week} = Reckon.Temporal.Week.within(march, 2, 1, 4)
      iex> week.first
      ~D[2027-03-08]

      iex> march = Date.range(~D[2027-03-01], ~D[2027-03-31])
      iex> Reckon.Temporal.Week.within(march, 6, 1, 4)
      {:error, {:no_such_week, 6}}

  """
  @spec within(Date.Range.t(), integer(), 1..7, 1..7) ::
          {:ok, t()} | {:error, {:no_such_week, integer()}}
  def within(%Date.Range{first: from, last: to}, -1, first_day, least_days) do
    week = new(to, 0, first_day)

    if Date.diff(to, week.first) + 1 >= least_days or Date.before?(week.first, from) do
      {:ok, week}
    else
      {:ok, %__MODULE__{first: Date.add(week.first, -7)}}
    end
  end

  def within(%Date.Range{first: from, last: to}, position, first_day, least_days)
      when position > 0 do
    week = new(from, 0, first_day)

    skipped =
      if Date.diff(last(week), from) + 1 >= least_days do
        1
      else
        0
      end

    first = Date.add(week.first, 7 * (position - skipped))

    if Date.diff(to, first) + 1 >= least_days do
      {:ok, %__MODULE__{first: first}}
    else
      {:error, {:no_such_week, position}}
    end
  end

  def within(%Date.Range{}, position, _first_day, _least_days) do
    {:error, {:no_such_week, position}}
  end

  @doc """
  Returns the last day of a week.

  ### Arguments

  * `week` is a `t:Reckon.Temporal.Week.t/0`.

  ### Returns

  * A `t:Date.t/0`.

  ### Example

      iex> week = Reckon.Temporal.Week.new(~D[2026-06-17], 0, 1)
      iex> Reckon.Temporal.Week.last(week)
      ~D[2026-06-21]

  """
  @spec last(t()) :: Date.t()
  def last(%__MODULE__{first: first, days: days}) do
    Date.add(first, days - 1)
  end

  @doc """
  Moves a week by a number of whole weeks.

  ### Arguments

  * `week` is a `t:Reckon.Temporal.Week.t/0`.

  * `quantity` is a `t:Localize.Unit.t/0` of weeks.

  * `direction` is `1` to move it later or `-1` to move it earlier.

  ### Returns

  * `{:ok, week}`, or

  * `:error` when the quantity is not of whole weeks.

  ### Example

      iex> week = Reckon.Temporal.Week.new(~D[2026-06-17], 0, 1)
      iex> {:ok, two_weeks} = Localize.Unit.new(2, "week")
      iex> {:ok, moved} = Reckon.Temporal.Week.shift(week, two_weeks, 1)
      iex> moved.first
      ~D[2026-06-29]

  """
  @spec shift(t(), Unit.t(), 1 | -1) :: {:ok, t()} | :error
  def shift(
        %__MODULE__{first: first, days: days} = week,
        %Unit{name: "week"} = quantity,
        direction
      )
      when is_integer(quantity.value) and days <= 7 do
    {:ok, %{week | first: Date.add(first, 7 * quantity.value * direction)}}
  end

  def shift(%__MODULE__{}, _quantity, _direction) do
    :error
  end

  @doc """
  Renders a week as its first and last days.

  ### Arguments

  * `week` is a `t:Reckon.Temporal.Week.t/0`.

  * `options` is a keyword list of options.

  ### Options

  * `:locale` is the locale to render in, a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, string}` on success, or `{:error, reason}`.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> week = Reckon.Temporal.Week.new(~D[2026-06-17], 0, 1)
      iex> {:ok, text} = Reckon.Temporal.Week.format(week, locale: english)
      iex> text =~ "2026"
      true

  """
  @spec format(t(), keyword()) :: {:ok, String.t()} | {:error, term()}
  def format(%__MODULE__{first: first} = week, options) do
    locale = Keyword.fetch!(options, :locale)

    Localize.Interval.to_string(first, last(week), locale: locale, format: :medium)
  end

  @doc false
  # The day a week begins on, and how many of its days the first week of a year has
  # to have in it.
  @spec week_rule(Locales.tag()) :: {1..7, 1..7}
  def week_rule(locale) do
    {first_day(locale), least_days(locale)}
  end

  @doc false
  # The day a week begins on.
  @spec first_day(Locales.tag()) :: 1..7
  def first_day(locale) do
    case Localize.Calendar.first_day_for_locale(locale) do
      {:ok, day} -> day
      {:error, _reason} -> 1
    end
  end

  @doc false
  # The day a weekend begins on, and how many days it has.
  @spec weekend(Locales.tag()) :: {1..7, pos_integer()}
  def weekend(locale) do
    case weekend_days(locale) do
      {:ok, [first | _rest] = days} -> {first, length(days)}
      _no_territory -> {6, 2}
    end
  end

  defp weekend_days(locale) do
    with {:ok, territory} <- Localize.Territory.territory_from_locale(locale) do
      Localize.Calendar.weekend(territory)
    end
  end

  # How many of a week's days have to be in a month for it to be the month's.
  defp least_days(locale) do
    case Localize.Calendar.min_days_for_locale(locale) do
      {:ok, days} -> days
      {:error, _reason} -> 1
    end
  end
end
