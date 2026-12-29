defmodule Reckon.Tokenizer.Places do
  @moduledoc false

  # A question about the time in a place, put into the order a sum has it in:
  # `time in Tokyo` and `東京の時刻` are now in Tokyo, `9 am in New York to Tokyo`
  # and `ニューヨークの9時を東京で` are 9 am New York in Tokyo.
  #
  # The words asked with are read here only before a place, so that `time` stays
  # the prose it is everywhere else.

  import Reckon.Language, only: [said?: 3, trait?: 2]

  alias Almanac.Cities
  alias Reckon.{Language, Locales, Token}
  alias Reckon.Temporal.Zones

  @into Language.words(:places_into)
  @articles Language.words(:places_articles)

  @now Language.words(:places_now)
  @asking Language.words(:places_asking)

  @doc false
  @spec arrange([Token.t()], Locales.tag()) :: [Token.t()]
  def arrange(tokens, locale) do
    tokens
    |> article(Locales.language(locale))
    |> city(locale)
    |> abbreviated(locale)
    |> placed(Locales.language(locale))
  end

  @doc false
  # Whether a line asks for the time in a place.
  @spec asks?([Token.t()], Locales.tag()) :: boolean()
  def asks?(tokens, locale) do
    {words, rest} = Enum.split_while(tokens, &(&1.value != :to))

    match?([_ | _], rest) and
      asking?(words, Language.fetch!(:places_questions, Locales.language(locale)))
  end

  # `heure au Japon`, `hora en la India`.
  defp article(tokens, language) do
    index = Enum.find_index(tokens, &(&1.kind == :zone)) || 0
    {before, places} = Enum.split(tokens, index)
    {words, last} = Enum.split_while(before, &(&1.value != :to and &1.source not in @into))

    if match?([_ | _], last) and asking?(words, Language.fetch!(:places_questions, language)) and
         articles?(last) do
      words ++ [%{hd(last) | kind: :keyword, value: :to} | places]
    else
      tokens
    end
  end

  defp articles?([_into | articles]) do
    Enum.all?(articles, &(&1.source in @articles))
  end

  # `time in Kathmandu`. A city that is read nowhere else on a sheet is one after
  # the question.
  defp city(tokens, locale) do
    {words, rest} = Enum.split_while(tokens, &(&1.value != :to))
    known = Language.fetch!(:places_questions, Locales.language(locale))

    if match?([_to, %Token{kind: :word} | _more], rest) and asking?(words, known) do
      words ++ named(rest, locale)
    else
      tokens
    end
  end

  defp named([to | words] = tokens, locale) do
    name = Enum.map_join(words, " ", & &1.source)

    case Cities.resolve(name, locale) do
      {:ok, zone} -> [to, Token.covering(Token.new(:zone, %Zones{name: zone}, name), words)]
      :error -> tokens
    end
  end

  # `3pm ET in PT`, where `PT` is a pint anywhere else.
  defp abbreviated(
         [
           %Token{kind: :temporal, value: %{time_zone: _zone}} = time,
           %Token{value: :to} = to,
           %Token{kind: :unit, source: source} = place
         ] = tokens,
         locale
       ) do
    case Zones.resolve(source, locale) do
      {:ok, zone} -> [time, to, %{place | kind: :zone, value: zone, alternatives: []}]
      :error -> tokens
    end
  end

  defp abbreviated(tokens, _locale) do
    tokens
  end

  # `ニューヨークの9時を東京で`
  defp placed(
         [
           %Token{kind: :zone} = from,
           %Token{value: :of_reversed},
           %Token{kind: :temporal, value: %{hour: _hour}} = time,
           %Token{value: :to} = to,
           %Token{kind: :zone} = place | rest
         ],
         language
       )
       when trait?(language, :particles) do
    [time, from, to, place | rest]
  end

  # `東京の時刻`, `東京は今何時`
  defp placed([%Token{kind: :zone} = place, %Token{} = joiner | rest] = tokens, language)
       when trait?(language, :particles) do
    if joiner.value == :of_reversed or joiner.said == :topic do
      asked(place, rest, tokens)
    else
      tokens
    end
  end

  # `9 am in New York to Tokyo`
  defp placed(
         [
           %Token{kind: :temporal, value: %{hour: _hour}} = time,
           %Token{value: :to},
           %Token{kind: :zone} = from,
           %Token{value: :to} = to,
           %Token{kind: :zone} = place | rest
         ],
         _language
       ) do
    [time, from, to, place | rest]
  end

  # `15:00 heure de Londres`
  defp placed(
         [
           %Token{kind: :temporal, value: %{hour: _hour}} = time,
           %Token{kind: :unit, value: "hour"},
           %Token{value: :of},
           %Token{kind: :zone} = from | rest
         ],
         language
       )
       when trait?(language, :hour_of_a_place) do
    [time, from | rest]
  end

  # `今の東京`
  defp placed(
         [
           %Token{value: {:deictic, :now}} = now,
           %Token{value: :of_reversed},
           %Token{kind: :zone} = place
         ],
         language
       )
       when trait?(language, :particles) do
    [now, Token.new(:keyword, :to, ""), place]
  end

  # `Tokyo time`
  defp placed([%Token{kind: :zone} = place, %Token{source: source} = time], language)
       when said?(language, source, :places_time) do
    [now([time]), Token.new(:keyword, :to, ""), place]
  end

  defp placed(tokens, language) do
    tokens = hour_of(tokens, language)
    {words, rest} = Enum.split_while(tokens, &(&1.value != :to))

    if question?(
         words,
         rest,
         Language.fetch!(:places_questions, language)
       ) do
      [now(words) | rest]
    else
      tokens
    end
  end

  # `heure de Londres`, which is `heure à Londres`
  defp hour_of(tokens, language) when trait?(language, :hour_of_a_place) do
    case Enum.split(tokens, -2) do
      {[_ | _] = words, [%Token{value: :of} = of, %Token{kind: :zone} = place]} ->
        if asking?(words, Language.fetch!(:places_questions, language)) do
          words ++ [%{of | value: :to}, place]
        else
          tokens
        end

      _no_place ->
        tokens
    end
  end

  defp hour_of(tokens, _language) do
    tokens
  end

  defp asked(place, [%Token{source: source} = word | rest], tokens) do
    if source in @now and Enum.all?(rest, &(&1.source in @asking)) do
      [now([word]), Token.new(:keyword, :to, ""), place]
    else
      tokens
    end
  end

  defp asked(_place, [], tokens) do
    tokens
  end

  defp question?([_ | _] = words, [%Token{value: :to}, %Token{kind: :zone} | rest], known) do
    Enum.all?(rest, &(&1.source == "?")) and asking?(words, known)
  end

  defp question?(_words, _rest, _known) do
    false
  end

  defp asking?(words, {all, needed}) do
    words = Enum.map(words, &String.downcase(&1.source))

    Enum.all?(words, &(&1 in all)) and Enum.any?(words, &(&1 in needed))
  end

  defp now(words) do
    :temporal
    |> Token.new({:deictic, :now}, Enum.map_join(words, " ", & &1.source))
    |> Token.covering(words)
  end
end
