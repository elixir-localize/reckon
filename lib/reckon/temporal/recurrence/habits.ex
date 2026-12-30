defmodule Reckon.Temporal.Recurrence.Habits do
  @moduledoc false

  # A weekday in the plural is every one of them: `on Mondays in June`,
  # `montags um 9 Uhr`, `les week-ends`, `los lunes`. The line is given the word
  # for `every` that the rest of the matcher looks for.
  #
  # `Mondays are busy` is prose, so nothing may be in the line but the days, a
  # time, and what bounds them.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.Weekdays
  alias Reckon.{Language, Lexicon, Locales, Said, Token}
  alias Reckon.Temporal.Recurrence.{DayParts, Lasting, LeftOut}

  # Before the number of an hour: `daily at 8`.

  # `the next 3 Mondays`, and `the last 3 Mondays`.

  @days Language.words(:habits_days)

  # What says more of the days than what is done on them.
  @told [:habits_over, :habits_coming, :habits_at, :habits_on]

  @links Language.words(:link_and) ++ ~w(,)
  @month_links Language.words(:link_and_or) ++ ~w(,)

  @between Language.words(:link_between)

  # Beside the words that bound a repeat.

  @doc false
  # `monthly on the 15th` is a repeat, and `monthly rent due on the 1st` is a day.
  @spec adverb_on_a_day?([Token.t()], Locales.tag()) :: boolean()
  def adverb_on_a_day?(tokens, locale) do
    language = Locales.language(locale)
    adverbs = Language.get(:habits_adverbs, language, %{})
    on = Language.get(:habits_on_day, language, "on")

    tokens
    |> Enum.map(&String.downcase(&1.source))
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.any?(fn [adverb, next] -> is_map_key(adverbs, adverb) and next == on end)
  end

  @doc false
  @spec arrange([Token.t()], Locales.tag()) :: [Token.t()]
  def arrange(tokens, locale) do
    language = Locales.language(locale)

    if Language.has?(:habits_every, language) do
      context = %{language: language, locale: locale}

      after_remark(tokens, in_order(tokens, context), context)
    else
      workdays_by_particles(tokens, language)
    end
  end

  defp in_order(tokens, context) do
    tokens
    |> day_of_month(context)
    |> daily(context)
    |> upcoming(context)
    |> workdays(context)
    |> adverb(context)
    |> arranged(context)
  end

  # `gym Mondays at 9am`, where a time says that it is no prose.
  defp after_remark([%Token{kind: :word, said: nil} = remark | rest] = tokens, tokens, context) do
    if remark?(remark, context) and Enum.any?(rest, &is_map_key(fields(&1), :hour)) do
      case after_remark(rest, in_order(rest, context), context) do
        ^rest -> tokens
        arranged -> [remark | arranged]
      end
    else
      tokens
    end
  end

  defp after_remark(_tokens, arranged, _context) do
    arranged
  end

  defp remark?(token, context) do
    spoken = spoken(token)

    spoken =~ ~r/^\p{L}{2}/u and Lexicon.role(spoken, context.locale) == :error and
      not Enum.any?(@told, &Language.word?(&1, spoken, context.locale))
  end

  # `el día 1 de cada mes`
  defp day_of_month([%Token{} = the, %Token{value: "day"} = day, number | rest] = tokens, context)
       when number.kind == :number do
    {word, before} = Language.get(:habits_day_before_number, context.language, {nil, []})

    if spoken(day) == word and spoken(the) in before do
      [the, number | rest]
    else
      tokens
    end
  end

  defp day_of_month(tokens, _context) do
    tokens
  end

  # `a diario`
  defp daily([%Token{} = a, %Token{} = daily | rest] = tokens, context) do
    every_day = Language.get(:habits_daily, context.language, %{said: nil})

    if [spoken(a), spoken(daily)] == every_day.said and bounds?(rest, context) do
      [word(every_day.every), Token.new(:unit, "day", every_day.day) | rest]
    else
      tokens
    end
  end

  defp daily(tokens, _context) do
    tokens
  end

  # `平日8時`
  defp workdays_by_particles(
         [%Token{said: :workday} = days, %Token{value: %{hour: _hour}} = time | rest],
         language
       )
       when trait?(language, :particles) do
    [Said.token(:every, language), days, time | rest]
  end

  # `平日の朝`
  defp workdays_by_particles(
         [%Token{said: :workday} = days, %Token{} = part | rest] = tokens,
         language
       )
       when trait?(language, :particles) do
    if is_nil(DayParts.part(part)) do
      tokens
    else
      [Said.token(:every, language), days, part | rest]
    end
  end

  defp workdays_by_particles(tokens, _language) do
    tokens
  end

  @doc false
  # Whether a line is the days of work as a repeat. `weekdays until June` counts
  # them, and is not.
  @spec workdays?([Token.t()], Locales.tag()) :: boolean()
  def workdays?(tokens, locale) do
    language = Locales.language(locale)

    if Language.has?(:habits_every, language) do
      context = %{language: language, locale: locale}

      workdays(tokens, context) != tokens
    else
      workdays_by_particles(tokens, language) != tokens
    end
  end

  # `weekdays at 8`, `werktags um 8 Uhr`
  defp workdays(tokens, context) do
    phrase =
      :habits_workdays
      |> Language.fetch!(context.language)
      |> Enum.find(&begins?(tokens, &1))

    rest = Enum.drop(tokens, length(phrase || []))

    if not is_nil(phrase) and repeated?(phrase, rest, context) and bounds?(rest, context) do
      [
        Language.fetch!(:habits_every, context.language)
        | Language.fetch!(:habits_every_workday, context.language)
      ]
      |> Enum.map(&day_word/1)
      |> Enum.concat(rest)
    else
      tokens
    end
  end

  defp begins?(tokens, phrase) do
    said =
      tokens
      |> Enum.take(length(phrase))
      |> Enum.map(&spoken/1)

    said == phrase
  end

  defp repeated?(phrase, rest, context) do
    phrase not in Language.get(:habits_counted_workdays, context.language, []) or
      Enum.empty?(rest) or excepted?(rest, context) or
      Enum.any?(rest, &is_map_key(fields(&1), :hour)) or
      without_hour(rest, context.locale) != :error
  end

  # `weekdays except December 25`
  defp excepted?(rest, context) do
    match?({_rest, [_ | _]}, LeftOut.split(rest, context.locale))
  end

  defp fields(%Token{value: %{} = fields}) do
    fields
  end

  defp fields(_token) do
    %{}
  end

  defp day_word(word) when word in @days do
    Token.new(:unit, "day", word)
  end

  defp day_word(word) do
    word(word)
  end

  # `the next 3 Mondays` and `les 3 prochains lundis` are Mondays that come round
  # three times.
  defp upcoming(tokens, context) do
    case several(tokens, :habits_coming, context) do
      {:ok, weekday, count, rest} ->
        every = word(Language.fetch!(:habits_every, context.language))

        [every, weekday, count, word(Language.fetch!(:habits_times, context.language)) | rest]

      _no_weekday ->
        tokens
    end
  end

  @doc false
  # `the last 3 Mondays`, which are over, and `the next 3 weekends`, which are
  # two days each, are no repeat.
  @spec no_repeat?([Token.t()], Locales.tag()) :: boolean()
  def no_repeat?(tokens, locale) do
    language = Locales.language(locale)
    context = %{language: language, locale: locale}

    Language.has?(:habits_every, language) and
      (several(tokens, :habits_over, context) != :error or
         several(tokens, :habits_coming, context) == :weekends)
  end

  defp several(tokens, table, context) do
    words = Language.fetch!(table, context.language)

    case Enum.drop_while(tokens, &Language.word?(:habits_articles, spoken(&1), context.locale)) do
      [%Token{} = one, %Token{} = other, %Token{} = day | rest] ->
        cond do
          spoken(one) in words -> of_weekday(count(other, context), plural(day, context), rest)
          spoken(other) in words -> of_weekday(count(one, context), plural(day, context), rest)
          true -> :error
        end

      _too_short ->
        :error
    end
  end

  defp of_weekday({:ok, count}, {:ok, [weekday]}, rest) do
    {:ok, weekday, Token.new(:number, count, Integer.to_string(count)), rest}
  end

  defp of_weekday({:ok, _count}, {:ok, [_, _ | _]}, _rest) do
    :weekends
  end

  defp of_weekday(_count, _weekday, _rest) do
    :error
  end

  defp count(%Token{kind: :number, value: value}, _context) do
    if is_integer(value) and value > 0 do
      {:ok, value}
    else
      :error
    end
  end

  defp count(token, context) do
    Lexicon.interval(spoken(token), context.locale)
  end

  defp adverb([%Token{} = first | rest] = tokens, context) do
    how_often = Map.get(Language.get(:habits_adverbs, context.language, %{}), spoken(first))

    if not is_nil(how_often) and match?([_ | _], rest) and dated?(rest, context) do
      {count, unit} = how_often

      [
        %{first | kind: :word, value: Language.fetch!(:habits_every, context.language)}
        |> Map.put(:source, Language.fetch!(:habits_every, context.language)),
        Token.new(:number, count, Integer.to_string(count)),
        Token.new(:unit, unit, unit) | rest
      ]
    else
      tokens
    end
  end

  defp adverb([], _context) do
    []
  end

  defp dated?(rest, context) do
    bounds?(
      Enum.reject(
        rest,
        &(&1.kind == :ordinal or Language.word?(:habits_on, spoken(&1), context.locale))
      ),
      context
    ) or
      Enum.any?(rest, &(&1.kind == :ordinal)) or numbered_day?(rest, context)
  end

  # `monatlich am 15.`
  defp numbered_day?([%Token{} = on, %Token{kind: :number, value: day} | _rest], context) do
    is_integer(day) and day in 1..31 and
      spoken(on) == Language.get(:habits_on_day, context.language)
  end

  defp numbered_day?(_rest, _context) do
    false
  end

  defp arranged(tokens, context) do
    {opening, rest} = opening(tokens, context)
    {days, rest} = days(rest, [], context)

    if match?([_ | _], days) and (opening or not trait?(context.language, :opened_plurals)) and
         bounds?(rest, context) do
      [word(Language.fetch!(:habits_every, context.language)) | days] ++ rest
    else
      tokens
    end
  end

  defp opening([%Token{} = first | rest] = tokens, context) do
    if spoken(first) in opening_words(context) do
      {true, rest}
    else
      {false, tokens}
    end
  end

  defp opening([], _context) do
    {false, []}
  end

  defp days([%Token{} = link, %Token{} = day | rest] = tokens, [_ | _] = found, context) do
    next = plural(day, context)

    if spoken(link) in @links and next != :error do
      {:ok, words} = next
      days(rest, found ++ [link | words], context)
    else
      opened_again(tokens, found, context)
    end
  end

  defp days([%Token{} = day | rest] = tokens, [], context) do
    case plural(day, context) do
      {:ok, words} -> days(rest, words, context)
      :error -> {[], tokens}
    end
  end

  defp days(tokens, found, _context) do
    {found, tokens}
  end

  # `los lunes y los jueves`
  defp opened_again([%Token{} = link, %Token{} = the, %Token{} = day | rest], found, context) do
    opened? = spoken(link) in @links and spoken(the) in opening_words(context)

    if opened? and plural(day, context) != :error do
      days([link, day | rest], found, context)
    else
      {found, [link, the, day | rest]}
    end
  end

  defp opened_again(tokens, found, _context) do
    {found, tokens}
  end

  defp opening_words(context) do
    Language.fetch!(:habits_opening, context.language)
  end

  defp plural(%Token{} = token, context) do
    spoken = spoken(token)

    if spoken in Language.fetch!(:habits_weekends, context.language) do
      {:ok, Enum.map(Language.fetch!(:habits_weekend_days, context.language), &word/1)}
    else
      one_day(token, spoken, context)
    end
  end

  # `los lunes` is a weekday of its own already.
  defp one_day(%Token{kind: :temporal, value: %{day_of_week: _day}}, spoken, context) do
    invariable = Language.get(:habits_invariable, context.language)

    if not is_nil(invariable) and Regex.match?(invariable, spoken) do
      {:ok, [word(spoken)]}
    else
      :error
    end
  end

  defp one_day(%Token{kind: :word}, spoken, context) do
    singular = String.replace(spoken, Language.fetch!(:habits_plural, context.language), "")

    if singular != spoken and match?({:ok, _day}, Weekdays.resolve(singular, context.locale)) do
      {:ok, [word(singular)]}
    else
      :error
    end
  end

  defp one_day(_token, _spoken, _context) do
    :error
  end

  # `Mondays for 3 weeks` has a length and no day, and `at 8` is an hour.
  defp bounds?(rest, context) do
    {rest, _except} = LeftOut.split(rest, context.locale)

    rest =
      rest
      |> Enum.filter(&is_nil(DayParts.part(&1)))
      |> Lasting.counts_apart(context.locale)
      |> uncounted(context)
      |> months_in_one()
      |> hours_in_one(context)

    case without_hour(rest, context.locale) do
      {:ok, rest} -> bounding?(rest, context) or bounds_alone?(rest, context)
      :error -> bounds_alone?(rest, context)
    end
  end

  # `Mondays 2 times`
  defp uncounted([%Token{kind: :number} = count, %Token{} = times | rest], context) do
    if Lasting.counting?(times.source, context.locale) do
      uncounted(rest, context)
    else
      [count | uncounted([times | rest], context)]
    end
  end

  defp uncounted([token | rest], context) do
    [token | uncounted(rest, context)]
  end

  defp uncounted([], _context) do
    []
  end

  # `Mondays in June and July`
  defp months_in_one([%Token{} = month, %Token{} = link, %Token{} = next | rest]) do
    if month?(month) and month?(next) and spoken(link) in @month_links do
      months_in_one([next | rest])
    else
      [month | months_in_one([link, next | rest])]
    end
  end

  defp months_in_one(tokens) do
    tokens
  end

  # `Mondays at 9am and 5pm`, `montags um 9 Uhr und um 17 Uhr`
  defp hours_in_one([%Token{value: %{hour: _hour}} = hour, %Token{} = link | rest], context) do
    next = Enum.drop_while(rest, &Language.word?(:habits_at, spoken(&1), context.locale))

    if spoken(link) in @links and match?([%Token{value: %{hour: _next}} | _], next) do
      hours_in_one(next, context)
    else
      [hour, link | hours_in_one(rest, context)]
    end
  end

  defp hours_in_one([token | rest], context) do
    [token | hours_in_one(rest, context)]
  end

  defp hours_in_one([], _context) do
    []
  end

  defp month?(%Token{kind: :temporal, value: %{month: _month} = fields}) do
    not is_map_key(fields, :day)
  end

  defp month?(_token) do
    false
  end

  defp without_hour([%Token{} = at, %Token{kind: :number, value: hour} | rest], locale) do
    if Language.word?(:habits_at, spoken(at), locale) and is_integer(hour) and hour in 0..23 and
         not match?([%Token{kind: kind} | _] when kind in [:unit, :operator], rest) do
      {:ok, rest}
    else
      with {:ok, rest} <- without_hour([Token.new(:number, hour, "") | rest], locale) do
        {:ok, [at | rest]}
      end
    end
  end

  defp without_hour([token | rest], locale) do
    with {:ok, rest} <- without_hour(rest, locale) do
      {:ok, [token | rest]}
    end
  end

  defp without_hour([], _locale) do
    :error
  end

  defp bounds_alone?(rest, context) do
    case Lasting.split(rest, context.locale) do
      {:ok, rest, [_ | _]} -> bounding?(Enum.reject(rest, &(&1.source == "")), context)
      _no_length -> bounding?(rest, context) and dated_or_alone?(rest)
    end
  end

  defp dated_or_alone?(rest) do
    Enum.empty?(rest) or Enum.any?(rest, &(&1.kind == :temporal))
  end

  defp bounding?(rest, context) do
    bounding =
      for {phrase, _kind} <- Lexicon.bounds(context.locale).words, word <- phrase, do: word

    # `Mondays between June 1 and June 20`
    bounding =
      if Enum.any?(rest, &(spoken(&1) in @between)) do
        @links ++ Lexicon.date_articles(context.locale) ++ bounding
      else
        bounding
      end

    bounding = Language.get(:habits_around, context.language, []) ++ bounding

    Enum.all?(rest, &(&1.kind == :temporal or spoken(&1) in bounding))
  end

  defp spoken(%Token{source: source}) do
    String.downcase(source)
  end

  defp word(source) do
    Token.new(:word, source, source)
  end
end
