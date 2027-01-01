# Reckon

Reckon is a calculator that reads a line the way somebody would write it, in their own language. `$25/hour * 14 hours` is an amount of money, `1.234,5 Meter in Kilometer` is a distance to a German reader, and `3 weeks from Tuesday` is a date. It is the engine behind [LocalizePad](https://pad.elixir-localize.com), without the web application.

## Features

* **Reads a language, and does not only format in it** — English, German, French, Spanish, Italian and Japanese, each with its own number format, names and phrasing.

* **Knows which English** — a locale is a language tag, so `3/4/2026` is 3 April to an `en-AU` reader and March 4 to an `en-US` one.

* **Units, money and rates** — conversions, percentages, sales tax, loans, currencies and rates such as `$30/day is what per year`.

* **Dates, times and time zones** — `6pm Sydney in Chicago`, `21st day of the year`, working days, and recurrences such as `every Friday the 13th`.

* **Holidays and the calendar** — `days until Easter 2028`, `every Christmas`, Mother's Day on the date of the reader's own territory, week numbers and leap years.

* **The sun and moon** — sunrise, sunset, the phases of the moon, solstices and equinoxes, for a place named in the reader's language.

* **A command line** — `reckon "3 weeks from Tuesday"`, a sheet from standard input, or an interactive session.

* **Sheets** — lines that refer to each other by name or number, with totals, averages and trips, and Markdown in and out.

* **Never raises** — a line with no calculation in it is prose, and a line that cannot be answered says why.

## Supported Elixir and OTP versions

Requires **Elixir 1.20** or later on **OTP 27** or later.

## Installation

```elixir
def deps do
  [
    {:reckon, "~> 0.2"}
  ]
end
```

Reckon starts only an empty supervisor and reads no configuration of its own, but three of the libraries under it need some. Without the first two, nothing fails: the answers are wrong or missing instead.

```elixir
# The locales you read. Their data is downloaded.
config :localize, supported_locales: [:en, :"en-GB", :"en-AU", :de, :fr, :es, :it, :ja]

# A time zone database. Localize's knows a fixed offset, such as `6pm GMT+2`,
# and asks `tz` for the rest.
config :elixir, :time_zone_database, Localize.TimeZoneDatabase
config :localize, :time_zone_database, Tz.TimeZoneDatabase

# Only if you do not want exchange rates, or start the retriever yourself.
config :ex_money, auto_start_exchange_rate_service: false
```

Fetch the locale data, and the dictionaries that find the words in a line of Japanese, in development and when you build a release:

```bash
mix localize.download_locales
```

```bash
mix unicode.string.download.dictionaries
```

The sun and the moon are answered for the city that is named, and `time in Sapporo` is that of the city. A name that several cities have is the one in your own country, which your `:zone` or a region such as `en-GB` says. Where neither does, or your country has several, it is refused until the state or the country is beside it: `Springfield, Illinois`. A city that no time zone is named for, such as Munich, needs its coordinates, which [Almanac](https://hexdocs.pm/almanac/places.html) reads with `exqlite`. Without it `sunset in Munich` and `time in Sapporo` are refused. It has the cities of 100,000 people and more, and the capitals:

```elixir
{:exqlite, "~> 0.44"}
```

Almanac includes data from OpenStreetMap, which an application that ships it has to credit.

Exchange rates come from [Money](https://hexdocs.pm/ex_money), which needs an [Open Exchange Rates](https://openexchangerates.org) app id. Without one, a line that converts a currency is refused and everything else is answered.

### Starting it yourself

The `:reckon` application registers [units that CLDR does not have](https://hexdocs.pm/reckon/Reckon.OwnUnits.html), such as `100 PS in kW`, with Localize, so `:localize` has to be started before it. As ordinary dependencies they are started in that order. An application that starts `Localize.Supervisor` in its own supervision tree sets `runtime: false` on `:localize` and `:reckon`, and calls `Reckon.OwnUnits.register/0` once that supervisor is up. Without that call those units are refused and every other line is answered.

## Quick start

`Reckon.calculate/2` answers one line:

```elixir
iex> Reckon.calculate("$25/hour * 14 hours", locale: :en)
{:ok, "$350.00"}
iex> Reckon.calculate("1.234,5 Meter in Kilometer", locale: :de)
{:ok, "1,2345 Kilometer"}
iex> Reckon.calculate("20 % von 700")
{:ok, "140"}
iex> Reckon.calculate("a note to myself", locale: :en)
{:error, :no_expression}
```

With no `:locale` the line is read in the language it is written in, among those you have configured, and in the current locale where its words do not say.

A line about time is read now, in UTC, unless you say when and where the reader is:

```elixir
iex> moment = ~U[2026-06-15 20:00:00Z]
iex> Reckon.calculate("today + 3 weeks", locale: :en, reference_datetime: moment)
{:ok, "July 6, 2026"}
iex> Reckon.calculate("today", locale: "en-AU", reference_datetime: moment, zone: "Australia/Sydney")
{:ok, "16 June 2026"}
```

A sheet is several lines, read from the top. A line can use the names declared above it:

```elixir
iex> sheet = Reckon.Sheet.new("hotel = $120\nhotel * 3\nsum", locale: :en)
iex> Enum.map(sheet.lines, & &1.formatted)
["$120.00", "$360.00", "$360.00"]
```

## On the command line

Reckon is also an escript, which holds everything it needs and has only to find Erlang where it is run. Install it from hex:

```bash
mix escript.install hex reckon
```

Or build it from a checkout, which leaves `./reckon` there:

```bash
MIX_ENV=prod mix escript.build
```

It answers a line, or a sheet from standard input:

```bash
reckon "1 hour before sunset in Munich"
```

```bash
reckon "1.234,5 Meter in Kilometer"
```

```bash
printf 'hotel = $120\nhotel * 3\n' | reckon
```

A line that converts a currency needs an [Open Exchange Rates](https://openexchangerates.org) app id in the environment variable `OPEN_EXCHANGE_RATES_APP_ID`. The rates are asked for the first time a line needs one, and no other line uses the network.

With neither, on a terminal, it starts a session in which each line can use the ones above it. `@2` is the answer to the second, `help` says what else it takes, and the lines are kept in `~/.reckon_history`. A line is read in the language it is written in, and a session in that of the machine, unless `--locale` gives another. The time zone is that of the machine unless `--zone` does.

The first run unpacks the escript into the user's cache folder, about 70 MB, which takes a few seconds; a new build replaces it. An application that uses Reckon can start the same session with [`Reckon.Repl.start/1`](https://hexdocs.pm/reckon/Reckon.Repl.html#start/1).

## When a line is refused

The reason is a term, and `Reckon.Refusal.message/2` puts the ones a reader can act on into their own language. For the others it answers `nil`, since most lines without an answer are only prose.

```elixir
iex> {:error, reason} = Reckon.calculate("sunrise", locale: :en)
iex> reason
{:no_location, :sunrise}
iex> Reckon.Refusal.message(:no_expression, locale: :en)
nil
```

Each refused line is also a `:telemetry` event, which carries the shape of the line and never its text. See [Reckon.Telemetry](https://hexdocs.pm/reckon/Reckon.Telemetry.html).

## What is public

`Reckon.calculate/2`, `Reckon.parse/2`, `Reckon.evaluate/2`, and the modules listed under Sheets, Presentation and Grammar in the documentation. The modules under Internals can change in any release.

## Documentation

* [Reckon](https://hexdocs.pm/reckon/Reckon.html) — one line at a time.

* [Reckon.Sheet](https://hexdocs.pm/reckon/Reckon.Sheet.html) — several lines, with names, totals and trips.

* [Grammar](https://hexdocs.pm/reckon/grammar.html) — every phrase that is read, in each language, with the tree it makes.

* [Reckon.Highlight](https://hexdocs.pm/reckon/Reckon.Highlight.html) — the parts of a line, for an editor to colour.

* [Changelog](https://hexdocs.pm/reckon/changelog.html) — what changed in each release.

Full API documentation is on [HexDocs](https://hexdocs.pm/reckon).

## License

Apache License 2.0, and the Unicode License v3 for the words taken from the Unicode CLDR. See [LICENSE.md](https://github.com/elixir-localize/reckon/blob/v0.2.1/LICENSE.md).
