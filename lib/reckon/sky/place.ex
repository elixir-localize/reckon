defmodule Reckon.Sky.Place do
  @moduledoc false

  # Where the sun and the moon are asked about.
  #
  # The rest of a sheet needs only the time zone of a place, and Munich and Hamburg
  # have Berlin's. The sun sets at another time in each, so a city that its zone is not
  # named for has to have its own coordinates, `{:point, coordinates, zone}`. They are
  # `Almanac.Places`', which needs the optional `exqlite`. Without it, and for a
  # country or a state, whose sunsets are many, the place is `{:unknown, name}`. An airport
  # that is written as its code has its own coordinates in the same way.

  alias Almanac.{Cities, Places}
  alias Reckon.Locales

  @type t ::
          String.t()
          | {:point, {longitude :: float(), latitude :: float()}, String.t()}
          | {:unknown, String.t()}

  @doc false
  # The place that is written as `name`, of which the time zone is known.
  @spec in_zone(String.t(), String.t(), Locales.tag()) :: t()
  def in_zone(name, zone, locale) do
    if name == zone or its_city?(name, zone, locale) do
      zone
    else
      name
      |> cities(locale)
      |> Enum.find(&(&1.zone == zone))
      |> point(name)
    end
  end

  @doc false
  # The place that is written as `name`, where it is that of one city. `Springfield` is three.
  @spec named(String.t(), Locales.tag()) :: t()
  def named(name, locale) do
    case Cities.resolve(name, locale) do
      {:ok, zone} -> zone
      :error -> only(first_kind(cities(name, locale)), name)
    end
  end

  @doc false
  @spec zone(t() | nil) :: String.t() | nil
  def zone({:point, _coordinates, zone}) do
    zone
  end

  def zone(zone) when is_binary(zone) do
    zone
  end

  def zone(_no_place) do
    nil
  end

  @doc false
  @spec coordinates(t()) ::
          {:ok, {float(), float()}} | {:error, {:unknown_location, String.t()}}
  def coordinates({:point, coordinates, _zone}) do
    {:ok, coordinates}
  end

  def coordinates(zone) when is_binary(zone) do
    case Cities.coordinates(zone) do
      {:ok, coordinates} -> {:ok, coordinates}
      :error -> {:error, {:unknown_location, zone}}
    end
  end

  # An older name of a zone has the coordinates of the one it is now a name for.
  defp its_city?(name, zone, locale) do
    case Cities.resolve(name, locale) do
      {:ok, ^zone} -> true
      {:ok, other} -> Cities.coordinates(other) == Cities.coordinates(zone)
      :error -> false
    end
  end

  # `Mexico` is a town in the Philippines as well. A name that is a country's means the
  # country.
  defp cities(name, locale) do
    case Places.resolve(name, locale) do
      {:ok, places} -> cities_of(places, Enum.any?(places, &(&1.kind == :territory)))
      {:error, _unavailable} -> []
    end
  end

  defp cities_of(_places, true) do
    []
  end

  defp cities_of(places, false) do
    Enum.filter(places, &(&1.kind in [:city, :airport] and is_binary(&1.zone)))
  end

  # The letters of an airport's code can be a city's name, and then they mean the city.
  defp first_kind([%{kind: kind} | _rest] = places) do
    Enum.filter(places, &(&1.kind == kind))
  end

  defp first_kind([]) do
    []
  end

  defp only([city], name) do
    point(city, name)
  end

  defp only(_none_or_several, name) do
    {:unknown, name}
  end

  defp point(nil, name) do
    {:unknown, name}
  end

  defp point(city, _name) do
    {:point, city.coordinates, city.zone}
  end
end
