defmodule Reckon.Sky.Seasons do
  @moduledoc false

  # When the sun is at a solstice or an equinox. It is one moment for the whole world, and
  # only the season that begins then is another in the south: `winter solstice` is in June to
  # a reader in Sydney, and so is `winter solstice in Sydney` to any other.

  alias Almanac.Cities
  alias Localize.DateTime.Timezone
  alias Reckon.Sky.Home

  @moments %{
    march_equinox: [equinox: :march],
    june_solstice: [solstice: :june],
    september_equinox: [equinox: :september],
    december_solstice: [solstice: :december],
    solstice: [solstice: :june, solstice: :december],
    equinox: [equinox: :march, equinox: :september]
  }

  # What a season begins with, in the north and in the south.
  @by_season %{
    spring_equinox: {:march_equinox, :september_equinox},
    summer_solstice: {:june_solstice, :december_solstice},
    autumn_equinox: {:september_equinox, :march_equinox},
    winter_solstice: {:december_solstice, :june_solstice}
  }

  @doc false
  @spec events() :: [atom()]
  def events do
    Map.keys(@moments)
  end

  @doc false
  # The month of an event that is named for a season, as it is where the line asks about, or
  # else where the reader is.
  @spec of_month(atom(), String.t() | nil, Keyword.t()) :: atom()
  def of_month(event, zone, options) do
    case @by_season do
      %{^event => {north, south}} ->
        if south?(zone || Keyword.get(options, :zone), options) do
          south
        else
          north
        end

      _named_for_no_season ->
        event
    end
  end

  defp south?(zone, options) do
    case latitude(zone) || latitude_of_home(Home.of(options)) do
      nil -> false
      latitude -> latitude < 0
    end
  end

  defp latitude(zone) when is_binary(zone) do
    case Cities.coordinates(zone) do
      {:ok, {_longitude, latitude}} -> latitude
      :error -> nil
    end
  end

  defp latitude(_no_zone) do
    nil
  end

  # The middle of the zones of the country, since Brazil has one north of the equator.
  defp latitude_of_home({_known, country}) do
    latitudes =
      for %{aliases: zones} <- Map.get(Timezone.timezones_by_territory(), country, []),
          zone <- zones,
          latitude = latitude(zone) do
        latitude
      end

    if match?([_ | _], latitudes) do
      Enum.sum(latitudes) / length(latitudes)
    end
  end

  defp latitude_of_home(nil) do
    nil
  end

  @doc false
  # The first at or after a moment, or the last at or before it.
  @spec at(:next | :last, DateTime.t(), atom()) :: {:ok, DateTime.t()} | {:error, term()}
  def at(side, start, event) do
    found =
      for year <- (start.year - 1)..(start.year + 1),
          {kind, month} <- Map.fetch!(@moments, event) do
        moment(kind, year, month)
      end

    case Enum.find(found, &match?({:error, _reason}, &1)) do
      nil -> found |> Enum.map(&elem(&1, 1)) |> nearest(side, start)
      refused -> refused
    end
  end

  defp moment(:solstice, year, month) do
    Astro.solstice(year, month)
  end

  defp moment(:equinox, year, month) do
    Astro.equinox(year, month)
  end

  defp nearest(moments, :next, start) do
    {:ok, Enum.find(moments, &(DateTime.compare(&1, start) != :lt))}
  end

  defp nearest(moments, :last, start) do
    {:ok, moments |> Enum.reverse() |> Enum.find(&(DateTime.compare(&1, start) != :gt))}
  end
end
