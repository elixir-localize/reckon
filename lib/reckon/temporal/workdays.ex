defmodule Reckon.Temporal.Workdays do
  @moduledoc """
  Working-day arithmetic, using the working week of the reader's own territory.

  ## The localization point, made temporally

  Soulver defines a workday as Monday to Friday. That is true in most of the
  world and wrong in a great deal of it: Saudi Arabia works Sunday to Thursday,
  Iran Saturday to Wednesday. CLDR knows every territory's working week, Tempo
  reads it, and the territory comes from the sheet's own locale — so
  `is Friday a workday` answers *yes* for a reader in `en-US` and *no* for one
  in `ar-SA`, with nothing configured.

  This is the clearest single case of the two halves of the product being the
  same thing: a temporal feature that is only correct because it is localized.

  ## Phrases

      December 24, 2026 + 2 workdays        the date, skipping weekends
      workdays from April 12 to June 15     how many there are between
      3 workdays ago                        counted from today
      workdays until June 15                how many from today
      is Friday a workday                   yes or no
      day of the week on January 24, 1984   the weekday's name

  ## What is not here yet

  Public holidays. Tempo reads them from an `.ics` feed and its holidays guide
  routes officeholidays.com through the same import used for calendars, but
  that is a network dependency and a cache, and it belongs with the `.ics` work
  rather than smuggled in here. Until then a workday is a non-weekend day.

  """

  alias Almanac.Units
  alias Reckon.{Language, Lexicon, Locales, Said, Temporal, Token}
  alias Reckon.Temporal.Recurrence.{DayParts, Habits}
  alias Reckon.Temporal.{Relative, Within}
  alias Reckon.Tokenizer.PartsOfDay
  alias Reckon.Tree.Build
  alias Tempo.IntervalEndpointsError

  # The most days counted, which is some hundreds of years. Tempo steps through
  # them one at a time, so a line asking for more would hold up the sheet.
  @most_days 100_000

  @doc """
  Recognises a workday phrase.

  ### Arguments

  * `tokens` are the tokens for one line.

  * `options` is a keyword list of options.

  ### Options

  * `:locale` is the locale whose territory supplies the working week.
    It is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, tree}` when the line asks a workday question.

  * `:error` otherwise.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("20 workdays after June 1, 2026", locale: english)
      iex> Reckon.Temporal.Workdays.match(tokens, locale: english)
      {:ok, {:workdays, 20, {:date, 2026, 6, 1}}}

  """
  @spec match([Token.t()], keyword()) :: {:ok, Reckon.Tree.t()} | {:error, term()} | :error
  def match(tokens, options) when is_list(tokens) do
    tokens = PartsOfDay.whole_days(tokens)
    locale = Keyword.fetch!(options, :locale)
    words = Enum.map(tokens, &String.downcase(&1.source))
    dates = Enum.filter(tokens, &(&1.kind == :temporal))

    if day_of_week?(words, dates, tokens, locale) do
      {:ok, {:weekday_of, Build.moment(hd(dates).value)}}
    else
      counted(words, dates, tokens, options)
    end
  end

  @doc false
  # Whether a working day is named by its place in a period: `last working day of June`.
  @spec placed?([Token.t()], Locales.tag()) :: boolean()
  def placed?(tokens, locale) do
    words = Enum.map(tokens, &String.downcase(&1.source))

    mentions_workdays?(words, locale) and positioned?(words, locale)
  end

  defp day_of_week?(words, dates, tokens, locale) do
    Lexicon.day_of_week?(words, locale) and match?([_ | _], dates) and not counts?(tokens)
  end

  defp counted(words, dates, tokens, options) do
    locale = Keyword.fetch!(options, :locale)

    cond do
      not mentions_workdays?(words, locale) or Habits.workdays?(tokens, locale) ->
        :error

      # `every workday until June` names a series of days; this module answers
      # questions about one day somebody named. Both read the same words, and
      # this one was asked first, so it took the line and answered
      # `:not_a_day` — June being a month — where the reader had asked how
      # often, not whether.
      #
      # The marker is the whole difference: `workday until June` is still
      # this module's, oddly phrased as it is, because nothing in it says how
      # often.
      Enum.any?(words, &Lexicon.every?(&1, locale)) ->
        :error

      # `last working day of June` is a day at a position in June, and
      # `first working day after June 1` is one counted from it.
      positioned?(words, locale) and
          (of_a_period?(tokens) or not directed?(without_part(tokens, locale), locale)) ->
        :error

      # `30 minutes working from June 1` counts no days.
      other_unit?(tokens) ->
        :error

      true ->
        with :error <- within_period(tokens, locale, options) do
          build(words, tokens, dates, locale)
        end
    end
  end

  # `day of the week 100 days from now` is asked of another day than the one said.
  defp counts?(tokens) do
    Enum.any?(tokens, &(&1.kind in [:number, :money])) or week_of_a_day?(tokens)
  end

  # `the week of March 8` is a week, where `what day of the week is March 8` asks
  # for a weekday.
  defp week_of_a_day?(tokens) do
    tokens
    |> Enum.chunk_every(3, 1, :discard)
    |> Enum.any?(fn [week, link, day] ->
      week.kind == :unit and week.value == "week" and link.value == :of and
        day.kind == :temporal
    end)
  end

  # `workdays in June`, `how many business days are left this month`, `workdays
  # until June`, `6月の営業日`: the line is the working days and the days they are
  # counted over.
  defp within_period(tokens, locale, options) do
    today = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)

    {days, rest} =
      tokens
      |> Within.asked(locale)
      |> Enum.reject(&(&1.source in ["?", "？"]))
      |> plain_days(locale)
      |> Enum.split_with(&day?/1)

    if length(days) == 1 do
      counted_within(Within.days(rest, locale, today))
    else
      :error
    end
  end

  defp counted_within({:ok, %{said: {from, to}}}) do
    {:ok, {:workdays_between, Build.moment(from), Build.moment(to)}}
  end

  # A line that names no such days asks something else about a working day.
  defp counted_within(not_counted) do
    not_counted
  end

  # A position stands straight before the word for a working day, or before the
  # `の` of `最初の営業日`. The day itself is between the two in `premier jour ouvrable`.
  defp positioned?(words, locale) do
    words =
      Enum.reject(words, fn word ->
        Said.role(word, Locales.language(locale)) == :of or
          Units.resolve(word, locale) == {:ok, "day"}
      end)

    words
    |> Enum.zip(Enum.drop(words, 1))
    |> Enum.any?(fn {position, day} ->
      Lexicon.weekday?(day, locale) and
        match?({:ok, _position}, Lexicon.ordinal(position, locale))
    end)
  end

  # `last working day of the month until December 24`, `last working day of June until then`
  defp of_a_period?(tokens) do
    Enum.any?(tokens, &(&1.kind == :unit and &1.value in ["month", "quarter", "year"])) or
      tokens
      |> Enum.zip(Enum.drop(tokens, 1))
      |> Enum.any?(fn {link, month} ->
        (link.value == :of or link.said in [:of, :in]) and month?(month.value)
      end)
  end

  defp month?(%{month: _month} = fields) do
    not is_map_key(fields, :day)
  end

  defp month?(_value) do
    false
  end

  # The `in` of `last working day of June in the evening` counts no days.
  defp without_part(tokens, locale) do
    tokens
    |> DayParts.mark(locale)
    |> Enum.filter(&is_nil(DayParts.part(&1)))
    |> Enum.map(&String.downcase(&1.source))
  end

  defp directed?(words, locale) do
    Enum.any?(words, &(Lexicon.role(&1, locale) in [{:ok, :before}, {:ok, :after}]))
  end

  # `3 workdays ago`, `dans 3 jours ouvrables`, `3営業日後`: the line that `3
  # days ago` is, with working days for its days.
  defp build(_words, tokens, [], locale) do
    with {:ok, {direction, today, {:quantity, count, _day}}} <-
           tokens
           |> plain_days(locale)
           |> Relative.match(locale: locale),
         {:ok, count} <- whole(count, direction) do
      {:ok, {:workdays, count, today}}
    end
  end

  # `workdays from April 12 to June 15` — how many there are between.
  defp build(_words, _tokens, [from, to | _more], _locale) do
    {:ok, {:workdays_between, Build.moment(from.value), Build.moment(to.value)}}
  end

  defp build(words, tokens, [date], locale) do
    count = find_count(tokens) || counted_position(words, locale)

    cond do
      # `December 24 + 2 workdays` — the date that many working days on.
      is_integer(count) ->
        {:ok, {:workdays, signed(count, tokens, words, locale), Build.moment(date.value)}}

      # `workdays until June 15` — how many there are from today.
      runs_up_to?(tokens, locale) ->
        {:ok, {:workdays_between, {:relative, :day, 0}, Build.moment(date.value)}}

      true ->
        beside(tokens, Build.moment(date.value), locale)
    end
  end

  # `working days before Christmas` is how many are left, and `working day before
  # Christmas` is the last of them. `is Friday a workday` is yes or no.
  defp beside(tokens, date, locale) do
    {_opening, rest} = Enum.split_while(plain_days(tokens, locale), &(not day?(&1)))
    several? = Enum.any?(tokens, &several?(&1, locale))

    case {rest, several?} do
      {[_days, %Token{value: :before} | _], true} ->
        {:ok, {:workdays_between, {:relative, :day, 0}, date}}

      {[_days, %Token{value: :after} | _], true} ->
        {:error, :not_a_day}

      {[_day, %Token{value: :before} | _], false} ->
        {:ok, {:workdays, -1, date}}

      {[_day, %Token{value: :after} | _], false} ->
        {:ok, {:workdays, 1, date}}

      _a_question ->
        question(tokens, date)
    end
  end

  # `クリスマス前の営業日` is one of them or all.
  defp question(tokens, date) do
    if Enum.any?(tokens, &(&1.value in [:before, :after])) do
      {:error, :not_a_day}
    else
      {:ok, {:workday?, date}}
    end
  end

  defp several?(%Token{source: source}, locale) do
    Lexicon.plural_unit?(String.downcase(source), locale) or
      Language.word?(:unknown_targets_working_days, String.downcase(source), locale)
  end

  # `working days` and `jours ouvrables` are two words each, and one in others.
  defp plain_days([%Token{} = first, %Token{} = second | rest], locale) do
    cond do
      day?(first) and working?(second, locale) -> [first | plain_days(rest, locale)]
      working?(first, locale) and day?(second) -> [second | plain_days(rest, locale)]
      true -> plain_day(first, locale) ++ plain_days([second | rest], locale)
    end
  end

  defp plain_days(tokens, locale) do
    Enum.flat_map(tokens, &plain_day(&1, locale))
  end

  defp plain_day(token, locale) do
    if working?(token, locale) do
      [%{token | kind: :unit, value: "day"}]
    else
      [token]
    end
  end

  defp day?(%Token{kind: kind, value: value}) do
    kind == :unit and value == "day"
  end

  defp working?(%Token{source: source}, locale) do
    source
    |> String.downcase()
    |> Lexicon.weekday?(locale)
  end

  defp whole(count, :add) when is_integer(count) do
    {:ok, count}
  end

  defp whole(count, :sub) when is_integer(count) do
    {:ok, -count}
  end

  defp whole(_count, _direction) do
    :error
  end

  # The first working day after a date is one on from it, and the last one
  # before it is one back.
  defp counted_position(words, locale) do
    if positioned?(words, locale) do
      words
      |> Enum.find_value(&position(&1, locale))
      |> abs()
    end
  end

  defp position(word, locale) do
    case Lexicon.ordinal(word, locale) do
      {:ok, position} -> position
      :error -> nil
    end
  end

  # The line opens with the working days and a word for `until` stands straight
  # before the date.
  defp runs_up_to?(tokens, locale) do
    %{words: phrases} = Lexicon.bounds(locale)
    until = for {phrase, kind} when kind in [:until, :through] <- phrases, do: phrase
    {before, date} = Enum.split_while(tokens, &(&1.kind != :temporal))
    {opening, rest} = Enum.split_while(plain_days(before, locale), &(not day?(&1)))

    (Enum.empty?(opening) and Enum.map(Enum.drop(rest, 1), &word/1) in until) or
      asked_after?(date)
  end

  # `金曜日まで何営業日`, `金曜日までの営業日数`
  defp asked_after?([_date, %Token{said: :until}, %Token{said: asked} | _rest]) do
    asked in [:what, :of]
  end

  defp asked_after?(_tokens) do
    false
  end

  defp word(%Token{source: source}) do
    source
    |> String.downcase()
    |> String.replace("’", "'")
  end

  # `2 workdays before` counts backwards, and so does `2 Werktage vor` — the
  # direction words are already roles in the lexicon, so this asks it rather
  # than keeping a second English-only list.
  defp signed(count, tokens, words, locale) do
    if Enum.any?(tokens, &(&1.value == :minus)) or
         Enum.any?(words, &(Lexicon.role(&1, locale) == {:ok, :before})) do
      -count
    else
      count
    end
  end

  defp mentions_workdays?(words, locale) do
    Enum.any?(words, &Lexicon.weekday?(&1, locale))
  end

  defp other_unit?([%Token{kind: :number}, %Token{kind: :unit, value: unit} | rest]) do
    unit != "day" or other_unit?(rest)
  end

  defp other_unit?([%Token{kind: :duration} | _rest]) do
    true
  end

  defp other_unit?([_token | rest]) do
    other_unit?(rest)
  end

  defp other_unit?([]) do
    false
  end

  defp find_count(tokens) do
    Enum.find_value(tokens, fn token ->
      if token.kind in [:number, :ordinal] and is_integer(token.value) do
        token.value
      end
    end)
  end

  @doc """
  Evaluates a matched workday phrase.

  ### Arguments

  * `kind` is the question: `:shift`, `:between` or `:workday?`.

  * `slots` are the dates, count and territory.

  * `options` is a keyword list of options.

  ### Options

  * `:reference_date` is the day a date without a year is read against.
    Defaults to `Date.utc_today/0`.

  ### Returns

  * `{:ok, value}` — a `Tempo` date, an integer count, or a boolean.

  * `{:error, :too_many_days}` when more than 100,000 days would be counted.

  * `{:error, reason}` when the dates cannot be resolved.

  ### Example

      iex> slots = %{date: %{year: 2026, month: 6, day: 1}, count: 20, territory: :US}
      iex> {:ok, date} = Reckon.Temporal.Workdays.evaluate(:shift, slots)
      iex> Tempo.to_date(date)
      {:ok, ~D[2026-06-29]}

  """
  @spec evaluate(atom(), map(), keyword()) :: {:ok, term()} | {:error, term()}
  def evaluate(kind, slots, options \\ [])

  def evaluate(:shift, %{count: count}, _options) when abs(count) > @most_days do
    {:error, :too_many_days}
  end

  def evaluate(:shift, slots, options) do
    with {:ok, date} <- resolve(slots.date, options) do
      Tempo.add_workdays(date, slots.count, slots.territory)
    end
  end

  def evaluate(:between, slots, options) do
    with {:ok, from} <- resolve(slots.from, options),
         {:ok, to} <- resolve_end(slots.to, from, options),
         {:ok, interval} <- interval(from, to),
         :ok <- countable(from, to) do
      Tempo.count_workdays(interval, slots.territory)
    end
  end

  def evaluate(:workday?, slots, options) do
    with {:ok, date} <- resolve(slots.date, options) do
      {:ok, Tempo.workday?(date, slots.territory)}
    end
  end

  defp countable(from, to) do
    with {:ok, from} <- Tempo.to_date(from),
         {:ok, to} <- Tempo.to_date(to) do
      if Date.diff(to, from) > @most_days do
        {:error, :too_many_days}
      else
        :ok
      end
    end
  end

  # Tempo's own error names both endpoints as `~o` sigils, which the reader
  # neither wrote nor can read. Only the reason is theirs to act on, so that
  # is what travels on as the line's error.
  defp interval(from, to) do
    retag(Tempo.Interval.new(from: from, to: to))
  end

  defp retag({:error, %IntervalEndpointsError{reason: reason}}) do
    {:error, {:interval, reason}}
  end

  defp retag(result) do
    result
  end

  defp resolve(fields, options) do
    with {:ok, resolved} <-
           fields
           |> Temporal.without_zone()
           |> Temporal.resolve(Keyword.take(options, [:reference_date, :reference_datetime])) do
      day(resolved)
    end
  end

  # The far end of a span belongs to the span: `workdays from April 12 to June
  # 15` is one question, and completing each end against today independently
  # put them in different years and left the span inverted.
  defp resolve_end(fields, from, options) do
    with {:ok, start} <- Tempo.to_date(from),
         {:ok, resolved} <-
           Temporal.resolve_end(
             Temporal.without_zone(fields),
             start,
             Keyword.take(options, [:reference_date, :reference_datetime])
           ) do
      day(resolved)
    end
  end

  # Every question in this module is about a *day*, and the resolver will
  # happily return something coarser: `is August 2026 a workday` resolves to a
  # month, and Tempo raises `ArgumentError` rather than returning an error
  # when asked whether a month is a weekend. That is a crash on the render
  # path from a line somebody could plausibly type, so the coarser value is
  # turned back into a refusal here.
  #
  # Checked by asking Tempo to produce a date rather than by inspecting the
  # resolved shape, so this keeps agreeing with Tempo about what a day is.
  defp day(resolved) do
    case Tempo.to_date(resolved) do
      {:ok, _date} -> {:ok, resolved}
      {:error, _reason} -> {:error, :not_a_day}
    end
  end
end
