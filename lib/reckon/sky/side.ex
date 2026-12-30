defmodule Reckon.Sky.Side do
  @moduledoc false

  # The `next` of `next sunset`, which may be tomorrow's, and the `last` of `last
  # sunrise`. `Reckon.Sky.Phases` reads its own, since a phase always has a side.

  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Sky.Phases

  @type t :: :next | :last

  @doc false
  # The side that the event of a line is asked on, or `nil`.
  @spec said([Token.t()], Locales.tag()) :: t() | nil
  def said([%Token{} = token | rest] = tokens, locale) do
    side = side(token, locale)

    if side && event?(after_side(tokens, locale), locale) do
      side
    else
      said(rest, locale)
    end
  end

  def said([], _locale) do
    nil
  end

  @doc false
  # Whether an event is the first thing in the tokens, with its side or without.
  @spec begins?([Token.t()], Locales.tag()) :: boolean()
  def begins?(tokens, locale) do
    # The `dernier` of `dernier quartier de lune` is in its name.
    event?(tokens, locale) or event?(after_side(tokens, locale), locale)
  end

  defp after_side([%Token{} = token | rest] = tokens, locale) do
    if side(token, locale) do
      Enum.drop_while(rest, &(&1.value == :of_reversed))
    else
      tokens
    end
  end

  defp after_side([], _locale) do
    []
  end

  defp side(%Token{source: source}, locale) do
    word = String.downcase(String.trim(source))
    sides = Language.fetch!(:side_sides, Locales.language(locale))

    Enum.find([:next, :last], &(word in Map.fetch!(sides, &1)))
  end

  # `2 hours after June 1` is beside a day.
  defp event?([%Token{kind: kind} | _rest] = tokens, locale) when kind != :temporal do
    words = Enum.map(tokens, &String.downcase(String.trim(&1.source)))
    line = Enum.join(words, " ")

    case Lexicon.sky_events(words, locale) do
      [{_event, form} | _rest] -> String.starts_with?(without_elided(line, locale), form)
      [] -> Phases.begins?(words, locale)
    end
  end

  defp event?(_tokens, _locale) do
    false
  end

  # `l'heure dorée`, whose article is no word apart.
  defp without_elided(line, locale) do
    :beside_articles
    |> Language.fetch!(Locales.language(locale))
    |> Enum.filter(&String.ends_with?(&1, ["'", "’"]))
    |> Enum.find_value(line, fn article ->
      if String.starts_with?(line, article) do
        line
        |> String.replace_prefix(article, "")
        |> String.trim_leading()
      end
    end)
  end
end
