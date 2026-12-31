defmodule Reckon.Sky do
  @moduledoc """
  Sunrise, sunset, moonrise, moonset, the hours of daylight, the phases of the moon, and
  the solstices and equinoxes.

      sunrise                          where you are, today
      sunset tomorrow
      sunset in Munich in 5 weeks
      sunrise tomorrow in Chicago
      moonset on December 24, 2026
      moon phase today
      next full moon
      winter solstice 2027
      sunset in Oslo on the summer solstice
      golden hour in Rome
      day length in Oslo
      1 hour before sunset
      how long until sunset
      next sunset

  ## Where the coordinates come from

  Astro answers for a latitude and longitude; a person writes a place name. The
  bridge is the timezone database, which the sheet already speaks: `Chicago` is
  resolved to `America/Chicago` by `Reckon.Temporal.Zones`, exactly as it
  is in `6pm Sydney in Chicago`, and IANA's own table gives the coordinates of
  the city each zone is named for. That table — `zone.tab`, public domain,
  shipped with every copy of tzdb — is kept by `Almanac.Cities`. Its precision
  is the arc-minute or better, which is a few seconds of sunrise.

  Munich has Berlin's time zone and not its sunset. The coordinates of a city
  that no zone is named for are `Almanac.Places`', which reads them with
  `exqlite`, an optional dependency. An application that wants them adds it:

      {:exqlite, "~> 0.44"}

  Without it `sunset in Munich` is refused, and not answered for Berlin. A
  country or a state is refused too, since it has no one sunset, and so is a
  name that is several cities', such as `Springfield`, until the line says which:
  `Springfield, Illinois`.

  An airport is written as its code, such as `MUC`, and has its own coordinates.

  It also means the answer is in the *right clock*. Sunrise in Chicago is
  reported on Chicago's clock, because the same zone that gave the coordinates
  is passed to Astro as the zone to answer in. A time without its zone would be
  a number to convert rather than an answer.

  ## Where you are, when you do not say

  `sunrise` alone has to mean somewhere. The reader's own timezone is the only
  non-arbitrary answer, and a browser or an operating system knows it, so it
  arrives here as the `:zone` option. Without one, a line naming no place is
  refused rather than answered for a city chosen by this file.

  ## Why the moon's phase is a sentence

  A phase is an angle: 0° is new, 180° is full, and 274.3° is a number no
  reader wanted. The answer is the name of the phase, the emoji Unicode
  provides for it, and how much of the disc is lit — which is the part people
  are actually asking about when they ask.

  The names are translated and the number is CLDR's, so a German sheet reads
  `Zunehmende Sichel 🌒 · 29 % beleuchtet`.

  ## What the golden hour is

  It is the light before sunset, from when the sun is 6° above the horizon until it sets, and
  `morning golden hour` is from sunrise until the sun is as high again. Where the sun is never
  so high that day it is from noon, or until noon. The answer is the two times, to the minute.

  ## The words you type are yours too

  `Sonnenaufgang`, `lever du soleil`, `amanecer`, `日の出` — the vocabulary is
  per language and lives with the rest of it in `Reckon.Lexicon`. Each
  language reads its own words and no other's, which is the rule the totalling
  words already follow: `Summe` adds a German sheet up and `sum` does not.

  """

  use Localize.Message.Sigils,
    backend: Reckon.Gettext,
    sigils: [domain: "answers"]

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.Cities
  alias Localize.Duration
  alias Reckon.{Lexicon, Locales, Temporal, Token}

  alias Reckon.Sky.{
    Adjacent,
    Beside,
    Between,
    Day,
    GoldenHour,
    Home,
    Phases,
    Place,
    Side,
    Span,
    Unread
  }

  alias Reckon.Temporal.{HoursFrom, Moment, Window}
  alias Reckon.Tree
  alias Reckon.Tree.Build

  @typedoc "The events this module answers for."
  @type event ::
          :sunrise
          | :sunset
          | :moonrise
          | :moonset
          | :moon_phase
          | :daylight
          | :solar_noon
          | :golden_hour
          | :morning_golden_hour
          | :next_new_moon
          | :next_first_quarter
          | :next_full_moon
          | :next_last_quarter
          | :next_waxing_crescent
          | :next_waxing_gibbous
          | :next_waning_gibbous
          | :next_waning_crescent
          | :last_new_moon
          | :last_first_quarter
          | :last_full_moon
          | :last_last_quarter
          | :last_waxing_crescent
          | :last_waxing_gibbous
          | :last_waning_gibbous
          | :last_waning_crescent
          | :next_solstice
          | :next_june_solstice
          | :next_december_solstice
          | :next_equinox
          | :next_march_equinox
          | :next_september_equinox
          | :last_solstice
          | :last_june_solstice
          | :last_december_solstice
          | :last_equinox
          | :last_march_equinox
          | :last_september_equinox

  @typedoc """
  Where an event is asked about: the time zone of the city it is named for, another
  city with its coordinates, a name that is no place, or one that is several, with a
  way to write one of them.

  """
  @type place ::
          String.t()
          | {:point, {longitude :: float(), latitude :: float()}, String.t()}
          | {:unknown, String.t()}
          | {:several, String.t(), String.t()}

  @type slots :: %{
          date: term() | nil,
          zone: place() | nil,
          locale: Localize.LanguageTag.t() | atom() | binary()
        }

  @phases Phases.events()
  @golden GoldenHour.events()

  # The emoji's sectors, so the name and the picture cannot disagree. Astro
  # picks the emoji by 45° sectors centred on the cardinal phases, which is
  # also where the names belong: a moon 22° past new is still a new moon to
  # look at, and the quarter is a sector rather than an instant nobody's line
  # will land on.
  @phase_names [
    {22.5, :new_moon},
    {67.5, :waxing_crescent},
    {112.5, :first_quarter},
    {157.5, :waxing_gibbous},
    {202.5, :full_moon},
    {247.5, :waning_gibbous},
    {292.5, :last_quarter},
    {337.5, :waning_crescent},
    {360.0, :new_moon}
  ]

  @doc """
  Answers a matched line.

  ### Arguments

  * `event` is the event, as a `{:sky, event, day, place}` tree has it.

  * `slots` are the date and the zone.

  * `options` is a keyword list of options.

  ### Options

  * `:reference_datetime` is the moment the question is asked. `today` is the
    day it falls on in the place being asked about. Defaults to
    `DateTime.utc_now/0`.

  * `:reference_date` is what `today` means everywhere, when no
    `:reference_datetime` is given.

  ### Returns

  * `{:ok, value}` — a `t:DateTime.t/0` on the place's own clock for a rise or
    a set, a sentence for a phase, a `t:Reckon.Temporal.Moment.t/0` for when a
    phase is reached and for the next or the last rise or set, and a `t:Localize.Duration.t/0` for daylight.

  * `{:error, {:no_location, event}}` when the line named no place and the
    reader's zone is unknown.

  * `{:error, {:no_event, event}}` when there is no such event that day, which
    is an ordinary fact of high latitudes rather than a failure: the sun does
    not rise in a polar winter, and the moon skips a day roughly monthly
    everywhere.

  ### Example

      iex> asked_at = [reference_datetime: ~U[2026-06-01 02:00:00Z]]
      iex> {:ok, rise} = Reckon.Sky.evaluate(:moonrise, %{date: nil, zone: "Asia/Tokyo"}, asked_at)
      iex> {DateTime.to_date(rise), rise.time_zone}
      {~D[2026-06-01], "Asia/Tokyo"}

  """
  @spec evaluate(event(), slots(), keyword()) :: {:ok, term()} | {:error, term()}
  def evaluate(event, slots, options \\ [])

  # A phase is the same phase from everywhere the moon is up, so this is the
  # one question that needs no place. Refusing it for want of a location would
  # be refusing to answer something nobody asked about a location.
  def evaluate(:moon_phase, slots, options) do
    with {:ok, moment} <- instant(slots, options) do
      {:ok,
       {:moon_phase, Astro.lunar_phase_at(moment), Astro.illuminated_fraction_of_moon_at(moment)}}
    end
  end

  def evaluate(event, slots, options) when event in @phases do
    Phases.evaluate(event, slots, options)
  end

  def evaluate(event, %{zone: nil}, _options) do
    {:error, {:no_location, event}}
  end

  def evaluate(event, slots, options) when event in @golden do
    with {:ok, {from, to}} <- hours(event, slots, options) do
      HoursFrom.between(from, to)
    end
  end

  # The next may be tomorrow's, so its day is part of the answer.
  def evaluate(event, %{date: side} = slots, options) when side in [:next, :last] do
    with {:ok, at} <- nearest(side, event, slots, options) do
      {:ok, %Moment{at: at}}
    end
  end

  def evaluate(event, slots, options) do
    with {:ok, point} <- Place.coordinates(slots.zone),
         {:ok, date} <- date(slots, options) do
      event
      |> compute(point, date, Place.zone(slots.zone))
      |> report(event)
    end
  end

  @doc false
  # The moment of an event, which of the golden hour is when it begins.
  @spec moment(event(), slots(), keyword()) :: {:ok, term()} | {:error, term()}
  def moment(event, %{zone: zone} = slots, options) when event in @golden and not is_nil(zone) do
    with {:ok, {from, _to}} <- hours(event, slots, options) do
      {:ok, from}
    end
  end

  def moment(event, slots, options) do
    evaluate(event, slots, options)
  end

  @doc false
  # From when until when the golden hour is.
  @spec hours(event(), slots(), keyword()) ::
          {:ok, {DateTime.t(), DateTime.t()}} | {:error, term()}
  def hours(event, %{zone: nil}, _options) do
    {:error, {:no_location, event}}
  end

  def hours(event, %{date: side} = slots, options) when side in [:next, :last] do
    with {:ok, at} <- nearest(side, event, slots, options),
         {:ok, point} <- Place.coordinates(slots.zone) do
      golden(event, point, DateTime.to_date(at), Place.zone(slots.zone))
    end
  end

  def hours(event, slots, options) do
    with {:ok, point} <- Place.coordinates(slots.zone),
         {:ok, date} <- date(slots, options) do
      golden(event, point, date, Place.zone(slots.zone))
    end
  end

  defp golden(event, point, date, zone) do
    case GoldenHour.hours(event, point, date, zone) do
      {:ok, hours} -> {:ok, hours}
      {:error, _reason} when event == :golden_hour -> {:error, {:no_event, :sunset}}
      {:error, _reason} -> {:error, {:no_event, :sunrise}}
    end
  end

  @doc false
  # The time of an event on a date in a place, or both ends of the golden hour.
  @spec on(event(), Date.t(), place()) ::
          {:ok, DateTime.t() | {DateTime.t(), DateTime.t()}} | {:error, term()}
  def on(event, date, place) do
    with {:ok, point} <- Place.coordinates(place) do
      zone = Place.zone(place)

      if event in @golden do
        golden(event, point, date, zone)
      else
        event
        |> compute(point, date, zone)
        |> report(event)
      end
    end
  end

  @doc false
  # The next time an event is, or the last time it was, where the line has no day.
  @spec nearest(:next | :last, event(), slots(), keyword()) ::
          {:ok, DateTime.t()} | {:error, term()}
  def nearest(_side, event, slots, options) when event in @phases do
    with {:ok, %{at: at}} <- Phases.evaluate(event, slots, options) do
      {:ok, at}
    end
  end

  def nearest(_side, event, %{date: side} = slots, options) when side in [:next, :last] do
    nearest(side, event, %{slots | date: nil}, options)
  end

  def nearest(side, event, %{date: nil} = slots, options) do
    now = Keyword.get_lazy(options, :reference_datetime, &DateTime.utc_now/0)

    days =
      if side == :next,
        do: [:today, :tomorrow, :day_after_tomorrow],
        else: [:today, :yesterday, :day_before_yesterday]

    found = Enum.map(days, &moment(event, %{slots | date: {:deictic, &1}}, options))

    refused = Enum.find(found, {:error, {:no_event, event}}, &match?({:error, _reason}, &1))

    Enum.find(found, refused, &(match?({:ok, _at}, &1) and side_of(elem(&1, 1), now) == side))
  end

  def nearest(_side, event, slots, options) do
    moment(event, slots, options)
  end

  defp side_of(at, now) do
    if DateTime.before?(at, now) do
      :last
    else
      :next
    end
  end

  defp compute(:sunrise, point, date, zone) do
    Astro.sunrise(point, date, time_zone: zone)
  end

  defp compute(:sunset, point, date, zone) do
    Astro.sunset(point, date, time_zone: zone)
  end

  defp compute(:moonrise, point, date, zone) do
    Astro.moonrise(point, date, time_zone: zone)
  end

  defp compute(:moonset, point, date, zone) do
    Astro.moonset(point, date, time_zone: zone)
  end

  defp compute(:solar_noon, point, date, zone) do
    with {:ok, noon} <- Astro.solar_noon(point, date) do
      DateTime.shift_zone(noon, zone)
    end
  end

  # From sunrise to sunset, to the minute, since the middle of a city is no closer
  # than that. In a northern midsummer the sun sets after midnight.
  defp compute(:daylight, point, date, zone) do
    with {:ok, rise} <- Astro.sunrise(point, date, time_zone: zone),
         {:ok, set} <- GoldenHour.sunset_after(rise, point, date, zone) do
      {:ok, Duration.new_from_seconds(round(DateTime.diff(set, rise) / 60) * 60)}
    end
  end

  # Astro distinguishes a polar night from a moon that stays up all day. The
  # sheet does not: each is the same answer to the reader, which is that the
  # event they asked about does not happen there that day.
  defp report({:ok, answer}, _event) do
    {:ok, answer}
  end

  defp report({:error, _reason}, :daylight) do
    {:error, {:no_event, :sunrise}}
  end

  defp report({:error, _reason}, event) do
    {:error, {:no_event, event}}
  end

  # `today` is a different day either side of the dateline, so it is read on
  # the clock of the place being asked about rather than on the reader's. It is
  # so whether or not the line says the word: `sunrise in Tokyo` and `sunrise
  # today in Tokyo` are one question.
  defp date(%{date: nil, zone: zone}, options) do
    {:ok, today(Place.zone(zone), options)}
  end

  defp date(%{date: {:counted, _side, from, _count, _unit} = day} = slots, options) do
    with {:ok, date} <- date(%{slots | date: from}, options) do
      {:ok, Day.shift(date, day)}
    end
  end

  # The day of the next solstice is today where that was this morning.
  defp date(%{date: {:sky, event, asked}, zone: zone}, options) do
    zone = Place.zone(zone) || now(options).time_zone

    with {:ok, start} <- Window.at(today(zone, options), ~T[00:00:00], zone),
         {:ok, %Moment{at: at}} <-
           Phases.evaluate(event, asked, Keyword.put(options, :reference_datetime, start)),
         {:ok, there} <- DateTime.shift_zone(at, zone) do
      {:ok, DateTime.to_date(there)}
    end
  end

  defp date(%{date: fields, zone: zone}, options) do
    fields
    |> Temporal.without_zone()
    |> Temporal.resolve(reference_date: today(Place.zone(zone), options))
    |> single_day()
  end

  defp single_day({:ok, resolved}) do
    case Tempo.to_date(resolved) do
      {:ok, date} -> {:ok, date}
      _coarser -> {:error, :not_a_day}
    end
  end

  defp single_day(_unresolved) do
    {:error, :not_a_day}
  end

  defp today(zone, options) do
    case asked_at(options) do
      %DateTime{} = moment -> date_in(moment, zone)
      %Date{} = date -> date
    end
  end

  defp now(options) do
    Keyword.get_lazy(options, :reference_datetime, &DateTime.utc_now/0)
  end

  defp asked_at(options) do
    options[:reference_datetime] || options[:reference_date] || DateTime.utc_now()
  end

  # A phase needs no place, so there may be no zone to read the day in. The
  # moment is on the reader's clock already, and that is the day they mean.
  defp date_in(moment, zone) when is_binary(zone) do
    case DateTime.shift_zone(moment, zone) do
      {:ok, shifted} -> DateTime.to_date(shifted)
      {:error, _reason} -> DateTime.to_date(moment)
    end
  end

  defp date_in(moment, _no_place) do
    DateTime.to_date(moment)
  end

  # A phase asked about today is asked about now — the moon moves half a degree
  # an hour and the reader can see it. A phase asked about a named day has no
  # such instant, so it is read at noon, the middle of the day rather than
  # either edge of it.
  defp instant(%{date: nil}, options) do
    case asked_at(options) do
      %DateTime{} = moment -> DateTime.shift_zone(moment, "Etc/UTC")
      %Date{} = date -> noon(date)
    end
  end

  defp instant(slots, options) do
    with {:ok, date} <- date(slots, options) do
      noon(date)
    end
  end

  # UTC has no ambiguous hour and no gap, so the two other things `DateTime`
  # can say about a wall clock cannot arise here. They are folded into the
  # refusal rather than left to escape as a shape the caller never expects.
  defp noon(date) do
    case DateTime.new(date, ~T[12:00:00], "Etc/UTC") do
      {:ok, date_time} -> {:ok, date_time}
      _other -> {:error, :not_a_day}
    end
  end

  @doc false
  # What the moon looks like at an angle from the sun, with so much of it lit.
  @spec phase_in_words(number(), number(), Locales.tag()) :: String.t()
  def phase_in_words(angle, illuminated, locale) do
    phase = phase_name(angle, locale)
    moon = Astro.lunar_phase_emoji(angle)
    lit = lit_percentage(illuminated, locale)

    Reckon.Gettext.in_language(locale, fn -> ~t"#{phase} #{moon} · #{lit} lit" end)
  end

  # A whole name per phase rather than a word assembled from `waxing` and
  # `crescent`. The two halves agree in French and disagree in German, and a
  # file that joins them has decided a grammatical question in a language it
  # was not written in.
  defp phase_name(phase, locale) do
    {_ceiling, name} = Enum.find(@phase_names, fn {ceiling, _name} -> phase < ceiling end)

    Reckon.Gettext.in_language(locale, fn -> phase_message(name) end)
  end

  defp phase_message(:new_moon) do
    ~t"New moon"
  end

  defp phase_message(:waxing_crescent) do
    ~t"Waxing crescent"
  end

  defp phase_message(:first_quarter) do
    ~t"First quarter"
  end

  defp phase_message(:waxing_gibbous) do
    ~t"Waxing gibbous"
  end

  defp phase_message(:full_moon) do
    ~t"Full moon"
  end

  defp phase_message(:waning_gibbous) do
    ~t"Waning gibbous"
  end

  defp phase_message(:last_quarter) do
    ~t"Last quarter"
  end

  defp phase_message(:waning_crescent) do
    ~t"Waning crescent"
  end

  # CLDR's percent, so a German sheet writes `29 %` with its non-breaking
  # space and an English one writes `29%` without.
  defp lit_percentage(fraction, locale) do
    case Localize.Number.to_string(fraction,
           locale: locale,
           format: :percent,
           fractional_digits: 0
         ) do
      {:ok, formatted} -> formatted
      {:error, _reason} -> "#{round(fraction * 100)}%"
    end
  end

  @doc """
  Recognises a line asking for a sun or moon event.

  ### Arguments

  * `tokens` are the tokens for one line.

  * `options` is a keyword list of options.

  ### Options

  * `:zone` is the reader's own IANA zone, used when the line names no place.

  * `:locale` is the locale the answer is written in.

  ### Returns

  * `{:ok, tree}` with a `{:sky, event, day, zone}` when the line names an event.

  * `{:error, {:unexpected, source}}` when the line says more than one answer has, as
    `sunset in Berlin, Paris and Rome` does, or

  * `:error` otherwise, which is the common case — the line is then parsed as
    an ordinary expression.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("sunrise tomorrow in Chicago", locale: english)
      iex> Reckon.Sky.match(tokens, locale: english)
      {:ok, {:sky, :sunrise, {:relative, :day, 1}, "America/Chicago"}}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {:ok, tokens} = Reckon.Tokenizer.tokenize("19 + 22", locale: english)
      iex> Reckon.Sky.match(tokens, locale: english)
      :error

  """
  @spec match([Token.t()], keyword()) ::
          {:ok, Reckon.Tree.t()} | {:error, {:unexpected, String.t()}} | :error
  def match(tokens, options) when is_list(tokens) do
    locale = Keyword.fetch!(options, :locale)

    if named?(tokens, locale) do
      with {:ok, node} <- wanted(Span.wanted(tokens, locale), tokens, options),
           {:ok, node} <- without_a_time(node, Enum.find(tokens, &timed?/1)) do
        somewhere(node)
      end
    else
      :error
    end
  end

  # The moon is in the same phase over every place, so none is needed.
  defp somewhere({:sky, :moon_phase, day, _place}) do
    {:ok, {:sky, :moon_phase, day, nil}}
  end

  # A place that is not known, or that is several, is no part of a tree.
  defp somewhere(node) do
    node
    |> Tree.nodes()
    |> Enum.find_value({:ok, node}, &nowhere/1)
  end

  defp nowhere({:sky, _event, _day, {:unknown, place}}) do
    {:error, {:unknown_place, place}}
  end

  defp nowhere({:sky, _event, _day, {:several, place, example}}) do
    {:error, {:several_places, place, example}}
  end

  defp nowhere(_somewhere) do
    nil
  end

  # `sunset tomorrow at 5pm` says when it is, and the sun does not go by that.
  defp without_a_time(node, nil) do
    {:ok, node}
  end

  defp without_a_time(_node, %Token{source: source}) do
    {:error, {:unexpected, source}}
  end

  defp timed?(%Token{kind: :temporal, value: value}) do
    match?({:at, _day, _time}, value) or (is_map(value) and is_map_key(value, :hour))
  end

  defp timed?(_token) do
    false
  end

  # `sunset in Berlin in Tokyo time`, `day length in Berlin in minutes`
  defp wanted(nil, tokens, options) do
    locale = Keyword.fetch!(options, :locale)

    # The two ends share a place, and the reader's own is theirs only where the line has
    # none, so neither is read with it.
    apart =
      options
      |> Keyword.put(:home, Home.of(options))
      |> Keyword.delete(:zone)

    read = &one(&1, apart)

    with :error <- Span.match(tokens, locale, read, home(Keyword.get(options, :zone))) do
      one(tokens, options)
    end
  end

  defp wanted({tokens, target}, _tokens, options) do
    with {:ok, node} <- match(tokens, options) do
      {:ok, {:convert, node, target}}
    end
  end

  defp one(tokens, options) do
    locale = Keyword.fetch!(options, :locale)
    words = words_of(tokens)

    # `Sonnenaufgang`, `lever du soleil`, `月の出` — the vocabulary is the
    # reader's, and lives with the rest of it in `Reckon.Lexicon`.
    case Lexicon.sky_events(words, locale) do
      [] -> phase(tokens, words, options)
      [{event, form}] -> event_said(event, in_its_name(tokens, form), options)
      [_event, {_another, form} | _rest] -> {:error, {:unexpected, form}}
    end
  end

  # The `Morgen` of `goldene Stunde am Morgen` is no tomorrow, and the `ora` of `ora dorata`
  # no moment. Of two, `morgen goldene Stunde am Morgen`, the last is in the name.
  defp in_its_name(tokens, form) do
    named = String.split(form)

    tokens
    |> Enum.reverse()
    |> Enum.split_while(&(not of_the_name?(&1, named)))
    |> case do
      {_all, []} -> tokens
      {later, [token | before]} -> Enum.reverse(before, [as_a_word(token) | Enum.reverse(later)])
    end
  end

  defp of_the_name?(%Token{kind: kind, source: source}, named) do
    words = String.split(String.downcase(source))

    kind == :temporal and match?([_ | _], words) and Enum.all?(words, &(&1 in named))
  end

  defp as_a_word(token) do
    %{token | kind: :word, value: token.source, alternatives: []}
  end

  @doc false
  # Whether a line names the sun or the moon.
  @spec named?([Token.t()], Locales.tag()) :: boolean()
  def named?(tokens, locale) do
    words = words_of(tokens)

    match?([_ | _], Lexicon.sky_events(words, locale)) or Phases.named?(words, locale)
  end

  @doc false
  # Whether a line names a phase of the moon or a solstice, and nothing that needs a place.
  @spec phase?([Token.t()], Locales.tag()) :: boolean()
  def phase?(tokens, locale) do
    words = words_of(tokens)

    Phases.named?(words, locale) and match?([], Lexicon.sky_events(words, locale))
  end

  @doc false
  # How many tokens name the sun or the moon at the head of them, and 0 where none does.
  @spec event_length([Token.t()], Locales.tag()) :: non_neg_integer()
  def event_length(tokens, locale) do
    words = words_of(tokens)

    words
    |> Lexicon.sky_events(locale)
    |> Enum.find_value(phase_length(words, locale), fn {_event, form} ->
      case after_form(words, without_spaces(form)) do
        {:ok, count} -> count
        :error -> nil
      end
    end)
  end

  # The fewest words that name a phase, and of which the first is one.
  defp phase_length(words, locale) do
    Enum.find(1..length(words)//1, 0, fn count ->
      [_first | others] = taken = Enum.take(words, count)

      Phases.named?(taken, locale) and not Phases.named?(others, locale)
    end)
  end

  @doc false
  # Whether a line says when the sun or the moon does something, and does not only have
  # the word in the name of something else: `sunrise every Monday`, and not `sunrise yoga
  # every Monday`.
  @spec time_of?([Token.t()], Locales.tag()) :: boolean()
  def time_of?(tokens, locale) do
    words = words_of(tokens)

    words
    |> Lexicon.sky_events(locale)
    |> Enum.any?(fn {_event, form} ->
      form = without_spaces(form)

      Enum.any?(0..(length(words) - 1)//1, &on_its_own?(Enum.drop(tokens, &1), form, locale))
    end) or phase_on_its_own?(tokens, words, locale)
  end

  # `full moon every month`, and not `full moon party every month`.
  defp phase_on_its_own?(tokens, words, locale) do
    Phases.named?(words, locale) and
      Enum.any?(0..(length(words) - 1)//1, fn index ->
        [_first | _more] = named = Enum.drop(words, index)
        count = phase_length(named, locale)

        count > 0 and not another_name?(Enum.at(tokens, index + count), locale)
      end)
  end

  # Whether the tokens open with the event, and with no more of a name behind it.
  defp on_its_own?(tokens, form, locale) do
    case after_form(words_of(tokens), form) do
      {:ok, count} -> not another_name?(Enum.at(tokens, count), locale)
      :error -> false
    end
  end

  # How many words the form takes that the words open with.
  defp after_form(words, form) do
    said = Enum.scan(words, &(&2 <> &1))

    case Enum.find_index(said, &(without_spaces(&1) == form)) do
      nil -> :error
      index -> {:ok, index + 1}
    end
  end

  defp without_spaces(text) do
    String.replace(text, " ", "")
  end

  defp another_name?(%Token{kind: :word, source: source}, locale) do
    word = String.downcase(source)

    not (Lexicon.every?(word, locale) or String.length(word) < 3)
  end

  defp another_name?(_token, _locale) do
    false
  end

  defp words_of(tokens) do
    Enum.map(tokens, &String.downcase(String.trim(&1.source)))
  end

  defp phase(tokens, words, options) do
    locale = Keyword.fetch!(options, :locale)

    if Phases.named?(words, locale) do
      with :error <- beside(tokens, options) do
        phase_or_there(tokens, options)
      end
    else
      :error
    end
  end

  # `full moon at 9am` says when it is, and the moon does not go by that. `full moon party at
  # 9am` is a party.
  defp phase_at_a_time(tokens, options) do
    {times, others} = Enum.split_with(tokens, &timed?/1)
    at = options |> Keyword.fetch!(:locale) |> Lexicon.at() |> List.flatten()
    others = Enum.reject(others, &(&1.said == :at or String.downcase(&1.source) in at))

    case {times, Phases.match(others, nil, options)} do
      {[time | _more], {:ok, _phase}} -> {:error, {:unexpected, time.source}}
      _no_time -> :error
    end
  end

  defp event_said(event, tokens, options) do
    with :error <- beside(tokens, options) do
      case Phases.name(words_of(tokens), Keyword.fetch!(options, :locale)) do
        nil -> asked(event, tokens, options)
        name -> on_a_phase(event, tokens, name, options)
      end
    end
  end

  # `sunset in Berlin on the summer solstice`, whose day is that of the solstice there. `the
  # day after the summer solstice` is another day.
  defp on_a_phase(event, tokens, name, options) do
    case Phases.runs(tokens, options) do
      [{before, phase, rest} | _shorter] ->
        event
        |> asked_of_a_day(before ++ rest, options)
        |> on_day_of(phase, name, options)

      [] ->
        {:error, {:unexpected, name}}
    end
  end

  defp asked_of_a_day(event, tokens, options) do
    if Enum.any?(tokens, &(&1.value in [:before, :after])) do
      :error
    else
      asked(event, tokens, options)
    end
  end

  defp on_day_of({:ok, {:sky, event, nil, place}}, phase, _name, options) do
    with {:ok, day} <- Phases.match(phase, Place.zone(place), options) do
      {:ok, {:sky, event, day, place}}
    end
  end

  defp on_day_of({:error, _reason} = refused, _phase, _name, _options) do
    refused
  end

  defp on_day_of(_another_day, _phase, name, _options) do
    {:error, {:unexpected, name}}
  end

  defp phase_or_there(tokens, options) do
    with :error <- Phases.match(tokens, nil, options),
         :error <- Between.match(tokens, options),
         :error <- phase_there(tokens, options) do
      phase_at_a_time(tokens, options)
    end
  end

  # `full moon in Berlin` is when it is anywhere, on the clock there, and `full moon in
  # Paris and Berlin` on both.
  defp phase_there(tokens, options) do
    with {:ok, zones, others} <- places_apart(tokens) do
      zones
      |> Enum.map(&phase_in(&1, others, options))
      |> together()
    end
  end

  defp phase_in(%Token{value: %{name: zone}}, tokens, options) do
    with {:ok, event} <- Phases.match(tokens, zone, options) do
      {:ok, {:convert, event, {:zone, zone}}}
    end
  end

  defp together([one]) do
    one
  end

  defp together([one | others]) do
    with {:ok, one} <- one,
         {:ok, others} <- together(others) do
      {:ok, {:together, one, others}}
    end
  end

  # The places of a line, and the line without them.
  defp places_apart(tokens) do
    tokens = in_each(tokens)

    case Enum.split_while(tokens, &(not place?(&1))) do
      {_tokens, []} ->
        :error

      {before, rest} ->
        {places, rest} = Enum.split_while(rest, &(place?(&1) or link?(&1)))

        if match?(%Token{value: value} when value in [:to, :of_reversed], List.last(before)) do
          {:ok, Enum.filter(places, &place?/1), Enum.drop(before, -1) ++ rest}
        else
          {:ok, Enum.filter(places, &place?/1), before ++ without_of(rest)}
        end
    end
  end

  # `à Paris et à Berlin`
  defp in_each([link, %Token{value: :to} = to, place | rest]) do
    if link?(link) and place?(place) do
      [link | in_each([place | rest])]
    else
      [link | in_each([to, place | rest])]
    end
  end

  defp in_each([token | rest]) do
    [token | in_each(rest)]
  end

  defp in_each([]) do
    []
  end

  defp place?(%Token{kind: kind, value: value}) do
    kind == :zone and match?(%{name: _zone}, value)
  end

  defp link?(%Token{value: value, source: source}) do
    value in [:intersect, :comma] or source in [",", "、"]
  end

  # `ベルリンの満月`
  defp without_of([%Token{value: :of_reversed} | rest]) do
    rest
  end

  defp without_of(tokens) do
    tokens
  end

  defp beside(tokens, options) do
    Beside.match(tokens, Keyword.fetch!(options, :locale), &one(&1, options))
  end

  # `sunset dinner in Paris €50` is what the dinner cost.
  defp asked(event, tokens, options) do
    if Enum.any?(tokens, &(&1.kind == :money)) do
      :error
    else
      question(event, tokens, options)
    end
  end

  defp question(event, tokens, options) do
    locale = Keyword.fetch!(options, :locale)
    {date, tokens, rest} = date_said(tokens, locale)
    {event, date} = part_said(event, date)
    place = place(tokens, locale, Home.of(options)) || home(Keyword.get(options, :zone))

    case unread(event, place, rest, options) do
      nil -> {:ok, {:sky, event, date || side(event, tokens, locale), place}}
      %Token{source: source} -> {:error, {:unexpected, source}}
    end
  end

  defp side(event, tokens, locale)
       when event in [
              :sunrise,
              :sunset,
              :moonrise,
              :moonset,
              :solar_noon | @golden
            ] do
    Side.said(tokens, locale)
  end

  defp side(_event, _tokens, _locale) do
    nil
  end

  # `golden hour tomorrow morning`
  defp part_said(event, {:day_part, part, day}) when event in @golden do
    if part == :morning do
      {:morning_golden_hour, day}
    else
      {event, day}
    end
  end

  defp part_said(event, date) do
    {event, date}
  end

  # The day, the line to find a place in and what is left of it without the day. The
  # date stays for the place, whose name ends where the date begins.
  defp date_said(tokens, locale) do
    case Day.take(tokens, locale) do
      {:ok, day, rest} ->
        {day, rest, rest}

      :error ->
        date = Enum.find(tokens, &(&1.kind == :temporal))

        {date && Build.moment(date.value), tokens, List.delete(tokens, date)}
    end
  end

  # A place that is not known is refused by its name.
  defp unread(event, {:unknown, _name}, _tokens, _locale) when event != :moon_phase do
    nil
  end

  defp unread(event, {:several, _name, _example}, _tokens, _locale)
       when event != :moon_phase do
    nil
  end

  defp unread(_event, place, tokens, options) do
    Unread.first(tokens, place, options)
  end

  # The reader's zone tells the time everywhere on a sheet, but it only says
  # where they are if IANA gives it a city. `Etc/UTC` is no place at all here,
  # so the line asks for one rather than complaining about a name the reader
  # never typed.
  defp home(zone) when is_binary(zone) do
    case Cities.coordinates(zone) do
      {:ok, _point} -> zone
      :error -> nil
    end
  end

  defp home(_zone) do
    nil
  end

  # Three ways a line can say where, in the order they are trusted.
  #
  # A zone token is one the tokenizer already resolved — `Chicago` became
  # `America/Chicago` on the way in, by the same table that reads `6pm Sydney
  # in Chicago`.
  #
  # Otherwise a place is whatever follows `in`, looked up among every city
  # IANA names a zone for, and then among every larger one.
  #
  # And a place that cannot be found is `{:unknown, name}` rather than
  # nothing, because nothing would fall through to the reader's own city and
  # answer confidently for Sydney a question that named Longyearbyen.
  #
  # A state or a country beside a city says which of the name it is.
  defp place(tokens, locale, home) do
    places = places(tokens, Locales.language(locale), locale)

    case Enum.find_value(places, &Place.read(&1, locale)) do
      {place, _name, _count} ->
        place

      nil ->
        beside_event(Adjacent.city(tokens, locale, home)) ||
          one_place(tokens, locale, home) ||
          of_particles(places, Locales.language(locale), locale, home)
    end
  end

  # What a place may be at the head of: what follows `in`, and what is a zone. In
  # Japanese it is any word, since what says that it is a place comes after it.
  defp places([], _language, _locale) do
    []
  end

  defp places([_token | rest] = tokens, language, locale) when trait?(language, :particles) do
    [tokens | places(rest, language, locale)]
  end

  defp places([_first | rest] = tokens, language, locale) do
    cond do
      preposition?(hd(tokens), locale) -> [rest | places(rest, language, locale)]
      hd(tokens).kind == :zone -> [tokens | places(rest, language, locale)]
      true -> places(rest, language, locale)
    end
  end

  # `札幌の日の入り`
  defp of_particles(places, language, locale, home) when trait?(language, :particles) do
    Enum.find_value(places, fn tokens ->
      tokens
      |> Token.runs(Place.longest(locale))
      |> Enum.find_value(&before_event(&1, tokens, locale, home))
    end)
  end

  defp of_particles(_places, _language, _locale, _home) do
    nil
  end

  defp before_event({name, count}, tokens, locale, home) do
    if match?([%Token{value: :of_reversed}, _event | _rest], Enum.drop(tokens, count)) do
      known(Place.named(name, locale, home))
    end
  end

  defp known({:unknown, _name}) do
    nil
  end

  defp known(place) do
    place
  end

  defp one_place(tokens, locale, home) do
    case Enum.find(tokens, &(&1.kind == :zone)) do
      %Token{value: %{name: zone}, source: name} ->
        in_zone(name, zone, tokens, locale, home)

      %Token{value: zone, source: name} when is_binary(zone) ->
        in_zone(name, zone, tokens, locale, home)

      _no_zone_token ->
        named_place(tokens, locale, home)
    end
  end

  # `Grenoble, France` is the city, where France alone is no one place, and `Paris,
  # Texas` is not in France.
  defp in_zone(name, zone, tokens, locale, home) do
    case {Place.in_zone(name, zone, locale, home), word_after(tokens)} do
      {{:unknown, _name} = unknown, _word} ->
        city_before(named_place(tokens, locale, home), unknown, zone)

      {place, nil} ->
        place

      {_place, word} ->
        {:unknown, "#{name}, #{word}"}
    end
  end

  defp city_before({:point, _coordinates, zone} = city, _unknown, zone) do
    city
  end

  defp city_before(_no_city, unknown, _zone) do
    unknown
  end

  # The name of a state or a country that no time zone is known for.
  defp word_after(tokens) do
    case Enum.drop_while(tokens, &(&1.kind != :zone)) do
      [_zone, %Token{source: ","}, %Token{kind: :word, source: word} | _rest] -> word
      _no_word -> nil
    end
  end

  defp named_place(tokens, locale, home) do
    case Enum.drop_while(tokens, &(not preposition?(&1, locale))) do
      [_preposition, first | following] ->
        named = [first | following]

        of_no_other(lookup(named, locale, home), named, locale)

      _nothing_after_it ->
        nil
    end
  end

  defp beside_event({place, _name, _index, _count}) do
    place
  end

  defp beside_event(nil) do
    nil
  end

  # `Portland, Nowhere` is no Portland that is known, and `New Salem, North Dakota` is one
  # name.
  defp of_no_other({:unknown, _name} = unknown, _tokens, _locale) do
    unknown
  end

  defp of_no_other(place, tokens, locale) do
    case Enum.split_while(tokens, &(&1.source != ",")) do
      {named, [_comma, %Token{kind: :word, source: word} | _rest]} ->
        if whole?(tokens, locale) do
          place
        else
          {:unknown, Enum.map_join(named, " ", & &1.source) <> ", " <> word}
        end

      _no_word ->
        place
    end
  end

  defp whole?(tokens, locale) do
    tokens
    |> Token.runs(Cities.maximum_length(locale))
    |> Enum.any?(fn {name, _count} ->
      String.contains?(name, ",") and match?({:ok, _zone}, Cities.resolve(name, locale))
    end)
  end

  # The role, not the word, so `Sonnenaufgang in Tokio` and `lever du soleil à
  # Tokyo` reach this the same way — even though the events themselves are
  # only named in English so far.
  defp preposition?(%Token{kind: :keyword, source: source}, locale) do
    Lexicon.role(String.downcase(source), locale) == {:ok, :to}
  end

  defp preposition?(_token, _locale) do
    false
  end

  # Matched in lower case and reported as typed. The reader wrote `Atlantis`
  # and the message that comes back should say `Atlantis`.
  defp lookup(tokens, locale, home) do
    name = words(tokens)

    tokens
    |> Token.runs(Cities.maximum_length(locale))
    |> Enum.find_value({:unknown, name}, &place_named(&1, name, locale, home))
  end

  # `Port Moresby`, `Ho Chi Minh City` and `New Salem, North Dakota` are each
  # one name in several words, so the longest run that is a name wins. A city
  # that no zone is named for has to be the whole name, since there are thousands
  # and `Ho Chi Minh Citie` begins with one.
  defp place_named({run, _count}, name, locale, home) do
    case Place.named(run, locale, home) do
      {:unknown, _name} -> nil
      zone when is_binary(zone) -> zone
      place -> whole_name(place, run, name)
    end
  end

  defp whole_name(place, run, name) do
    if String.starts_with?(run, name) do
      place
    end
  end

  # The name to report when nothing matched: the words the reader typed, and
  # not the punctuation or the date that may follow them.
  defp words(tokens) do
    {leading, rest} = Enum.split_while(tokens, &(&1.kind == :word))

    leading
    |> without_date_particle(rest)
    |> or_first(rest)
    |> Enum.map_join(" ", &String.trim(&1.source))
  end

  # `MAD` is money to the tokenizer and the `St` of `St Albans` is a stone, and the
  # reader still named a place.
  defp or_first([], [first | rest]) do
    [first | Enum.take_while(rest, &(&1.kind == :word))]
  end

  defp or_first(leading, _rest) do
    leading
  end

  # A word standing immediately before a date is introducing that date rather
  # than continuing the name. English stops on its own, because `on` carries a
  # role and arrives as a keyword; French `le`, German `am` and Spanish `el`
  # carry none and arrive as ordinary words, so the run read straight through
  # them and the message came back as `Nulleparte le`, `Nirgendwo am` and
  # `Ningunaparte el` — the reader's own word, with a particle stuck to it.
  #
  # Only the last word goes, and only when a name is left without it, so a
  # name of several words keeps every one: `Ho Chi Minh City` is followed by a
  # keyword rather than a date and never reaches here at all.
  defp without_date_particle([_first, _second | _more] = leading, [
         %Token{kind: :temporal} | _rest
       ]) do
    Enum.drop(leading, -1)
  end

  defp without_date_particle(leading, _rest) do
    leading
  end
end
