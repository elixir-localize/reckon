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
  #
  # A name that is several cities' is `{:several, name, example}`, and the state or the
  # country beside it says which: `Portland, Oregon`, `Cambridge, MA`, `スペインのグラナダ`.
  # With neither it is the one in the reader's own country, where that is known and has one:
  # see `Reckon.Sky.Home`. Where a guess is all there is, the reader is asked.
  # The clock of a city is read here as well, by `Reckon.Tokenizer.CityNames`.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.{Cities, Name, Places}
  alias Localize.SupplementalData
  alias Localize.Territory
  alias Localize.Territory.Subdivision
  alias Reckon.{Language, Locales, Said, Token}
  alias Reckon.Sky.Home
  alias Reckon.Temporal.Zones

  # Degrees within which a city is the one that a zone is named for.
  @near 0.75

  # The code of a state, `IL`, or of a country.
  @code ~r/^\p{Lu}{2,3}$/u

  # The most words of `United States of America`.
  @region_words 4

  # Cities that are written as their letters more than by name, and that no code of an airport
  # says. `LA` is Louisiana only after a city.
  @letters %{
    "LA" => "America/Los_Angeles",
    "NYC" => "America/New_York",
    "SF" => {:point, {-122.4194, 37.7749}, "America/Los_Angeles"},
    "DC" => {:point, {-77.0364, 38.8951}, "America/New_York"}
  }

  @type t ::
          String.t()
          | {:point, {longitude :: float(), latitude :: float()}, String.t()}
          | {:unknown, String.t()}
          | {:several, String.t(), String.t()}

  @doc false
  # The place that is written as `name`, of which the time zone is known.
  @spec in_zone(String.t(), String.t(), Locales.tag(), Home.t()) :: t()
  def in_zone(name, _zone, _locale, _home) when is_map_key(@letters, name) do
    Map.fetch!(@letters, name)
  end

  def in_zone(name, zone, locale, home) do
    cond do
      name == zone ->
        zone

      its_city?(name, zone, locale) ->
        namesake(zone, name, locale, home) || zone

      true ->
        city_in_zone(name, zone, locale)
    end
  end

  defp city_in_zone(name, zone, locale) do
    name
    |> cities(locale)
    |> Enum.find(&(&1.zone == zone))
    |> point(name)
  end

  @doc false
  # The place that is written as `name`, where it is that of one city. `Springfield` is three.
  @spec named(String.t(), Locales.tag(), Home.t()) :: t()
  def named(name, _locale, _home) when is_map_key(@letters, name) do
    Map.fetch!(@letters, name)
  end

  def named(name, locale, home) do
    case Cities.resolve(name, locale) do
      {:ok, zone} -> of_zone(namesake(zone, name, locale, home), zone, name, locale)
      :error -> city(name, locale, home)
    end
  end

  defp of_zone(nil, zone, name, locale) do
    unrivalled(zone, name, locale)
  end

  defp of_zone(namesake, _zone, _name, _locale) do
    namesake
  end

  # The city of the same name in the reader's own country, where a zone is named for one
  # abroad. `London` is read as England's in any line, so a reader in Canada is asked,
  # and `Córdoba` is not, so it is Spain's to a reader there.
  defp namesake(_zone, _name, _locale, nil) do
    nil
  end

  defp namesake(zone, name, locale, {certainty, country}) do
    cities = every_city(name, locale)
    own = in_country(cities, country)
    famous? = match?({:ok, _zone}, Zones.resolve(name, locale))

    cond do
      Enum.empty?(own) or Enum.any?(own, &near?(&1, zone)) -> nil
      certainty == :known and not famous? -> only(first_kind(own), name, locale)
      certainty == :known or not famous? -> several(own ++ (cities -- own), name, locale)
      true -> nil
    end
  end

  defp in_country(cities, country) do
    Enum.filter(cities, &(country in &1.territories))
  end

  @doc false
  # The one city that has a name, of those that `Almanac.Places` has.
  @spec city(String.t(), Locales.tag(), Home.t()) :: t()
  def city(name, locale, home) do
    name
    |> cities(locale)
    |> first_kind()
    |> nearest_home(home)
    |> only(name, locale)
  end

  @doc false
  # Whether a name is a city's with no capital to say so: `birmingham`, and not `reading`,
  # which is a word that is a city as well. The code of an airport has its capitals, since
  # `sin` and `ist` are words.
  @spec without_capital?(String.t(), Locales.tag()) :: boolean()
  def without_capital?(name, locale) do
    not Language.word?(:city_words, Name.fold(name), locale) and
      not match?({:unknown, _name}, city(name, locale, nil)) and
      not Enum.any?(every_city(name, locale), &(&1.kind == :airport))
  end

  # Those of the reader's country alone where it is known, and else those first, since the
  # first is the example of how to say which.
  defp nearest_home(cities, nil) do
    cities
  end

  defp nearest_home(cities, {certainty, country}) do
    own = in_country(cities, country)

    if certainty == :known and match?([_ | _], own) do
      own
    else
      own ++ (cities -- own)
    end
  end

  @doc false
  # Whether a text begins with a state or a country, `Texas, Zumba`, by its name or its code.
  @spec region?(String.t(), Locales.tag()) :: boolean()
  def region?(text, locale) do
    words = String.split(text, ~r/[\s,.;!?()]+/u, trim: true)

    Enum.any?(1..@region_words, fn count ->
      name = words |> Enum.take(count) |> Enum.join(" ")

      name =~ @code or match?([_ | _], regions(name, locale))
    end)
  end

  @doc false
  # Whether a name is that of a state or a country and of nothing else in the text.
  @spec state_or_country?(String.t(), Locales.tag()) :: boolean()
  def state_or_country?(name, locale) do
    match?([_ | _], regions(name, locale))
  end

  @doc false
  # The time zone of a country that has one alone.
  @spec country(String.t(), Locales.tag()) :: {:ok, String.t()} | :error
  def country(name, locale) do
    case Places.resolve(name, locale) do
      {:ok, places} -> only_zone(Enum.find(places, &(&1.kind == :territory)))
      _no_places -> :error
    end
  end

  defp only_zone(%{zone: zone}) when is_binary(zone) do
    {:ok, zone}
  end

  defp only_zone(_no_country) do
    :error
  end

  @doc false
  # The length of the longest name that a city can have, in characters.
  @spec longest(Locales.tag()) :: non_neg_integer()
  def longest(locale) do
    case Places.maximum_length(locale) do
      {:ok, length} -> length
      {:error, _unavailable} -> Cities.maximum_length(locale)
    end
  end

  @doc false
  # The city at the head of the tokens, where a state or a country is beside it, with the
  # name as it is written and the number of tokens it has.
  @spec read([Token.t()], Locales.tag()) :: {t(), String.t(), pos_integer()} | nil
  def read(tokens, locale) do
    runs = Token.runs(tokens, longest(locale))

    if trait?(Locales.language(locale), :particles) do
      Enum.find_value(runs, &region_first(&1, tokens, locale))
    else
      Enum.find_value(runs, &city_first(&1, tokens, locale))
    end
  end

  defp city_first({name, count}, tokens, locale) do
    cities = every_city(name, locale)

    case match?([_ | _], cities) && region_after(Enum.drop(tokens, count), locale) do
      {regions, region, taken} ->
        written = name <> ", " <> region
        {chosen(cities, regions, name, written, locale), written, count + taken}

      _no_city_or_no_region ->
        nil
    end
  end

  # `Portland, Oregon`, `Portland (Oregon)` and `Portland Oregon`.
  defp region_after([%Token{value: :lparen} | rest], locale) do
    case region_after(rest, locale) do
      {regions, region, taken} ->
        if match?(%Token{value: :rparen}, Enum.at(rest, taken)) do
          {regions, region, taken + 2}
        end

      nil ->
        nil
    end
  end

  defp region_after([%Token{source: ","}, %Token{source: source} = code | rest], locale) do
    case region_after([code | rest], locale) do
      {regions, region, taken} -> {regions, region, taken + 1}
      nil -> coded(source)
    end
  end

  defp region_after([%Token{kind: kind} | _rest] = tokens, locale) when kind in [:word, :zone] do
    tokens
    |> Token.runs(longest(locale))
    |> Enum.find_value(fn {region, count} ->
      case regions(region, locale) do
        [_ | _] = regions -> {regions, region, count}
        [] -> nil
      end
    end)
  end

  defp region_after(_tokens, _locale) do
    nil
  end

  defp coded(source) do
    if source =~ @code do
      {[source], source, 2}
    end
  end

  # `カリフォルニア州サンノゼ` and `スペインのグラナダ`
  defp region_first({region, count}, tokens, locale) do
    {joiner, rest} = Enum.split_while(Enum.drop(tokens, count), &(&1.value == :of_reversed))

    regions = regions(region, locale)

    if match?([_ | _], regions) do
      rest
      |> Token.runs(longest(locale))
      |> Enum.find_value(fn {name, length} ->
        written = Enum.map_join([region | joiner], &written/1) <> name
        taken = count + length(joiner) + length

        in_region(every_city(name, locale), regions, {name, written, taken}, locale)
      end)
    end
  end

  defp written(%Token{source: source}) do
    source
  end

  defp written(text) do
    text
  end

  defp in_region([], _regions, _said, _locale) do
    nil
  end

  defp in_region(cities, regions, {name, written, taken}, locale) do
    {chosen(cities, regions, name, written, locale), written, taken}
  end

  defp chosen(cities, regions, name, written, locale) do
    case Enum.filter(cities, fn city -> Enum.any?(regions, &in_region?(city, &1)) end) do
      [] -> {:unknown, written}
      [city] -> zone_or_point(city, name, locale)
      [_ | _] = several -> several(several, name, locale)
    end
  end

  # The city that a zone is named for is known by its zone, however it is written.
  defp zone_or_point(city, name, locale) do
    case Cities.resolve(name, locale) do
      {:ok, zone} -> own_zone(zone, city, name)
      :error -> point(city, name)
    end
  end

  defp own_zone(zone, city, name) do
    if near?(city, zone) do
      zone
    else
      point(city, name)
    end
  end

  defp in_region?(city, code) when is_binary(code) do
    codes = [city.subdivision | city.territories]

    states =
      Enum.map(city.territories, &(String.downcase(to_string(&1)) <> String.downcase(code)))

    Enum.any?(codes, &(to_string(&1) in [code | states]))
  end

  defp in_region?(city, %{kind: :territory, id: country}) do
    country in city.territories
  end

  defp in_region?(city, %{id: state}) do
    city.subdivision == state or city.subdivision in within(state)
  end

  # Birmingham is in the West Midlands, and those in England.
  defp within(state) do
    states = Map.get(SupplementalData.territory_subdivisions(), state, [])

    states ++ Enum.flat_map(states, &within/1)
  end

  defp regions(name, locale) do
    case Places.resolve(name, locale) do
      {:ok, places} -> Enum.filter(places, &(&1.kind in [:territory, :subdivision]))
      {:error, _unavailable} -> []
    end
  end

  defp every_city(name, locale) do
    case Places.resolve(name, locale) do
      {:ok, places} -> cities_of(places, false)
      {:error, _unavailable} -> []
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

  # `Canton` is Guangzhou to a German before it is an island of twenty people, and the
  # smaller of two is nobody's first thought. Neither is answered for the other.
  defp unrivalled(zone, name, locale) do
    cities = every_city(name, locale)
    rivals = Enum.reject(cities, &(&1.zone == zone or near?(&1, zone)))
    largest = largest(rivals)

    if largest > 0 and largest > people(zone, name, cities, locale) do
      several(rivals, name, locale)
    else
      zone
    end
  end

  # Those who live in the city of a zone, or in the country that has the name.
  defp people(zone, name, cities, locale) do
    city =
      zone
      |> String.split("/")
      |> List.last()
      |> String.replace("_", " ")

    own = Enum.filter(cities ++ every_city(city, Locales.english()), &near?(&1, zone))

    max(largest(own), country(regions(name, locale)))
  end

  defp largest(cities) do
    cities
    |> Enum.map(&(&1.population || 0))
    |> Enum.max(fn -> 0 end)
  end

  defp country(places) do
    places
    |> Enum.filter(&(&1.kind == :territory))
    |> Enum.map(&population/1)
    |> Enum.max(fn -> 0 end)
  end

  defp population(%{id: country}) do
    case Territory.info(country) do
      {:ok, %{population: population}} when is_integer(population) -> population
      _not_known -> 0
    end
  end

  defp near?(%{coordinates: {longitude, latitude}}, zone) do
    case Cities.coordinates(zone) do
      {:ok, {east, north}} -> abs(longitude - east) < @near and abs(latitude - north) < @near
      :error -> false
    end
  end

  # `Mexico` is a town in the Philippines as well. A name that is a country's means the
  # country, unless more people live in the city: `Granada`, which is Grenada in Spanish.
  defp cities(name, locale) do
    case Places.resolve(name, locale) do
      {:ok, places} -> cities_of(places, country(places) > largest(places))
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

  defp only([city], name, _locale) do
    point(city, name)
  end

  defp only([], name, _locale) do
    {:unknown, name}
  end

  defp only(several, name, locale) do
    several(several, name, locale)
  end

  # With how the first of them is written, where that is read again as the same one.
  defp several([largest | _rest] = cities, name, locale) do
    countries =
      cities
      |> Enum.flat_map(& &1.territories)
      |> Enum.uniq()

    names = [country_name(countries, largest, locale), state_name(largest, locale)]

    case Enum.find(names, &(is_binary(&1) and one?(cities, &1, locale))) do
      nil -> {:unknown, name}
      region -> {:several, name, example(name, region, Locales.language(locale))}
    end
  end

  defp one?(cities, region, locale) do
    regions = regions(region, locale)

    match?([_one], Enum.filter(cities, fn city -> Enum.any?(regions, &in_region?(city, &1)) end))
  end

  defp country_name([_first, _second | _more], %{territories: [country | _others]}, locale) do
    name(Territory.display_name(country, locale: locale))
  end

  defp country_name(_one_country, _city, _locale) do
    nil
  end

  defp state_name(%{subdivision: nil}, _locale) do
    nil
  end

  defp state_name(%{subdivision: state}, locale) do
    name(Subdivision.display_name(state, locale: locale))
  end

  defp name({:ok, name}) do
    name
  end

  defp name({:error, _no_name}) do
    nil
  end

  defp example(name, region, language) when trait?(language, :particles) do
    region <> Said.word(:of, language) <> name
  end

  defp example(name, region, _language) do
    name <> ", " <> region
  end

  defp point(nil, name) do
    {:unknown, name}
  end

  defp point(city, _name) do
    {:point, city.coordinates, city.zone}
  end
end
