# A grammar that proves the engine

**Status:** in progress, 2026-12-31

Reckon was tested line by line, and each line tested was one that somebody had thought of. The grammar turns that round: what the engine reads is written down as rules, every rule is said in every language, and the tests are made from the rules. A phrase nobody has written a rule for is not claimed to work.

## The shape of it

* **`Reckon.Grammar`** — the rules, as data. A rule is one thing that can be asked. It has the slots that vary in it, the ways each of the six languages says it, or the reason that a language does not, and the tree it makes.

* **`Reckon.Tree`** — the tree of a line, which is public and the same whatever the language. `Reckon.parse/2` returns it and `Reckon.Line` holds it.

* **`guides/grammar.md`** — the same rules for a reader, written by `mix reckon.generate_grammar_guide`. A test fails when it is not what the rules say.

* **`Reckon.Reference`** — a second and much smaller calculator, in the test support. It works out a tree's answer from its definition and shares no code with the evaluator.

## The laws

Each of these is held for every phrase of every rule, in every language, and not for chosen examples.

* **Tree** — a phrase makes the tree of its rule.

* **Answer** — the engine's answer is the reference's, on four clocks: a plain day, a leap day, the hour before a month ends, and midnight.

* **Sentence** — a label, a tag, a comment, a capital or a full stop around a phrase changes nothing.

* **Nothing left out** — a value added to a phrase changes its tree or has the line refused. An answer to part of a line is a wrong answer.

* **Names** — an amount, a date, a time or a length behind a name answers as it does when it is written.

* **Clock** — a line is read by the sheet's clock and never by the machine's.

* **Connectives** — nine kinds of value on either side of every connective a language has. Each pair is joined as the connective says or is refused. Two sets of written values are tried, so that the reading does not hang on how one number happens to be written.

* **Robustness** — words of the grammar in any order come back with an answer or a refusal, and never raise or hang.

* **Locale contract** — only the public API takes a name for a locale. Every function below it takes a language tag, and a test reads the specs to see that none takes anything else.

* **Kinds** — what a rule says of numbers it says of money and of measures. The numbers of each phrase are replaced by amounts and by lengths, and the tree is the same with them in it, or the line is refused.

* **Periods** — every month, quarter, half, week and year stands beside a dozen other phrases, such as `every Monday in …` and `days until …`. The whole of it is in the tree, or the line is refused.

* **Days** — every single day does the same, in phrases such as `workdays until …`, `every day from …` and `is … a workday`.

* **Joined days** — every kind of day is joined to every other, twelve that come round and eleven that are single days, alone and inside each phrase that says something of days: a time, a count before or after, `until`, `for` and how many times, and every list of three. `Reckon.JoinedDays` works out each day from the calendar and not from the engine, at two clocks, and a line that is refused is wrong unless it can mean two things.

* **Joined times** — eight ways of saying a time are put on every single day and every day that comes round, alone, beside a second time and inside each phrase that says something of a time: a length before or after, `until`, `for`, a place, a span and how many times. A time is also put on two clocks at once, and the hours between two times are paid for at a rate, said before them or after. Two moments, each with a day of its own, are joined to each other. `Reckon.JoinedTimes` works out each answer apart from the engine, at the same two clocks as the days. It leaves out what can mean two things: a bare French `9h`, which is a length, and `half past 9` or `午後6時から9時` in a span, whose half of the day is not said.

## What it does not say

* What the sun and moon do. Astro answers that, and is tested against Skyfield.

* How units convert and multiply. Localize answers that, and Reckon holds no factors of its own. The one convention that is Reckon's is that a month is a twelfth of a mean Gregorian year where money or an amount is so much a day.

## Phrases that are refused

Each of these may mean two things, and is refused unless the reading it has is given here. A phrase that somebody finds and that has no rule is listed here until it has one.

### May mean two things

* **A French flight of nine hours** — `vol de 9 heures à Tokyo` is answered as the flight at nine, and `trajet de 9 heures à Tokyo` as a length, since a journey has no hour.

