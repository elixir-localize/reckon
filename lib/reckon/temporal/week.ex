defmodule Reckon.Temporal.Week do
  @moduledoc """
  Seven days in a row, which is what `this week` names.

  The week a reader means begins on the day their own locale begins it, Sunday
  in `en` and Monday in `de`. A `Tempo` written to a week is the ISO week,
  which is a different seven days for many readers, so a week is kept as the
  day it begins on.

  """

  alias Localize.Unit

  defstruct [:first]

  @type t :: %__MODULE__{first: Date.t()}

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
  def last(%__MODULE__{first: first}) do
    Date.add(first, 6)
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
  def shift(%__MODULE__{first: first}, %Unit{name: "week", value: count}, direction)
      when is_integer(count) do
    {:ok, %__MODULE__{first: Date.add(first, 7 * count * direction)}}
  end

  def shift(%__MODULE__{}, %Unit{}, _direction) do
    :error
  end

  @doc """
  Renders a week as its first and last days.

  ### Arguments

  * `week` is a `t:Reckon.Temporal.Week.t/0`.

  * `options` is a keyword list of options.

  ### Options

  * `:locale` is the locale to render in. Defaults to the current locale.

  ### Returns

  * `{:ok, string}` on success, or `{:error, reason}`.

  ### Example

      iex> week = Reckon.Temporal.Week.new(~D[2026-06-17], 0, 1)
      iex> {:ok, text} = Reckon.Temporal.Week.format(week, locale: :en)
      iex> text =~ "2026"
      true

  """
  @spec format(t(), keyword()) :: {:ok, String.t()} | {:error, term()}
  def format(%__MODULE__{first: first} = week, options \\ []) do
    locale = Keyword.get_lazy(options, :locale, &Localize.get_locale/0)

    Localize.Interval.to_string(first, last(week), locale: locale, format: :medium)
  end
end
