defmodule Reckon.Sky.Adjacent do
  @moduledoc false

  # A city right beside the sunset, with no `in` between them: `Birmingham sunset` and
  # `sunset Birmingham`. A city that a zone is named for is a token of its own by then,
  # and any other is looked for here.
  #
  # `Nice sunset` is a remark, so a name that heads a line may be no other word.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Locales, Sky, Token}
  alias Reckon.Sky.{Home, Place}

  @type found :: {Place.t(), String.t(), non_neg_integer(), pos_integer()}

  @doc false
  # The place, its name, how many tokens are before it and how many it has.
  @spec city([Token.t()], Locales.tag(), Home.t()) :: found() | nil
  def city(tokens, locale, home) do
    if trait?(Locales.language(locale), :particles) or Enum.any?(tokens, &(&1.value == :to)) do
      nil
    else
      found =
        with_state(tokens, locale) || before_event(tokens, locale, home) ||
          after_event(tokens, 0, locale, home)

      beyond_zone(found, Enum.any?(tokens, &(&1.kind == :zone)))
    end
  end

  # `Monaco di Baviera` begins with a zone, which only a longer name takes in.
  defp beyond_zone({_place, _name, _index, 1}, true) do
    nil
  end

  defp beyond_zone(found, _zone?) do
    found
  end

  # `San Jose, California sunset`
  defp with_state(tokens, locale) do
    case Place.read(tokens, locale) do
      {place, name, count} ->
        if Sky.event_length(Enum.drop(tokens, count), locale) > 0 do
          {place, name, 0, count}
        end

      nil ->
        nil
    end
  end

  defp before_event(tokens, locale, home) do
    tokens
    |> Token.runs(Place.longest(locale))
    |> Enum.find_value(fn {name, count} ->
      if Sky.event_length(Enum.drop(tokens, count), locale) > 0 and
           Place.without_capital?(name, locale) do
        {Place.named(name, locale, home), name, 0, count}
      end
    end)
  end

  defp after_event([], _index, _locale, _home) do
    nil
  end

  defp after_event([_first | rest] = tokens, index, locale, home) do
    case Sky.event_length(tokens, locale) do
      0 -> after_event(rest, index + 1, locale, home)
      length -> tokens |> Enum.drop(length) |> named(index + length, locale, home)
    end
  end

  defp named(tokens, index, locale, home) do
    case Place.read(tokens, locale) do
      {place, name, count} -> {place, name, index, count}
      nil -> alone(tokens, index, locale, home)
    end
  end

  defp alone(tokens, index, locale, home) do
    tokens
    |> Token.runs(Place.longest(locale))
    |> Enum.find_value(fn {name, count} ->
      if last?(Enum.drop(tokens, count)) and name?(name, locale) do
        known(Place.named(name, locale, home), name, index, count)
      end
    end)
  end

  defp known({:unknown, _name}, _written, _index, _count) do
    nil
  end

  defp known(place, name, index, count) do
    {place, name, index, count}
  end

  # A day may come after the name.
  defp last?([]) do
    true
  end

  defp last?([%Token{kind: kind, source: source} | _rest]) do
    kind == :temporal or source in ["?", "."]
  end

  # Every noun has a capital in German, so there it says nothing.
  defp name?(name, locale) do
    (name =~ ~r/^\p{Lu}/u and not trait?(Locales.language(locale), :capital_nouns)) or
      Place.without_capital?(name, locale)
  end
end