* **Pay from one day to another** — `June 1 to June 5 at €100/day` is four nights and five days of work, and is refused. With a time at each end it is so many hours, and is answered.

* **French hours on a day that is not written as a date** — `9h le premier jour de la semaine` is answered as nine hours of work, and `9h le 5 juin` as a time.

* **A weekday until another** — `every Monday until Friday` is answered as Monday to Friday, every week.

* **A price with its tax in it** — `€120 incl. 20% VAT` and `消費税10%込みで1100円` do not say which of three amounts is wanted.

* **A price for people and for nights** — `€45 per person for 3 people for 2 nights` does not say whether it is paid each night.

* **A price with no unit after a measure** — `40 l × €1.80`, `40 liters at €1.80`, which may be of all of it.

* **A rate from one day to another** — `€20 per day from June 1 to June 5` is four nights or five days of work. `€20 per day until June 5` leaves the last day out, as `days until June 5` does.

* **A rate for a part of a month** — `€900 per month until June 5` does not say what a part of a month costs. Weeks and years are the same.

* **Spanish `por` between a number and a price** — `12 por 5 €` is twelve times €5 or the price of twelve. `3 cafés por 10 €` is the price.

* **Amounts that are not of the same** — `was €100, now €80`, `salary €3000, rent €1200` and `€5 or €10` are not added up.

* **A product beside a division** — `6/2(1+2)` is 9 or 1.

* **French hours after a weekday** — `vendredi 13 à 17h` is answered as Friday from 13:00 to 17:00. `vendredi le 13 à 17h` is the 13th at 17:00.

* **A power of a measure in words** — `3 m squared` and `√16 m²` may be of the number alone.

* **A range or a time** — `9 to 5`, `80 vs 65`.

* **A week number** — `week number of June 5` is by the reader's own weeks, so it is 23 in the United States and 22 in Germany. `ISO week number` is 22 for both.

* **A holiday** — it is the reader's own territory's: Mother's Day is in March in Britain and in May in the United States. It is on its own date and not on the Monday it is observed on.

* **A name before a noun** — `Christmas dinner $80` is $80, and `Christmas + 3 days` a date.

* **Horsepower** — `PS`, `ch` and `CV` are the metric one in German, French and Spanish. `hp` is the imperial one everywhere.

* **A Zentner** — 50 kg, as in Germany. It is 100 kg in Austria and Switzerland.

* **A repeat between two dates with no year** — `every Monday from June 1 until December 25` begins on the next June 1, though it may be July already.

* **A day left out of a repeat** — with no year, `every Monday except June 7` leaves it out in every year. With one, only in that.

* **A repeat with a time** — a time that is over today is not one of it, unless the line says that it begins today. `from 10pm to 2am` ends on the next day.

* **How often in each** — `twice every Monday` and `every day 3 times` do not say when, and are refused. `every Monday twice` is two Mondays, and `once every Monday` every one.

* **A place left out of a repeat** — `every Monday except the first` leaves out the first of each month, and `every Monday until June except the first` the first of them all. `except the first two` leaves out both, and `sauf les 2 premiers` too.

* **Several times in a repeat** — each time is one of it, so `every Monday at 9am and 5pm 3 times` is a Monday and a half.

* **A repeat on another clock** — `every Monday at 6pm Sydney` has the Mondays of Sydney, and is written as it is there. So is `every Monday at 6pm in Sydney`.

* **A part of the day** — its hours are CLDR's for the language, so `morning` begins at midnight in English and `Morgen` at 5 in German.

* **A part of one day** — `Monday morning` is the Monday, with the part kept beside it, since a morning names no hour. `days until Monday morning` is counted to the Monday, and `hours until Monday morning` and `Monday morning + 2 hours` are refused. `Friday evening at 9am` is refused, as is `Monday morning and evening`.

