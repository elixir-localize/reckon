defmodule Reckon.Temporal.Window do
  @moduledoc """
  A span of clock time, optionally pinned to a zone — `9am to 5pm London`.

  ## Why a clock span is an interval, not a duration

  `7:30 to 20:45` displays as "13 hours, 15 minutes", and for a long time that
  was all it needed to be. But the moment two spans are compared —
  *when are London and New York both at work* — the length is useless and the
  endpoints are everything.

  So a clock span is kept as an interval and *renders* as its length. The
  familiar answer is unchanged and the useful one becomes possible.

  ## Wall clock in, instants out

  The endpoints are wall-clock times: `9am to 5pm` means nine in the morning
  wherever you are. Attaching a zone re-reads those same wall-clock readings in
  that zone, which is why `in_zone/2` rebuilds from the fields rather than
  shifting the instants — shifting would turn 9am London into 4am New York
  instead of leaving it as another 9am.

  Comparison then happens on the underlying instants, so an intersection is
  correct across zones without anything here knowing about offsets.

  ## An empty window is a real answer

  Two teams whose working hours do not meet produce an empty window, and that
  is the answer they need. It is distinct from a failure, and renders as such.

  """

  use Localize.Message.Sigils,
    backend: Reckon.Gettext,
    sigils: [domain: "answers"]

  defstruct [:from, :to, :place]

  @typedoc """
  A span and the place its times were said of: `nil` where none was, `:own` for the
  clock they were said on, and `:another` once they are asked for on another. A span on
  another clock is written with its times, since its length is no news.

  """
  @type t :: %__MODULE__{
          from: DateTime.t() | nil,
          to: DateTime.t() | nil,
          place: nil | :own | :another
        }

  @doc """
  Builds a window from two wall-clock times on a given date.

  ### Arguments

  * `from` and `to` are `t:Time.t/0` endpoints.

  * `options` is a keyword list of options.

  ### Options

  * `:date` is the day to anchor to. Defaults to `Date.utc_today/0`.

  * `:zone` is the IANA zone name. Defaults to `"Etc/UTC"`.

  ### Returns

  * `{:ok, window}` on success, or `{:error, reason}`.

  ### Example

      iex> {:ok, window} =
      ...>   Reckon.Temporal.Window.new(~T[09:00:00], ~T[17:00:00], date: ~D[2026-06-15])
      iex> Reckon.Temporal.Window.hours(window)
      8.0

  """
  @spec new(Time.t(), Time.t(), keyword()) :: {:ok, t()} | {:error, term()}
  def new(%Time{} = from, %Time{} = to, options \\ []) do
    date = Keyword.get_lazy(options, :date, &Date.utc_today/0)
    zone = Keyword.get(options, :zone, "Etc/UTC")

    with {:ok, start} <- at(date, from, zone),
         {:ok, finish} <- at(date, to, zone) do
      # A finish earlier on the clock than the start means the following day —
      # `10pm to 6am` is a night shift, not a negative span.
      finish =
        if DateTime.compare(finish, start) == :lt do
          add_day(finish)
        else
          finish
        end

      {:ok, %__MODULE__{from: start, to: finish}}
    end
  end

  # A wall-clock time on a daylight-saving boundary may name two instants or
  # none. Both are resolved rather than reported, because a notepad answer is
  # better slightly arbitrary than absent: the earlier of an ambiguous pair,
  # and the instant just before a gap.
  @doc false
  @spec at(Date.t(), Time.t(), String.t()) :: {:ok, DateTime.t()} | {:error, term()}
  def at(date, time, zone) do
    case DateTime.new(date, time, zone) do
      {:ok, datetime} -> {:ok, datetime}
      {:ambiguous, first, _second} -> {:ok, first}
      {:gap, just_before, _just_after} -> {:ok, just_before}
      {:error, reason} -> {:error, {:unknown_zone, zone, reason}}
    end
  end

  defp add_day(datetime) do
    DateTime.add(datetime, 86_400, :second)
  end

  @doc """
  Re-reads the window's wall-clock times in another zone.

  This is not a shift. `9am to 5pm` moved to New York is still nine to five —
  New York's nine to five.

  ### Arguments

  * `window` is the window to move.

  * `zone` is the IANA zone name.

  ### Returns

  * `{:ok, window}` on success, or `{:error, reason}`.

  ### Example

      iex> {:ok, window} =
      ...>   Reckon.Temporal.Window.new(~T[09:00:00], ~T[17:00:00],
      ...>     date: ~D[2026-06-01],
      ...>     zone: "Europe/London"
      ...>   )
      iex> {:ok, moved} = Reckon.Temporal.Window.in_zone(window, "America/New_York")
      iex> DateTime.to_iso8601(moved.from)
      "2026-06-01T09:00:00-04:00"

  """
  @spec in_zone(t(), String.t()) :: {:ok, t()} | {:error, term()}
  def in_zone(%__MODULE__{from: from, to: to}, zone) when is_binary(zone) do
    with {:ok, window} <-
           new(DateTime.to_time(from), DateTime.to_time(to),
             date: DateTime.to_date(from),
             zone: zone
           ) do
      {:ok, %{window | place: :own}}
    end
  end

  @doc """
  The same hours on the clock of another place.

  This is a shift, where `in_zone/2` is not: nine to five in Berlin is three to
  eleven in New York.

  ### Arguments

  * `window` is the window to shift.

  * `zone` is the IANA zone name.

  ### Returns

  * `{:ok, window}` on success, or

  * `{:error, :zone_without_source}` where the window was said of no place, or

  * `{:error, reason}` for a zone that is not known.

  ### Example

      iex> {:ok, window} =
      ...>   Reckon.Temporal.Window.new(~T[09:00:00], ~T[17:00:00], date: ~D[2026-06-01])
      iex> {:ok, berlin} = Reckon.Temporal.Window.in_zone(window, "Europe/Berlin")
      iex> {:ok, there} = Reckon.Temporal.Window.on_clock(berlin, "America/New_York")
      iex> {DateTime.to_time(there.from), DateTime.to_time(there.to)}
      {~T[03:00:00], ~T[11:00:00]}

  """
  @spec on_clock(t(), String.t()) :: {:ok, t()} | {:error, term()}
  def on_clock(%__MODULE__{from: nil} = window, _zone) do
    {:ok, window}
  end

  def on_clock(%__MODULE__{place: nil}, _zone) do
    {:error, :zone_without_source}
  end

  def on_clock(%__MODULE__{from: from, to: to}, zone) when is_binary(zone) do
    with {:ok, from} <- shifted(from, zone),
         {:ok, to} <- shifted(to, zone) do
      {:ok, %__MODULE__{from: from, to: to, place: :another}}
    end
  end

  defp shifted(at, zone) do
    case DateTime.shift_zone(at, zone) do
      {:ok, there} -> {:ok, there}
      {:error, reason} -> {:error, {:unknown_zone, zone, reason}}
    end
  end

  @doc """
  The part two windows have in common.

  ### Arguments

  * `left` and `right` are the windows to intersect.

  ### Returns

  * A window. When the two do not meet, its endpoints are `nil` — an empty
    window, which is a real answer rather than an error.

  ### Example

      iex> {:ok, morning} =
      ...>   Reckon.Temporal.Window.new(~T[09:00:00], ~T[12:00:00], date: ~D[2026-06-15])
      iex> {:ok, afternoon} =
      ...>   Reckon.Temporal.Window.new(~T[11:00:00], ~T[17:00:00], date: ~D[2026-06-15])
      iex> Reckon.Temporal.Window.hours(
      ...>   Reckon.Temporal.Window.intersect(morning, afternoon)
      ...> )
      1.0

  """
  @spec intersect(t(), t()) :: t()
  def intersect(%__MODULE__{} = left, %__MODULE__{} = right) do
    start = later(left.from, right.from)
    finish = earlier(left.to, right.to)

    if start && finish && DateTime.compare(start, finish) == :lt do
      %__MODULE__{from: start, to: finish, place: left.place && right.place && :own}
    else
      %__MODULE__{from: nil, to: nil}
    end
  end

  defp later(nil, _right) do
    nil
  end

  defp later(_left, nil) do
    nil
  end

  defp later(left, right) do
    if DateTime.compare(left, right) == :gt do
      left
    else
      right
    end
  end

  defp earlier(nil, _right) do
    nil
  end

  defp earlier(_left, nil) do
    nil
  end

  defp earlier(left, right) do
    if DateTime.compare(left, right) == :lt do
      left
    else
      right
    end
  end

  @doc """
  Whether the window is empty.

  ### Arguments

  * `window` is the window to test.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, window} = Reckon.Temporal.Window.new(~T[09:00:00], ~T[17:00:00])
      iex> Reckon.Temporal.Window.empty?(window)
      false

      iex> Reckon.Temporal.Window.empty?(%Reckon.Temporal.Window{})
      true

  """
  @spec empty?(t()) :: boolean()
  def empty?(%__MODULE__{from: nil}) do
    true
  end

  def empty?(%__MODULE__{to: nil}) do
    true
  end

  def empty?(%__MODULE__{}) do
    false
  end

  @doc """
  The window's length in hours.

  ### Arguments

  * `window` is the window to measure.

  ### Returns

  * A float. An empty window is zero hours long.

  ### Example

      iex> {:ok, window} = Reckon.Temporal.Window.new(~T[09:00:00], ~T[17:00:00])
      iex> Reckon.Temporal.Window.hours(window)
      8.0

  """
  @spec hours(t()) :: float()
  def hours(%__MODULE__{} = window) do
    if empty?(window) do
      0.0
    else
      DateTime.diff(window.to, window.from) / 3600
    end
  end

  @doc """
  The window's length as a quantity of hours, to add and multiply.

  ### Arguments

  * `window` is the window to measure.

  ### Returns

  * `{:ok, unit}`, or `{:error, reason}`.

  ### Example

      iex> {:ok, window} =
      ...>   Reckon.Temporal.Window.new(~T[09:00:00], ~T[17:30:00], date: ~D[2026-06-15])
      iex> {:ok, length} = Reckon.Temporal.Window.length(window)
      iex> {length.value, length.name}
      {8.5, "hour"}

  """
  @spec length(t()) :: {:ok, Localize.Unit.t()} | {:error, term()}
  def length(%__MODULE__{} = window) do
    window
    |> hours()
    |> whole()
    |> Localize.Unit.new("hour")
  end

  defp whole(hours) do
    if hours == trunc(hours) do
      trunc(hours)
    else
      hours
    end
  end

  @doc """
  Formats a window as its length, in the given locale, or as its times where it is on
  the clock of another place.

  ### Arguments

  * `window` is the window to format.

  * `options` is a keyword list of options.

  ### Options

  * `:locale` is the locale to format in. It is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, string}` on success, or `{:error, reason}`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, window} = Reckon.Temporal.Window.new(~T[09:00:00], ~T[17:00:00])
      iex> Reckon.Temporal.Window.format(window, locale: english)
      {:ok, "8 hours"}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Temporal.Window.format(%Reckon.Temporal.Window{}, locale: german)
      {:ok, "keine Überschneidung"}

  """
  @spec format(t(), keyword()) :: {:ok, String.t()} | {:error, term()}
  def format(%__MODULE__{} = window, options) do
    locale = Keyword.fetch!(options, :locale)

    cond do
      empty?(window) ->
        # Deliberately a sentence rather than "0 hours". Two teams whose hours do
        # not meet are asking whether they *ever* meet, and zero is easy to read
        # as a rounding artefact.
        {:ok, no_overlap(locale)}

      window.place == :another ->
        times(window, locale)

      true ->
        window.to
        |> DateTime.diff(window.from)
        |> Localize.Duration.new_from_seconds()
        |> Localize.Duration.to_string(locale: locale)
    end
  end

  defp times(%__MODULE__{from: from, to: to}, locale) do
    with {:ok, from} <- Localize.Time.to_string(from, locale: locale, format: :short),
         {:ok, to} <- Localize.Time.to_string(to, locale: locale, format: :short) do
      {:ok, from <> " – " <> to}
    end
  end

  defp no_overlap(locale) do
    Reckon.Gettext.in_language(locale, fn -> ~t"no overlap" end)
  end
end
