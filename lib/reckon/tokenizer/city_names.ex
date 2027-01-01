defmodule Reckon.Tokenizer.CityNames do
  @moduledoc false

  # A city in a line about a time, which `Reckon.Temporal.Zones` does not know since only
  # the largest are safe in any line: `time in Nice`, `6pm Berlin in Sapporo`, `札幌の時刻`.
  # With its state or its country it is one name, `6pm in San Jose, California`.
  #
  # `Reckon.Sky` reads a city with its state itself for the sun, since it wants to know where
  # the city is and not only its zone. A full moon is the same everywhere but for the clock.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.{Cities, Name}
  alias Reckon.{Language, Lexicon, Locales, Sky, Token}
  alias Reckon.Sky.{Adjacent, Home, Place}
  alias Reckon.Temporal.Recurrence.DayParts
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
      Sky.phase?(tokens, locale) -> joined(tokens, nil, {:phase, reader})
      Sky.named?(tokens, locale) -> tokens |> beside_event(reader) |> joined(nil, {:sky, reader})
      of_time?(tokens, locale) -> tokens |> joined(nil, {kind(tokens, locale), reader}) |> hours()
      true -> tokens
    end
  end

  @doc false
  # The city that the place of a stop begins with, for `Reckon.Highlight`: `:after` the
  # nights in `3 nights in Kyoto`, and `:before` them in `Kyoto 3 nights`. The dates of the
  # trip do not ask where it is.
  @spec stop([Token.t()], :after | :before, Keyword.t()) :: [Token.t()]
  def stop(tokens, side, options) do
    joined(tokens, nil, {{:stop, side}, {Keyword.fetch!(options, :locale), Home.of(options)}})
  end

  # `18h Köln`, where a language has `18h` for a length. More than twelve hours of one is
  # seldom said, and `3h Paris` may be the way there.
  defp hours([
         %Token{kind: :number, value: hour} = number,
         %Token{kind: :unit, value: "hour", source: "h"} = unit,
         %Token{kind: :zone, value: %Zones{}} = place
         | rest
       ])
       when hour in 13..23 do
    time = Token.new(:temporal, %{hour: hour, minute: 0}, number.source <> unit.source)

    with_place(Token.covering(time, [number, unit]), [{:place, place} | hours(rest)])
  end

  defp hours([token | rest]) do
    [token | hours(rest)]
  end

  defp hours([]) do
    []
  end

  # `Birmingham sunset`. `Reckon.Sky` reads `San Jose, California sunset` itself.
  defp beside_event(tokens, {locale, home}) do
    case Adjacent.city(tokens, locale, home) do
      {place, name, index, count} when is_binary(place) or elem(place, 0) == :point ->
        if String.contains?(name, ",") do
          tokens
        else
          one_token(tokens, {place, name, index, count})
        end

      _no_one_city ->
        tokens
    end
  end

  defp one_token(tokens, {place, name, index, count}) do
    {before, [_first | _more] = named} = Enum.split(tokens, index)
    {parts, rest} = Enum.split(named, count)
    zone = %Zones{name: Place.zone(place)}

    before ++ [Token.covering(Token.new(:zone, zone, name), parts) | rest]
  end

  @doc false
  # Refuses a city that is several, or that the state beside it does not have.
  @spec check([Token.t()], Keyword.t()) :: :ok | {:error, refusal()}
  def check(tokens, options) do
    locale = Keyword.fetch!(options, :locale)

    reader = {locale, Home.of(options)}

    cond do
      Sky.phase?(tokens, locale) -> refused([nil | tokens], {:phase, reader})
      Sky.named?(tokens, locale) -> :ok
      of_time?(tokens, locale) -> clock_refused(tokens, {kind(tokens, locale), reader})
      true -> :ok
    end
  end

  defp clock_refused(tokens, {_line, {locale, _home}} = reader) do
    with :ok <- refused([nil | tokens], reader) do
      nowhere(tokens, Locales.language(locale))
    end
  end

  # `5pm London in Gotham`, whose answer would be the time in London. `5pm in the office` is
  # a remark, and so is `lunch 6pm in Soho`.
  defp nowhere([%Token{} = time, %Token{value: :to} | [_ | _] = place], language) do
    if clock?(time) and Enum.all?(place, &(&1.kind == :word)) and
         not trait?(language, :particles) and names_place?(time, place, language) do
      {:error, {:unknown_place, Enum.map_join(place, " ", & &1.source)}}
    else
      :ok
    end
  end

  defp nowhere(_tokens, _language) do
    :ok
  end

  defp names_place?(%Token{value: %{time_zone: _zone}}, [_word], _language) do
    true
  end

  defp names_place?(_time, place, language) do
    not trait?(language, :capital_nouns) and Enum.all?(place, &capital?([&1]))
  end

  defp of_time?(tokens, locale) do
    Enum.any?(tokens, &(clock?(&1) or said?(&1, @differences ++ @clocks))) or
      hour_of?(tokens, locale) or
      Places.asks?(tokens, locale)
  end

  defp kind(tokens, locale) do
    cond do
      Enum.any?(tokens, &said?(&1, @differences)) -> :difference
      question?(tokens, locale) -> :question
      true -> :time
    end
  end

  # `when it's 6pm in Birmingham what time is it in Tokyo`
  defp question?(tokens, locale) do
    line = Enum.map_join(tokens, " ", &String.downcase(&1.source))

    :zone_question_questions
    |> Language.fetch!(Locales.language(locale))
    |> Enum.any?(&String.contains?(line, &1))
  end

  # `ora di Palermo`
  defp hour_of?(tokens, locale) do
    tokens
    |> Enum.zip(Enum.drop(tokens, 1))
    |> Enum.any?(fn {token, next} -> hour_of?(token, next, locale) end)
  end

  defp hour_of?(%Token{source: hour}, %Token{source: article}, locale) do
    words = Language.get(:times_of_day_of_place, Locales.language(locale), [])

    words == [String.downcase(hour), String.downcase(article)]
  end

  # The token before a name. The `di` of `ora di Palermo` is the one of a place.
  defp leading(nil, token, _locale) do
    token
  end

  defp leading(before, token, locale) do
    if hour_of?(before, token, locale) do
      %{token | value: :hour_of}
    else
      token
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

  defp joined([token | rest] = tokens, before, {_line, {locale, _home}} = reader) do
    case place(tokens, before, reader) do
      {place, name, count} when is_binary(place) or elem(place, 0) == :point ->
        {parts, rest} = Enum.split(tokens, count)
        zone = %Zones{name: Place.zone(place)}
        city = Token.covering(Token.new(:zone, zone, name), parts)

        at_time(before, city, joined(rest, city, reader))

      _no_city ->
        with_place(token, joined(rest, leading(before, token, locale), reader))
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

  defp refused([before, token | rest], {_line, {locale, _home}} = reader) do
    tokens = [token | rest]

    case place(tokens, before, reader) do
      {{:unknown, name}, _written, _count} -> {:error, {:unknown_place, name}}
      {{:several, name, example}, _written, _count} -> {:error, {:several_places, name, example}}
      _one_or_none -> refused([leading(before, token, locale) | rest], reader)
    end
  end

  defp place([%Token{kind: kind} | _rest] = tokens, before, {line, {locale, _home} = reader})
       when kind in [:word, :zone] do
    cond do
      not trait?(Locales.language(locale), :particles) and
        not in_place?(before, tokens, line, locale) and
          not zone_after_time?(before, tokens, locale) ->
        nil

      line == :sky ->
        alone(tokens, before, line, reader)

      true ->
        Place.read(tokens, locale) || alone(tokens, before, line, reader)
    end
  end

  defp place(_tokens, _before, _reader) do
    nil
  end

  # `Reading 3 days` may be a book, where `3 days in Reading` is the city.
  defp in_place?(nil, tokens, {:stop, :after}, locale) do
    name?(tokens, locale)
  end

  defp in_place?(nil, tokens, {:stop, :before}, locale) do
    capital?(tokens) and not city_word?(tokens, locale)
  end

  defp in_place?(_before, _tokens, {:stop, _side}, _locale) do
    false
  end

  # After `in`, and as a name after a time, `6pm Malmo`, at the head of a line that has
  # `Malmo time`, and anywhere in one about two places.
  defp in_place?(%Token{value: :to}, _tokens, _line, _locale) do
    true
  end

  defp in_place?(%Token{value: :hour_of}, tokens, _line, locale) do
    name?(tokens, locale)
  end

  defp in_place?(_before, _tokens, line, _locale) when line in [:sky, :phase] do
    false
  end

  # `Mesa para 5 a las 18:00` is a table, and no city in Arizona.
  defp in_place?(nil, tokens, line, locale) when line in [:time, :question] do
    Enum.any?(Enum.take(tokens, 4), &said?(&1, @clocks)) and name?(tokens, locale)
  end

  defp in_place?(before, tokens, line, locale) do
    (line == :difference or clock?(before)) and name?(tokens, locale)
  end

  defp city_word?([%Token{source: source} | _rest], locale) do
    Language.word?(:city_words, Name.fold(source), locale)
  end

  # `6pm birmingham in Tokyo` is a city in small letters, and `6pm reading in Tokyo` is a
  # word that is a city as well.
  defp name?(tokens, locale) do
    capital?(tokens) or
      tokens
      |> Token.runs(Place.longest(locale))
      |> Enum.any?(fn {name, _count} -> Place.without_capital?(name, locale) end)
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
      |> Enum.any?(fn {name, _count} ->
        match?({:ok, _zone}, Cities.resolve(name, locale)) and
          not Language.word?(:city_words, Name.fold(name), locale)
      end)
  end

  defp capital?([%Token{source: source} | _rest]) do
    source =~ ~r/^\p{Lu}/u
  end

  # A city that has no state beside it. `Zones` has read the ones it knows.
  defp alone([%Token{kind: :word} | _rest] = tokens, before, line, {locale, home}) do
    tokens
    |> Token.runs(Place.longest(locale))
    |> Enum.find_value(fn {name, count} ->
      following = Enum.drop(tokens, count)

      if ends?(following, locale) or asks?(following, line, locale) or
           remark?(before, name, following, locale) do
        known(Place.named(name, locale, home), name, count)
      end
    end)
  end

  defp alone(_tokens, _before, _line, _reader) do
    nil
  end

  # `6pm Birmingham dinner`, where `6pm Nice restaurant` is no city.
  defp remark?(before, name, [%Token{kind: :word, source: source} | _rest], locale) do
    not is_nil(before) and clock?(before) and source =~ ~r/^\p{Ll}/u and name =~ ~r/^\p{Lu}/u and
      not Language.word?(:city_words, Name.fold(name), locale)
  end

  defp remark?(_before, _name, _following, _locale) do
    false
  end

  # The `what` after `when it's 6pm in Birmingham`.
  defp asks?([%Token{source: source} | _rest], :question, locale) do
    Language.word?(:zone_question_around, String.downcase(source), locale)
  end

  defp asks?(_following, _line, _locale) do
    false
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

  # `Monaco di Baviera la sera`
  defp ends?([%Token{kind: :word}, %Token{kind: :word}] = tokens, locale) do
    not is_nil(DayParts.beside_day(tokens, locale)) or follows?(tokens, locale)
  end

  defp ends?(tokens, locale) do
    follows?(tokens, locale)
  end

  defp follows?([%Token{kind: kind, source: source, said: said} | _rest], locale) do
    if trait?(Locales.language(locale), :unspaced) do
      said in [:of, :topic, :by, :at, :object, :and, :hours]
    else
      kind in @kinds or source in ["?", "." | @clocks]
    end
  end
end