* **A night** — the night of a day begins on it and ends on the next, in every language. `Friday night at 1` is 1:00 on the Saturday, which the tree has as hour 25 of the Friday. CLDR begins a German and a French night at midnight, and that is the one that ends the day.

* **The morning after** — `the morning after Christmas` is that of the next day, and `the night before Christmas` that of the day before.

* **A month that comes round** — `every June` and `yearly in June` do not say which day, and are refused, where `every day in June` has thirty. `next week in the evening` has seven evenings, and is refused as well.

* **Where the sun is** — a place has a time zone for its clock and coordinates for its sun. `{:sky, :sunset, day, "Europe/Berlin"}` is in the city the zone is named for, and `{:point, {longitude, latitude}, zone}` in another. A country or a state has many sunsets, and is refused. An airport is a point too. The day may be counted from another, `{:add, {:relative, :day, 0}, {:quantity, 5, "week"}}`, and a line that says more than its answer, such as `sunset in Berlin and Paris`, is refused. A length can be added to a time of the sky or taken from it, `{:sub, {:sky, …}, {:quantity, 1, "hour"}}`, and it can be the end of a countdown, `{:until, :length, {:sky, …}}`. `solar noon` is when the sun is highest there, and `noon in Munich` is 12:00 on the clock. A phase of the moon is the same moment everywhere, so a place gives it a clock, `{:convert, {:sky, :next_full_moon, nil, nil}, {:zone, zone}}`. Days before a sunset are refused, since each day has its own.

* **Which city it is** — a name that several cities have is refused with a way to write one of them, unless a time zone is named for the largest. A state or a country beside it chooses, and `Portland, Maine` is refused where only another Portland is known. The clock and the sun are asked of the same city.

* **Between two times of the sun** — `from sunrise to sunset` is a length, and a sunrise after a sunset is the next day's. `sunrise and sunset` and `sunset in Berlin and Paris` have two answers, and give both. The place that is named is that of both ends, and the reader's own is used only where none is. Two sunsets are apart by a length whichever is said first, and one day length less another may be negative.

* **Midnight as hour 24** — `Friday at 24:00` is the end of the Friday, and 0:00 on the Saturday.

* **A time with one end in a repeat** — `every Monday until 6pm` is from midnight, and `every Monday from 6pm` until midnight. `every morning before 9am` is from where the morning begins.

* **Hours in another place** — `9am to 5pm in Berlin` is 8 hours, and `9am to 5pm in Berlin in New York` its two times there.

* **A time in a place** — `6pm in Berlin` is on Berlin's clock, as `6pm Berlin` is. A conversion names both places, `6pm Sydney in Berlin`, so `6pm to Berlin` and `18時をベルリンで` do not say where the time is, and are refused.

* **The moment it is** — `now`, and what is counted from it, is on the reader's clock and keeps that behind a name. `start in Berlin` is taken there from the reader's clock where `start = now`, and is Berlin's own time where `start = 6pm`.

* **A season has a hemisphere** — `winter solstice` is in December in Berlin and in June in Sydney. The parser settles it, by the place in the line, the reader's time zone or the country of the locale, so the tree has the month: `{:sky, :next_june_solstice, nil, nil}`.

* **A time beside the sun** — `sunset tomorrow at 5pm` and `sunset next week` are refused, since the sunset of tomorrow or of today would leave a part of them out.

* **A day beside a repeat** — `every Monday June 5` and `10日後毎週月曜日` are refused, since no word says what the day is to the repeat. `every Monday the 13th` is each Monday that is a 13th, and with `starting`, `until` or `から` the day is where the repeat begins or ends.

* **So many days from a day that comes round** — `3 days before the end of every month` is `BYMONTHDAY=-4`, counted from the last day. What passes the end of a month is counted in the next. Where no such rule says it, as for Easter, the last Friday of a month or 30 days before its end, the tree has the day that comes round and `:away`, and each of those days is moved. What is left out is one of the days counted from, and what ends the repeat is one of the days moved to. Months and working days are moved in the same way, with `:away` a pair, `{-2, "month"}`. Hours before a day are a time of the day before it, so `3 hours before every Christmas` is each December 24 at 21:00. Before a weekend, a week, a month or a year is before its first day, and after it is after its last. Half a day is 12 hours, so `half a day before every Monday` is each Sunday at noon. A week, a month and a year have no half, and are refused.

