# Changelog

All notable changes to this project will be documented in this file. This project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [v0.1.1] — Unreleased

### Breaking changes

* `Reckon.calculate/2`, `parse/2` and `evaluate/2` return `{:error, {:unsupported, language}}` for a `:locale` that is not read or not configured, and `{:error, :unknown_locale}` for one that is no locale.

### Added

* `Reckon.calculate/2`, `parse/2` and the `reckon` command read a line in the language it is written in where no `:locale` is given. The current locale is used where the words do not say.

* Italian reads what the other languages do, such as `un lunedì sì e uno no`, `dalle 9 ad adesso`, `20 € al chilo` and `le 18 di Berlino a Tokyo`.

* `sunset in Birmingham` is the one in the reader's own country, by the `:zone` or a region such as `en-GB`. Without either it is asked which is meant.

* `Reckon.Highlight.line/2` and `lines/2` take a `:zone`, so that such a city has the colour of a place where the sheet answers for it.

* `how many dollars is €100` converts the money, and `what time is it` is the time, in every language.

* `€50 a month` is read from one word, `50 € monatlich`, `mensuels`, `mensuales` and `mensili`.

* `solar noon in Munich` is when the sun is highest, `:solar_noon` in the tree, and `full moon in Berlin` is on the clock there.

* `meeting at 9am and dinner at 6pm tomorrow` is both times, and `Mondays at 9am and 5pm` is a repeat with two.

### Fixed

* `every Monday 9 to 5` was the 9th of a month, and `los lunes de 9 a 18` was 18:00 alone. Two numbers after a day are hours.

* `gym Mondays at 9am` was 9:00 AM with no day, and `gimnasio los lunes a las 9` was the next Monday alone.

* `hours between 9am and 5pm` was refused, in every language, and `solar noon in Munich` was 12:00.

* `second half of 2027` was the number 2027 in German and Spanish, and `first working day of June` was refused in French, Spanish and Italian.

* `los lunes a las 9` is every Monday, `tres viernes` and `3 jours ouvrables` alone are refused, and `月の最終営業日` is the last working day of the month.

* `when it's 6pm in Birmingham what time is it in Tokyo`, `Birmingham sunset`, `ora di Palermo` and `heure de Lille` were refused, and are read as they are for Berlin.

* `18:00 réunion` was 18:00 on the island of Réunion, in five languages. In small letters it is a meeting.

* `alle 18 cena`, `um 18` and `18h dîner` were a number or a length, and are hours. `dalle 9 alle 18 domani` is on that day.

* Spanish `a las 18` was the number 18, and is an hour, as in `de las 9 a las 18`. `a las 9 mañana` is tomorrow and not today.

* `6pm birmingham in Tokyo` left Birmingham out. A city after an hour is read in small letters, unless its name is another word, as `reading` is.

* `puesta de sol en Córdoba` and `18:00 Córdoba en Chicago` were Argentina's to a reader in Spain, and `sunset in London, Canada` was refused.

* `tramonto a Palermo` is in Italy, and `Birmingham, UK` is read, with Almanac 0.2.2, which is now the least.

* `in a month and 3 days` was refused in every language, and Italian `tonnellate` were short tons.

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
