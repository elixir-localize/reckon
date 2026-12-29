defmodule Reckon.Value do
  @moduledoc """
  Renders an evaluated value for the answer column.

  Formatting is the second half of the localization story. The tokenizer reads
  `1.234,5` correctly under `:de` because CLDR says what the separators are;
  this module writes the answer back out under the same rules, so a sheet's
  input and output agree about what a number looks like.

  Everything here delegates to `Localize` — `Localize.Number.to_string/2` for
  bare numbers and `Localize.Unit.to_string/2` for quantities, the latter of
  which also handles unit pluralisation and the locale's own unit display
  names.

  """

  use Localize.Message.Sigils,
    backend: Reckon.Gettext,
    sigils: [domain: "answers"]

  alias Localize.Unit
  alias Reckon.{Locales, Sky}
  alias Reckon.Temporal
  alias Reckon.Temporal.Moment
  alias Reckon.Temporal.Recurrence.DayParts

  # Answers are rounded for display while the underlying value keeps full
  # precision, because float conversion produces things like
  # 211.99999999999997 that nobody wants to read. Six digits matches Unity and
  # is enough for every unit conversion in practice.
  @default_maximum_fractional_digits 6

  # How many occurrences of a recurring answer fit in a margin before the list
  # stops being readable.
  @summary_limit 4

  @a_monday ~D[2024-01-01]

  @doc """
  Formats a value as a localized string.

  ### Arguments

  * `value` is a number or a `t:Localize.Unit.t/0`.

  * `options` is a keyword list of options.

  ### Options

  * `:locale` is the locale to format in. Defaults to `Localize.get_locale/0`.

  * `:maximum_fractional_digits` is how many fractional digits to show.
    Defaults to `6`.

  ### Returns

  * `{:ok, string}` on success.

  * `{:error, reason}` when the value cannot be formatted.

  ### Examples

      iex> Reckon.Value.format(1234.5, locale: :en)
      {:ok, "1,234.5"}

      iex> Reckon.Value.format(1234.5, locale: :de)
      {:ok, "1.234,5"}

      iex> {:ok, unit} = Localize.Unit.new(3, "meter")
      iex> Reckon.Value.format(unit, locale: :en)
      {:ok, "3 meters"}

  """
  @spec format(Reckon.Evaluator.value(), keyword()) ::
          {:ok, String.t()} | {:error, term()}
  def format(value, options \\ [])

  # `:prefer_local` expresses the quantity the way the reader's territory would
  # before rendering it — `42.195 km` as `26.2 miles` for an American. It is a
  # display choice and never touches the value, so the running total and every
  # `@n` reference still work on what the sheet actually computed.
  #
  # A quantity CLDR has no preference for is rendered as it stands rather than
  # refused. This is a preference, not a request: the reader asked for their
  # own units where that means something, not for silence where it does not.
  def format(%Unit{} = unit, options) do
    if Keyword.get(options, :prefer_local, false) do
      unit
      |> localize(options)
      |> format_localized(options)
    else
      Unit.to_string(unit, format_options(options))
    end
  end

  # A single answer written in more than one unit: `5 feet, 10.87 inches`.
  # `42 km in local units` produces this for a reader whose territory measures
  # a height in feet and inches, and the parts are one quantity rather than a
  # list of them — so they are joined by the locale's list format for units, as
  # Localize joins them where the units are named.
  def format([%Unit{} | _] = parts, options) do
    formatted =
      Enum.reduce_while(parts, {:ok, []}, fn part, {:ok, done} ->
        case format(part, options) do
          {:ok, text} -> {:cont, {:ok, [text | done]}}
          {:error, reason} -> {:halt, {:error, reason}}
        end
      end)

    with {:ok, texts} <- formatted do
      texts
      |> Enum.reverse()
      |> Localize.List.to_string(Keyword.put(format_options(options), :list_style, :unit))
    end
  end

  def format(number, options) when is_number(number) do
    Localize.Number.to_string(number, format_options(options))
  end

  # A zoned answer is shown as a clock time. The question `6pm Sydney in
  # Chicago` asks what the clock reads there, so the date would be noise —
  # except when it differs from the source date, which is exactly when it
  # matters most.
  def format(%DateTime{} = datetime, options) do
    Localize.Time.to_string(DateTime.to_time(datetime),
      locale: locale_of(options),
      format: :short
    )
  end

  # A line that names the day is answered with one.
  def format(%Moment{at: at}, options) do
    with {:ok, tempo} <- Temporal.wall_clock(at) do
      Temporal.format(tempo, locale: locale_of(options))
    end
  end

  # A recurrence has no single answer, so the margin gets a summary and the
  # dates themselves. Both are shown because "2 dates" alone answers nothing,
  # and a bare list stops being readable past a handful — this is the
  # collapsed-summary half of the set-answer design, with the expansion panel
  # still to come.
  def format(%Tempo{form: {:all, _members}} = set, options) do
    locale = locale_of(options)

    dates =
      set
      |> Tempo.IntervalSet.members()

    formatted =
      dates
      |> Enum.take(@summary_limit)
      |> Enum.map(&format_occurrence(&1, locale))
      |> Enum.reject(&is_nil/1)

    {:ok, summarise(formatted, length(dates), locale)}
  end

  # `is 3 July 2026 a workday` deserves a word, not `true`. The word is
  # translated: a German sheet answering `ja` is the whole point of the
  # project, and answering `yes` would undo it in one syllable.
  def format(true, options) do
    {:ok, with_locale(options, fn -> ~t"yes" end)}
  end

  def format(false, options) do
    {:ok, with_locale(options, fn -> ~t"no" end)}
  end

  # Any date of that weekday has its name.
  def format({:weekday, weekday}, options) do
    @a_monday
    |> Date.add(weekday - 1)
    |> Localize.Calendar.localize(:day_of_week, locale: locale_of(options))
  end

  def format({:moon_phase, angle, illuminated}, options) do
    {:ok, Sky.phase_in_words(angle, illuminated, Locales.from(options))}
  end

  # A date in another calendar. `Localize.Date` reads CLDR's patterns for that
  # calendar, so a Japanese date on a `:ja` sheet gets its imperial era rather
  # than a transliteration.
  def format(%Date{} = date, options) do
    Localize.Date.to_string(date, locale: locale_of(options), format: :long)
  end

  # `sunrise and sunset`, whose answer is both, and `June 5, 10 and 15`, which has three.
  def format([_one, _another | _more] = times, options) do
    written = Enum.map(times, &format(&1, options))

    with nil <- Enum.find(written, &match?({:error, _reason}, &1)) do
      written
      |> Enum.map(fn {:ok, time} -> time end)
      |> Localize.List.to_string(locale: locale_of(options))
    end
  end

  def format(%Reckon.Temporal.Window{} = window, options) do
    Reckon.Temporal.Window.format(window, options)
  end

  def format(%Reckon.Temporal.Week{} = week, options) do
    Reckon.Temporal.Week.format(week, locale: locale_of(options))
  end

  def format(%Reckon.Rate{} = rate, options) do
    Reckon.Rate.format(rate, options)
  end

  def format(%Money{} = money, options) do
    Reckon.Currency.write(money, locale_of(options))
  end

  def format(%Reckon.Percentage{} = percentage, options) do
    Reckon.Percentage.format(percentage, options)
  end

  def format(%Localize.Duration{} = duration, options) do
    Localize.Duration.to_string(duration, locale: locale_of(options))
  end

  def format(%module{} = temporal, options) when module in [Tempo, Tempo.Duration] do
    Reckon.Temporal.format(temporal, options)
  end

  def format(other, _options) do
    {:error, {:unformattable, other}}
  end

  @doc """
  Renders a value in full, as a list of parts.

  The margin can only hold one line, so a set of dates is summarised there —
  `5 dates · Nov 13, 2026, …`. This is the same value with nothing dropped, for
  a panel that has room.

  Everything that is not a set has one part, identical to `format/2`. Callers
  need no special case.

  ### Arguments

  * `value` is any evaluated value.

  * `options` is a keyword list of options.

  ### Options

  * The options of `format/2`.

  ### Returns

  * `{:ok, parts}` where parts is a list of strings, or `{:error, reason}`.

  ### Example

      iex> Reckon.Value.detail(42, locale: :en)
      {:ok, ["42"]}

  """
  @spec detail(term(), keyword()) :: {:ok, [String.t()]} | {:error, term()}
  def detail(value, options \\ [])

  def detail(%Tempo{form: {:all, _members}} = set, options) do
    locale = locale_of(options)

    parts =
      set
      |> Tempo.IntervalSet.members()
      |> Enum.map(&format_occurrence(&1, locale))
      |> Enum.reject(&is_nil/1)

    {:ok, parts}
  end

  def detail(value, options) do
    with {:ok, formatted} <- format(value, options) do
      {:ok, [formatted]}
    end
  end

  @doc """
  Describes the kind of a value, for display and for deciding what operations
  apply.

  ### Arguments

  * `value` is any evaluated value.

  ### Returns

  * An atom naming the kind: `:number`, `:quantity`, `:temporal`, `:duration`,
    `:zoned_time`, `:percentage` or `:unknown`.

  ### Examples

      iex> Reckon.Value.kind(42)
      :number

      iex> {:ok, unit} = Localize.Unit.new(3, "meter")
      iex> Reckon.Value.kind(unit)
      :quantity

  """
  @spec kind(term()) ::
          :number
          | :quantity
          | :temporal
          | :duration
          | :zoned_time
          | :percentage
          | :money
          | :rate
          | :temporal_set
          | :window
          | :boolean
          | :weekday
          | :moon_phase
          | :unknown
  def kind(%Unit{}) do
    :quantity
  end

  def kind(%Tempo{form: {:all, _members}}) do
    :temporal_set
  end

  def kind(%Tempo{}) do
    :temporal
  end

  def kind(%Tempo.Duration{}) do
    :duration
  end

  def kind(%Localize.Duration{}) do
    :duration
  end

  def kind(%Reckon.Temporal.Week{}) do
    :temporal
  end

  def kind(%DateTime{}) do
    :zoned_time
  end

  def kind([%module{}, _another]) when module in [DateTime, Moment] do
    :zoned_time
  end

  def kind(%Moment{}) do
    :zoned_time
  end

  def kind(%Reckon.Percentage{}) do
    :percentage
  end

  def kind(%Money{}) do
    :money
  end

  def kind(%Reckon.Rate{}) do
    :rate
  end

  def kind(%Reckon.Temporal.Window{}) do
    :window
  end

  def kind(value) when is_boolean(value) do
    :boolean
  end

  def kind({:weekday, _weekday}) do
    :weekday
  end

  def kind({:moon_phase, _angle, _illuminated}) do
    :moon_phase
  end

  def kind(%Date{}) do
    :temporal
  end

  def kind(value) when is_number(value) do
    :number
  end

  def kind(_other) do
    :unknown
  end

  # Localize spells the option `:max_fractional_digits`; this module's own
  # option follows the house convention of complete words, so translate at the
  # boundary rather than leaking the abbreviation into the public API.
  defp format_occurrence(interval, locale) do
    case occurrence(interval, locale) do
      {:ok, formatted} -> formatted
      _not_a_day -> nil
    end
  end

  # Days on end, a day, a day with a time, the hours from one time to another, or a part
  # of a day.
  # A time on another clock is written as it is there.
  defp occurrence(%{metadata: %{through: last}} = interval, locale) do
    with {:ok, first} <- Tempo.to_date(Tempo.Interval.from(interval)) do
      Localize.Interval.to_string(first, last, locale: locale, format: medium(first))
    end
  end

  defp occurrence(interval, locale) do
    first = Tempo.Interval.from(interval)

    case {clock(first), part(interval)} do
      {%NaiveDateTime{} = from, nil} ->
        with {:ok, written} <- moment(from, locale),
             {:ok, ending} <- ending(from, clock(Tempo.Interval.to(interval)), locale) do
          {:ok, written <> ending}
        end

      {_a_day, part} ->
        with {:ok, date} <- day(interval, first),
             {:ok, written} <- Localize.Date.to_string(date, locale: locale, format: medium(date)) do
          {:ok, in_part(written, part, locale)}
        end
    end
  end

  # `Jan 5, 600 BC`, which is not in the year 600.
  defp medium(%{year: year}) when year < 1 do
    :GyMMMd
  end

  defp medium(_date) do
    :medium
  end

  # A night after midnight is that of the day before.
  defp day(%{metadata: %{day: day}}, _first) do
    {:ok, day}
  end

  defp day(_interval, first) do
    Tempo.to_date(first)
  end

  defp part(interval) do
    Map.get(interval.metadata, :part)
  end

  defp in_part(day, nil, _locale) do
    day
  end

  defp in_part(day, {part, _from, _before}, locale) do
    "#{day} (#{DayParts.name(part, Locales.from(locale: locale))})"
  end

  defp clock(tempo) do
    case Tempo.to_elixir(tempo) do
      {:ok, %DateTime{} = moment} -> DateTime.to_naive(moment)
      {:ok, %NaiveDateTime{} = moment} -> moment
      _a_day -> nil
    end
  end

  # The seconds are written where there are some.
  defp moment(%{second: second} = moment, locale) do
    format =
      if second == 0 do
        :short
      else
        :medium
      end

    Localize.DateTime.to_string(moment,
      locale: locale,
      date_format: medium(moment),
      time_format: format
    )
  end

  # The time alone, on whichever day it is: `10:00 PM – 2:00 AM`.
  defp ending(from, %NaiveDateTime{} = to, locale) do
    if NaiveDateTime.diff(to, from) > 1 do
      time = NaiveDateTime.to_time(to)

      with {:ok, written} <- Localize.Time.to_string(time, locale: locale, format: :short) do
        {:ok, " – " <> written}
      end
    else
      {:ok, ""}
    end
  end

  defp ending(_from, _no_time, _locale) do
    {:ok, ""}
  end

  defp summarise([], _count, _locale) do
    ""
  end

  # The count goes first when the list is cut short. A margin truncates from
  # the right, so "5 dates · Nov 13 …" still says how many there are while
  # "Nov 13, Aug 13, Oct 13 …" loses the only part that was not visible anyway.
  defp summarise(formatted, count, locale) do
    listed = Enum.join(formatted, separator(formatted))

    if count > length(formatted) do
      # The count goes in as a number, since the translations choose their plural by
      # it, and `1,578` is text.
      with_locale([locale: locale], fn -> ~t"#{count = count} dates · #{listed} …" end)
    else
      listed
    end
  end

  # A comma is inside each `Dec 28, 2026, 6:00 PM`.
  defp separator([first | _rest]) do
    if first =~ ":" do
      "; "
    else
      ", "
    end
  end

  defp locale_of(options) do
    Locales.from(options)
  end

  # Gettext takes its locale from the process rather than from an argument, so
  # the sheet's locale has to be installed for the length of the lookup. Every
  # other formatter here is passed `locale:` directly; this is the one that
  # cannot be.
  defp with_locale(options, fun) do
    Reckon.Gettext.in_language(locale_of(options), fun)
  end

  defp format_options(options) do
    maximum =
      Keyword.get(options, :maximum_fractional_digits, @default_maximum_fractional_digits)

    [locale: locale_of(options), max_fractional_digits: maximum]
  end

  defp localize(unit, options) do
    case Unit.localize(unit, locale: locale_of(options)) do
      {:ok, parts} -> parts
      {:error, _no_preference} -> unit
    end
  end

  # `:prefer_local` is dropped here, so a localized quantity is rendered rather
  # than localized again — the list clause above walks its parts back through
  # `format/2`, and a second pass would ask CLDR to convert what it just chose.
  defp format_localized(value, options) do
    format(value, Keyword.delete(options, :prefer_local))
  end
end