* **The end of every week** — a week ends the day before the reader's own week begins, so `the end of every week` is Saturday in the United States and Sunday in Germany, as `the end of the week` is. `the middle of every month` is refused.

* **Several days of a year** — `every June 5 and July 10` has a `which` for each, under `:any`. `every June 5 to July 10` is one stretch of days in each year, with its last day under `:through`, and has no time: `every June 5 to July 10 at 9am` is refused, as is a stretch counted from another day. `every June 5 to December 30, 2028` ends with that day, as it does with `until`.

* **Days of several kinds in one repeat** — `every Monday and the 15th` has each Monday and each 15th, and a day that is both comes once. The tree has `{:repeat, :several, [any: [{every, which}, …]], bounds}`. Nothing else is meant by `and` between a weekday and a date. The matrix of joined days reads every other pair. `every June 5 and the 15th` is refused, since the 15th may be June's or every month's, and so is `every Monday and June`.

* **`Friday the 13th` beside other days** — a weekday on a day of the month is a kind of its own, so `every Friday the 13th and Christmas` has only the Fridays that are a 13th. A number with no article shares the weekday (`Friday the 13th and 20th` is two Fridays), and one with an article does not (`and the 20th`). After `every`, a comma with more days after it is that of a list, except the one German always writes (`Freitag, den 13.`).

* **`chaque lundi 9 à 11h`** — the 9 is a day of the month, as the 13 of `vendredi 13 à 18h` is. The hours are written `de 9 à 11h` or `9h-11h`.

* **`next 13th` and `last 13th`** — the coming one and the one before today. Japanese `次の13日` stays a length, the next 13 days.

* **How long each day of a repeat lasts** — `every June 5 for 3 days` is June 5 to 7 of each year, with `:lasts` in the tree. A length that is less than what is between one day and the next is how long each lasts, and a longer one, or one that is as long, is how long the repeat goes on: `every Monday for 2 weeks` is two Mondays.

* **Every other beside another day** — `every other Monday and Friday` is both days of every other week, and `every other Monday and every Friday` is not, since the Friday says `every` for itself. A day of the month or the year beside it is of each month or year.

* **A bare number after `every`** — `chaque 15` and `cada 15` are the 15th of each month, which is how French and Spanish write it. `every 15` and `alle 15` say nothing of what they count, and are refused.

* **`next` and `last` before two weekdays** — `next Friday and Monday` is next Monday too, as `letzten Mittwoch und Montag` is in German. In French, Spanish and Japanese, `vendredi prochain et lundi` is Friday alone. A week said first in Japanese, `来週の月曜日と水曜日`, is that of both.

* **How often in a period** — `every month 2 times` is twice in each month and names none of its days, as `every week 3 times` does, and is refused. `every month for 2 months` has two days.

* **Several days on one line** — `Christmas and Easter` and `June 5, 10 and 15` have an answer for each, under `:together`, and `3 days before Christmas and Easter` counts from both. Each is the next there is, so that the days of one line are never on both sides of today. `or` gives both as well. A month, a year or a week that is said once is that of all.

* **A repeat at the time of the sun** — `every Monday at sunset in Tokyo` has the sunset of each day, with `at: {:sky, :sunset, nil, place}` in the tree. With no place it is that of the reader's zone, or is refused. `sunrise yoga every Monday` names something else, and is every Monday.

* **What comes round within a day** — `every hour` begins now, and `every hour from 9am` keeps to the hours from 9 and leaves out those that are over. `every hour on Monday` and `every hour 3 times` are refused.

* **`1 month in days`** — a month has no one number of days.

### Odd, and left as they are

