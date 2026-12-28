defmodule Reckon.Temporal.Moment do
  @moduledoc """
  A date and a time in a place: `June 15, 2026 at 6 PM Sydney`.

  `6pm Sydney` is a `t:DateTime.t/0`, on the day the sheet is read, and is
  answered as a time alone. A line that names the day has to be answered with
  one, since `June 15 at 6 PM Chicago in Sydney` is a time on the sixteenth.
  This is that second kind, so that the two can be told apart.

  The functions here take either.

  """

  alias Reckon.Temporal
  alias Reckon.Temporal.Window

  defstruct [:at]

  @type t :: %__MODULE__{at: DateTime.t()}

  @doc """
  Reads the same moment on another place's clock.

  ### Arguments

  * `moment` is a `t:t/0` or a `t:DateTime.t/0`.

  * `zone` is the name of a time zone.

  ### Returns

  * `{:ok, moment}`, of the kind given, or

  * `{:error, reason}` when there is no such zone.

  ### Example

      iex> {:ok, moment} =
      ...>   Reckon.Temporal.Moment.shift_zone(~U[2026-06-15 18:00:00Z], "+05:30")
      iex> DateTime.to_time(moment)
      ~T[23:30:00]

  """
  @spec shift_zone(t() | DateTime.t(), String.t()) ::
          {:ok, t() | DateTime.t()} | {:error, term()}
  def shift_zone(%__MODULE__{at: at}, zone) do
    with {:ok, shifted} <- shift_zone(at, zone) do
      {:ok, %__MODULE__{at: shifted}}
    end
  end

  def shift_zone(%DateTime{} = at, zone) do
    case DateTime.shift_zone(at, zone) do
      {:ok, shifted} -> {:ok, shifted}
      {:error, reason} -> {:error, {:unknown_zone, zone, reason}}
    end
  end

  @doc """
  Moves a moment by a duration, on the clock of its own place.

  ### Arguments

  * `moment` is a `t:t/0` or a `t:DateTime.t/0`.

  * `duration` is a `t:Tempo.Duration.t/0`.

  * `operator` is `:add` or `:sub`.

  ### Returns

  * `{:ok, moment}`, of the kind given, or

  * `{:error, reason}` when the duration is not one a clock can be moved by.

  ### Example

      iex> {:ok, duration} = Tempo.Duration.new(hour: 2)
      iex> Reckon.Temporal.Moment.shift(~U[2026-06-15 18:00:00Z], duration, :sub)
      {:ok, ~U[2026-06-15 16:00:00Z]}

  """
  @spec shift(t() | DateTime.t(), Tempo.Duration.t(), :add | :sub) ::
          {:ok, t() | DateTime.t()} | {:error, term()}
  def shift(%__MODULE__{at: at}, duration, operator) do
    with {:ok, shifted} <- shift(at, duration, operator) do
      {:ok, %__MODULE__{at: shifted}}
    end
  end

  def shift(%DateTime{} = at, %Tempo.Duration{} = duration, operator) do
    with {:ok, %Duration{} = duration} <- Tempo.to_elixir(duration) do
      {:ok, DateTime.shift(at, signed(duration, operator))}
    end
  end

  defp signed(duration, :add) do
    duration
  end

  defp signed(duration, :sub) do
    Duration.negate(duration)
  end

  @doc """
  Measures from one time to another, where at least one is in a time zone.

  An end with no zone of its own is in the other's, as both are in `9am to 5pm
  London`. An end with no day is the next such time after the start.

  ### Arguments

  * `from` and `to` are each a `t:t/0`, a `t:DateTime.t/0` or a `Tempo` value.

  * `options` is a keyword list of options. The default is `[]`.

  ### Options

  * `:reference_date` is the day of a time that has none. The default is today.

  ### Returns

  * `{:ok, window}` between two times of day,

  * `{:ok, duration}` where a day is named, or

  * `{:error, reason}` when the end is before the start, or one of them is not
    a time or a day.

  ### Example

      iex> {:ok, window} =
      ...>   Reckon.Temporal.Moment.span(~U[2026-06-15 22:00:00Z], ~U[2026-06-15 06:00:00Z])
      iex> Reckon.Temporal.Window.hours(window)
      8.0

  """
  @spec span(t() | DateTime.t() | Tempo.t(), t() | DateTime.t() | Tempo.t(), keyword()) ::
          {:ok, Window.t() | Localize.Duration.t()} | {:error, term()}
  def span(from, to, options \\ [])

  def span(%DateTime{} = from, %DateTime{} = to, _options) do
    {:ok, %Window{from: from, to: next(from, to), place: :own}}
  end

  def span(%__MODULE__{at: from}, %DateTime{} = to, _options) do
    with {:ok, start} <- shift_zone(from, to.time_zone),
         {:ok, finish} <- on(DateTime.to_date(start), to) do
      measure(from, next(from, finish))
    end
  end

  def span(from, %__MODULE__{at: to}, _options) when is_struct(from, DateTime) do
    measure(from, to)
  end

  def span(%__MODULE__{at: from}, %__MODULE__{at: to}, _options) do
    measure(from, to)
  end

  def span(%Tempo{} = from, to, options) do
    zone = clock(to).time_zone

    case placed(from, zone, options) do
      {:ok, start} -> span(start, to, options)
      {:day, day} -> days(day, to)
      :error -> {:error, :not_a_clock_time}
    end
  end

  def span(from, %Tempo{} = to, options) do
    zone = clock(from).time_zone

    case placed(to, zone, options) do
      {:ok, finish} -> span(from, finish, options)
      {:day, day} -> days(from, day)
      :error -> {:error, :not_a_clock_time}
    end
  end

  # A value with no zone, in the zone of the other end. A day on its own stays
  # one, since there is no time in it to measure to.
  # What is counted from now is on the reader's clock, whatever the other end is on.
  defp placed(tempo, zone, options) do
    zone =
      if Temporal.of_now?(tempo) do
        Keyword.get_lazy(options, :reference_datetime, &DateTime.utc_now/0).time_zone
      else
        zone
      end

    case Temporal.in_zone(tempo, %Temporal.Zones{name: zone}, options) do
      {:ok, moment} -> {:ok, moment}
      {:error, _reason} -> day(Tempo.to_date(tempo))
    end
  end

  defp day({:ok, date}) do
    {:day, date}
  end

  defp day({:error, _reason}) do
    :error
  end

  defp days(%__MODULE__{at: from}, %Date{} = to) do
    measure(DateTime.to_date(from), to)
  end

  defp days(%Date{} = from, %__MODULE__{at: to}) do
    measure(from, DateTime.to_date(to))
  end

  defp days(_from, _to) do
    {:error, :not_a_clock_time}
  end

  defp clock(%__MODULE__{at: at}) do
    at
  end

  defp clock(%DateTime{} = at) do
    at
  end

  defp on(date, %DateTime{} = time) do
    Window.at(date, DateTime.to_time(time), time.time_zone)
  end

  defp next(from, to) do
    if DateTime.before?(to, from) do
      DateTime.shift(to, day: 1)
    else
      to
    end
  end

  defp measure(from, to) do
    case Localize.Duration.new(from, to) do
      {:ok, duration} -> {:ok, duration}
      {:error, _reason} -> {:error, {:interval, :order}}
    end
  end
end
