# Changelog

All notable changes to this project will be documented in this file. This project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [v0.1.0] — 2026-12-29

### Highlights

The first release, taken from LocalizePad. See the [README](https://hexdocs.pm/reckon/readme.html) for the full documentation.

* `Reckon.calculate/2` answers a line of prose with a calculation in it, in English, German, French, Spanish, Italian or Japanese.

* `Reckon.parse/2` returns the tree of a line, a `Reckon.Tree`, which is the same in every language. The [grammar](https://hexdocs.pm/reckon/grammar.html) lists every phrase that is read.

* `Reckon.evaluate/2` answers a tree that a host has made or changed, and `Reckon.Tree.prewalk/2` changes one.

* `Reckon.Sheet` answers lines that refer to each other, with names, totals, trips, and Markdown in and out.

* `reckon` is an escript that answers a line, a sheet from standard input or an interactive session, `Reckon.Repl`.

* Reads numbers, units, money, rates, dates, times, time zones, holidays, working days, recurrences, and the sun and moon.

* Reads the time and the sun in a city by its name, with its state or country where several have it: `time in San Jose, California`.