* **A letter that is a unit** — `4K TV` is 4 kelvins, `5G` 5 grams and `3D` 3 days. Nothing on the line says otherwise.

* **`10h30 + 45 min` in French** — a length, 11.25 hours, since both parts can be one.

### Not read

Each of these is clear to a person and is refused, since no rule says it yet. A refusal is no wrong answer, so none of them holds up a release.

* **Holidays of another tradition** — `Chinese New Year`, `Orthodox Easter`, and `every day except holidays`.

* **One weekend and its hours** — `the weekend at 9am`, `next weekend in the evening`, `first weekend after June 5` and `weekend before Christmas`.

* **The moon beside another day** — `every other full moon in June`, `every full moon except the first`, `first Monday after the full moon`, `the day after the full moon` and `full moon on Friday`.

* **A length from the sun in a repeat** — `every Monday 1 hour before sunset`, `every Monday at sunrise and sunset`, and `sunset on the first Monday of June`.

* **Within a day** — `every hour from 9 to 5 on weekdays`, `every 5 minutes for an hour`, `every morning and evening 7-9` and `every 8 hours` beside an amount.

* **How often in a period** — `once a week`, `twice daily` and `3 times a day every Monday` say no days. `2 pills twice a day` is an amount, and is read.

* **Two repeats** — `every June and every July`, `every Monday and every 2 weeks`, `Monday to Friday 9 to 5, Saturday 10 to 4`, and `overlap of 9 to 5 in London and New York`.

* **An hour and its days in two places on the line** — `9 to 5 Monday morning`, `dentist Tuesday and gym Thursday at 7am` and `Monday evenings and Friday mornings`.

* **Counting in a year** — `100th day of 2027`, `Monday of week 10`, `end of the decade`, `next leap year` and `what quarter is June 5 in`.

* **Sums of another kind** — `sin`, `log`, `255 in hex`, `0.375 as a fraction`, `cube root of 27`, `round 3.14159 to 2 places`, `buy 2 get 1 free`, `2 GB at 50 Mbit/s`, and `120 kWh at $0.30` with no unit in the price.

* **The difference of two clocks** — `time zone difference New York London`. `time difference between New York and London` is read.

### What is chosen

* **An hour from 1 to 6** — is after noon in English where a day is beside it. `05:00` and `5am` are in the morning.

* **An hour straight before a part of a day** — `7 tonight`, `ocho esta noche` and `8h ce soir` are hours, and `3 Monday evenings` is refused.

* **`lunch 12-1`** — two numbers after a meal, a meeting or a shift are hours. After any other word, `score 3-2`, they are a difference.

* **Two times less each other** — `5pm - 9am` is the nearer way round, and by names it is the later less the earlier.

* **A percentage in a sum** — `10% of 250 + 5` is 30: `of`, `on` and `off` bind tighter than a plus and looser than a product, so `20% off 3 * $15` is off the $45.

* **A tip and a share of the bill** — `$80 + 20% tip / 4` is a quarter of the bill with its tip. With no word for what the percentage is, `$80 plus 20% / 4`, it is arithmetic.

* **The hours between two times, in a sum** — are one amount after a sign, `2 hours + 9am to 5pm`. A length after them moves the later time, `9am to 5pm - 30 min`.

* **An amount so many times a day** — `500 mg twice a day` is 1,000 milligrams per day.

* **A word that is also a time zone** — `cet après-midi`, `9am met Tom` and `alle 9 mia` have no zone. Each language lists such words in `:never_zones`, and in capitals, `9am MET`, they are the zone.

* **Codes and units in small letters** — `20 usd` is money, and `5 gb` is gigabytes, not gigabits.

* **What stands before or after a phrase** — words that nothing knows are a remark, `9am with Tom`. A place that is not known, `5pm in Gotham`, has the line refused, since the answer would be another place's.

## Next

A rule already has the form of a theorem: for all values of its slots, the phrase makes this tree and the tree has this value. That is what a proof with Lynx would start from, with `Reckon.Tree` as the terms and the reference as their meaning.
