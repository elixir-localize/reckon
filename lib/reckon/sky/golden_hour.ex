defmodule Reckon.Sky.GoldenHour do
  @moduledoc false

  # The hour of low sun that a photographer wants: from when the sun is 6° above the horizon
  # until it sets, and in the morning from when it rises until it is as high. It is less than
  # an hour near the equator and more far from it.
  #
  # Where the sun is never so high that day, it is from noon or until noon.

  @events [:golden_hour, :morning_golden_hour]

  # The angle of the sun from straight above, at 6° over the horizon.
  @low 84

  @type point :: {float(), float()}

  @doc false
  @spec events() :: [:golden_hour | :morning_golden_hour, ...]
  def events do
    @events
  end

  @doc false
  @spec hours(atom(), point(), Date.t(), String.t()) ::
          {:ok, {DateTime.t(), DateTime.t()}} | {:error, term()}
  def hours(:golden_hour, point, date, zone) do
    with {:ok, rise} <- Astro.sunrise(point, date, time_zone: zone),
         {:ok, set} <- sunset_after(rise, point, date, zone),
         {:ok, low} <- or_noon(low(:sunset, point, date, zone), point, date, zone) do
      {:ok, {whole(low), whole(set)}}
    end
  end

  def hours(:morning_golden_hour, point, date, zone) do
    with {:ok, rise} <- Astro.sunrise(point, date, time_zone: zone),
         {:ok, high} <- or_noon(low(:sunrise, point, date, zone), point, date, zone) do
      {:ok, {whole(rise), whole(high)}}
    end
  end

  @doc false
  # In a northern midsummer the sun sets after midnight.
  @spec sunset_after(DateTime.t(), point(), Date.t(), String.t()) ::
          {:ok, DateTime.t()} | {:error, term()}
  def sunset_after(rise, point, date, zone) do
    with {:ok, set} <- Astro.sunset(point, date, time_zone: zone) do
      if DateTime.after?(set, rise) do
        {:ok, set}
      else
        Astro.sunset(point, Date.add(date, 1), time_zone: zone)
      end
    end
  end

  defp low(:sunset, point, date, zone) do
    Astro.sunset(point, date, time_zone: zone, solar_elevation: @low)
  end

  defp low(:sunrise, point, date, zone) do
    Astro.sunrise(point, date, time_zone: zone, solar_elevation: @low)
  end

  defp or_noon({:ok, at}, _point, _date, _zone) do
    {:ok, at}
  end

  defp or_noon({:error, _never_so_high}, point, date, zone) do
    with {:ok, noon} <- Astro.solar_noon(point, date) do
      DateTime.shift_zone(noon, zone)
    end
  end

  # To the minute, as a sunset is written.
  defp whole(at) do
    %{at | second: 0, microsecond: {0, 0}}
  end
end
