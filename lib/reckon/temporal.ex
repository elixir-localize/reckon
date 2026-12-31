defmodule Reckon.Temporal do
  @moduledoc """
  Turns the field maps produced by `Reckon.Temporal.Scanner` into `Tempo`
  values, and renders them back out in the sheet's locale.

  ## Why Tempo rather than `Date`

  A notepad has to hold `10 June` (a day with no year), `7:45am` (a time with
  no date), `Q2 2026` (a span of three months) and `2026-06-15T14:30` in the
  same column, and then do arithmetic across them. `Tempo` is one type at any
  resolution, which is exactly that shape; assembling the same behaviour from
  `Date`, `Time`, `NaiveDateTime` and a home-made "which fields are set" flag
  is the thing Tempo exists to avoid.

  ## The missing year

  `10 June` has no year, and the reasonable reading depends on when you are
  reading it. Soulver's rule — and this module's — is *nearest*: in December,
  `January 12` means next January rather than the one ten months gone; in
  early December, `November 1` means five weeks ago rather than eleven months
  hence.

  The reference date is an option so this is testable rather than dependent on
  the day the suite happens to run.

  """

  alias Reckon.Sky
  alias Reckon.Temporal.{Holidays, Moment, Uncertain, Week, Window, Zones}
  alias Reckon.Temporal.Recurrence.DayParts

  @type fields :: map()

  # Field names `Calendrical` produces that map straight onto Tempo
  # components, in coarse-to-fine order. A quarter sits between the year and
  # the month and never arrives beside either of them: `Q4 2026` is the only
  # form the scanner claims, and a bare `Q4` it does not claim at all.
  @components [:year, :quarter, :month, :day, :hour, :minute, :second]

  # The CLDR skeleton each period is rendered with, for a value written to a
  # period rather than to a day. Every locale writes these its own way —
  # `December 2026`, `Dezember 2026`, `2026年12月`; `Q4 2026`, `T4 2026`,
  # `2026/Q4` — so the skeleton goes to Localize and the words come from CLDR.
  #
  # A week is absent on purpose, since it is no `Tempo`. See
  # `Reckon.Temporal.Week`.
  # What a date is moved by, and how many of it are in the unit.
  @calendar_components %{
    "second" => {:second, 1},
    "minute" => {:minute, 1},
    "hour" => {:hour, 1},
    "day" => {:day, 1},
    "week" => {:week, 1},
    "fortnight" => {:week, 2},
    "month" => {:month, 1},
    "quarter" => {:month, 3},
    "year" => {:year, 1},
    "decade" => {:year, 10},
    "century" => {:year, 100}
  }

  # From 1896 to 1904 was the longest.
  @years_to_a_leap_day 8
  @clock_seconds %{"hour" => 3600, "minute" => 60}
  @day_seconds 24 * 60 * 60

  @period_formats %{year: :y, quarter: :yQQQ, month: :yMMMM}

  @middle_of_month 15

  # The weeks of ISO 8601: they begin on a Monday, and the first has four days.
  @iso_weeks {1, 4}

  @doc """
  Resolves a partial field map into a `Tempo` value.

  ### Arguments

  * `fields` is the map from `Calendrical.parse/2` with `as: :map`, a
    `{:deictic, moment}` tuple naming a day or a period relative to today, or
    a `{:at, day, time}` tuple giving one of those a time of day, or
    a `{:period_day, {period, offset}, day}` tuple naming a day at a position
    inside such a period.

  * `options` is a keyword list of options.

  ### Options

  * `:reference_date` is the date from which "nearest" is measured when the
    year is missing, and the day `today` names. Defaults to
    `Date.utc_today/0`.

  * `:reference_datetime` is the moment `now` names, on the reader's own clock.
    Defaults to `DateTime.utc_now/0`.

  ### Returns

  * `{:ok, tempo}` on success.

  * `{:error, reason}` when the fields describe something not yet supported —
    a week, for instance, whose first day is the reader's locale's to choose
    and not the calendar's — or a day the period it names cannot hold.

  ### Examples

      iex> {:ok, tempo} =
      ...>   Reckon.Temporal.resolve(%{year: 2026, month: 6, day: 15})
      iex> Tempo.to_date(tempo)
      {:ok, ~D[2026-06-15]}

      iex> {:ok, tempo} =
      ...>   Reckon.Temporal.resolve(%{hour: 7, minute: 45})
      iex> Tempo.hour(tempo)
      7

      iex> {:ok, tempo} =
      ...>   Reckon.Temporal.resolve(
      ...>     {:period_day, {:month, 0}, -1},
      ...>     reference_date: ~D[2026-02-14]
      ...>   )
      iex> Tempo.to_date(tempo)
      {:ok, ~D[2026-02-28]}

  """
  @spec resolve(
          fields()
          | {:deictic, Reckon.Lexicon.deictic()}
          | {:period_day, period :: tuple() | fields(),
             integer()
             | {:weekday, 1..7}
             | {:weekday, position :: integer(), 1..7}
             | {:workday, position :: integer(), {first_day :: 1..7, days :: pos_integer()}}}
          | {:week, offset :: integer(), first_day :: 1..7}
          | {:week_of, period :: tuple() | fields(), position :: integer(), {1..7, 1..7} | :iso}
          | {:week_with, day :: fields(), first_day :: 1..7}
          | {:weekend, offset :: integer(), {first_day :: 1..7, days :: pos_integer()}}
          | {:weekend_of, period :: tuple() | fields(), position :: integer(),
             {first_day :: 1..7, days :: pos_integer()}}
          | {:at, day :: tuple(), time :: fields()},
          keyword()
        ) :: {:ok, Tempo.t() | DateTime.t() | Moment.t() | Week.t()} | {:error, term()}
  def resolve(fields, options \\ [])

  # `tomorrow at 6 PM`: the day has to be found before the time can be put on
  # it, and what is left then is a date and time like any other.
  #
  # One in the morning of `Friday night at 1` is hour 25 of the Friday.
  def resolve({:at, day, %{hour: hour} = time}, options) when hour >= 24 do
    with {:ok, tempo} <- resolve(day, options),
         {:ok, date} <- Tempo.to_date(tempo) do
      next = Date.add(date, 1)

      time
      |> Map.merge(%{hour: hour - 24, year: next.year, month: next.month, day: next.day})
      |> resolve(options)
    end
  end

  def resolve({:at, day, time}, options) when is_map(time) do
    with {:ok, tempo} <- resolve(day, options),
         {:ok, date} <- Tempo.to_date(tempo) do
      time
      |> Map.merge(%{year: date.year, month: date.month, day: date.day})
      |> resolve(options)
    end
  end

  # `Monday morning` is the Monday, which keeps the part with it.
  def resolve({:day_part, day, part}, options) do
    with {:ok, tempo} <- resolve(day, options) do
      in_part(tempo, part)
    end
  end

  # `last day of the month`, `first of this year`, `letzter Tag des Quartals`:
  # a day at a position inside a period rather than a period on its own. The
  # position is counted from the period's first day forwards and from its last
  # day backwards, so `last` is the last day whatever the period's length, and
  # `21st day of the year` is the twenty-first of January.
  #
  # The position is bounded by the vocabulary that spells it rather than by
  # the period: nothing reads `100th` as a day anywhere, `100th of June`
  # included, so `100th day of the year` is refused here as it is there.
  def resolve({:period_day, {period, offset}, day}, options) when is_integer(day) do
    reference = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)

    with {:ok, range} <- period_range(period, offset, reference),
         {:ok, date} <- day_at(range, day) do
      from_date(date)
    end
  end

  # `Monday next week`, wherever in the reader's week a Monday is.
  def resolve({:period_day, {{:week, first_day}, _offset} = period, {:weekday, day}}, options) do
    resolve({:period_day, period, Integer.mod(day - first_day, 7) + 1}, options)
  end

  # `last day of Q2 2027`, `end of week 23`
  # `last Friday of the year`
  def resolve({:period_day, period, {:weekday, position, weekday}}, options) do
    with {:ok, range} <- period_days(period, options),
         {:ok, day} <- weekday_at(range, position, weekday) do
      Tempo.from_elixir(day)
    end
  end

  # `last working day of the year`, whose weekend is that of the reader.
  def resolve({:period_day, period, {:workday, position, weekend}}, options) do
    with {:ok, range} <- period_days(period, options),
         {:ok, day} <- workday_at(range, position, weekend) do
      Tempo.from_elixir(day)
    end
  end

  def resolve({:period_day, period, day}, options) when is_integer(day) do
    with {:ok, range} <- period_days(period, options),
         {:ok, date} <- day_at(range, day) do
      from_date(date)
    end
  end

  # `early June`, which is answered with June where it is all that is asked.
  def resolve({:stretch, _part, _period}, _options) do
    {:error, :not_a_day}
  end

  # `this month`, `next year`, `le trimestre dernier`: a period named relative
  # to today, which resolves to a value written to that period rather than to
  # a day. The offset is in periods, so a month shifts by one month and a
  # quarter by three.
  def resolve({:deictic, {period, offset}}, options) when is_integer(offset) do
    reference = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)

    period_from(period, offset, reference)
  end

  # `this week`, with the day its locale begins one on.
  def resolve({:week, offset, first_day}, options) do
    reference = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)

    {:ok, Week.new(reference, offset, first_day)}
  end

  # `week 10` with no year, which is the nearest one of that number.
  def resolve({:week_of, :year, position, {first_day, least_days}}, options) do
    reference = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)

    weeks =
      for year <- (reference.year - 1)..(reference.year + 1),
          {:ok, range} <- [bounds(Date.new(year, 1, 1), 12)],
          {:ok, week} <- [Week.within(range, position, first_day, least_days)] do
        week
      end

    case weeks do
      [] -> {:error, {:no_such_week, position}}
      [_ | _] -> {:ok, Enum.min_by(weeks, &abs(Date.diff(&1.first, reference)))}
    end
  end

  # `2027-W10` is numbered by ISO 8601, wherever it is read.
  def resolve({:week_of, period, position, :iso}, options) do
    resolve({:week_of, period, position, @iso_weeks}, options)
  end

  # `the second week of March`, `the last week of next month`.
  def resolve({:week_of, period, position, {first_day, least_days}}, options) do
    with {:ok, range} <- period_days(period, options) do
      Week.within(range, position, first_day, least_days)
    end
  end

  # `the first weekend of June` is the first that begins in it.
  def resolve({:weekend_of, period, position, {first_day, days}}, options) do
    with {:ok, range} <- period_days(period, options),
         {:ok, first} <- weekday_at(range, position, first_day) do
      {:ok, %Week{first: first, days: days}}
    end
  end

  # `this weekend` is the one that today is in, or the next to come.
  def resolve({:weekend, offset, {first_day, days}}, options) do
    reference = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)
    into = Integer.mod(Date.day_of_week(reference) - first_day, 7)

    first =
      if into < days do
        Date.add(reference, -into)
      else
        Date.add(reference, 7 - into)
      end

    {:ok, %Week{first: Date.add(first, 7 * offset), days: days}}
  end

  # `the week of March 8`
  def resolve({:week_with, day, first_day}, options) do
    with {:ok, tempo} <- resolve(day, options),
         {:ok, date} <- Tempo.to_date(tempo) do
      {:ok, Week.new(date, 0, first_day)}
    end
  end

  # `today` and its neighbours are resolved against the reference date rather
  # than being parsed, since there is nothing in them to parse.
  def resolve({:deictic, moment}, options) do
    reference = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)

    case moment do
      :today ->
        from_date(reference)

      :tomorrow ->
        reference
        |> Date.add(1)
        |> from_date()

      :yesterday ->
        reference
        |> Date.add(-1)
        |> from_date()

      # CLDR names these in most locales — `übermorgen`, `après-demain`,
      # 明後日 — and now that the vocabulary is read from it rather than
      # transcribed, they arrive here and mean what they say.
      :day_after_tomorrow ->
        reference
        |> Date.add(2)
        |> from_date()

      :day_before_yesterday ->
        reference
        |> Date.add(-2)
        |> from_date()

      :now ->
        options
        |> Keyword.get_lazy(:reference_datetime, &DateTime.utc_now/0)
        |> from_datetime()
        |> mark_now()
    end
  end

  # `Friday`, `next Friday`. See `Reckon.Tokenizer.NamedDays`.
  # `June 1 to sunset on June 3`
  def resolve({:sky, event, asked}, options) do
    case Sky.evaluate(event, asked, options) do
      {:ok, %module{} = moment} when module in [DateTime, Moment] -> {:ok, moment}
      {:ok, _no_moment} -> {:error, :not_a_day}
      {:error, _reason} = refusal -> refusal
    end
  end

  def resolve(%{day_of_week: weekday, relative: side} = fields, options)
      when not is_map_key(fields, :day) do
    reference = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)
    date = weekday_from(side, weekday, reference)

    fields
    |> Map.drop([:day_of_week, :relative])
    |> Map.merge(%{year: date.year, month: date.month, day: date.day})
    |> resolve(options)
  end

  # `Christmas`, whose day is worked out in the year that is asked for.
  def resolve(%{holiday: holiday} = fields, options) do
    reference = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)
    year = fields[:year] || fields[:relative] || :nearest

    with {:ok, date} <- Holidays.day(holiday, year, reference) do
      fields
      |> on_date(date)
      |> resolve(options)
    end
  end

  # `Friday, June 5, 2026`, which has to be a Friday. One with no year is the
  # nearest that is.
  def resolve(%{day_of_week: weekday, month: _month, day: _day} = fields, options) do
    reference = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)
    date = Map.delete(fields, :day_of_week)

    [date | Enum.map(nearest_years(date, reference), &Map.put(date, :year, &1))]
    |> Enum.map(&supply_year(&1, reference))
    |> Enum.find(&on_weekday?(&1, weekday))
    |> resolve_dated(options)
  end

  # `Friday the 13th`, the next day that is both. Every one of the seven falls on
  # each day of the month within the years looked through.
  def resolve(%{day_of_week: weekday, day: day} = fields, options)
      when day in 1..31 and not is_map_key(fields, :month) and not is_map_key(fields, :year) and
             not is_map_key(fields, :repeats) do
    fields
    |> Map.delete(:day_of_week)
    |> resolve_day(day, &(Date.day_of_week(&1) == weekday), options)
  end

  # `the 15th`, the next one there is, and `last 15th`, the one before today.
  def resolve(%{day: day} = fields, options)
      when day in 1..31 and not is_map_key(fields, :month) and not is_map_key(fields, :year) and
             not is_map_key(fields, :day_of_week) do
    resolve_day(fields, day, fn _any -> true end, options)
  end

  def resolve(fields, options) when is_map(fields) do
    reference = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)

    cond do
      Map.has_key?(fields, :week) ->
        {:error, {:unsupported_temporal, :week}}

      Map.has_key?(fields, :half) ->
        half_year(supply_year(fields, reference))

      # A weekday is a constraint on the day rather than a field of it, and
      # nothing here honours one: `to_components/1` reads the components of a
      # date and a weekday is not among them. Dropping it answered `21st
      # Monday` and `13th Friday` with the bare day — a confident date that
      # may well be a Wednesday — so it is refused instead, which is what a
      # weekday on its own has always done by having no component at all.
      #
      # The forms that do read a weekday never arrive here: `Friday the 13th` is
      # above, and `1st Monday` is a recurrence, matched before a date is built.
      Map.has_key?(fields, :day_of_week) ->
        {:error, {:unsupported_temporal, :day_of_week}}

      true ->
        with {:ok, tempo} <-
               fields
               |> supply_year(reference)
               |> to_components()
               |> build()
               |> marked(fields) do
          apply_parsed_zone(tempo, Map.get(fields, :time_zone), options)
        end
    end
  end

  defp marked(resolved, %{of_now: true}) do
    mark_now(resolved)
  end

  defp marked({:ok, %Tempo{metadata: metadata} = midnight}, %{end_of_day: true}) do
    {:ok, %{midnight | metadata: Map.put(metadata, :end_of_day, true)}}
  end

  defp marked(resolved, _fields) do
    resolved
  end

  defp mark_now({:ok, %Tempo{metadata: metadata} = now}) do
    {:ok, %{now | metadata: Map.put(metadata, :of_now, true)}}
  end

  defp mark_now(refusal) do
    refusal
  end

  # `the evening of June 7 at 9am` is at no time.
  defp in_part(%Tempo{metadata: metadata} = day, part) do
    if is_nil(Tempo.hour(day)) do
      {:ok, %{day | metadata: Map.put(metadata, :part, part)}}
    else
      {:error, :not_a_clock_time}
    end
  end

  defp in_part(_moment, _part) do
    {:error, :not_a_clock_time}
  end

  defp resolve_day(fields, day, right?, options) do
    reference = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)

    date =
      if fields[:relative] == :last do
        last_day(reference, day, right?)
      else
        coming_day(reference, day, right?)
      end

    fields
    |> Map.delete(:relative)
    |> Map.merge(%{year: date.year, month: date.month})
    |> resolve(options)
  end

  defp on_date(fields, date) do
    fields
    |> Map.drop([:holiday, :relative])
    |> Map.merge(%{year: date.year, month: date.month, day: date.day})
  end

  # No two months together are without a 31st, and four years hold every weekday
  # on it.
  defp coming_day(reference, day, right?) do
    Enum.find_value(0..60, fn months ->
      month =
        reference
        |> Date.beginning_of_month()
        |> Date.shift(month: months)

      if day <= Date.days_in_month(month) do
        not_before(%{month | day: day}, reference, right?)
      end
    end)
  end

  # Today is not behind.
  defp last_day(reference, day, right?) do
    Enum.find_value(0..60, fn months ->
      month =
        reference
        |> Date.beginning_of_month()
        |> Date.shift(month: -months)

      date = %{month | day: min(day, Date.days_in_month(month))}

      if date.day == day and Date.before?(date, reference) and right?.(date) do
        date
      end
    end)
  end

  defp not_before(date, reference, right?) do
    if not Date.before?(date, reference) and right?.(date) do
      date
    end
  end

  defp resolve_dated(nil, _options) do
    {:error, {:unsupported_temporal, :day_of_week}}
  end

  defp resolve_dated(fields, options) do
    resolve(fields, options)
  end

  @doc false
  # The fields of a date with the year in which it next comes, today or later. One that
  # has a year or a side is as it was.
  @spec next_year(fields, keyword()) :: fields when fields: term()
  def next_year(%{month: _month, day: _day} = fields, options)
      when not is_map_key(fields, :year) and not is_map_key(fields, :relative) do
    coming(fields, options)
  end

  def next_year(fields, _options) do
    fields
  end

  defp coming(fields, options) do
    today = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)

    today.year..(today.year + @years_to_a_leap_day)
    |> Enum.map(&Map.put(fields, :year, &1))
    |> Enum.find(fields, &(not over?(&1, today, options)))
  end

  defp over?(fields, today, options) do
    date =
      with {:ok, value} <- resolve(fields, options) do
        Tempo.to_date(value)
      end

    case date do
      {:ok, date} -> Date.before?(date, today)
      {:error, _no_date} -> true
    end
  end

  defp nearest_years(%{year: _year}, _reference) do
    []
  end

  defp nearest_years(%{month: month, day: day}, reference) do
    Enum.sort_by(
      (reference.year - 1)..(reference.year + 1),
      &distance_from(&1, month, day, reference)
    )
  end

  defp on_weekday?(%{year: year, month: month, day: day}, weekday) do
    case Date.new(year, month, day) do
      {:ok, date} -> Date.day_of_week(date) == weekday
      {:error, _reason} -> false
    end
  end

  # The coming one is today where today is that day. `next` and `last` are
  # neither of them today.
  defp weekday_from(:next, weekday, reference) do
    Date.add(reference, Integer.mod(weekday - Date.day_of_week(reference) - 1, 7) + 1)
  end

  defp weekday_from(:last, weekday, reference) do
    Date.add(reference, -Integer.mod(Date.day_of_week(reference) - weekday - 1, 7) - 1)
  end

  defp weekday_from(:this, weekday, reference) do
    Date.add(reference, Integer.mod(weekday - Date.day_of_week(reference), 7))
  end

  # `the first half of 2027`
  defp half_year(%{year: year, half: half}) do
    with {:ok, %Date.Range{first: first, last: last}} <-
           bounds(Date.new(year, half * 6 - 5, 1), 6) do
      {:ok, %Week{first: first, days: Date.diff(last, first) + 1}}
    end
  end

  # The days of a period, whether it is counted from today or named.
  defp weekday_at(range, position, weekday) do
    first = Date.add(range.first, Integer.mod(weekday - Date.day_of_week(range.first), 7))
    last = Date.add(range.last, -Integer.mod(Date.day_of_week(range.last) - weekday, 7))

    day =
      if position < 0 do
        Date.add(last, 7 * (position + 1))
      else
        Date.add(first, 7 * (position - 1))
      end

    if position != 0 and day in range do
      {:ok, day}
    else
      {:error, {:no_such_week, position}}
    end
  end

  defp workday_at(range, position, {first_day, days}) do
    workdays = Enum.reject(range, &(Integer.mod(Date.day_of_week(&1) - first_day, 7) < days))

    case Enum.at(workdays, index(position)) do
      %Date{} = day when position != 0 -> {:ok, day}
      _no_day -> {:error, :not_a_day}
    end
  end

  defp index(position) when position > 0 do
    position - 1
  end

  defp index(position) do
    position
  end

  defp period_days({period, offset}, options) do
    reference = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)

    period_range(period, offset, reference)
  end

  defp period_days(fields, options) when is_map(fields) do
    reference = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)

    case supply_year(fields, reference) do
      %{year: year, month: month} -> bounds(Date.new(year, month, 1), 1)
      %{year: year, quarter: quarter} -> bounds(Date.new(year, quarter * 3 - 2, 1), 3)
      %{year: year, half: half} -> bounds(Date.new(year, half * 6 - 5, 1), 6)
      %{year: year} -> bounds(Date.new(year, 1, 1), 12)
      _no_year -> {:error, {:unsupported_temporal, :week}}
    end
  end

  defp period_days(period, options) when is_tuple(period) do
    with {:ok, %Week{first: first, days: days}} <- resolve(period, options) do
      {:ok, Date.range(first, Date.add(first, days - 1))}
    end
  end

  # Counted from the first of the month, where a shift cannot be clamped. The
  # day is discarded either way — a value written to a month carries none — so
  # this changes no answer; it says in the code that the day is not part of
  # the question.
  #
  # A quarter shifts by three months, which lands in the same position of the
  # adjacent quarter whichever of its three months the reference sits in.
  defp period_from(:year, offset, %Date{} = reference) do
    Tempo.new(year: reference.year + offset)
  end

  defp period_from(:month, offset, %Date{} = reference) do
    shifted = shift_months(reference, offset)

    Tempo.new(year: shifted.year, month: shifted.month)
  end

  defp period_from(:quarter, offset, %Date{} = reference) do
    shifted = shift_months(reference, offset * 3)

    Tempo.new(year: shifted.year, quarter: div(shifted.month - 1, 3) + 1)
  end

  defp shift_months(%Date{} = reference, months) do
    reference
    |> Date.beginning_of_month()
    |> Date.shift(month: months)
  end

  # The days the period covers, first to last. A quarter is three months from
  # the one its number names, and a year is twelve from January — both counted
  # from the period's own start rather than from the reference date, so the
  # day the question was asked falls out of the answer.
  defp period_range(:year, offset, %Date{} = reference) do
    bounds(Date.new(reference.year + offset, 1, 1), 12)
  end

  defp period_range(:month, offset, %Date{} = reference) do
    shifted = shift_months(reference, offset)

    bounds({:ok, shifted}, 1)
  end

  defp period_range(:quarter, offset, %Date{} = reference) do
    shifted = shift_months(reference, offset * 3)
    first_month = div(shifted.month - 1, 3) * 3 + 1

    bounds(Date.new(shifted.year, first_month, 1), 3)
  end

  defp period_range({:week, first_day}, offset, %Date{} = reference) do
    week = Week.new(reference, offset, first_day)

    {:ok, Date.range(week.first, Week.last(week))}
  end

  # A week with nothing that says where it begins.
  defp period_range(_period, _offset, _reference) do
    {:error, :not_a_day}
  end

  defp bounds({:ok, %Date{} = first}, months) do
    last =
      first
      |> Date.shift(month: months - 1)
      |> Date.end_of_month()

    {:ok, Date.range(first, last)}
  end

  defp bounds({:error, reason}, _months) do
    {:error, reason}
  end

  # Counted from the end for a negative position and from the start for a
  # positive one, and refused where the period is too short to hold it —
  # `31st of February` rather than guessed at as the 28th.
  defp day_at(%Date.Range{last: last}, -1) do
    {:ok, last}
  end

  defp day_at(%Date.Range{first: first, last: last}, day) when day > 0 do
    date = Date.add(first, day - 1)

    if Date.compare(date, last) == :gt do
      {:error, {:no_such_day, day}}
    else
      {:ok, date}
    end
  end

  defp day_at(%Date.Range{}, day) do
    {:error, {:no_such_day, day}}
  end

  @doc """
  Resolves a date standing at the end of a span, against the date it runs from.

  A bare month and day take whichever year puts them on or after the start, so
  both ends of a span belong to the same span rather than each to today.

  ### Arguments

  * `fields` are the temporal fields of the end of the span.

  * `start` is the date the span runs from, as a `t:Date.t/0`.

  * `options` is a keyword list of options.

  ### Options

  * `:reference_date` is the date other bare fields are completed against.
    Defaults to `Date.utc_today/0`.

  ### Returns

  * `{:ok, tempo}` with the year supplied from the start where the end stated
    none, or

  * `{:error, reason}` for the same reasons `resolve/2` refuses.

  ### Example

      iex> {:ok, tempo} =
      ...>   Reckon.Temporal.resolve_end(
      ...>     %{calendar: Calendar.ISO, month: 1, day: 5},
      ...>     ~D[2026-12-20]
      ...>   )
      iex> Tempo.to_date(tempo)
      {:ok, ~D[2027-01-05]}

  """
  @spec resolve_end(fields(), Date.t(), keyword()) ::
          {:ok, Tempo.t() | DateTime.t() | Moment.t()} | {:error, term()}
  def resolve_end(fields, start, options \\ [])

  def resolve_end({:day_part, day, part}, start, options) do
    with {:ok, tempo} <- resolve_end(day, start, options) do
      in_part(tempo, part)
    end
  end

  def resolve_end(%{holiday: holiday} = fields, %Date{} = start, options)
      when not is_map_key(fields, :year) and not is_map_key(fields, :relative) do
    with {:ok, date} <- Holidays.on_or_after(holiday, start) do
      fields
      |> on_date(date)
      |> resolve(options)
    end
  end

  # Each end of a span was completed against today, independently, so the two
  # could land in different years and leave the span inverted: asked on 1
  # November 2026, `workdays from April 12 to June 15` put the April in 2027,
  # as the nearer one, and the June in 2026, and Tempo refused the order.
  #
  # The year that puts the end on or after the start, rather than the year
  # nearest the start, because only the former is always a span: `from June 15
  # to April 12` is the April after that June, where the nearest April is the
  # one before it.
  def resolve_end(%{month: month, day: day} = fields, %Date{} = start, options)
      when not is_map_key(fields, :year) and not is_map_key(fields, :relative) and
             not is_map_key(fields, :day_of_week) do
    named = day_named(start.year, month, day)

    year =
      if {month, named} < {start.month, start.day} do
        start.year + 1
      else
        start.year
      end

    fields
    |> Map.put(:year, year)
    |> resolve(options)
  end

  # `Friday to Monday` ends on the Monday after that Friday.
  def resolve_end(%{day_of_week: _weekday, relative: :this} = fields, %Date{} = start, options)
      when not is_map_key(fields, :day) do
    resolve(fields, Keyword.put(options, :reference_date, start))
  end

  # `du 3 au 5` ends on the fifth after that third, on the fourth of a month as well.
  def resolve_end(%{day: _day} = fields, %Date{} = start, options)
      when not is_map_key(fields, :month) and not is_map_key(fields, :year) and
             not is_map_key(fields, :relative) do
    resolve(fields, Keyword.put(options, :reference_date, start))
  end

  # `June to September` ends in the September after that June.
  def resolve_end(%{month: month} = fields, %Date{} = start, options)
      when not is_map_key(fields, :day) and not is_map_key(fields, :year) and
             not is_map_key(fields, :relative) and not is_map_key(fields, :day_of_week) do
    year =
      if month < start.month do
        start.year + 1
      else
        start.year
      end

    fields
    |> Map.put(:year, year)
    |> resolve(options)
  end

  def resolve_end(%{quarter: quarter} = fields, %Date{} = start, options)
      when not is_map_key(fields, :year) and not is_map_key(fields, :relative) do
    year =
      if quarter < Date.quarter_of_year(start) do
        start.year + 1
      else
        start.year
      end

    fields
    |> Map.put(:year, year)
    |> resolve(options)
  end

  # An end that states its own year says what it means, and an end that is not
  # a date in the first place has no year to supply.
  def resolve_end(fields, _start, options) do
    resolve(fields, options)
  end

  # `Calendrical.parse/2` captures a trailing zone string — `7:30am LAX` yields
  # `%{hour: 7, minute: 30, time_zone: "LAX"}` — but leaves it unresolved,
  # since what counts as a zone name is the caller's business. Resolving it
  # here means abbreviations, IANA names and airport codes all arrive by the
  # same route as a city typed on its own.
  defp apply_parsed_zone(tempo, nil, _options) do
    {:ok, tempo}
  end

  defp apply_parsed_zone(tempo, zone_string, options) do
    case Zones.resolve(zone_string, Keyword.fetch!(options, :locale)) do
      {:ok, zone} -> in_zone(tempo, zone, options)
      # An unrecognised zone leaves the time as a plain wall-clock value rather
      # than failing the line — the time is still the time.
      :error -> {:ok, tempo}
    end
  end

  # `June 1 last year`.
  defp supply_year(%{relative: {:year, offset}} = fields, reference)
       when not is_map_key(fields, :year) do
    Map.put(fields, :year, reference.year + offset)
  end

  # `last June` is over and `next June` has not begun, by the calendar's months
  # or by its days where the reader gave one.
  defp supply_year(%{relative: side, month: month} = fields, reference)
       when not is_map_key(fields, :year) do
    named = {month, fields[:day] || 0}

    asked =
      if is_map_key(fields, :day) do
        {reference.month, reference.day}
      else
        {reference.month, 0}
      end

    Map.put(fields, :year, reference.year + years_away(side, named, asked))
  end

  # `the first quarter of this year` is over in December, and is still that of this
  # year.
  defp supply_year(%{relative: side, quarter: quarter} = fields, reference)
       when not is_map_key(fields, :year) do
    asked = Date.quarter_of_year(reference)

    Map.put(fields, :year, reference.year + years_away(side, quarter, asked))
  end

  defp supply_year(%{relative: side, half: half} = fields, reference)
       when not is_map_key(fields, :year) do
    asked = div(reference.month + 5, 6)

    Map.put(fields, :year, reference.year + years_away(side, half, asked))
  end

  # A date carrying a month but no year is completed with whichever adjacent
  # year puts it closest to the reference date.
  defp supply_year(%{month: month, day: day} = fields, reference)
       when not is_map_key(fields, :year) do
    year =
      [reference.year - 1, reference.year, reference.year + 1]
      |> Enum.filter(&valid_date?(&1, month, day))
      |> Enum.min_by(&distance_from(&1, month, day, reference), fn -> reference.year end)

    Map.put(fields, :year, year)
  end

  # A month with no day is the nearest one, by its middle.
  defp supply_year(%{month: _month} = fields, reference)
       when not is_map_key(fields, :year) do
    %{year: year} =
      fields
      |> Map.put(:day, @middle_of_month)
      |> supply_year(reference)

    Map.put(fields, :year, year)
  end

  defp supply_year(%{half: half} = fields, reference) when not is_map_key(fields, :year) do
    %{year: year} = supply_year(%{month: half * 6 - 3}, reference)

    Map.put(fields, :year, year)
  end

  # Nor has a quarter, whose middle month says which is nearest.
  defp supply_year(%{quarter: quarter} = fields, reference) when not is_map_key(fields, :year) do
    %{year: year} = supply_year(%{month: quarter * 3 - 1}, reference)

    Map.put(fields, :year, year)
  end

  defp supply_year(fields, _reference) do
    fields
  end

  defp years_away(:last, named, asked) when named >= asked do
    -1
  end

  defp years_away(:next, named, asked) when named <= asked do
    1
  end

  defp years_away(_side, _named, _asked) do
    0
  end

  defp valid_date?(year, month, day) do
    match?({:ok, _date}, Date.new(year, month, day_named(year, month, day)))
  end

  defp distance_from(year, month, day, reference) do
    case Date.new(year, month, day_named(year, month, day)) do
      {:ok, date} -> abs(Date.diff(date, reference))
      {:error, _reason} -> :infinity
    end
  end

  # `last of June` arrives as day -1, counted from the end of the month rather
  # than from its start, which is how the tokenizer hands over a day it cannot
  # settle on its own: February's last day is the 28th in 2027 and the 29th in
  # 2028, so it takes the year.
  #
  # Only the year choice needs the day named. The value itself keeps the -1,
  # because Tempo models the last day of a month directly and resolves it on
  # its own — `~o"2027Y2M-1D"` renders as 28 February and shifts, compares and
  # bounds an interval exactly as the named day does. Naming it here would
  # throw away what the reader actually said for no gain.
  defp day_named(year, month, -1) do
    year
    |> Date.new!(month, 1)
    |> Date.days_in_month()
  end

  defp day_named(_year, _month, day) do
    day
  end

  defp to_components(fields) do
    Enum.flat_map(@components, fn component ->
      case Map.fetch(fields, component) do
        {:ok, value} when is_integer(value) -> [{component, value}]
        _other -> []
      end
    end)
  end

  defp from_date(%Date{} = date) do
    Tempo.new(year: date.year, month: date.month, day: date.day)
  end

  defp from_datetime(%DateTime{} = datetime) do
    Tempo.new(
      year: datetime.year,
      month: datetime.month,
      day: datetime.day,
      hour: datetime.hour,
      minute: datetime.minute
    )
  end

  defp build([]) do
    {:error, :no_temporal_fields}
  end

  defp build(components) do
    components
    |> Tempo.new()
    |> on_a_day()
  rescue
    # Tempo validates against the calendar and is not supposed to raise here,
    # but this is the render path of a live document.
    exception -> {:error, exception}
  end

  # `31st of June`, which no reader wants explained as a struct.
  defp on_a_day({:error, %Tempo.InvalidDateError{reason: {:no_such_date, day}}}) do
    {:error, {:no_such_day, day}}
  end

  defp on_a_day(result) do
    result
  end

  @doc """
  Converts a time-dimensioned quantity into a `Tempo.Duration`.

  `3 weeks` reaches the evaluator as an ordinary `Localize.Unit` quantity,
  because the unit engine already knows what a week is. This is the adapter
  that lets such a quantity act on a date.

  ### Arguments

  * `unit` is a `t:Localize.Unit.t/0`, or a `t:Tempo.Duration.t/0`, which is
    returned as it is.

  ### Returns

  * `{:ok, duration}` when the unit names a calendar component and its value
    is a whole number.

  * `{:error, reason}` otherwise — `3.5 weeks` has no unambiguous calendar
    meaning, and neither does `3 metres`.

  ### Example

      iex> {:ok, weeks} = Localize.Unit.new(3, "week")
      iex> {:ok, duration} = Reckon.Temporal.duration(weeks)
      iex> to_string(duration)
      "P3W"

  """
  @spec duration(Localize.Unit.t() | Tempo.Duration.t()) ::
          {:ok, Tempo.Duration.t()} | {:error, term()}
  # `in 1.5 hours` is 5,400 seconds away. A week and a month have no half.
  def duration(%Localize.Unit{name: name, value: value})
      when is_float(value) and is_map_key(@clock_seconds, name) do
    Tempo.Duration.new(second: round(value * Map.fetch!(@clock_seconds, name)))
  end

  # `half a day before Monday` is 12 hours before it.
  def duration(%Localize.Unit{name: "day", value: value})
      when is_float(value) and trunc(value) != value do
    Tempo.Duration.new(second: round(value * @day_seconds))
  end

  # `1.5 years from now` is 18 months away, where a tenth of a year is no whole
  # number of them.
  def duration(%Localize.Unit{name: "year", value: value})
      when is_float(value) and trunc(value * 12) == value * 12 do
    Tempo.Duration.new(month: trunc(value * 12))
  end

  def duration(%Localize.Unit{name: name, value: value}) do
    with {:ok, component, count} <- calendar_component(name),
         {:ok, whole} <- whole_number(value) do
      Tempo.Duration.new([{component, whole * count}])
    end
  end

  def duration(%Tempo.Duration{} = duration) do
    {:ok, duration}
  end

  def duration(other) do
    {:error, {:not_a_duration, other}}
  end

  defp calendar_component(name) when is_map_key(@calendar_components, name) do
    {component, count} = Map.fetch!(@calendar_components, name)

    {:ok, component, count}
  end

  defp calendar_component(name) do
    {:error, {:not_a_calendar_unit, name}}
  end

  defp whole_number(value) when is_integer(value) do
    {:ok, value}
  end

  defp whole_number(value) when is_float(value) do
    if value == Float.round(value) do
      {:ok, trunc(value)}
    else
      {:error, {:fractional_duration, value}}
    end
  end

  defp whole_number(value) do
    {:error, {:fractional_duration, value}}
  end

  @doc """
  Converts a time-only value into an Elixir `Time`.

  `Tempo.to_elixir/1` cannot do this: it routes a value carrying only clock
  fields towards `NaiveDateTime` and fails for want of a date. The individual
  field accessors do work, so this assembles the `Time` from those.

  ### Arguments

  * `tempo` is a `Tempo` value.

  ### Returns

  * `{:ok, time}` when the value carries clock fields and no date.

  * `:error` otherwise — including for a full datetime, which has a date and
    should be treated as one.

  ### Examples

      iex> {:ok, tempo} = Reckon.Temporal.resolve(%{hour: 7, minute: 30})
      iex> Reckon.Temporal.to_time(tempo)
      {:ok, ~T[07:30:00]}

      iex> {:ok, tempo} = Reckon.Temporal.resolve(%{year: 2026, month: 6, day: 15})
      iex> Reckon.Temporal.to_time(tempo)
      :error

  """
  @spec to_time(Tempo.t()) :: {:ok, Time.t()} | :error
  def to_time(%Tempo{} = tempo) do
    hour = Tempo.hour(tempo)

    if is_integer(hour) and is_nil(Tempo.year(tempo)) do
      # `Time.new/3` reports its own error shape; this function's contract is
      # the simpler `{:ok, time} | :error`, so narrow it here.
      case Time.new(hour, Tempo.minute(tempo) || 0, Tempo.second(tempo) || 0) do
        {:ok, time} -> {:ok, time}
        {:error, _reason} -> :error
      end
    else
      :error
    end
  end

  def to_time(_other) do
    :error
  end

  @doc """
  Anchors a temporal value to a time zone, producing a `DateTime`.

  `6pm Sydney` is a wall-clock time and a place. Turning it into an instant
  needs a date as well, and a bare time has none — so today's date supplies
  one. That is the reading a person means: `6pm Sydney` is today's 6pm there,
  not some abstract 6pm.

  ### Arguments

  * `tempo` is the temporal value.

  * `zone` is a `t:Reckon.Temporal.Zones.t/0`.

  * `options` is a keyword list of options.

  ### Options

  * `:reference_date` is the date to anchor a bare time to. Defaults to
    `Date.utc_today/0`.

  ### Returns

  * `{:ok, datetime}` for a time of day,

  * `{:ok, moment}`, a `t:Reckon.Temporal.Moment.t/0`, for a time on a day
    the value names, or

  * `{:error, reason}` when the value carries no clock time, or the zone is
    not in the loaded timezone database.

  ### Example

      iex> {:ok, six} = Tempo.from_elixir(~T[18:00:00])
      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, sydney} = Reckon.Temporal.Zones.resolve("Sydney", english)
      iex> {:ok, time} = Reckon.Temporal.in_zone(six, sydney, reference_date: ~D[2026-06-01])
      iex> DateTime.to_iso8601(time)
      "2026-06-01T18:00:00+10:00"

  """
  @spec in_zone(Tempo.t(), Zones.t(), keyword()) ::
          {:ok, DateTime.t() | Moment.t()} | {:error, term()}
  def in_zone(%Tempo{} = tempo, %Zones{name: zone}, options \\ []) do
    reference = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)

    case to_time(tempo) do
      {:ok, time} -> Window.at(reference, time, zone)
      :error -> moment(tempo, zone)
    end
  end

  defp moment(tempo, zone) do
    with {:ok, time} <- time_on_day(Tempo.hour(tempo), tempo),
         {:ok, date} <- Tempo.to_date(tempo),
         {:ok, datetime} <- Window.at(date, time, zone) do
      {:ok, %Moment{at: datetime}}
    end
  end

  defp time_on_day(hour, tempo) when is_integer(hour) do
    Time.new(hour, Tempo.minute(tempo) || 0, Tempo.second(tempo) || 0)
  end

  defp time_on_day(_no_hour, _tempo) do
    {:error, :not_a_clock_time}
  end

  @doc """
  What a clock and a calendar in the place show, with the place left out.

  ### Arguments

  * `datetime` is a `t:DateTime.t/0`.

  ### Returns

  * `{:ok, tempo}`, to the minute.

  ### Example

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> {:ok, tempo} = Reckon.Temporal.wall_clock(~U[2026-06-15 18:00:00Z])
      iex> Reckon.Temporal.format(tempo, locale: german)
      {:ok, "15.06.2026, 18:00"}

  """
  @spec wall_clock(DateTime.t()) :: {:ok, Tempo.t()} | {:error, term()}
  def wall_clock(%DateTime{} = datetime) do
    from_datetime(datetime)
  end

  @doc """
  A date's fields without the time zone written after them.

  A trip that starts `March 3, 2026 18:00 GMT+2` starts on the third, and what
  wants a day has no use for the zone.

  ### Arguments

  * `value` is a temporal token's value, as `resolve/2` takes.

  ### Returns

  * The value, with no time zone.

  ### Example

      iex> Reckon.Temporal.without_zone(%{day: 3, month: 3, time_zone: "+02:00"})
      %{day: 3, month: 3}

  """
  @spec without_zone(term()) :: term()
  def without_zone({:at, day, time}) do
    {:at, day, without_zone(time)}
  end

  def without_zone(fields) when is_map(fields) do
    Map.delete(fields, :time_zone)
  end

  def without_zone(value) do
    value
  end

  @doc """
  Formats a temporal value in the given locale.

  ### Arguments

  * `value` is a `Tempo` value or a `Tempo.Duration`.

  * `options` is a keyword list of options.

  ### Options

  * `:locale` is the locale to format in. It is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, string}` on success, or `{:error, reason}`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tempo} = Reckon.Temporal.resolve(%{year: 2026, month: 6, day: 15})
      iex> Reckon.Temporal.format(tempo, locale: english)
      {:ok, "June 15, 2026"}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> {:ok, tempo} = Reckon.Temporal.resolve(%{year: 2026, month: 6, day: 15})
      iex> Reckon.Temporal.format(tempo, locale: german)
      {:ok, "15. Juni 2026"}

  """
  @spec format(Tempo.t() | Tempo.Duration.t(), keyword()) ::
          {:ok, String.t()} | {:error, term()}
  def format(value, options \\ [])

  # Localize has no weeks in a duration, so they are days. `Localize.Duration.new/1`
  # takes no amount below nought either, so one of those is written with a minus
  # before it.
  def format(%Tempo.Duration{units: units} = duration, options) do
    locale = Keyword.fetch!(options, :locale)

    cond do
      not Enum.all?(units, &countable?/1) -> {:ok, to_string(duration)}
      Enum.all?(units, fn {_unit, amount} -> amount >= 0 end) -> in_words(units, locale)
      Enum.all?(units, fn {_unit, amount} -> amount <= 0 end) -> below_nought(units, locale)
      true -> {:ok, to_string(duration)}
    end
  end

  def format(%Tempo{} = tempo, options) do
    locale = Keyword.fetch!(options, :locale)

    # Render through Localize wherever the value maps onto an Elixir type, so
    # the answer follows the locale's own date and time patterns rather than
    # ISO 8601. A value that has no Elixir equivalent — a masked year, an
    # open-ended interval — falls back to its ISO form, which is at least
    # unambiguous.
    #
    # `to_elixir/1` yields `Date`, `Time`, `NaiveDateTime` or `Duration` and
    # never a `DateTime`, so a zoned value arrives here without its zone.
    # Rendering the offset is part of the timezone work.
    case {to_time(tempo), Tempo.to_elixir(tempo)} do
      {{:ok, time}, _elixir} ->
        Localize.Time.to_string(time, locale: locale, format: :short)

      {_no_time, {:ok, %Date{} = date}} ->
        with {:ok, written} <-
               Localize.Date.to_string(date, locale: locale, format: with_era(:long, date)) do
          {:ok, written <> in_words_of_part(part(tempo), locale)}
        end

      {_no_time, {:ok, %NaiveDateTime{} = naive}} ->
        # `:short` for the time, as the time-only branch above asks for. The
        # default is `:medium`, which prints seconds — and `now` answered
        # `10:43:00 AM`, claiming a precision the value does not carry. Tempo 2
        # reaches this branch for values that used to fall through to
        # `format_from_parts/2`, which had always asked for a short time.
        Localize.DateTime.to_string(naive, [locale: locale, time_format: :short] ++ era(naive))

      _other ->
        format_from_parts(tempo, locale)
    end
  end

  def format(other, _options) do
    {:error, {:unformattable, other}}
  end

  @doc false
  # Whether a value was counted from `now`. It is on the reader's clock, where `6pm` is
  # on none until a place is named.
  @spec of_now?(term()) :: boolean()
  def of_now?(%Tempo{metadata: metadata}) do
    Map.get(metadata, :of_now, false)
  end

  def of_now?(_value) do
    false
  end

  @doc false
  # Whether a time with no day is the midnight that ends one, `24:00`.
  @spec end_of_day?(Tempo.t()) :: boolean()
  def end_of_day?(%Tempo{metadata: metadata} = time) do
    Map.get(metadata, :end_of_day, false) and to_time(time) == {:ok, ~T[00:00:00]}
  end

  @doc false
  # The part of the day that a day was given with, `Monday morning`.
  @spec part(Tempo.t()) :: DayParts.hours() | nil
  def part(%Tempo{metadata: metadata}) do
    Map.get(metadata, :part)
  end

  defp in_words_of_part(nil, _locale) do
    ""
  end

  defp in_words_of_part({part, _from, _before}, locale) do
    " (#{DayParts.name(part, locale)})"
  end

  # `March 15, 44 BC`
  defp with_era(_format, %Date{year: year}) when year < 1 do
    :GyMMMMd
  end

  defp with_era(format, _date) do
    format
  end

  defp era(%NaiveDateTime{year: year}) when year < 1 do
    [date_format: :GyMMMd]
  end

  defp era(_naive) do
    []
  end

  defp in_words(units, locale) do
    with {:ok, duration} <- Localize.Duration.new(in_days(units)) do
      Localize.Duration.to_string(duration, locale: locale)
    end
  end

  defp below_nought(units, locale) do
    units = Enum.map(units, fn {unit, amount} -> {unit, -amount} end)

    with {:ok, written} <- in_words(units, locale) do
      {:ok, "-" <> written}
    end
  end

  defp countable?({_unit, amount}) do
    is_integer(amount)
  end

  defp in_days(units) do
    {weeks, units} = Keyword.pop(units, :week, 0)

    if weeks == 0 do
      units
    else
      Keyword.update(units, :day, weeks * 7, &(&1 + weeks * 7))
    end
  end

  # `now` is `2026Y8M17DT1H15M`, and Tempo converts it to none of `Date`,
  # `Time` or `NaiveDateTime`: a value resolved to the minute is an interval
  # rather than an instant, which is the whole point of the library. Every part
  # is still there to be read, so read them and supply the second Tempo did not
  # record.
  #
  # A qualified value is left alone. `circa 2026-08-17` has parts enough to
  # build a datetime from, and rendering it as a plain one would drop the only
  # thing the reader wrote it to say.
  defp format_from_parts(%Tempo{qualifications: nil} = tempo, locale) do
    case naive_date_time(tempo) do
      {:ok, naive} ->
        # `:long` for the date to match a bare `heute`, and `:short` for the
        # time because the value has no seconds — rendering `:00` would claim a
        # precision Tempo never recorded.
        Localize.DateTime.to_string(naive,
          locale: locale,
          date_format: :long,
          time_format: :short
        )

      :error ->
        period(tempo, locale)
    end
  end

  # `circa 1955`, which a plain date would say too much of.
  defp format_from_parts(tempo, locale) do
    Uncertain.to_string(tempo, locale)
  end

  # A value written to a period rather than to a day — `June 2026`, `this
  # month`, `Q4 2026` — has no single date to show either, but it does have
  # the period's own name, which is the answer the reader is after.
  #
  # `the 1560s` has no year to read — `Tempo.year/1` answers `nil` for it — so it
  # falls through and is written as ten of them.
  defp period(%Tempo{} = tempo, locale) do
    resolution = Tempo.resolution(tempo)

    case period_start(resolution, tempo) do
      {:ok, date} -> period_to_string(resolution, date, locale)
      :error -> Uncertain.to_string(tempo, locale)
    end
  end

  # `600 BC`, which is not the year 600.
  defp period_to_string(:year, %Date{year: year} = date, locale) when year < 1 do
    Localize.Date.to_string(date, locale: locale, format: :Gy)
  end

  defp period_to_string(:month, %Date{year: year} = date, locale) when year < 1 do
    Localize.Date.to_string(date, locale: locale, format: :GyMMMM)
  end

  defp period_to_string(resolution, %Date{} = date, locale) do
    Localize.Date.to_string(date, locale: locale, format: Map.fetch!(@period_formats, resolution))
  end

  # The first day of the period, which carries everything the skeleton needs:
  # `:y` reads the year off it, `:yMMMM` the month and `:yQQQ` the quarter.
  defp period_start(:year, %Tempo{} = tempo) do
    day_one(Tempo.year(tempo), 1)
  end

  defp period_start(:month, %Tempo{} = tempo) do
    day_one(Tempo.year(tempo), Tempo.month(tempo))
  end

  # A quarter keeps no month of its own — `Tempo.month/1` answers `nil` for
  # `2026Y36M` — so the month is counted from the quarter the value names.
  defp period_start(:quarter, %Tempo{} = tempo) do
    day_one(Tempo.year(tempo), first_month(Tempo.quarter_of_year(tempo)))
  end

  defp period_start(_finer, _tempo) do
    :error
  end

  defp first_month(quarter) when is_integer(quarter) do
    (quarter - 1) * 3 + 1
  end

  defp first_month(_absent) do
    nil
  end

  defp day_one(year, month) when is_integer(year) and is_integer(month) do
    case Date.new(year, month, 1) do
      {:ok, date} -> {:ok, date}
      {:error, _reason} -> :error
    end
  end

  defp day_one(_year, _month) do
    :error
  end

  defp naive_date_time(%Tempo{} = tempo) do
    naive_from_parts(
      Tempo.year(tempo),
      Tempo.month(tempo),
      Tempo.day(tempo),
      Tempo.hour(tempo),
      tempo
    )
  end

  defp naive_from_parts(year, month, day, hour, tempo)
       when is_integer(year) and is_integer(month) and is_integer(day) and is_integer(hour) do
    naive_from_date(
      Date.new(year, month, day),
      Time.new(hour, Tempo.minute(tempo) || 0, Tempo.second(tempo) || 0)
    )
  end

  defp naive_from_parts(_year, _month, _day, _hour, _tempo) do
    :error
  end

  defp naive_from_date({:ok, date}, {:ok, time}) do
    NaiveDateTime.new(date, time)
  end

  defp naive_from_date(_date, _time) do
    :error
  end
end
