# TODO

The design is in LocalizePad's [plans/three-layers.md](https://github.com/elixir-localize/localize_pad/blob/main/plans/three-layers.md), and what was fixed before the engine left it is in that project's `TODO.md`.

## Open

* [ ] **Publish 0.1.0** — LocalizePad then depends on the hex package and no longer on this checkout.

* [ ] **`cc` needs Unity 1.4.0** — the abbreviation is in Unity's table from that release. Then require `{:unity, "~> 1.4"}` and test `100 cc`, which answers 100 until then.

* [ ] **`last Friday before June 1, 2027` is the last Friday of each month** — it answers five dates from January 2027, and `first Monday after June 1` the first of each month. Each is one day counted from the date. Found 2026-12-27.

* [ ] **`6月の営業日` answers 6** — and `workdays in June` is refused with `:not_a_day`, where `workdays from June 1 to June 30` is counted. Found 2026-12-27.

* [ ] **Only one position or month of several is read** — `first and third Monday of the month` answers with the first alone, `毎月第2・第4土曜日` with the second, and `every Monday in June and July` with June. `BYDAY=1MO,3MO` and `BYMONTH=6,7` say each whole, as weekday lists do now.

* [ ] **An ordinal in digits is read in English only** — `jede 2. Woche am Montag` answers every Monday, `jeden Freitag den 13.` every Friday, and `1er jour d'octobre` is refused. CLDR's `digits_ordinal` rules write each locale's form.

* [ ] **`2 días en horas` is read as a trip** — it refuses with `:no_trip`, because `días` is a stay and `en` puts it somewhere. A stay followed by a unit is a conversion.

* [ ] **A variable named `a` is not found** — `a = 5` and then `a + 1` answers 1, and `a * 2` is refused, where `b` and `m` are read. `a` is the article before it is a name. Found 2026-12-26.

* [ ] **A variable with a unit inside its name is not found** — `room square feet = 120` and then `room square feet * 2` answers `2 square feet`. The parser gathers a variable's name from plain words, and a unit is not one.

* [ ] **`5キロ` is 5** — `キロ` is a kilogram or a kilometre, so nothing says which, and the amount is answered as a plain number. `1メートル50センチ` is refused, since `センチ` is no unit either. Found 2026-12-27.

* [ ] **A fraction or a bracket before a currency is refused or ignored** — `1/2 EUR` and `1/2 dollar` divide by the money and are refused, `(2+3) EUR` is refused, and `(2+3) dollars` answers 5. Found 2026-12-27.

* [ ] **A day inside a period is not read in Japanese** — `6月の最終日` and `今月の最終日` answer five dates apiece and `2026年6月の最終日` answers 28 June, all of them the *last Sunday*: `日` is CLDR's abbreviated Sunday as well as the day unit, and the recurrence matcher reads it as the weekday. Japanese writes the phrase in the reverse order — period, `の`, position — so the pass that reads the other four locales does not reach it, and a clause for the reversed order would read `今月の最終日` alone: the scanner claims a bare `6月` on its own but not when `の` follows, carving `6月の最終日` as one unparsable run. The same span work is what `月末` and `6月末` need, so all of it belongs in one change. Confident wrong dates rather than refusals, which is what makes it the first of these to do.

* [ ] **An invalid date reaches the reader as a struct** — `31st of June` and `31st day of February` answer with `%Tempo.InvalidDateError{...}` inspected into the answer column, because `Reckon.Refusal.message/2` has no clause for it and nothing turns an exception struct into prose. Pre-existing and not specific to a day inside a period; `32nd of June` is refused quietly, which is the behaviour this should have.

* [ ] **A month with no year explains itself in English** — `last June` and `letzter Juni` both answer "A value written to the month: Jun.", whatever the sheet's locale, because `@period_formats` renders a period from its first day and a month with no year has no first day to build. The month name alone would render it (`:MMMM` gives "Juni", "juin", "junio", 6月), and so would deciding that a bare month means the nearest one — which is what `last of June` already does with the day named. Found while reading a day inside a period; the renderer is from the change before it.

* [ ] **A relative week is the reader's week, not the calendar's** — `this week`, `next week` and `last week` refuse, alone among the periods CLDR names. The week a reader means begins on the day their own locale begins it, Sunday in `en` and Monday in `de` (`Localize.Calendar.first_day_for_locale/1` says which), while a week-precision `Tempo` is the ISO week its calendar defines. Those are different seven days, so the locale's week is an interval rather than a `Tempo` — and `Reckon.Value.format/2` carries `Tempo` and `Tempo.Duration` and no interval. Answering it needs the value layer to carry one, which is the same work `Tempo.Interval` has been waiting for.

* [ ] **Spanish's two-word ordinal reads as its second word** — `vigésimo primero de junio` answers **1 de junio**, because the date scanner claims `primero de junio` as a run and the `vigésimo` in front of it is dropped. CLDR spells 21 as two words in Spanish and `Lexicon.ordinal("vigésimo primero", :es)` answers `{:ok, 21}`, so the lexicon has it; what reads the line does not try two words. A confident wrong date rather than a refusal, and independent of how far the spelled range runs — it answered the same when the range stopped at five.

* [ ] **A time before its day is refused** — `6 PM tomorrow` and `6 PM on June 15, 2026` give no answer, where `tomorrow at 6 PM` does.

* [ ] **An operator with no space beside a date or a time hides it** — `5pm*2` answers 10, and `5pm+1 hour` and `2026-12-26+3 days` have no answer, where they have with spaces.

* [ ] **A day before `from` is not joined to the range** — `tomorrow from 9:00 to 17:00` and `morgen von 9 bis 17 Uhr` have no answer, where `tomorrow 9:00-17:00` has.

* [ ] **Some ways of writing a range are not read** — Japanese `9時から17時`, French `9h30-17h`, `9:00-1700`, and `tomorrow at 14.30-16.00` with a point in both and no `pm`. `0-24 Uhr` answers no time at all rather than a day.

* [ ] **Two ISO dates joined by a dash are subtracted** — `2026-06-15–2026-06-17` answers -44, each date read as three numbers.

## Blocked

* [ ] **`18 uhr` in lower case answers 18** — `Calendrical.parse/2` reads `18 Uhr` and refuses `uhr` and `UHR`, so the hour is read as a number. The match on a pattern's literal text belongs in Calendrical, which this is blocked on.

* [ ] **Minutes after a spelled hour are not read** — Calendrical refuses `18 Uhr 30` and `18時30分`, and `18時半` answers 18. Blocked on Calendrical parsing them.

* [ ] **French `18h00` is not a time to Calendrical** — `Calendrical.parse("18h00", locale: :fr)` fails, as do `18 h`, `18h` and `18 h 00`, so the gate that now reads `18 Uhr` and `18時` has nothing to offer for French. CLDR's French hour-only patterns carry no literal marker either, which is why `Almanac.HourMarkers` finds none. Blocked on Calendrical or Localize parsing the form France actually writes.

## Deferred

* [ ] **A forward relative date in Japanese and beyond a duration** — `in 2 months` and its three siblings now work; `in the second week of March` and other phrases that are not a bare duration do not.

* [ ] **The parsed tree is not public** — until a second consumer says what it needs from it, since every improvement to the parser would then break somebody.

## Done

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
