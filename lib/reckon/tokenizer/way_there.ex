defmodule Reckon.Tokenizer.WayThere do
  @moduledoc false

  # `flight of 9 hours to Tokyo` and `3 Stunden nach Berlin` are how long the way takes. The
  # place is where it leads, and no clock that nine hours could be on.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Locales, Token}

  @lengths ["hour", "minute"]

  # `il y a 2 heures à Tokyo` is a time on the clock there.
  @counted_from_now Language.words(:way_there_counted_from_now)

  @doc false
  @spec without_place([Token.t()], Locales.tag()) :: [Token.t()]
  def without_place(tokens, locale) do
    case without_first(tokens, Locales.language(locale)) do
      [%Token{kind: :zone}, %Token{} = to | before] ->
        if to?(to, Locales.language(locale)) and length_alone?(before) do
          Enum.reverse(before)
        else
          tokens
        end

      _no_place ->
        tokens
    end
  end

  # `東京まで3時間` has the place first, and is turned round.
  defp without_first([%Token{kind: :zone} = place, %Token{source: "まで"} = to | length], language)
       when trait?(language, :particles) do
    [place, to | Enum.reverse(length)]
  end

  # `東京へのフライト9時間`
  defp without_first(
         [%Token{kind: :zone} = place, %Token{source: "へ"} = to, %Token{source: "の"} | length],
         language
       )
       when trait?(language, :particles) do
    [place, to | Enum.reverse(length)]
  end

  defp without_first(tokens, _language) do
    Enum.reverse(tokens)
  end

  # `2 hours in Tokyo` is no way there.
  defp to?(%Token{source: source}, language) do
    String.downcase(source) in Language.fetch!(:way_there_to, language)
  end

  defp length_alone?(tokens) do
    {lengths, others} = Enum.split_with(tokens, &(&1.kind in [:number, :unit]))

    Enum.any?(lengths, &(&1.kind == :number)) and
      Enum.any?(lengths, &(&1.kind == :unit)) and
      Enum.all?(lengths, &(&1.kind == :number or &1.value in @lengths)) and
      Enum.all?(others, &(&1.kind == :word or &1.value == :of)) and
      not Enum.any?(others, &(String.downcase(&1.source) in @counted_from_now))
  end
end
