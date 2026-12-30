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

* `winter solstice`, `next equinox` and `March equinox 2027` are read in every language, with a year, a place and `next` or `last`. A season is that of the place asked about, or else of the reader's country.

* All eight phases of the moon have a time, `waxing crescent` and `last quarter moon`, with a year, `full moon 2027`, and in a city that several share, `full moon in Birmingham, England`.

* `9 to 5`, `open 9 to 5` and `9 to 5 on weekdays` are hours, and `every month from 5 to 10` is six days of it.

* `Mon-Fri 9-5`, `Montag bis Freitag 9 bis 17 Uhr` and `du lundi au vendredi à 9h` are repeats in every language.

* `golden hour in Rome` is the hours of low sun until sunset, and `morning golden hour` those from sunrise, `:golden_hour` and `:morning_golden_hour` in the tree.

* `sunset in Rome on the winter solstice` and `days between the spring equinox and the summer solstice` are read in every language, with the phases of the moon as well.

* `every full moon at 8pm`, `full moons in 2027` and `every winter solstice` are repeats, with a `:phase` in the tree.

* `Monday to Friday before noon` and `every Monday after 5pm` are repeats, from midnight until the time or from it until midnight.

* `closed Mondays`, `montags geschlossen` and `team meeting weekdays at 9am` are repeats.

### Fixed

* `every full moon at 8pm` was 8:00 PM, and `every Monday at noon 1 time` lost its hour.

* `every Monday before 9` was every Monday with no hour, and `毎週月曜日17時以後` was at 17:00. `明日19時以降`, which was 19:00, is refused.

* `every day at twenty one thirty` lost its time, and `ogni giorno alle ventuno e trenta` was 21:00. An hour after noon in words now has its minutes in every language.

* `how many meetings at 9am` was 9:00 AM, and `every day at 9 45` had no time. Both are refused.

* `daily meeting at 9am` was 9:00 AM with no `daily`, and `monatliches Treffen am 1. um 9 Uhr` and `ogni mese il 5 alle 9` lost the day of the month.

* `every Monday at nine` was read with no hour, in every language, and `tomorrow at seven forty-five` with no time.

* `9:30 to 5:30` was 20 hours, where `9 to 5` is 8. Where hours have AM and PM, the later of two is in the afternoon unless one of them says otherwise.

* `every Monday at 9am except the first two` was 9:00 AM, and is refused.

* `chaque lundi sauf les 2 premiers` left out the second of each month, and `how many Fridays at 9am` was 9:00 AM. Both are refused.

* `not at 9am` was 9:00 AM, and `full moon at 9am` as well. Both are refused, as `days since the last sunset` is.

* `ogni lunedì 9-17` was 9:00 in a time zone 17 hours behind, and `Mon-Fri 9-5` was 4.

* `dalle 9 alle 5` and `de las 9 a las 5` were 20 hours, where `9 to 5` is 8.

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
