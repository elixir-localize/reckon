# A grammar that proves the engine

**Status:** in progress, 2026-12-27

Reckon was tested line by line, and each line tested was one that somebody had thought of. The grammar turns that round: what the engine reads is written down as rules, every rule is said in every language, and the tests are made from the rules. A phrase nobody has written a rule for is not claimed to work.

## The shape of it

* **`Reckon.Grammar`** — the rules, as data. A rule is one thing that can be asked. It has the slots that vary in it, the ways each of the five languages says it, or the reason that a language does not, and the tree it makes.

* **`Reckon.Tree`** — the tree of a line, which is public and the same whatever the language. `Reckon.parse/2` returns it and `Reckon.Line` holds it.

* **`guides/grammar.md`** — the same rules for a reader, written by `mix reckon.generate_grammar_guide`. A test fails when it is not what the rules say.

* **`Reckon.Reference`** — a second and much smaller calculator, in the test support. It works out a tree's answer from its definition and shares no code with the evaluator.

## The laws

Each of these is held for every phrase of every rule, in every language, and not for chosen examples.

* **Tree** — a phrase makes the tree of its rule.

* **Answer** — the engine's answer is the reference's, on four clocks: a plain day, a leap day, the hour before a month ends, and midnight.

* **Sentence** — a label, a tag, a comment, a capital or a full stop around a phrase changes nothing.

* **Nothing left out** — a value added to a phrase changes its tree or has the line refused. An answer to part of a line is a wrong answer.

* **Names** — an amount or a date behind a name answers as it does when it is written.

* **Clock** — a line is read by the sheet's clock and never by the machine's.

* **Connectives** — nine kinds of value on either side of every connective a language has. Each pair is joined as the connective says or is refused. Two sets of written values are tried, so that the reading does not hang on how one number happens to be written.

* **Robustness** — words of the grammar in any order come back with an answer or a refusal, and never raise or hang.

* **Locale contract** — only the public API takes a name for a locale. Every function below it takes a language tag, and a test reads the specs to see that none takes anything else.

* **Kinds** — what a rule says of numbers it says of money and of measures. The numbers of each phrase are replaced by amounts and by lengths, and the tree is the same with them in it, or the line is refused.

* **Periods** — every month, quarter, half, week and year stands beside a dozen other phrases, such as `every Monday in …` and `days until …`. The whole of it is in the tree, or the line is refused.

* **Days** — every single day does the same, in phrases such as `workdays until …`, `every day from …` and `is … a workday`.

## What it does not say

* What the sun and moon do. Astro answers that, and is tested against Skyfield.

* How units convert and multiply. Localize answers that, and Reckon holds no factors of its own. The one convention that is Reckon's is that a month is a twelfth of a mean Gregorian year where money or an amount is so much a day.

## Phrases that are refused

None of these is answered wrongly. Each is something people write that has no rule yet, or that may mean two things.

### No rule yet

* **Several prices in one sentence** — `3 coffees at €4.50 and 2 cakes at €6`, `rent €1200, utilities €150`, `€45 to Sam and €30 to Kim`.

* **A price for several** — `3 for €10`, `3個で450円`, `りんご3個300円`, `卵3個で1個30円`.

* **A tip or a discount after a sentence** — `bill was €64.20, tip 18%`, `€50 split 3 ways with 15% tip`, `64ユーロにチップ18%`.

* **Time for each thing** — `100 pages at 2 min per page`, `pace 5:30 per km`, `12-hour shift at €20/hour`.

* **Lengths written as times** — `1:30 + 0:45`, `2:30 in minutes`.

* **Spoken numbers and times** — `ten to seven`, `Dreiviertelstunde`, `midi moins le quart`, `midi et demi`, `hora y media`, `une dizaine`.

* **Arithmetic of other kinds** — `10 mod 3`, `3!`, `30 out of 120`, `2(3 + 4)`, `sum of 1 to 10`.

* **Japanese degrees and speeds** — `25度は華氏何度`, `60kmを時速80km`, `消費税10%込みで1100円`.

* **A weekday beside a date, in a longer phrase** — `workdays until the first Monday after June 2`. `the first Monday after June 2` is answered by itself.

* **A rate with an end** — `€20 per day until Friday`, `1日20ユーロ 6月5日まで`.

* **So many days of each month** — `every month from the 1st to the 5th`.

### May mean two things

* **French hours on a day that is not written as a date** — `9h le premier jour de la semaine` is answered as nine hours of work, and `9h le 5 juin` as a time.

* **A weekday until another** — `every Monday until Friday` is answered as Monday to Friday, every week.

* **A price with its tax in it** — `€120 incl. 20% VAT` does not say which of three amounts is wanted.

* **A price for people and for nights** — `€45 per person for 3 people for 2 nights` does not say whether it is paid each night.

* **A price with no unit after a measure** — `40 l × €1.80`, `40 liters at €1.80`, which may be of all of it.

* **A power of a measure in words** — `3 m squared` and `√16 m²` may be of the number alone.

* **A range or a time** — `9 to 5`, `80 vs 65`.

* **A time in a place** — `6pm in Sydney` may be the reader's time or the place's. `6pm Sydney` is the place's.

* **`1 month in days`** — a month has no one number of days.

### Odd, and left as they are

* **A letter that is a unit** — `4K TV` is 4 kelvins, `5G` 5 grams and `3D` 3 days. Nothing on the line says otherwise.

* **`10h30 + 45 min` in French** — a length, 11.25 hours, since both parts can be one.

## Next

A rule already has the form of a theorem: for all values of its slots, the phrase makes this tree and the tree has this value. That is what a proof with Lynx would start from, with `Reckon.Tree` as the terms and the reference as their meaning.
