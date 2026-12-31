defmodule Reckon.Temporal.Countdown do
  @moduledoc false

  # How far it is to a day or from one, in the unit asked for: `days until June
  # 1`, `how many weeks to Friday`, `days since June 1`, `days from June 1 to
  # June 5`, `hours until 6 PM`.
  #
  # The unit has no number before it. `3 days before June 1` is a date, and so
  # is `day before June 1`, which has another word.
  #
  # A month and a year have no fixed length, so what is left over is in days:
  # `months until June 1` is 5 months and 5 days.
  #
  # `June 1 to June 5 in hours` asks the same of two days that are given first.

  import Reckon.Language, only: [trait?: 2]

  alias Localize.{Duration, Unit}
  alias Reckon.{Language, Lexicon, Locales, Sky, Temporal, Token}
  alias Reckon.Sky.{GoldenHour, Phases}
  alias Reckon.Temporal.{Moment, Remaining, Week, Window, Within}
  alias Reckon.Tree.Build

  @nights Language.words(:countdown_nights)

  @seconds %{"week" => 604_800, "day" => 86_400, "hour" => 3600, "minute" => 60, "second" => 1}
  @calendar_units ["month", "year"]
  @there_are Language.words(:countdown_there_are)
  @marks ["?", "？" | Language.words(:countdown_marks)]

  # `日数` is the number of days.
  @numbers_of Language.entries(:countdown_numbers_of)

  @clock_events [:sunrise, :sunset, :moonrise, :moonset, :solar_noon | GoldenHour.events()]

  @phases Phases.events()

  @whole_days ["year", "month", "week", "day", :length]

  @type slots :: %{
          unit: String.t() | :length,
          from: map() | tuple() | nil,
          to: map() | tuple() | nil,
          either?: boolean()
        }

  @doc false
  @spec match([Token.t()], keyword()) ::
          {:ok, Reckon.Tree.t()} | {:error, :not_a_day} | :error
  def match(tokens, options) do
    with {:ok, %{unit: unit, from: from, to: to, either?: either?}} <- asked_of(tokens, options) do
      {:ok, Build.counted(unit, from && Build.moment(from), to && Build.moment(to), either?)}
    end
  end

  @doc false
  # The unit and the two ends as their tokens have them, for one that has something else in
  # the place of a day.
  @spec asked_of([Token.t()], keyword()) :: {:ok, slots()} | {:error, :not_a_day} | :error
  def asked_of(tokens, options) do
    locale = Keyword.fetch!(options, :locale)

    tokens =
      tokens
      |> Enum.reject(&(&1.source in @marks))
      |> Enum.map(&in_days/1)

    with :error <- how_long(tokens, locale) do
      asked_in_unit(tokens, locale)
    end
  end

  # There are as many nights between two days as days from one to the other.
  defp in_days(%Token{kind: :unit, value: "night"} = night) do
    %{night | value: "day"}
  end

  # English has `nights` as a word, so that `hotel * 3 nights` counts them.
  defp in_days(%Token{kind: :word, source: source} = nights) do
    if String.downcase(source) in @nights do
      %{nights | kind: :unit, value: "day"}
    else
      nights
    end
  end

  defp in_days(token) do
    token
  end

  # `how long until 5pm`, `how old is someone born June 1, 1980`.
  #
  # `how long until sunset tomorrow` is not until tomorrow: `Sky` reads it, and asks again
  # with a day in the place of the sunset.
  defp how_long(tokens, locale) do
    if Sky.named?(tokens, locale) do
      :error
    else
      how_long_to_day(tokens, locale)
    end
  end

  defp how_long_to_day(tokens, locale) do
    words = Enum.map(tokens, &String.downcase(&1.source))
    moments = Enum.flat_map(tokens, &moment/1)

    case {how_long_side(words, locale), moments} do
      {:since, [%Token{value: from}]} when not is_map_key(from, :day) ->
        if age?(words, locale) do
          {:error, :not_a_day}
        else
          slots(:length, from, nil)
        end

      {:until, [%Token{value: to}]} ->
        slots(:length, nil, to)

      {:since, [%Token{value: from}]} ->
        slots(:length, from, nil)

      _no_question ->
        :error
    end
  end

  # Whoever was born in 1980 is one of two ages.
  defp age?(words, locale) do
    line = Enum.join(words, " ")

    Enum.any?(Lexicon.ages(locale), &String.contains?(" " <> line <> " ", " " <> &1 <> " "))
  end

  # `how long until 2028`
  defp moment(%Token{kind: :number, value: year} = token) when year in 1000..2999 do
    [%{token | kind: :temporal, value: %{calendar: Calendar.ISO, year: year}}]
  end

  defp moment(%Token{kind: kind} = token) when kind == :temporal do
    [token]
  end

  defp moment(_token) do
    []
  end

  defp how_long_side(words, locale) do
    line = Enum.join(words, " ") <> " "

    if age?(words, locale) do
      :since
    else
      side_of(line, locale)
    end
  end

  defp side_of(line, locale) do
    Enum.find([:until, :since], fn side ->
      Enum.any?(Lexicon.how_long(side, locale), &asks?(line, &1, locale))
    end)
  end

  # A question is what a line begins with, and what it ends with in Japanese.
  defp asks?(line, question, locale) do
    if trait?(Locales.language(locale), :particles) do
      String.ends_with?(line, " " <> question <> " ")
    else
      String.starts_with?(line, question <> " ")
    end
  end

  defp asked_in_unit(tokens, locale) do
    tokens
    |> Within.asked(locale)
    |> without_left(locale)
    |> asked(Locales.language(locale), locale)
  end

  # `6月1日まであと何日`, `6月1日から何日`, `6月1日から6月5日までの日数`.
  # `days left until June 5`, `days are there until June 5`, `wie viele Tage noch
  # bis Juni`
  defp without_left([%Token{kind: :unit} = unit | rest], locale) do
    left = Enum.drop_while(rest, &(String.downcase(&1.source) in @there_are))

    case left do
      [%Token{source: source} | rest] ->
        if Remaining.left?(String.downcase(source), locale) do
          [unit | rest]
        else
          [unit | left]
        end

      [] ->
        [unit | rest]
    end
  end

  defp without_left(tokens, _locale) do
    tokens
  end

  defp asked(
         [%Token{kind: :temporal, value: from}, %Token{said: :from} | rest],
         language,
         _locale
       )
       when trait?(language, :particles) do
    case rest do
      [%Token{kind: :temporal, value: to}, %Token{said: :until} | question] ->
        counted(question, from, to)

      question ->
        counted(question, from, nil)
    end
  end

  defp asked(
         [%Token{kind: :temporal, value: to}, %Token{said: :until} | question],
         language,
         _locale
       )
       when trait?(language, :particles) do
    counted(question, nil, to)
  end

  # `days before June 1` is how many there are, and `day before June 1` is one.
  defp asked(
         [%Token{kind: :unit, value: unit} = word, %Token{value: :before} = before | rest] =
           tokens,
         _language,
         locale
       )
       when is_map_key(@seconds, unit) or unit in @calendar_units do
    if Lexicon.plural_unit?(String.downcase(word.source), locale) and
         String.downcase(before.source) in Lexicon.counting(:before, locale) do
      rest = Enum.reject(rest, &(&1.value == :of))

      ends(:until, without_articles(:until, rest, locale), unit, locale) || :error
    else
      asked_between(tokens, locale)
    end
  end

  defp asked(tokens, _language, locale) do
    asked_between(tokens, locale)
  end

  defp counted([%Token{said: :left} | question], from, to) do
    counted(question, from, to)
  end

  defp counted([%Token{said: :what}, %Token{kind: :unit, value: unit}], from, to)
       when is_map_key(@seconds, unit) or unit in @calendar_units do
    slots(unit, from, to)
  end

  defp counted([%Token{said: :what}, %Token{said: :year}], from, to) do
    slots("year", from, to)
  end

  defp counted([%Token{value: :of_reversed}, %Token{source: source}], from, to)
       when is_map_key(@numbers_of, source) do
    slots(Map.fetch!(@numbers_of, source), from, to)
  end

  defp counted(_question, _from, _to) do
    :error
  end

  defp asked_between(
         [
           %Token{kind: :temporal, value: from},
           %Token{value: joiner},
           %Token{kind: :temporal, value: to},
           %Token{value: :to},
           %Token{kind: :unit, value: unit}
         ],
         _locale
       )
       when joiner in [:to, :minus] and (is_map_key(@seconds, unit) or unit in @calendar_units) do
    if dated?(from) do
      {:ok, %{unit: unit, from: from, to: to, either?: joiner == :minus}}
    else
      :error
    end
  end

  defp asked_between([%Token{kind: :unit, value: unit}, %Token{} = word | rest], locale)
       when is_map_key(@seconds, unit) or unit in @calendar_units do
    word = String.downcase(word.source)

    Enum.find_value([:between, :until, :since], :error, fn kind ->
      if word in Lexicon.counting(kind, locale) do
        ends(kind, without_articles(kind, rest, locale), unit, locale)
      end
    end)
  end

  defp asked_between(_tokens, _locale) do
    :error
  end

  # `days until 2028`
  defp ends(side, [%Token{kind: :number, value: year}], unit, _locale)
       when side in [:until, :since] and year in 1000..2999 do
    year = %{calendar: Calendar.ISO, year: year}

    if side == :until do
      slots(unit, nil, year)
    else
      slots(unit, year, nil)
    end
  end

  defp ends(:until, [%Token{kind: :temporal, value: to}], unit, _locale) do
    slots(unit, nil, to)
  end

  defp ends(:since, [%Token{kind: :temporal, value: from}], unit, _locale) do
    slots(unit, from, nil)
  end

  defp ends(
         :between,
         [%Token{kind: :temporal} = from, joiner, %Token{kind: :temporal} = to],
         unit,
         locale
       ) do
    if String.downcase(joiner.source) in Lexicon.counting(:joining, locale) do
      slots(unit, from.value, to.value)
    end
  end

  defp ends(_kind, _tokens, _unit, _locale) do
    nil
  end

  defp slots(unit, from, to) do
    {:ok, %{unit: unit, from: from, to: to, either?: false}}
  end

  # `días hasta el viernes`. The `al` of `dal 1 al 5` joins the two, and that of
  # `mancano al 5` is an article.
  defp without_articles(kind, tokens, locale) do
    articles = Lexicon.counting(:article, locale)

    articles =
      if kind == :between do
        articles -- Lexicon.counting(:joining, locale)
      else
        articles
      end

    Enum.reject(tokens, &(String.downcase(&1.source) in articles))
  end

  @doc false
  @spec evaluate(:between | :within, map(), keyword()) ::
          {:ok, Unit.t() | Duration.t()} | {:error, term()}
  # `days in June`, which has its last day as well.
  def evaluate(:within, %{unit: unit, first: %Date{} = first, last: %Date{} = last}, _options) do
    count(midnight(first), midnight(Date.add(last, 1)), unit)
  end

  # A weekday that comes round has no first day.
  def evaluate(:within, _no_period, _options) do
    {:error, :not_a_day}
  end

  def evaluate(:between, %{unit: unit, from: nil, to: {:sky, event, asked}}, options) do
    with {:ok, at} <- Sky.nearest(:next, event, asked, options) do
      to_sky(now(options), at, event, unit)
    end
  end

  def evaluate(:between, %{unit: unit, from: {:sky, event, asked}, to: nil}, options) do
    with {:ok, at} <- Sky.nearest(:last, event, asked, options) do
      to_sky(at, now(options), event, unit)
    end
  end

  def evaluate(:between, %{from: {:sky, first, asked}, to: {:sky, event, said}} = slots, options) do
    %{unit: unit, either?: either?} = slots

    with {:ok, from} <- in_the_sky(first, asked, options),
         {:ok, to} <- in_the_sky(event, said, after_the_first(slots, from, options)) do
      if either? and DateTime.after?(from, to) do
        to_sky(to, from, event, unit)
      else
        to_sky(from, to, event, unit)
      end
    end
  end

  def evaluate(:between, %{unit: unit} = slots, options) do
    with {:ok, slots} <- without_parts(slots),
         {:ok, from} <- start(slots, options),
         {:ok, to} <- finish(slots, from, options),
         {:ok, from} <- naive(from, options),
         {:ok, to} <- naive(to, options),
         {:ok, from, to} <- in_order(from, to, slots.either?) do
      count(from, to, unit)
    end
  end

  # The summer solstice of `days between the spring equinox and the summer solstice` is the
  # first after that equinox.
  defp after_the_first(%{either?: false, to: {:sky, event, %{date: nil}}}, from, options)
       when event in @phases do
    Keyword.put(options, :reference_datetime, DateTime.add(from, 1))
  end

  defp after_the_first(_slots, _from, options) do
    options
  end

  # A phase of the moon is a `Reckon.Temporal.Moment`, and a sunrise a `DateTime`.
  defp in_the_sky(event, asked, options) do
    case Sky.moment(event, asked, options) do
      {:ok, %Moment{at: %DateTime{} = at}} -> {:ok, at}
      {:ok, %DateTime{} = at} -> {:ok, at}
      {:ok, _no_moment} -> {:error, :not_a_clock_time}
      {:error, _reason} = refusal -> refusal
    end
  end

  # To the minute, since the middle of a city is no closer than that.
  defp to_sky(from, to, event, unit) when event in @clock_events do
    minutes = round(DateTime.diff(to, from) / 60)

    if minutes < 0 do
      {:error, {:interval, :order}}
    else
      from = DateTime.to_naive(from)

      count(from, NaiveDateTime.add(from, minutes, :minute), unit)
    end
  end

  # A phase is on a day, on the reader's calendar.
  defp to_sky(from, to, _phase, unit) do
    zone =
      if from.utc_offset == to.utc_offset do
        from.time_zone
      else
        to.time_zone
      end

    with {:ok, from} <- DateTime.shift_zone(from, zone),
         {:ok, to} <- DateTime.shift_zone(to, zone),
         {:ok, from, to} <- in_order(DateTime.to_naive(from), DateTime.to_naive(to), false) do
      whole_days(from, to, unit)
    end
  end

  defp whole_days(from, to, unit) when unit in @whole_days do
    count(midnight(NaiveDateTime.to_date(from)), midnight(NaiveDateTime.to_date(to)), unit)
  end

  defp whole_days(from, to, unit) do
    count(from, to, unit)
  end

  defp now(options) do
    Keyword.get_lazy(options, :reference_datetime, &DateTime.utc_now/0)
  end

  # `days until Monday morning` is to the Monday. The hours until it are not known,
  # since a morning begins at none.
  defp without_parts(%{unit: unit, from: from, to: to} = slots) do
    parts = Enum.filter([from, to], &match?({:day_part, _day, _part}, &1))
    whole? = unit in @whole_days and (unit != :length or not (is_nil(from) or is_nil(to)))

    if Enum.empty?(parts) or whole? do
      {:ok, %{slots | from: whole_day(from), to: whole_day(to)}}
    else
      {:error, :not_a_clock_time}
    end
  end

  defp whole_day({:day_part, day, _part}) do
    day
  end

  defp whole_day(moment) do
    moment
  end

  defp in_order(from, to, either?) do
    cond do
      not NaiveDateTime.before?(to, from) -> {:ok, from, to}
      either? -> {:ok, to, from}
      true -> {:error, {:interval, :order}}
    end
  end

  defp count(from, to, :length) do
    if midnight?(from) and midnight?(to) do
      Duration.new(NaiveDateTime.to_date(from), NaiveDateTime.to_date(to))
    else
      Duration.new(from, to)
    end
  end

  defp count(from, to, unit) when unit in @calendar_units do
    with {:ok, duration} <-
           Duration.new(NaiveDateTime.to_date(from), NaiveDateTime.to_date(to)) do
      in_calendar_units(duration, unit)
    end
  end

  # From one day to the next is a night.
  defp count(from, to, "night") do
    with {:ok, %Unit{value: days}} <- count(from, to, "day") do
      Unit.new(days, "night")
    end
  end

  defp count(_from, _to, unit) when not is_map_key(@seconds, unit) do
    {:error, {:cannot_convert, "day", unit}}
  end

  defp count(from, to, unit) do
    from
    |> then(&NaiveDateTime.diff(to, &1))
    |> amount(@seconds[unit])
    |> Unit.new(unit)
  end

  defp in_calendar_units(%Duration{year: years, month: months, day: 0}, "month") do
    Unit.new(years * 12 + months, "month")
  end

  defp in_calendar_units(%Duration{year: years, month: months} = duration, "month") do
    {:ok, %{duration | year: 0, month: years * 12 + months}}
  end

  defp in_calendar_units(%Duration{year: years, month: 0, day: 0}, "year") do
    Unit.new(years, "year")
  end

  defp in_calendar_units(duration, "year") do
    {:ok, duration}
  end

  defp start(%{from: {:sky, event, asked}, unit: unit}, options) do
    with {:ok, at} <- in_the_sky(event, asked, options) do
      {:ok, on_a_day(here(at, options), event, unit)}
    end
  end

  defp start(%{from: nil, unit: unit, to: to}, options) do
    if unit in @whole_days and not timed?(to) do
      Temporal.resolve({:deictic, :today}, options)
    else
      Temporal.resolve({:deictic, :now}, options)
    end
  end

  # `days since June 1` is since the one that has been.
  defp start(%{from: %{month: _month, day: _day} = from, to: nil}, options)
       when not is_map_key(from, :year) and not is_map_key(from, :relative) do
    from
    |> Map.put(:relative, :last)
    |> Temporal.resolve(options)
  end

  # `how long since 9am Berlin` is since it was last nine there.
  defp start(%{from: %{hour: _hour, time_zone: _zone} = from, to: nil}, options)
       when not is_map_key(from, :day) and not is_map_key(from, :day_of_week) do
    now = DateTime.to_naive(now(options))

    nearest(from, now, 1..-2//-1, &(not NaiveDateTime.after?(&1, now)), options)
  end

  # `how long since 9am` is since the last time it was nine.
  defp start(%{from: %{hour: _hour} = from, to: nil}, options)
       when not is_map_key(from, :day) and not is_map_key(from, :day_of_week) do
    with {:ok, now} <- Temporal.resolve({:deictic, :now}, options),
         {:ok, now} <- naive(now, options),
         {:ok, start} <- Temporal.resolve(on(from, now), options),
         {:ok, at} <- naive(start, options) do
      if NaiveDateTime.after?(at, now) do
        {:ok, NaiveDateTime.add(at, -1, :day)}
      else
        {:ok, at}
      end
    end
  end

  # `days since June` is since the first of it.
  defp start(%{from: %{month: _month} = from, to: nil} = slots, options)
       when not is_map_key(from, :year) and not is_map_key(from, :relative) do
    start(%{slots | from: Map.put(from, :day, 1)}, options)
  end

  defp start(%{from: %{quarter: quarter} = from, to: nil} = slots, options)
       when not is_map_key(from, :year) do
    month = %{calendar: Calendar.ISO, month: quarter * 3 - 2}

    start(%{slots | from: month}, options)
  end

  defp start(%{from: %{day_of_week: _weekday, relative: :this} = from, to: nil}, options) do
    Temporal.resolve(%{from | relative: :last}, options)
  end

  defp start(%{from: from}, options) do
    Temporal.resolve(first_day(from), options)
  end

  # `days between Christmas and the summer solstice`
  defp finish(%{to: {:sky, event, asked}, unit: unit} = slots, start, options) do
    with {:ok, from} <- naive(start, options),
         {:ok, from} <- there(from, options),
         {:ok, at} <- in_the_sky(event, asked, after_the_first(slots, from, options)) do
      {:ok, on_a_day(here(at, options), event, unit)}
    end
  end

  defp finish(%{to: nil, unit: unit, from: from}, _start, options) do
    if unit in @whole_days and not timed?(from) do
      Temporal.resolve({:deictic, :today}, options)
    else
      Temporal.resolve({:deictic, :now}, options)
    end
  end

  defp finish(%{to: %{hour: _hour, time_zone: _zone} = to, from: nil}, _start, options)
       when not is_map_key(to, :day) and not is_map_key(to, :day_of_week) do
    now = DateTime.to_naive(now(options))

    nearest(to, now, -1..2, &(not NaiveDateTime.before?(&1, now)), options)
  end

  # A time with no day is on the day the count starts, or the next where that has
  # gone.
  defp finish(%{to: %{hour: _hour} = to}, start, options)
       when not is_map_key(to, :day) and not is_map_key(to, :day_of_week) do
    with {:ok, from} <- naive(start, options),
         {:ok, finish} <- Temporal.resolve(on(to, from), options),
         {:ok, at} <- naive(finish, options) do
      if NaiveDateTime.before?(at, from) do
        {:ok, NaiveDateTime.add(at, 1, :day)}
      else
        {:ok, at}
      end
    end
  end

  # `days until June` is to the first of it.
  defp finish(%{to: %{month: _month} = to} = slots, start, options)
       when not is_map_key(to, :day) do
    finish(%{slots | to: Map.put(to, :day, 1)}, start, options)
  end

  # `days until Q2` is to the first day of the next one.
  defp finish(%{to: %{quarter: quarter} = to} = slots, start, options)
       when not is_map_key(to, :year) do
    month = %{calendar: Calendar.ISO, month: quarter * 3 - 2}

    finish(%{slots | to: month}, start, options)
  end

  # In `June 5 - June 1` neither end says which comes first.
  defp finish(%{to: to, either?: true}, _start, options) when not is_map_key(to, :day_of_week) do
    Temporal.resolve(to, options)
  end

  defp finish(%{to: to}, start, options) when is_map(to) do
    case first_day(to) do
      {:period_day, _period, 1} = first ->
        Temporal.resolve(first, options)

      day ->
        with {:ok, from} <- naive(start, options) do
          Temporal.resolve_end(day, NaiveDateTime.to_date(from), options)
        end
    end
  end

  defp finish(%{to: to}, _start, options) do
    Temporal.resolve(first_day(to), options)
  end

  defp there(naive, options) do
    Window.at(NaiveDateTime.to_date(naive), NaiveDateTime.to_time(naive), now(options).time_zone)
  end

  # On the reader's clock, as the day it is counted to or from is.
  defp here(at, options) do
    case DateTime.shift_zone(at, now(options).time_zone) do
      {:ok, here} -> DateTime.to_naive(here)
      {:error, _no_such_zone} -> DateTime.to_naive(at)
    end
  end

  # A sunset is at its time, and a phase of the moon is on a day.
  defp on_a_day(at, event, unit) when event in @phases and unit in @whole_days do
    midnight(NaiveDateTime.to_date(at))
  end

  defp on_a_day(at, _event, _unit) do
    at
  end

  # The first of the days around today on which the time in its place is on the side of
  # now that is asked for.
  defp nearest(time, now, days, side?, options) do
    days
    |> Enum.map(&there(time, NaiveDateTime.add(now, &1, :day), options))
    |> Enum.find({:error, :not_a_day}, &(match?({:ok, _at}, &1) and side?.(elem(&1, 1))))
  end

  defp there(time, day, options) do
    with {:ok, there} <- Temporal.resolve(on(time, day), options) do
      naive(there, options)
    end
  end

  # What is counted to a period or from one is to its first day or from it.
  defp first_day({:deictic, {_period, _offset} = period}) do
    {:period_day, period, 1}
  end

  defp first_day(%{} = fields) do
    smaller = Map.drop(fields, [:calendar, :year, :quarter, :half, :month, :relative])

    if Enum.empty?(smaller) and not is_map_key(fields, :relative) do
      {:period_day, fields, 1}
    else
      fields
    end
  end

  defp first_day(value) do
    value
  end

  defp on(time, day) do
    Map.merge(time, %{year: day.year, month: day.month, day: day.day})
  end

  # `9am to 5pm in minutes` is between two times of one day.
  defp dated?(fields) when is_map(fields) do
    is_map_key(fields, :day) or is_map_key(fields, :day_of_week)
  end

  defp dated?({:deictic, moment}) do
    is_atom(moment)
  end

  defp dated?(value) do
    match?({:at, _day, _time}, value)
  end

  defp timed?({:at, _day, _time}) do
    true
  end

  defp timed?({:deictic, :now}) do
    true
  end

  defp timed?(fields) do
    is_map(fields) and is_map_key(fields, :hour)
  end

  # A week is counted to from its first day.
  defp naive(%Week{first: first}, _options) do
    NaiveDateTime.new(first, ~T[00:00:00])
  end

  defp naive(%NaiveDateTime{} = at, _options) do
    {:ok, at}
  end

  defp naive(%Moment{at: at}, options) do
    naive(at, options)
  end

  # On the reader's clock, as now is.
  defp naive(%DateTime{} = at, options) do
    with {:ok, here} <- DateTime.shift_zone(at, now(options).time_zone) do
      {:ok, DateTime.to_naive(here)}
    end
  end

  defp naive(%Tempo{} = value, _options) do
    if is_nil(Tempo.hour(value)) do
      start_of(Tempo.to_date(value))
    else
      day(Tempo.to_naive_datetime(value))
    end
  end

  defp naive(_value, _options) do
    {:error, :not_a_day}
  end

  defp midnight(%Date{} = date) do
    %NaiveDateTime{
      year: date.year,
      month: date.month,
      day: date.day,
      hour: 0,
      minute: 0,
      second: 0
    }
  end

  defp start_of({:ok, %Date{} = date}) do
    {:ok, midnight(date)}
  end

  defp start_of(_coarser) do
    {:error, :not_a_day}
  end

  defp midnight?(at) do
    at.hour == 0 and at.minute == 0 and at.second == 0
  end

  defp day({:ok, %NaiveDateTime{}} = found) do
    found
  end

  defp day(_coarser) do
    {:error, :not_a_day}
  end

  defp amount(seconds, length) when rem(seconds, length) == 0 do
    div(seconds, length)
  end

  defp amount(seconds, length) do
    seconds / length
  end
end
