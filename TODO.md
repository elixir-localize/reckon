# TODO

The design is in LocalizePad's [plans/three-layers.md](https://github.com/elixir-localize/localize_pad/blob/main/plans/three-layers.md), and what was fixed before the engine left it is in that project's `TODO.md`.

## Open

* [ ] **A language of a host's own** — the behaviour that a language module has is internal, and its tables need documentation before another library can give one. Design in [plans/languages-and-tree.md](plans/languages-and-tree.md).

## Blocked

* [ ] **Smaller cities** — `sunset in Tromsø` and `sunset in Portland, Maine` are refused. Blocked on Almanac, which has no city under 100,000 people that is not a capital.

* [ ] **Japanese lengths** — `6尺をメートルで` is refused. Blocked on CLDR, whose shaku is 4/121 of a meter where it is 10/33; a test fails when that is right.

## Deferred

* [ ] **Prove the grammar with Lynx** — the rules and trees are in the form a proof would start from. Design in [plans/grammar.md](plans/grammar.md).

* [ ] **Phrases that are clear and not read** — holidays of other traditions, hours of one weekend, the moon beside another day and others are refused. Listed under "Not read" in [plans/grammar.md](plans/grammar.md); each is revived by somebody who needs it.

## Done

* [x] **Lines as people write them** — short names of days, lists of days with hours, numbers in words, small-letter codes and units, words around a phrase, and doses; 6,000 answers are kept in `test/answers` and each line is read in ten other writings. 2027-01-01, v0.2.0.

* [x] **One side of a time, and the sky in a repeat** — `every Monday until 6pm`, `every full moon in June`, `every Monday at sunset in Tokyo` and `every weekday 9-5` are read, and `at 5` of a day is after noon in English. 2027-01-01, v0.2.0.

* [x] **Solstices, equinoxes and every phase of the moon** — in six languages, with a year and a place; also `9 to 5`, `closed Mondays`, `daily meeting at 9am`, and `not at 9am` refused. 2026-12-30.

* [x] **Hours and repeats that lost a part** — `every Monday 9 to 5`, `gym Mondays at 9am`, `hours between 9am and 5pm`, two events on a line, solar noon and a full moon in a place. 2026-12-30.

* [x] **Hours that were numbers, and a meeting that was an island** — `alle 18 cena`, `um 18`, `dalle 9 alle 18 domani` and `18:00 réunion`. 2026-12-30.

* [x] **Places and hours that were refused** — two clocks and a sunset in a city that no zone is named for, `ora di Palermo`, `a las 18 en Valencia` and `mittag in Berlin` are read. 2026-12-30.

* [x] **A city in small letters after an hour** — `6pm birmingham in Tokyo`, `ore 18 palermo`. 2026-12-30.

* [x] **A city is of the reader's own country** — where several share a name, by the time zone or the region of the locale. 2026-12-30.

* [x] **The language of a line is detected** — where no locale is given, and a locale that is not read is an error. 2026-12-30.

* [x] **Italian reads what the others do** — a corpus of the same meanings in every language is compared by tree, `mix reckon.language` reports what one has still to say, and the faults it found in German, French, Spanish and Japanese are fixed. 2026-12-30.

* [x] **Publish 0.1.0** — LocalizePad depends on the hex package and no longer on this checkout. 2026-12-30, v0.1.0.

* [x] **No word of a language outside its module** — particles are roles on a token, and patterns are made from the tables of each language. Tests read the source of every other module and fail at a word. 2026-12-29.

* [x] **One tree and one executor** — the parser makes the public tree, the evaluator runs it with no language, and no shared module names one. Every tree of the grammar has one value in six languages. 2026-12-29.

* [x] **Italian** — the sixth language, through every rule of the grammar and the whole matrix of days and times. 2026-12-29.

