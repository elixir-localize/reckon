defmodule Reckon.Tokenizer.CityNames do
  @moduledoc false

  # A city in a line about a time, which `Reckon.Temporal.Zones` does not know since only
  # the largest are safe in any line: `time in Nice`, `6pm Berlin in Sapporo`, `札幌の時刻`.
  # With its state or its country it is one name, `6pm in San Jose, California`.
  #
  # `Reckon.Sky` reads a city with its state itself, since it wants to know where the city
  # is and not only its zone.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.Cities
  alias Reckon.{Language, Lexicon, Locales, Sky, Token}
  alias Reckon.Sky.{Home, Place}
  alias Reckon.Temporal.Zones
  alias Reckon.Tokenizer.Places

  # What may come after a city that has nothing beside it: `6pm in Nice restaurant` is a
  # restaurant.
  @kinds [:keyword, :operator, :temporal, :number, :money]

  # What makes a line one about two clocks, and what follows the name of one.
  @differences Language.words(:city_names_differences)
  @clocks Language.words(:city_names_clock)

  @now Language.words(:city_names_now)

  @type refusal ::
          {:unknown_place, String.t()} | {:several_places, String.t(), String.t()}

  @doc false
  @spec join([Token.t()], Keyword.t()) :: [Token.t()]
  def join(tokens, options) do
    locale = Keyword.fetch!(options, :locale)
    reader = {locale, Home.of(options)}

    cond do
      Sky.named?(tokens, locale) -> joined(tokens, nil, {:sky, reader})
      of_time?(tokens, locale) -> joined(tokens, nil, {kind(tokens), reader})
      true -> tokens
    end
  end

  @doc false
  # Refuses a city that is several, or that the state beside it does not have.
  @spec check([Token.t()], Keyword.t()) :: :ok | {:error, refusal()}
  def check(tokens, options) do
    locale = Keyword.fetch!(options, :locale)

    if of_time?(tokens, locale) and not Sky.named?(tokens, locale) do
      refused([nil | tokens], {kind(tokens), {locale, Home.of(options)}})
    else
      :ok
    end
  end

  defp of_time?(tokens, locale) do
    Enum.any?(tokens, &(clock?(&1) or said?(&1, @differences ++ @clocks))) or
      Places.asks?(tokens, locale)
  end

  defp kind(tokens) do
    if Enum.any?(tokens, &said?(&1, @differences)) do
      :difference
    else
      :time
    end
  end

  defp said?(%Token{source: source}, words) do
    String.downcase(source) in words
  end

  defp clock?(%Token{kind: :temporal, value: %{hour: _hour}}) do
    true
  end

  defp clock?(%Token{kind: :temporal, value: value}) do
    match?({:at, _day, _time}, value) or value == {:deictic, :now}
  end

  # `18 h`
  defp clock?(%Token{kind: :unit, value: unit, source: source}) do
    unit == "hour" and String.downcase(source) == "h"
  end

  defp clock?(%Token{source: source}) do
    source in @now
  end

  defp joined([], _before, _reader) do
    []
  end

  defp joined([token | rest] = tokens, before, reader) do
    case place(tokens, before, reader) do
      {place, name, count} when is_binary(place) or elem(place, 0) == :point ->
        {parts, rest} = Enum.split(tokens, count)
        zone = %Zones{name: Place.zone(place)}
        city = Token.covering(Token.new(:zone, zone, name), parts)

        at_time(before, city, joined(rest, city, reader))

      _no_city ->
        with_place(token, joined(rest, token, reader))
    end
  end

  # `6pm Munich` is one time, as the scanner reads `6pm Berlin`.
  defp at_time(%Token{kind: :temporal, value: %{time_zone: _zone}}, city, rest) do
    [city | rest]
  end

  defp at_time(%Token{kind: :temporal, value: %{hour: _hour}}, city, rest) do
    [{:place, city} | rest]
  end

  defp at_time(_before, city, rest) do
    [city | rest]
  end

  defp with_place(%Token{value: value} = time, [{:place, city} | rest]) do
    %Zones{name: zone} = city.value
    source = time.source <> " " <> city.source

    [
      Token.covering(Token.new(:temporal, Map.put(value, :time_zone, zone), source), [time, city])
      | rest
    ]
  end

  # `6pm Munich`, whose zone is known without `Almanac.Places`.
  defp with_place(%Token{kind: :temporal, value: %{hour: _hour} = value} = time, [
         %Token{kind: :zone, value: %Zones{}} = zone | rest
       ])
       when not is_map_key(value, :time_zone) and not is_map_key(value, :of_now) do
    with_place(time, [{:place, zone} | rest])
  end

  defp with_place(token, rest) do
    [token | rest]
  end

  defp refused([_last], _reader) do
    :ok
  end

  defp refused([before | tokens], reader) do
    case place(tokens, before, reader) do
      {{:unknown, name}, _written, _count} -> {:error, {:unknown_place, name}}
      {{:several, name, example}, _written, _count} -> {:error, {:several_places, name, example}}
      _one_or_none -> refused(tokens, reader)
    end
  end

  defp place([%Token{kind: kind} | _rest] = tokens, before, {line, {locale, _home} = reader})
       when kind in [:word, :zone] do
    cond do
      not trait?(Locales.language(locale), :particles) and not in_place?(before, tokens, line) and
          not zone_after_time?(before, tokens, locale) ->
        nil

      line == :sky ->
        alone(tokens, reader)

      true ->
        Place.read(tokens, locale) || alone(tokens, reader)
    end
  end

  defp place(_tokens, _before, _reader) do
    nil
  end

  # After `in`, and with a capital after a time, `6pm Malmo`, at the head of a line that has
  # `Malmo time`, and anywhere in one about two places.
  defp in_place?(%Token{value: :to}, _tokens, _line) do
    true
  end

  defp in_place?(_before, _tokens, :sky) do
    false
  end

  # `Mesa para 5 a las 18:00` is a table, and no city in Arizona.
  defp in_place?(nil, tokens, :time) do
    capital?(tokens) and Enum.any?(Enum.take(tokens, 4), &said?(&1, @clocks))
  end

  defp in_place?(before, tokens, line) do
    capital?(tokens) and (line == :difference or clock?(before))
  end

  # `6pm halifax in Tokyo`, in small letters. A city that a zone is named for is no other
  # word, as `nice` and `mobile` are.
  defp zone_after_time?(nil, _tokens, _locale) do
    false
  end

  defp zone_after_time?(before, tokens, locale) do
    clock?(before) and
      tokens
      |> Token.runs(Cities.maximum_length(locale))
      |> Enum.any?(fn {name, _count} -> match?({:ok, _zone}, Cities.resolve(name, locale)) end)
  end

  defp capital?([%Token{source: source} | _rest]) do
    source =~ ~r/^\p{Lu}/u
  end

  # A city that has no state beside it. `Zones` has read the ones it knows.
  defp alone([%Token{kind: :word} | _rest] = tokens, {locale, home}) do
    tokens
    |> Token.runs(Place.longest(locale))
    |> Enum.find_value(fn {name, count} ->
      if ends?(Enum.drop(tokens, count), locale) do
        known(Place.named(name, locale, home), name, count)
      end
    end)
  end

  defp alone(_tokens, _reader) do
    nil
  end

  defp known({:unknown, _name}, _written, _count) do
    nil
  end

  defp known(place, written, count) do
    {place, written, count}
  end

  defp ends?([], _locale) do
    true
  end

  # `Monaco di Baviera il 1 giugno`
  defp ends?([%Token{kind: :word, source: article}, %Token{kind: :temporal} | _rest], locale) do
    String.downcase(article) in Lexicon.date_articles(locale)
  end

  defp ends?([%Token{kind: kind, source: source, said: said} | _rest], locale) do
    if trait?(Locales.language(locale), :unspaced) do
      said in [:of, :topic, :by, :at, :object, :and, :hours]
    else
      kind in @kinds or source in ["?", "." | @clocks]
    end
  end
end
