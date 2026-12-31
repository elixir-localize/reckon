defmodule Reckon.Sky.Unread do
  @moduledoc false

  # What a question about the sun or the moon says and its answer leaves out. `sunset in
  # Berlin and Paris` has two answers, `sunrise and sunset` too, and `1 hour before
  # sunset` is not the sunset.
  #
  # A number after a word is a remark: `sunset in Berlin for 5 people`.

  alias Reckon.{Language, Lexicon, Token}
  alias Reckon.Sky.Place

  @understood [{:deictic, :today}, {:deictic, :now}]
  @values [:number, :percentage, :duration, :share, :ordinal]

  @doc false
  # The first token of the line that is not in its answer. The date and the counted day
  # have been taken out of `tokens`.
  @spec first([Token.t()], Place.t() | nil, Keyword.t()) :: Token.t() | nil
  def first(tokens, place, options) do
    locale = Keyword.fetch!(options, :locale)

    # The city is looked up with its region only where something is left over.
    if is_nil(left(tokens, place, locale)) do
      nil
    else
      tokens
      |> without_region(place, locale)
      |> left(place, locale)
    end
  end

  defp left(tokens, place, locale) do
    before = [nil | tokens]
    next = Enum.drop(tokens, 1) ++ [nil]

    [before, tokens, next]
    |> Enum.zip()
    |> Enum.find_value(fn {before, token, next} ->
      if unread?(token, before, next, {place, locale}) do
        token
      end
    end)
  end

  # `London, Canada` is one name, whichever London a reader has without the country.
  defp without_region(tokens, place, locale) do
    tokens
    |> Enum.with_index()
    |> Enum.find_value(tokens, fn {token, index} ->
      if token.kind == :zone do
        without_name(Enum.split(tokens, index), place, locale)
      end
    end)
  end

  defp without_name({before, named}, place, locale) do
    case Place.read(named, locale) do
      {^place, _name, count} -> before ++ Enum.drop(named, count)
      _another_or_none -> nil
    end
  end

  defp unread?(%Token{kind: :temporal, value: value}, _before, _next, _asked) do
    value not in @understood
  end

  defp unread?(%Token{kind: :zone} = token, _before, _next, {place, locale}) do
    another?(place_of(token, locale), place)
  end

  defp unread?(%Token{kind: kind}, before, next, _asked) when kind in @values do
    not word?(before) and not word?(next)
  end

  # `sunset in Rome after June 5`, whose day has been taken out, and not `sunset after work`.
  defp unread?(%Token{value: side}, _before, next, {_place, locale})
       when side in [:before, :after] do
    not word?(next) or String.downcase(next.source) in Lexicon.date_articles(locale) or
      Language.word?(:phases_around, String.downcase(next.source), locale)
  end

  # `an hour before`
  defp unread?(%Token{kind: :unit}, before, next, _asked) do
    match?(%Token{value: :per}, before) or match?(%Token{value: :before}, next) or
      match?(%Token{value: :after}, next)
  end

  defp unread?(_token, _before, _next, _asked) do
    false
  end

  defp word?(token) do
    match?(%Token{kind: :word}, token)
  end

  defp place_of(%Token{value: %{name: zone}, source: name}, locale) do
    Place.in_zone(name, zone, locale, nil)
  end

  defp place_of(%Token{value: zone, source: name}, locale) do
    Place.in_zone(name, zone, locale, nil)
  end

  # The `Canada` of `Vancouver, Canada` is no other city.
  defp another?({:unknown, _name}, _place) do
    false
  end

  defp another?(_another, nil) do
    false
  end

  defp another?(another, place) do
    another != place
  end
end
