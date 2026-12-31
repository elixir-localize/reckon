defmodule Reckon.Temporal.Recurrence.SkyTimes do
  @moduledoc false

  # `every Monday at sunset in Tokyo`, `golden hour every weekend`, `every sunset`: a repeat
  # whose time is another one each day. The event and its place are taken out of the line, and
  # what is left is read as any other repeat is. The time of each day is worked out when the
  # days are known.
  #
  # An hour before it, and a repeat from it or until it, are not read here, and the line that
  # has one is refused.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.{Cities, Weekdays}
  alias Reckon.{Language, Lexicon, Locales, Sky, Token}
  alias Reckon.Sky.{GoldenHour, Place}
  alias Reckon.Temporal.Recurrence.Habits
  alias Reckon.Tokenizer.BareDays

  @golden GoldenHour.events()
  @events [:sunrise, :sunset, :moonrise, :moonset, :solar_noon | @golden]

  # The operators and keywords that may be beside the event once its own words are gone.
  @joining [:to, :on, :comma, :of_reversed]

  @type time :: {:sky, atom(), nil, Sky.place()}

  @doc false
  # The line without the event and its place, and what they say of when in the day a repeat
  # comes.
  @spec split([Token.t()], Keyword.t()) ::
          {:ok, [Token.t()], keyword()} | {:error, term()} | :error
  def split(tokens, options) do
    locale = Keyword.fetch!(options, :locale)

    case Lexicon.sky_events(sources(tokens), locale) do
      [{event, _form}] when event in @events ->
        if Sky.time_of?(tokens, locale) do
          of_event(event, tokens, options)
        else
          :error
        end

      _another ->
        :error
    end
  end

  defp of_event(event, tokens, options) do
    locale = Keyword.fetch!(options, :locale)
    index = Enum.find_index(0..length(tokens), &(length_at(tokens, &1, locale) > 0))
    {before, rest} = Enum.split(tokens, index)
    {said, rest} = Enum.split(rest, Sky.event_length(rest, locale))
    before = without_at(before, locale)

    rest =
      Enum.reverse(without_at(Enum.reverse(rest), locale, trait?(language(locale), :particles)))

    place = place({before, said, rest}, event, options)

    if BareDays.repeats?(tokens, locale) or of_mondays?(place, locale) do
      repeated(place, event, options)
    else
      :error
    end
  end

  # `sunset on Mondays`, which says so by the days alone.
  defp of_mondays?({:ok, before, rest, _place}, locale) do
    (before ++ rest)
    |> Habits.arrange(locale)
    |> BareDays.repeats?(locale)
  end

  defp of_mondays?(_no_place, _locale) do
    false
  end

  defp repeated(place, event, options) do
    locale = Keyword.fetch!(options, :locale)

    with {:ok, before, rest, place} <- place,
         {:ok, days} <- days(before, rest, locale),
         {:ok, place, there} <- somewhere(place, event, options) do
      {:ok, days, stated(event, place) ++ there}
    end
  end

  defp length_at(tokens, index, locale) do
    tokens
    |> Enum.drop(index)
    |> Sky.event_length(locale)
  end

  # The `at` of `at sunset`, and the `au` of `au coucher du soleil`.
  defp without_at(tokens, locale) do
    without_at(tokens, locale, true)
  end

  defp without_at(tokens, _locale, false) do
    tokens
  end

  defp without_at(tokens, locale, true) do
    tokens
    |> Enum.reverse()
    |> Enum.drop_while(&at?(&1, locale))
    |> Enum.reverse()
  end

  defp at?(%Token{source: source}, locale) do
    Language.word?(:sky_times_at, String.downcase(source), locale)
  end

  defp stated(event, place) when event in @golden do
    [during: [{:sky, event, nil, place}]]
  end

  defp stated(event, place) do
    [at: [{:sky, event, nil, place}]]
  end

  # ── The place ──

  # It is after the event or before it, or after the days: `sunset every Monday in Tokyo`.
  defp place({before, said, rest}, event, options) do
    locale = Keyword.fetch!(options, :locale)
    asked = Keyword.delete(options, :zone)

    read = &named(&1, said, event, asked)

    case {found(rest, read, locale), found(before, read, locale)} do
      {{start, count, place}, _before} -> {:ok, before, without(rest, start, count), place}
      {_rest, {start, count, place}} -> {:ok, without(before, start, count), rest, place}
      {after_it, before_it} -> unknown(after_it ++ before_it) || {:ok, before, rest, nil}
    end
  end

  # The first place, or what was said of each name that is none.
  defp found(tokens, read, locale) do
    tokens
    |> Enum.with_index()
    |> Enum.filter(fn {token, _start} -> begins_place?(token, locale) end)
    |> Enum.reduce_while([], fn {_token, start}, refused ->
      case whole_name(Enum.drop(tokens, start), read, locale) do
        {:ok, count, place} -> {:halt, {start, count, place}}
        others -> {:cont, refused ++ others}
      end
    end)
  end

  # The fewest words that are a place, and more of them where those say which one it is: the
  # `London` of `in London, Canada` is another without them.
  defp whole_name(tokens, read, locale) do
    answers =
      for count <- 1..(name_length(tl(tokens), locale) + 1), run = Enum.take(tokens, count) do
        {count, List.last(Enum.drop(run, -1)), read.(run)}
      end

    answers
    |> Enum.reduce(nil, &longer/2)
    |> or_refused(answers)
  end

  defp longer({count, _before, {:ok, place}}, nil) do
    {:ok, count, place}
  end

  defp longer({count, before, {:ok, another}}, {:ok, shorter, place}) do
    if another != place or match?(%Token{source: ","}, before) do
      {:ok, count, another}
    else
      {:ok, shorter, place}
    end
  end

  defp longer(_no_place, found) do
    found
  end

  defp or_refused(nil, answers) do
    Enum.map(answers, &elem(&1, 2))
  end

  defp or_refused(found, _answers) do
    found
  end

  defp unknown(answers) do
    Enum.find_value(answers, fn answer ->
      if match?({:error, {kind, _name}} when kind == :unknown_place, answer) or
           match?({:error, {:several_places, _name, _example}}, answer) do
        answer
      end
    end)
  end

  defp without(tokens, start, count) do
    {before, rest} = Enum.split(tokens, start)

    before ++ Enum.drop(rest, count)
  end

  # A place is from an `in` or a zone to what ends a name. In Japanese it is any word, since
  # what says that it is a place comes after it.
  defp begins_place?(%Token{kind: kind, value: value} = token, locale) do
    kind == :zone or value == :to or
      (kind == :word and is_nil(token.said) and trait?(language(locale), :particles) and
         in_a_name?(token, locale))
  end

  defp name_length(tokens, locale) do
    tokens
    |> Enum.take_while(&in_a_name?(&1, locale))
    |> length()
  end

  defp in_a_name?(%Token{kind: kind, value: value} = token, locale) do
    (kind in [:word, :zone] or value in [:comma, :of_reversed, :of] or token.source == ",") and
      not of_the_days?(token, locale)
  end

  defp of_the_days?(%Token{source: source} = token, locale) do
    word = String.downcase(source)

    every?(token, locale) or Lexicon.weekday?(word, locale) or
      not is_nil(Lexicon.weekend([word], locale)) or
      match?({:ok, _weekday}, Weekdays.resolve(word, locale))
  end

  defp named(run, said, event, options) do
    line =
      if trait?(language(Keyword.fetch!(options, :locale)), :particles) do
        with_of(run) ++ said
      else
        said ++ run
      end

    case Sky.match(line, options) do
      {:ok, {:sky, ^event, nil, place}} when not is_nil(place) -> {:ok, place}
      {:error, _reason} = refused -> refused
      _no_place -> :error
    end
  end

  # `東京で` is as `東京の` beside the event.
  defp with_of(run) do
    if match?(%Token{value: :of_reversed}, List.last(run)) do
      run
    else
      run ++ [Token.new(:keyword, :of_reversed, "")]
    end
  end

  # The days and the clock are those of a place that is said, and else the reader's own.
  defp somewhere(nil, event, options) do
    home = Keyword.get(options, :zone)

    if is_binary(home) and match?({:ok, _point}, Cities.coordinates(home)) do
      {:ok, home, []}
    else
      {:error, {:no_location, event}}
    end
  end

  defp somewhere(place, _event, _options) do
    {:ok, place, [zone: Place.zone(place)]}
  end

  # ── What is left ──

  # `every Monday until sunset` and `1 hour before sunset` are not at sunset.
  defp days(before, rest, locale) do
    # What says that a repeat is until the event is before it, and after it in Japanese.
    {beside, other} =
      if trait?(language(locale), :particles) do
        {List.first(rest), List.last(before)}
      else
        {List.last(before), List.first(rest)}
      end

    cond do
      joined?(beside, locale) or added?(other) ->
        {:error, :not_a_day}

      # The `every` of `every sunset`. Those of `毎週末` and of `毎日` have their days in them.
      not trait?(language(locale), :particles) and every?(List.last(before), locale) ->
        {:ok, before ++ [Token.new(:unit, "day", "day") | rest]}

      true ->
        {:ok, before ++ rest}
    end
  end

  defp added?(token) do
    match?(%Token{value: value} when value in [:intersect, :plus, :minus], token)
  end

  defp joined?(nil, _locale) do
    false
  end

  defp joined?(%Token{kind: kind, value: value}, _locale) when kind in [:keyword, :operator] do
    value not in @joining
  end

  defp joined?(%Token{source: source}, locale) do
    word = String.downcase(source)

    Enum.any?(Lexicon.bounds(locale).words, fn {phrase, _kind} -> phrase == [word] end) or
      Language.word?(:times_of_day_one_end, word, locale) or
      Enum.any?(sides(locale), &(word in &1))
  end

  defp sides(locale) do
    for table <- [:times_of_day_sides, :times_of_day_sides_after],
        {_side, words} <- Language.fetch!(table, language(locale)),
        do: words
  end

  defp every?(nil, _locale) do
    false
  end

  defp every?(%Token{source: source}, locale) do
    Lexicon.every?(String.downcase(source), locale)
  end

  defp language(locale) do
    Locales.language(locale)
  end

  defp sources(tokens) do
    Enum.map(tokens, &String.downcase(&1.source))
  end
end
