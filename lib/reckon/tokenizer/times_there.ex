defmodule Reckon.Tokenizer.TimesThere do
  @moduledoc false

  # A time in a place is on the clock there: `6pm in Berlin` is `6pm Berlin`, and so are
  # `in Berlin at 6pm`, `18h à Berlin` and `ベルリンの18時`. What a time in one place is in
  # another names both, `6pm Sydney in Berlin`.
  #
  # `6pm to Berlin` and `18時をベルリンで` ask for a time to be converted and do not say
  # where it is, so they are left as they are, and refused.
  #
  # A repeat has a place for all of its times, which `Reckon.Temporal.Recurrence` reads.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Locales, Token}
  alias Reckon.Temporal.Zones

  # What may be between a time and its day.
  @on Language.words(:times_there_on)

  # Before a time, `at 6pm` and `a las 18:00`.

  # Between a place and its time in Japanese, and what follows the first of two times.
  @joiners Language.words(:times_there_joiners)
  @from Language.words(:times_there_from)

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    language = Locales.language(locale)
    there = {Language.fetch!(:times_there_there, language), locale}

    if trait?(language, :particles) do
      place_first(tokens, locale)
    else
      tokens
      |> at_head(there)
      |> placed(there)
    end
  end

  @doc false
  # Whether a word that joins a value to a place says where the value is.
  @spec there?(Token.t()) :: boolean()
  def there?(%Token{value: :to, source: source}) do
    word = String.downcase(source)

    Enum.any?(Language.table(:times_there_there), fn {_language, words} -> word in words end)
  end

  def there?(_token) do
    false
  end

  # `6pm in Berlin`, and `6pm in Berlin tomorrow`
  defp placed(
         [%Token{} = time, %Token{} = joiner, %Token{} = place | rest],
         {words, locale} = there
       ) do
    zone = zone(place, locale)

    if timed?(time) and joins?(joiner, words) and is_binary(zone) do
      {time, rest} =
        time
        |> in_zone(zone, [time, joiner, place])
        |> on_day(rest)

      [time | placed(rest, there)]
    else
      [time | placed([joiner, place | rest], there)]
    end
  end

  defp placed(tokens, _there) do
    tokens
  end

  # `in Berlin at 6pm`, `dinner in Berlin tomorrow at 6pm`
  defp at_head(tokens, there) do
    {words, rest} = Enum.split_while(tokens, &(&1.kind == :word))
    {place, rest} = Enum.split(rest, 2)

    case {place, Enum.split_while(rest, &at?(&1, elem(there, 1)))} do
      {[_joiner, _place], {at, [time | rest]}} ->
        words ++ place_then_time(place ++ at, time, rest, there)

      _no_time ->
        tokens
    end
  end

  defp at?(%Token{source: source}, locale) do
    Language.word?(:hourly_at, String.downcase(source), locale)
  end

  defp place_then_time([joiner, place | _words] = before, time, rest, {words, locale}) do
    zone = zone(place, locale)

    if timed?(time) and joins?(joiner, words) and is_binary(zone) do
      [in_zone(time, zone, before ++ [time]) | rest]
    else
      before ++ [time | rest]
    end
  end

  # `明日ベルリンで18時`
  defp place_first([%Token{} = day, place, joiner, %Token{value: %{hour: _}} = time], locale) do
    placed = place_first([place, joiner, time], locale)

    if day?(day) and match?([_time], placed) do
      [at(hd(placed), day, [day | placed])]
    else
      [day | placed]
    end
  end

  # `18時にベルリンで`
  defp place_first([%Token{} = time, %Token{said: :at} = at, place, last], locale) do
    zone = zone(place, locale)

    if timed?(time) and last.said == :by and is_binary(zone) do
      [in_zone(time, zone, [time, at, place, last])]
    else
      [time, at, place, last]
    end
  end

  # `東京の18時の2時間前`, which `Reckon.Tokenizer.MovedDates` has turned round.
  defp place_first(
         [
           %Token{kind: :zone} = place,
           %Token{value: :of_reversed} = joiner,
           %Token{kind: :number} = number,
           %Token{kind: :unit} = unit,
           %Token{value: side} = beside,
           %Token{value: %{hour: _hour}} = time
         ],
         locale
       )
       when side in [:after, :before] do
    [number, unit, beside | place_first([place, joiner, time], locale)]
  end

  # `ベルリンの18時`, `ベルリン時間18時`. The place before `9時から17時` is that of both, which
  # `Reckon.Temporal.ZoneQuestion` reads.
  defp place_first([%Token{} = place, %Token{} = joiner, %Token{} = time | rest], locale) do
    zone = zone(place, locale)

    if timed?(time) and joiner.source in @joiners and is_binary(zone) and not from?(rest) do
      [in_zone(time, zone, [place, joiner, time]) | place_first(rest, locale)]
    else
      [place | place_first([joiner, time | rest], locale)]
    end
  end

  defp place_first(tokens, _locale) do
    tokens
  end

  defp from?([%Token{source: source} | _rest]) do
    source in @from
  end

  defp from?([]) do
    false
  end

  # The scanner reads `6pm Berlin tomorrow` as one time on a day.
  defp on_day(%Token{value: %{hour: _hour}} = time, [%Token{source: source} = on, day | rest]) do
    if String.downcase(source) in @on and day?(day) do
      {at(time, day, [time, on, day]), rest}
    else
      next_to_day(time, [on, day | rest])
    end
  end

  defp on_day(time, rest) do
    next_to_day(time, rest)
  end

  defp next_to_day(%Token{value: %{hour: _hour}} = time, [day | rest] = tokens) do
    if day?(day) and map_size(Map.drop(time.value, [:hour, :minute, :second, :time_zone])) == 0 do
      {at(time, day, [time, day]), rest}
    else
      {time, tokens}
    end
  end

  defp next_to_day(time, rest) do
    {time, rest}
  end

  defp at(time, day, tokens) do
    covering(%{time | value: {:at, day.value, time.value}}, tokens)
  end

  defp day?(%Token{kind: :temporal, value: {:deictic, day}}) do
    day != :now
  end

  defp day?(%Token{kind: :temporal, value: %{} = fields}) do
    not is_map_key(fields, :hour) and
      (is_map_key(fields, :day) or is_map_key(fields, :day_of_week))
  end

  defp day?(_token) do
    false
  end

  defp timed?(%Token{kind: :temporal, value: {:at, _day, time}}) do
    placeless?(time)
  end

  defp timed?(%Token{kind: :temporal, value: value}) do
    placeless?(value)
  end

  defp timed?(_token) do
    false
  end

  # A name for a moment counted from now is on the reader's clock.
  defp placeless?(fields) do
    is_map(fields) and is_map_key(fields, :hour) and not is_map_key(fields, :time_zone) and
      not is_map_key(fields, :of_now)
  end

  # `le 18 di Berlino` has the word of `of`.
  defp joins?(%Token{value: role, source: source}, there) when role in [:to, :of] do
    String.downcase(source) in there
  end

  defp joins?(_token, _there) do
    false
  end

  # `6pm in PT`, where `PT` is a pint anywhere else.
  defp zone(%Token{kind: :zone, value: %Zones{name: name}}, _locale) do
    name
  end

  defp zone(%Token{kind: :unit, source: source}, locale) do
    if source =~ ~r/^\p{Lu}{2,}$/u do
      abbreviated(Zones.resolve(source, locale))
    end
  end

  defp zone(_token, _locale) do
    nil
  end

  defp abbreviated({:ok, %Zones{name: name}}) do
    name
  end

  defp abbreviated(:error) do
    nil
  end

  defp in_zone(%Token{value: {:at, day, time}} = token, zone, tokens) do
    covering(%{token | value: {:at, day, Map.put(time, :time_zone, zone)}}, tokens)
  end

  defp in_zone(%Token{value: time} = token, zone, tokens) do
    covering(%{token | value: Map.put(time, :time_zone, zone)}, tokens)
  end

  defp covering(token, tokens) do
    Token.covering(%{token | source: Enum.map_join(tokens, " ", & &1.source)}, tokens)
  end
end
