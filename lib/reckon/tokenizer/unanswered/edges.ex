defmodule Reckon.Tokenizer.Unanswered.Edges do
  @moduledoc false

  # What stands at either end of a line about days or times and might have been left out.
  # `5 last Friday of every month` is read as well without its 5, which the Friday has by
  # chance, and `for 3 weeks sunset in Rome` without its weeks. Each is given with the rest
  # of the line, and is lost where the rest means the same by itself.
  #
  # A number beside a word is a remark, as the 5 of `room 5` and of `5 people every Monday`.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token, Tree}
  alias Reckon.Sky.Phases
  alias Reckon.Temporal.Recurrence.Lasting
  alias Reckon.Tokenizer.Unanswered.Particles

  @the Language.words(:the)
  @longest_phase 4

  @type edge :: {source :: String.t(), rest :: [Token.t()]}

  @doc false
  @spec candidates([Token.t()], Tree.t(), Locales.tag()) :: [edge()]
  # `1 giorno lavorativo dopo il 4 giugno` is one, said or not.
  def candidates([%Token{kind: :number, value: 1} | _rest], {:workdays, _one, _day}, _locale) do
    []
  end

  def candidates(tokens, tree, locale) do
    edges = first(tokens, locale) ++ last(tokens, locale) ++ after_moons(tokens, tree)

    Enum.filter(edges, &match?({_, [_ | _]}, &1))
  end

  defp first([%Token{kind: :operator, value: :plus} | rest], locale) do
    first(rest, locale)
  end

  defp first([%Token{kind: :number, source: source} | [_ | _] = rest], locale) do
    if opens_days?(rest, locale) do
      [{source, rest}]
    else
      []
    end
  end

  # `今日から2日後` counts from its day.
  defp first([%Token{value: {:deictic, _day}}, %Token{said: :from} | _rest], _locale) do
    []
  end

  # The `来年` of `来年の6月1日まで` is of the day after it.
  defp first([%Token{value: {:deictic, _day}}, %Token{kind: :temporal} | _rest], _locale) do
    []
  end

  defp first([%Token{value: {:deictic, _day}}, %Token{value: :of_reversed} | _rest], _locale) do
    []
  end

  defp first([%Token{kind: :temporal, value: {:deictic, _day}, source: source} | rest], _locale) do
    [{source, rest}]
  end

  # `before noon 6pm in Berlin`, and not the `from` of `from the 13th at 9am to Christmas`.
  defp first([%Token{value: side} = before, time | rest], locale)
       when side in [:before, :after] do
    if hour?(time, locale) do
      [{before.source, rest}]
    else
      []
    end
  end

  # `for 3 weeks sunset in Rome`
  defp first([length, %Token{kind: :number} = count, %Token{kind: :unit} | rest], locale) do
    if length?(length, locale) do
      [{count.source, rest}]
    else
      []
    end
  end

  defp first(_tokens, _locale) do
    []
  end

  defp hour?(%Token{kind: :temporal, value: value}, _locale) do
    is_map(value) and is_map_key(value, :hour)
  end

  defp hour?(%Token{source: source}, locale) do
    :clock_words_middles
    |> Language.get(Locales.language(locale), [])
    |> Enum.any?(fn {middle, _time} -> Regex.match?(middle, source) end)
  end

  defp opens_days?([next | _rest] = rest, locale) do
    word = String.downcase(next.source)

    Particles.leads_on?(rest, locale) or Lexicon.ordinal(word, locale) != :error or
      word in @the or word in Lexicon.date_articles(locale) or
      Language.word?(:phases_around, word, locale) or said?(next, locale)
  end

  defp last(tokens, locale) do
    case Enum.split(tokens, -3) do
      {before, [length, %Token{kind: :number} = count, %Token{kind: :unit}]} ->
        if length?(length, locale) do
          [{count.source, before}]
        else
          []
        end

      _another ->
        counted_last(tokens, locale)
    end
  end

  defp counted_last(tokens, locale) do
    case Enum.split(tokens, -2) do
      {before, [%Token{} = before_last, %Token{kind: :number, source: source}]} ->
        if number_apart?(before, before_last, locale) do
          [{source, before ++ [before_last]}]
        else
          []
        end

      {before, [%Token{kind: :number, source: source}, times]} ->
        if Lasting.counting?(String.downcase(times.source), locale) do
          [{source, before}]
        else
          []
        end

      _no_number ->
        []
    end
  end

  # The 9 of `from 7 to 9` and the 5 of `every month on the 5` have a word of their own.
  defp number_apart?(before, before_last, locale) do
    word = String.downcase(before_last.source)

    beside? =
      Particles.beside_days?(before_last, locale) or phase?(before ++ [before_last], locale) or
        Lexicon.interval(word, locale) != :error or said?(before_last, locale)

    beside? and before_last.value not in [:minus, :to] and
      not Particles.particle?(word, Locales.language(locale))
  end

  # `every winter solstice 5`
  defp phase?(tokens, locale) do
    words = Enum.map(tokens, &String.downcase(&1.source))

    Enum.any?(1..@longest_phase, &Phases.named?(Enum.take(words, -&1), locale))
  end

  # `toutes les pleines lunes 5`
  defp after_moons(tokens, {:repeat, _every, [{:phase, _phase} | _], _bounds}) do
    case Enum.split(tokens, -1) do
      {before, [%Token{kind: :number, source: source}]} -> [{source, before}]
      _no_number -> []
    end
  end

  defp after_moons(_tokens, _tree) do
    []
  end

  # `毎週月曜日18時まで5`, `17時以降5`, `5毎晩7時から9時`
  defp said?(%Token{said: said, kind: kind, source: source}, locale) do
    language = Locales.language(locale)

    trait?(language, :particles) and
      (not is_nil(said) or kind == :keyword or
         Lexicon.every?(String.first(source) || "", locale) or
         Enum.any?(Language.fetch!(:times_of_day_sides_after, language), fn {_side, words} ->
           source in words
         end))
  end

  defp length?(%Token{source: source}, locale) do
    Language.word?(:days_away_lengths, String.downcase(source), locale)
  end
end
