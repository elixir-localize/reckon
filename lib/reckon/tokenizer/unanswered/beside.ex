defmodule Reckon.Tokenizer.Unanswered.Beside do
  @moduledoc false

  # A day beside a repeat of others, `Monday and every last Friday`, `June 5 every 15th`. It
  # is a day of its own and no part of the rule, which has either lost it or has taken its
  # month or its weekday for that of the repeat. `every Monday and every 15th` says `every`
  # of both, and is several rules in one.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.Weekdays
  alias Reckon.{Language, Lexicon, Locales, Sky, Token, Tree}
  alias Reckon.Sky.Phases

  @links Language.words(:link_and_or) ++ Language.words(:year_days_links) ++ ~w(&)
  @commas ~w(, 、)
  @the Language.words(:the)

  # What Japanese says in one word, `毎月`.
  @every_period [:every_day, :every_week, :every_other_week, :every_month, :every_year]

  @doc false
  # What a line says after `every` where a day is beside it that the repeat is not of.
  @spec every([Token.t()], Tree.t(), Locales.tag()) :: String.t() | nil
  def every(tokens, {:repeat, _every, which, _bounds} = repeat, locale) do
    {rest, before} =
      tokens
      |> Enum.reverse()
      |> Enum.split_while(&(not every?(&1, locale)))

    rest = Enum.reverse(rest)

    cond do
      Keyword.has_key?(which, :any) or match?([], before) -> nil
      apart?(without_point(tl(before)), rest, repeat, locale) -> hd(rest ++ before).source
      true -> last_of_two(tokens, which, repeat, locale) || lost_month(tokens, repeat)
    end
  end

  # `weekends and every 15th` is no fifteen, and `every 2 weeks` with a day beside it no
  # fortnight.
  def every(tokens, {counted, number}, locale) when counted == :number and is_integer(number) do
    counted_beside(tokens, number, locale)
  end

  def every(tokens, {:quantity, number, _unit}, locale) when is_integer(number) do
    counted_beside(tokens, number, locale)
  end

  def every(_tokens, _tree, _locale) do
    nil
  end

  # The point of `den 15., jeden Monat` is that of an ordinal.
  defp without_point(tokens) do
    Enum.reject(tokens, &(&1.source == "."))
  end

  defp counted_beside(tokens, number, locale) do
    {before, rest} = Enum.split_while(tokens, &(not every?(&1, locale)))

    case rest do
      [_every, %Token{value: ^number, source: source} | after_it] ->
        often? = match?([_, _ | _], before) and adverb?(Enum.at(before, -2), locale)

        if often? or day_in?(before, locale) or day_in?(after_it, locale) do
          source
        end

      _another ->
        nil
    end
  end

  # What is before `every`, the last of it first, and what is after it.
  defp apart?([], _rest, _repeat, _locale) do
    false
  end

  defp apart?([link | before] = said, rest, {:repeat, _every, which, _bounds}, locale) do
    cond do
      # `la veille de chaque Noël`
      link.value in [:before, :after] -> false
      weekday_of_days?(said, rest, which, locale) -> true
      Enum.any?(said, &every?(&1, locale)) -> another_every?(link, rest, which, locale)
      spoken(link) in @links -> linked?(before, locale)
      comma?(link, locale) -> begun?(before, rest, which, locale)
      # Japanese has nothing between what a repeat is of or ends with and its `毎週`.
      trait?(Locales.language(locale), :particles) -> false
      true -> begun?(said, rest, which, locale)
    end
  end

  defp another_every?(link, rest, which, locale) do
    not listed?(which) and
      (spoken(link) in @links or (comma?(link, locale) and other_day?(rest, locale)))
  end

  defp linked?(before, locale) do
    Enum.any?(Enum.take(before, 1), &adverb?(&1, locale)) or
      day_in?(Enum.reverse(before), locale)
  end

  # What is before one in Japanese is as often a part of the repeat, `12月30日まで、毎日`.
  defp comma?(%Token{source: source}, locale) do
    source in @commas and not trait?(Locales.language(locale), :particles)
  end

  # `every Monday, every Tuesday`, `every 1st and every 15th`
  defp listed?(which) do
    match?([{_days, [_, _ | _]}], which)
  end

  # `starting Monday, every 15th` is no Monday the fifteenth.
  defp weekday_of_days?(said, rest, which, locale) do
    Keyword.has_key?(which, :weekdays) and Keyword.has_key?(which, :days) and
      Enum.any?(said, &weekday?(&1, locale)) and
      Enum.any?(rest, &(&1.kind in [:ordinal, :number]))
  end

  # The end of `every Monday and daily` and of `every day and night`.
  defp last_of_two([_, _ | _] = tokens, which, {:repeat, _every, _which, bounds}, locale) do
    [last, link | _before] = Enum.reverse(tokens)
    part? = part?(last, locale) and not Keyword.has_key?(bounds, :part)

    if spoken(link) in @links and not listed?(which) and (part? or adverb?(last, locale)) do
      last.source
    end
  end

  defp last_of_two(_one_word, _which, _repeat, _locale) do
    nil
  end

  # With a comma or with nothing between them, the day has to begin the line, as that of
  # `until June 5, every Monday` does not, and no spacing can follow, as in `Monday, every
  # 2 weeks`.
  defp begun?(before, rest, which, locale) do
    begins?(Enum.reverse(before), locale) and
      (Enum.empty?(which) or other_day?(rest, locale) or day_lost?(hd(before), which))
  end

  # `le 15, chaque mois`
  defp day_lost?(%Token{kind: kind, value: day}, which) when kind in [:number, :ordinal] do
    day not in Keyword.get(which, :days, [])
  end

  defp day_lost?(_day, _which) do
    false
  end

  # The June of `in June every Friday the 13th`.
  defp lost_month(tokens, {:repeat, _every, which, bounds}) do
    if not Keyword.has_key?(which, :months) and Enum.empty?(bounds) do
      Enum.find_value(tokens, fn
        %Token{kind: :temporal, value: %{month: _month} = fields, source: source}
        when not is_map_key(fields, :holiday) ->
          source

        _another ->
          nil
      end)
    end
  end

  defp day_in?([], _locale) do
    false
  end

  defp day_in?([_token | rest] = tokens, locale) do
    day?(tokens, locale) or day_in?(rest, locale)
  end

  # A line that begins with a day, `the 15th`, `le 15`, `the last Friday`.
  defp begins?([token | rest] = tokens, locale) do
    cond do
      article?(token, locale) and not day?(tokens, locale) ->
        begins?(rest, locale)

      # The `ora` of `ora dorata a Tokyo ogni sabato` is `now` as well.
      Sky.event_length(tokens, locale) > 0 and not phase?(tokens, locale) ->
        false

      hours_or_month?(token) ->
        false

      true ->
        day?(tokens, locale) or
          (Lexicon.ordinal(spoken(token), locale) != :error and begins?(rest, locale))
    end
  end

  defp begins?([], _locale) do
    false
  end

  defp hours_or_month?(%Token{kind: :temporal, value: value}) when is_map(value) do
    not (is_map_key(value, :day) or is_map_key(value, :day_of_week))
  end

  defp hours_or_month?(_token) do
    false
  end

  defp day?([%Token{kind: kind} = token | rest] = tokens, locale) do
    kind in [:temporal, :ordinal] or weekday?(token, locale) or numbered?(tokens, locale) or
      Lexicon.weekday?(spoken(token), locale) or workdays?(tokens, locale) or
      not is_nil(Lexicon.weekend(Enum.map(tokens, &spoken/1), locale)) or
      (Lexicon.ordinal(spoken(token), locale) != :error and
         match?([%Token{kind: :unit, value: "day"} | _], rest)) or
      phase?(tokens, locale)
  end

  # `sunset in Rome every Monday` is what each Monday has.
  defp phase?(tokens, locale) do
    named = Enum.take(tokens, Sky.event_length(tokens, locale))

    match?([_ | _], named) and Phases.named?(Enum.map(named, &spoken/1), locale)
  end

  # `le 15`, `den 15.`
  defp numbered?([%Token{} = the, %Token{kind: :number, value: day} | _rest], locale) do
    is_integer(day) and day in 1..31 and article?(the, locale)
  end

  # `15日`
  defp numbered?([%Token{kind: :number}, %Token{said: :day} | _rest], _locale) do
    true
  end

  defp numbered?(_tokens, _locale) do
    false
  end

  # `every 2 weeks`, `every other week`, `every year` and `every June` say how often.
  defp other_day?([%Token{kind: :unit, value: value} | _rest], _locale) do
    value == "day"
  end

  defp other_day?([%Token{kind: :number}, %Token{kind: :unit} | _rest], _locale) do
    false
  end

  defp other_day?([%Token{kind: :temporal, value: %{month: _month} = fields} | _rest], _locale) do
    is_map_key(fields, :day)
  end

  defp other_day?([often, %Token{kind: :unit} | _rest], locale) do
    Lexicon.interval(spoken(often), locale) == :error
  end

  defp other_day?(_tokens, _locale) do
    true
  end

  defp article?(token, locale) do
    spoken(token) in @the or spoken(token) in Lexicon.date_articles(locale)
  end

  defp every?(token, locale) do
    token.said in @every_period or Lexicon.every?(spoken(token), locale)
  end

  defp adverb?(token, locale) do
    is_map_key(Language.get(:habits_adverbs, Locales.language(locale), %{}), spoken(token))
  end

  defp part?(%Token{source: source}, locale) do
    :day_parts_parts
    |> Language.fetch!(Locales.language(locale))
    |> Enum.any?(fn {_part, _hours, words} -> source in words end)
  end

  # `werktags`, `jours de semaine`
  defp workdays?(tokens, locale) do
    words = Enum.map(tokens, &spoken/1)

    :habits_workdays
    |> Language.get(Locales.language(locale), [])
    |> Enum.any?(&List.starts_with?(words, &1))
  end

  defp weekday?(%Token{kind: :temporal, value: %{day_of_week: _weekday} = fields}, _locale) do
    not is_map_key(fields, :day)
  end

  defp weekday?(%Token{kind: kind, source: source}, locale) do
    kind == :word and match?({:ok, _weekday}, Weekdays.resolve(source, locale))
  end

  defp spoken(%Token{source: source}) do
    String.downcase(source)
  end
end