* [x] **Evaluate a tree** — `Reckon.evaluate/2`, with types for a repeat, `Reckon.Tree.prewalk/2` and `Reckon.Tree.nodes/1`. Every phrase of the grammar is evaluated from its tree. 2026-12-29.

* [x] **One module for each language** — every table and trait that the engine asks for is listed, and a module that does not give one does not compile. 2026-12-29.

* [x] **Repeats and imprecise dates from data** — no RRULE or ISO 8601 text is written to be parsed again. A locale that Reckon has no words for raised in every line, `circa 1955` was explained in English in every language, and `600 BC to 44 BC` answered 600 BC. 2026-12-29.

* [x] **Times in several places, the hours of a day at a rate, and lengths to a place** — `9am in Berlin and Tokyo`, `every Monday at 9am in Berlin and 5pm in Tokyo`, `Monday 9am to 5pm at $20/hour` (which answered the rate), `tomorrow until 5pm` and `trajet de 3h à Tokyo` (which was three o'clock), all in the matrix of times or the grammar. 2026-12-29.

* [x] **Every way of saying a time beside every kind of day** — `tomorrow at 9am and 5pm`, `Monday at 9am for 2 hours`, `Monday at 9am to Friday at 5pm` and `9am in Berlin and 5pm in Tokyo`, with a test that joins them all in five languages, `Reckon.JoinedTimes`. `un mercredi sur deux à 9h` was every week, and `um 12 Uhr mittags morgen` midnight. 2026-12-29.

* [x] **`Friday the 13th` beside any other day** — `Friday the 13th and Christmas`, `every Friday the 13th and Christmas`, `the 13th and Christmas` and `last 13th`, in all five languages. `lundi 9h-11h` was eleven hours before nine, and `Friday the 13th and Christmas at 9am` dropped Christmas. 2026-12-29.

* [x] **Every kind of day joined to every other** — `every other Monday and Christmas`, `every day and Christmas`, `Monday and Friday at 9am`, `days until Christmas and Easter` and `chaque 15`, with a test that joins them all in five languages, `Reckon.JoinedDays`. `chaque 15` answered with 15. 2026-12-29.

* [x] **Several days on one line, and days of several kinds in one repeat** — `3 days before Christmas and Easter`, `every Monday and the 15th`, `every June 5 for 3 days` and `half a day before every Monday`, in all five languages. `every Monday and the 15th` answered with the Mondays that are a 15th. 2026-12-29.

* [x] **Hours, months and working days from a day that comes round** — `3 hours before every Christmas`, `2 workdays before every Christmas`, `3 days before every weekend` and `the end of every week`, in all five languages. 2026-12-28.

* [x] **Several days of a year, and stretches of them** — `every June 5 and July 10` and `every June 5 to July 10`, and `every Monday except 3 days before Christmas`. `every Monday at sunset` answered with the Mondays alone, and is refused. 2026-12-28.

* [x] **So many days from any day that comes round** — `3 days before every Christmas`, `3 days before the last Friday of every month` and `the end of every other month`, in all five languages. 2026-12-28.

* [x] **So many days from a day that comes round** — `3 days before the end of every month` and `2 days after the 15th of every month`, by days that Tempo counts from the end of a month. 2026-12-28.

* [x] **A day beside a repeat** — `3月末の10日後毎週月曜日` was Sundays and `June 5 every Monday` dropped the 5. A day that no word joins to a repeat is refused, and a law puts every day of the grammar there. 2026-12-28.

* [x] **A repeat that begins or ends so far from a day** — `every Monday starting in 10 days`, `10日後から毎週月曜日`, `every day until 3 days before June 5` and `every year at the end of March`. 2026-12-28.

* [x] **Names for times and lengths** — `start in Berlin`, `every Monday at start` and `in shift` read as their values do, and `now` keeps the reader's clock. 2026-12-28.

* [x] **A repeat for so many hours** — `every Monday at 9am for 8 hours`, in every language, and `6pm - now` and `9am to now`. 2026-12-28.

* [x] **A time in a place is on its clock** — `6pm in Berlin` and `9am to 5pm in Berlin` are Berlin's, and `6pm Sydney in Berlin` is converted. 2026-12-28.

* [x] **Two answers on a line** — `sunrise and sunset in Berlin` and `sunset in Berlin and Paris` give both times. 2026-12-28.

* [x] **Hours in another place** — `9am to 5pm Berlin in New York` gives the two times there, and `every hour from 9am to 5pm in Berlin` is on the clock there. 2026-12-28.

* [x] **From sunrise to sunset took the sunrise of the reader's own city** — the place that is named is that of both, and a law reads every phrase that names a place in two other time zones. 2026-12-28.

* [x] **A repeat in a place** — `every Monday at 9am in Berlin` is on the clock there, as `every Monday at 9am Berlin` is, in every language. 2026-12-28.

* [x] **Cities by name** — `6pm Berlin in Sapporo` and `time in San Jose, California`, and a refusal for `sunset in Portland, Maine` and `Springfield`, which were answered for another city or not at all. 2026-12-28.

* [x] **Between two times of the sun** — `from sunrise to sunset in Berlin`, `sunset in Berlin in Tokyo time` and `day length in Berlin in minutes`, in every language. 2026-12-28.

* [x] **Exchange rates on the command line** — the escript retrieves them the first time a line needs one, with the app id in `OPEN_EXCHANGE_RATES_APP_ID`. 2026-12-28.

* [x] **A command line** — `reckon` is an escript that answers a line, a sheet from standard input or an interactive session, as Unity's does. 2026-12-28.

* [x] **A time beside a sunset** — `1 hour before sunset in Munich`, `how long until sunset tomorrow`, `next sunset`, `3 days before full moon` and `how long until 6pm in Berlin`, in every language. 2026-12-28.

* [x] **The day and the place of a sunset** — `sunset in MUC` and in Hanoi, `sunset in Munich in 5 weeks` and `moon phase in 5 days`, which answered for today, and a refusal for `sunset in Berlin and Paris`. 2026-12-28.

* [x] **Places from Almanac 0.2.0** — `time in California` and `6pm Osaka in Hamburg`, and the sun and moon in the city that is named: `sunset in Munich` was Berlin's. 2026-12-28.

* [x] **A part of one day** — `Monday morning`, `tonight`, `Montagabend`, `Friday evening at 7`, `Friday night at 1`, `the morning after Christmas` and `7 to 9 in the evening`, in every language. 2026-12-28.

* [x] **Times and exceptions of a repeat** — `every Monday at 9am and 5pm`, `at 6pm Sydney`, `every Friday night`, `except the first`, `except June 7 to 21` and `every year except 2028`, in every language. 2026-12-28.

* [x] **Repeats within a day** — `every hour`, `every 30 minutes until 5pm` and `every 2 hours from 9am to 5pm`, in every language. 2026-12-28.

* [x] **Repeats with a time, and with days left out** — `every Monday at 6pm`, `every Christmas from 9am to 5pm`, `every Monday except June 7 and 14` and `Mondays in June and July`, in every language. 2026-12-27.

* [x] **Once and twice** — `every Monday twice` is two Mondays, and `twice every Monday` is refused. 2026-12-27.

* [x] **Years of an era** — `June 5 AD 325`, `March 15, 44 BC` and `紀元前44年3月15日`, in every language. 2026-12-27.

* [x] **Holidays by name** — `days until Easter 2028`, `every Christmas` and `Mother's Day` are read in every language, each territory with its own days from Tempo Holidays. 2026-12-27.

* [x] **Facts about the calendar** — the week number of a date, the day of the year, the days in a year and whether it is a leap year. 2026-12-27.

* [x] **Metric horsepower** — `100 PS in kW`, with the Zentner, 坪, 升 and 合, which CLDR does not have. 2026-12-27.

* [x] **Repeats between dates** — `every Monday between June 1 and December 25`, `every other June 5` and `every June 5 until 2030`. 2026-12-27.

* [x] **A weekday beside a day of the month** — `Friday 15th`, `vendredi 13` and `13日の金曜日` are the next day that is both, and every weekday and date with an ordinal is one day. 2026-12-27.

* [x] **Units that do not cancel** — `7 l/100 km in mpg`, `60 mph for 30 minutes` and `8 GB / 100 Mbps` are answered with Localize 1.17.0, and `mpg`, `Mbps` and `MBps` are read in every language. 2026-12-27.

* [x] **Phrases that had no rule** — several prices in a sentence, prices for several, tips, rates with an end, remainders, factorials and the rest of the list in [plans/grammar.md](plans/grammar.md). 2026-12-27.

* [x] **A period or a day beside any other phrase** — two laws of the grammar put each one in every phrase that takes it, and `is June 15 a workday` and `every day until June 1 next year` are right. 2026-12-27.

* [x] **What is said of numbers is said of money and measures** — `€20 is what percent of €80` is 25%, where it answered €20 a percent; a law of the grammar now holds for every rule. 2026-12-27.

* [x] **The total of a bill** — `total` has the subtotal above it and the tip worked out on it, and `total / 2` works beside declarations. 2026-12-27.

* [x] **Hours worked on a day** — `Monday 6.5 hours` and `June 5 7 hours` are the hours, and `9am to 5pm with a 30 min break` is the day without its break. 2026-12-27.

* [x] **So many of a measure** — `6 bottles of 750 ml`, `5 weeks of 38 hours`, `€35 a head` and `€120, 25% off`. 2026-12-27.

* [x] **What is read is a grammar** — `Reckon.Grammar` has every phrase as a rule in five languages, and each is checked for its tree, its answer and what is around it. 2026-12-27.

* [x] **The tree is public** — `Reckon.parse/2` returns a `Reckon.Tree`, the same in every language. 2026-12-27.

* [x] **A forward date in Japanese and beyond a length of time** — `in the second week of March` and its like are read in all five languages. 2026-12-27.

* [x] **A locale is a tag everywhere below the public API** — names for one, and defaults of English, had zone names and an exported sheet read in the wrong language. 2026-12-27.

* [x] **An amount every month** — `€30 every month` is €30 a month, where it answered a list of dates, and `€50 every Monday` is refused. 2026-12-27.

* [x] **`Monday June 5` is refused where it is no Monday** — Localize 1.16.4 keeps the weekday. 2026-12-27.

* [x] **`18 uhr`, and minutes after a spelled hour** — `18 Uhr 30`, `18時30分`, `18時半` and `9-17 uhr` are times. 2026-12-27.

* [x] **French and Spanish times set apart** — `18 h 30`, `demain à 18 h` and `9 h 30 - 17 h` read as `18h30` and the rest do. 2026-12-27.

* [x] **A year said once is both ends'** — `June 1 - June 5, 2026` is 4 days, where the first end took the year nearest today. 2026-12-27.

* [x] **`Thursday June 5 last year` listed month-end dates** — the `last` was read as a position. 2026-12-27.

* [x] **`100 cc` is a volume** — read by Unity 1.4.0, which is now the least required. 2026-12-27.

* [x] **A day beside an amount is a remark** — `Monday 3 hours` is 3 hours and `last Friday 5 km` is 5 km, where the number was taken as a day of the month. 2026-12-27.

* [x] **A later date less an earlier one** — `today - June 1, 2025` and `June 5 - June 1` are the time between them; `June 5 to June 1` is still refused. 2026-12-27.

* [x] **Months and years to a day** — `months until June 1` is 5 months and 5 days, and `June 1 to June 5 in hours` is 96 hours. 2026-12-27.

* [x] **A weekday has its own date** — `6 PM on Friday` is the coming Friday, `last Friday` the one that has been, and `Monday of next week` the one inside that week. 2026-12-27.

* [x] **`2h30` is a length of time** — `2h30 + 1h` is 3.5 hours, where `à 9h30`, `9h30-17h` and `lundi 9h30` are times, and `demain à 18h` is read. 2026-12-27.

* [x] **A date in a year named from today** — `1 June last year`, `1. Juni nächsten Jahres`, `去年の6月1日`. 2026-12-27.

* [x] **`days until June 1` answered May 31** — `days until`, `days since` and `days from June 1 to June 5` now count, and the last is no longer a day short. 2026-12-27.

* [x] **`every Monday this month` runs on into the next** — a repeat in a week, month, quarter or year named from today stays in it, and `first Monday of next month` is one day. 2026-12-27.

* [x] **`every 15th` is 15** — it is the 15th of each month, and so are `every 1st and 15th`, `le 15 de chaque mois` and `el 15 de cada mes`. 2026-12-27.

* [x] **An ordinal in digits is read in English only** — `2.`, `1er`, `2e` and `2.º` are read on their own sheets, by `Tokenizer.WrittenOrdinals`. 2026-12-27.

* [x] **Spanish's two-word ordinal reads as its second word** — `vigésimo primero de junio` is the 21st. 2026-12-27.

* [x] **`2 días en horas` is read as a trip** — a stay in a unit of time is a conversion. 2026-12-27.

* [x] **A variable named `a` is not found** — `a`, `an`, `in` and `may` are names where a value can be, and `$10 a day` still divides. 2026-12-27.

* [x] **A variable with a unit inside its name is not found** — `room square feet`, `price per hour` and `day rate` are each one name. 2026-12-27.

* [x] **`5キロ` is 5** — it is a length or a weight by the rest of the line, and asks which otherwise; `センチ`, `ミリ`, `メガ` and `ギガ` are units. 2026-12-27.

* [x] **A fraction or a bracket before a currency is refused or ignored** — `1/2 EUR`, `(2+3) dollars` and `$ (2+3)` are money, and `1/2 kg` is half a kilogram. 2026-12-27.

* [x] **An invalid date reaches the reader as a struct** — `31st of June` is refused and says that the month has no such day, as is `2026-02-30`, which answered 1,994. 2026-12-27.

* [x] **A month with no year explains itself in English** — `last June`, `nächster Mai` and `juin prochain` have a year, and a bare month is the nearest. 2026-12-27.

* [x] **A relative week is refused** — `this week` is the seven days of the reader's own week, as a `Reckon.Temporal.Week`. 2026-12-27.

* [x] **A time before its day is refused** — `6 PM tomorrow`, `6 PM on June 15, 2026` and `18 Uhr morgen` are read. 2026-12-27.

* [x] **An operator with no space beside a date or a time hides it** — `5pm+1 hour` and `2026-12-26+3 days` answer, and `5pm*2` is refused. 2026-12-27.

* [x] **A day before `from` is not joined to the range** — `tomorrow from 9:00 to 17:00` and `morgen von 9 bis 17 Uhr` are 8 hours. 2026-12-27.

* [x] **Some ways of writing a range are not read** — `9時から17時`, `9h30-17h`, `9:00-1700` and `tomorrow at 14.30-16.00` are, and `0-24 Uhr` is a day. 2026-12-27.

* [x] **Two ISO dates joined by a dash are subtracted** — `2026-06-15–2026-06-17` is two days. 2026-12-27.

* [x] **`last day of every month` is today's day of each** — a day of the month is read in a repeat, `the 1st and 15th of every month`, and so is a date, `every December 25`. 2026-12-27.

* [x] **`last Friday before June 1, 2027` is the last Friday of each month** — it is one day, and so are `first Monday after June 1` and `the Friday before June 1`. 2026-12-27.

* [x] **`6月の営業日` answers 6** — working days are counted in a month, a year or `this month`, in all five languages. 2026-12-27.

* [x] **Only one position or month of several is read** — `first and third Monday` and `in June and July` read each, and what takes two rules is refused. 2026-12-27.

* [x] **A day inside a period is not read in Japanese** — `6月の最終日`, `今月の15日`, `6月末` and `月末` are one day each, and `日` is no Sunday there. 2026-12-27.

* [x] **`every Monday until June` has no end** — a repeat begins and ends where the line says, in all five languages, and one with no dates or too many says so. 2026-12-27.

* [x] **`last working day of June` is refused** — it is read as `last weekday of June` is, and `first working day after June 5` counts from the date. 2026-12-27.

* [x] **Working days from today need a date** — `3 workdays ago`, `vor 3 Werktagen` and `3営業日後` count from today, and `workdays until June 15` up to a date. 2026-12-27.

* [x] **An older zone name is no place to a sunrise** — `Asia/Calcutta` has its coordinates from Almanac 0.1.1, which is now required. 2026-12-27.

* [x] **`→` converts nothing** — it and the other arrows to the right are read as `->` on every sheet. 2026-12-27.

* [x] **`2026年6月1日から3日後` is refused** — `から` and `より` join a date to what moves it as `の` does, and `営業日` counts working days. 2026-12-27.

* [x] **A Swiss thousand is cut short** — `1'000` is a thousand on every sheet, with either apostrophe, and `1'00` is refused. 2026-12-27.

* [x] **What is converted to is ignored where it is no unit** — `100 EUR in bananas` and `5 miles in kilometrs` are refused and say why, and `$20 in tips` is still $20. 2026-12-27.

* [x] **`2026年6月1日の1ヶ月後` is refused** — it is July 1, and `の3日前` and `の2時間後` are read too. 2026-12-27.

* [x] **Months and days together do not move a date** — `1 month 3 days after June 1` is July 4, and `1 month 3 days` alone is a length of time. 2026-12-27.

* [x] **`5'3"` is 5** — the marks for feet and inches are read straight after a number, as in `6'2 in cm` and `8' x 10'`. 2026-12-27.

* [x] **A bare `francs`, `pesos` or `kroner` is ignored** — it is the reader's own currency, or the line is refused and says to write a code such as `CHF`. 2026-12-27.

* [x] **A percentage in words loses its `of`** — `10 Prozent von 50`, `10 pour cent de 50` and `10 por ciento de 50` are all 5. 2026-12-27.

* [x] **Two units side by side are refused** — `2 hours 30 minutes`, `5 ft 3 in` and `2時間30分` are one quantity, and `2 weeks 3 days after June 1` moves the date 17 days. 2026-12-27.

* [x] **`5 kilo` is 5** — it is 5 kilograms, `Std.` and `Min.` are read after an amount, and `Min. order $20` is still $20. 2026-12-27.

* [x] **A price for each thing is not multiplied** — `3 apples at $2` and `3 nights at $100/night` are, and `dinner at 8 at $50` is still refused. 2026-12-27.

* [x] **A number written only in words is not read** — `one million`, `half an hour`, `zweieinhalb Stunden` and `二万五千円` are, and `two weeks from today` no longer drops its `two`. 2026-12-27.

* [x] **Japanese has no `at` a rate** — `8時間 @ 2500円/時間` and `時給2500円で8時間` are both ￥20,000. 2026-12-27.

* [x] **`8 hours at $20/hour` is refused** — `at` a rate multiplies, for `zu`, `à` and `a` as well, and for a speed, a shift or a name: `8 hours at wage`. 2026-12-27.

* [x] **A number with its scale in words loses it** — `$2 million`, `2 Mio. €`, `2 millions d'euros`, `2k` and `2万5千円` are read whole. 2026-12-27.

* [x] **Hours cannot be multiplied by a rate of pay** — `8 hours * $20/hour` is $160.00, as are `(9am-5pm) * $20/hour` and any quantity before its price. 2026-12-27.

* [x] **A share in words is ignored** — `half of 50` is 25, and `zwei Drittel von 90`, `la moitié du prix` and `90の3分の1` are read. 2026-12-27.

* [x] **A quantity of something is refused** — `$25/hour * 14 hours of work` is $350.00, and `2 kg de farine en g`, `3 bottles of wine * $12` and `14時間の仕事` are read. 2026-12-27.

* [x] **`aus` and `ins` are units on a German sheet** — nor are `ums`, French `mis` and `ses`, Spanish `mis` and English `has`; German `um` and French `au` are units only where no word follows. 2026-12-27.

* [x] **A currency's name after an amount is ignored** — `2 euros`, `2 US-Dollar`, `100円` and `100 dollars in euros` are money, and `pounds` is where the line is a sum of money or converts to one. 2026-12-27.

* [x] **`um 14.30` on a German sheet** — it is a time, and so are `um 14.30 bis 16.00` and `Treffen um 14.30`. It stays an amount where what follows makes it one: `um 2.50 €`, `um 2.50 km`, `um 2.50 teurer`. 2026-12-26.

* [x] **What follows a conversion, and times with a point** — `10 inches in cm + 3 cm` is 28.4 centimeters and `* 2` doubles what was converted, where `60 mph in km/h` is one unit still. `14.30 Uhr`, `2.30 pm` and `9.00-17.00 Uhr` are times. 2026-12-26.

* [x] **Points, cups and inches** — `1.5` is one and a half on a German sheet, `1.2.3` is refused, `2 cups` keeps its unit, and `in` converts on every sheet and is an inch only of a number. 2026-12-26.

* [x] **Four faults in what is typed** — `.5` is a half and `½` one too, `2 x 3` is 6, `10-2-3` is 5 and no day of the year 3, and `㎞`, `m²`, `℃` and `ﾒｰﾄﾙ` are the units they are, `25°C` on a Japanese sheet among them. 2026-12-26.

* [x] **Full-width operators are read, and sums with no spaces** — `＄２＋＄３` answers `$5.00`, as `10 ∕ 2` and `2 · 3` answer, by `Reckon.Plain`, whose signs are CLDR's lenient parsing sets. `2+3` was refused and `50+20%` answered 10, the number scanner having taken the sign. 2026-12-26.

* [x] **A minus sign before a symbol is refused** — money, percentages, rates and quantities in brackets or variables all have a negative, and `−` is a minus as `-` is. A spaced hyphen after a label is punctuation: `Lunch - $12` is `$12.00`. 2026-12-26.

* [x] **A locale without its own data writes one dollar and reads another** — `Reckon.Currency.write/2` writes `US$10.00` on an `en-CA` sheet, where `$` is Canadian. 2026-12-26.

* [x] **A code that is also a unit is not money** — `CUP` is the peso on every sheet. `12 KGS` is still kilograms, and the som is read and written with its code first, `KGS 12,00`, or where the line converts it to or from money. 2026-12-26.

* [x] **A currency symbol with letters in it is not read** — the symbols CLDR writes in the sheet's language are read, by `Reckon.Currency.Symbols`, so `22,00 $US`, `JP¥330`, `￥12` and `F CFA 100` are money. 2026-12-26.

* [x] **A no-break space loses the unit** — a line is read from a copy in which every kind of space is a plain one, by `Reckon.Plain`, so `99,00 €` answers the same whichever it holds. 2026-12-26.

* [x] **`1 m/s^4` raises** — a unit to the fourth power or higher in a denominator is answered, `1 meter per pow4 second`, with Localize 1.16.2. 2026-12-26.

* [x] **A bare per-unit reaches the answer untranslated** — `100 per day` and `100 pro Tag` are answered in the words of the sheet, with Localize 1.16.2. 2026-12-26.

* [x] **Take the engine out of LocalizePad** — with `Reckon.calculate/2` in front of it for a single line. 2026-12-26.
