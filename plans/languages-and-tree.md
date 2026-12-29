# Languages and the tree

**Status:** implemented (v0.1.0), 2026-12-29

A review of the grammar, the tree and the evaluator asked two things: whether somebody else can build on them, and whether a sixth language can be added without rewriting the engine. This is what was found, what was done, and what differs from what was proposed.

## What was in the way

* **A language was in a hundred files** — 103 of the 182 files outside the grammar named a language. They held 184 tables with an entry for each, and 90 of the places that looked in them fell back without a word, some to English.

* **A tree could not be evaluated** — the parser made a syntax tree of its own, the evaluator ran that, and the public tree was made beside it. Only the tests held the two together.

* **A repeat was loosely typed** — `which` and `bounds` of `{:repeat, every, which, bounds}` were `keyword()`, and a host that looked for the dates of a tree wrote its own walker.

## A language is one module

`Reckon.Language.German` has every word that the engine knows of German, by the name of the table that it is in, and the traits of the language. The engine asks `Reckon.Language` for a table, and names no language itself. A test reads the source of every other module and fails when one does.

* **Completeness is checked while compiling** — `Reckon.Language.Tables` lists every table and trait. A module that has not given one does not compile, and neither does one that gives a table that is not listed. What a language has no way to say is `none(:name)`.

* **A branch on a language is a trait** — `:particles`, `:bare_day_numbers`, `:opened_plurals` and the others say what is so of a language, and each module says of each one whether it is.

* **The list of languages is the list of modules** — `Reckon.Grammar.languages/0` and `Reckon.Language.codes/0` are held together by a test.

* **A clause for one idiom asks for its words** — `Language.said?/3` is a guard that a word is in a table of the line's own language, so a clause that reads `100 km mit 50 km/h` has neither `mit` nor German in it.

* **Two ways to look for a word** — `Language.word?/3` looks in the line's own language, and `Language.words/1` has the words of all of them, for a sheet in two languages. A short word that means another thing elsewhere has to be looked for in its own: the Italian `le` of `le 9:00` is the French article of a day.

## One tree, and one executor

A line is read in its language, and what comes out is a `Reckon.Tree`, the same for every language. The parser makes it with `Reckon.Tree.Build`, and `Reckon.Evaluator` runs it. There is no other tree.

* **The executor has a region and no language** — `Reckon.Locales.region/1` makes `und-CH` of `fr-CH` and of `de-CH`. The first day of the week, the currency and the units come from there. Only `Reckon.Value` writes words, after the answer is known.

* **What a language decides is decided by the parser** — the evening begins at six in English and at four in Japanese, so a part of a day has its hours in the tree: `{:day_part, {:evening, {:time, 18, 0, 0}, {:time, 21, 0, 0}}, day}`.

* **Four tests hold it** — every tree of the grammar has one value in the six languages of one place, running them calls no function that reads a language, the executor names no module that does, and lines cut and joined at random give a valid tree or are refused.

## A tree can be evaluated

`Reckon.evaluate/2` takes a tree and gives the value, and `Reckon.calculate/2` answers a line by the same way. `Reckon.Tree.prewalk/2` changes a tree and `Reckon.Tree.nodes/1` lists what is in one. `t:Reckon.Tree.which/0` and `t:Reckon.Tree.bounds/0` are the types of a repeat.

A tree with names in it is given their values with `prewalk/2` before it is evaluated.

## What a word does is on its token

A Japanese particle stands after its noun and says what the noun does, so the clauses that read `月曜日から金曜日まで` had the particles written in them. Now the table `:said_as` of a language says what each such word does, `from: ["から"]`, and `Reckon.Said` puts that on the token as it is made. A clause asks for `said: :from`, and has no word in it.

* **Patterns are made from tables** — the expressions that find the edges of a time or a date had the words of several languages in them. Each piece is in the table of its own language, and `Reckon.Language.pattern/1` joins them.

* **Tests hold it** — no shared module has a Japanese character, a word that only a language's tables have, a function named for a language, or the code of one. What is left in them is the name of a unit, or a notation such as `am` and `GMT`.

## Italian

Italian is the acceptance test of the first part, and was added as a module and the phrases of the grammar. It passes every law. What it showed:

* **The lists of joining words were the hard part** — some 40 modules had one list for all the languages, which no table named. They are tables now.

* **Faults in the other languages** — `zweihunderttausend` was 1,200, `20 más de 30 km` was 600 kilometers, and `los lunes y los jueves` was refused. All are read or refused as they should be, and are tested.

* **`Reckon.Tokenizer.Rephrased`** is the one new pass. It writes `dell'anno` and `un'ora` apart, and a few Italian phrases in the form that is read.

### What parity took

Italian passed every law and still misread about one everyday line in six: 120 of 759. The laws check what the grammar's phrases say, and those were written by whoever wrote the module, so a way of saying something that nobody thought of was in neither. What was changed for the next language:

* **A corpus compared by tree** — `test/parallel/every_language.txt` has one meaning to a block, said in every language, and each has to have the tree of its English line. It has no expected answers to write, so a language is added by translating it.

* **It checks the other languages too** — `50 € mensuels` was €50, `segunda mitad de 2027` was the number 2027, `los lunes a las 9` was one Monday, and `月の最終営業日` was every Monday. None broke a law.

* **`mix reckon.language it`** — reports what a language has still to say. An empty table is only a question: most were things that Italian says another way, and ten were not.

* **`:rephrased` first** — nearly every gap was closed by a pattern in the module of the language. What stands in its place may have the groups of the pattern in it, `\\1`.

* **`mix test --only language:it`** — runs the laws of one language, in about a quarter of the time of all.

* **A host has to configure the language** — LocalizePad did not have `:it` in `:supported_locales`, so Italian there was read as English and looked like a fault of the module. It is an error now.

## Tasks

* [x] **One module for each language** — with its tables checked while compiling, and its traits in place of `language == :ja`. 2026-12-29.

* [x] **Evaluate a tree** — `Reckon.evaluate/2`. 2026-12-29.

* [x] **Types for a repeat, and a walker** — `t:Reckon.Tree.which/0`, `t:Reckon.Tree.bounds/0`, `Reckon.Tree.prewalk/2` and `Reckon.Tree.nodes/1`. 2026-12-29.

* [x] **Italian** — the acceptance test of the first task. 2026-12-29.

* [x] **One tree and one executor** — the parser makes the public tree, and the evaluator runs it in a region with no language. 2026-12-29.

* [x] **No language named outside its module** — 159 clauses ask for a trait or a table. 2026-12-29.

* [x] **Particles as tables** — with every other word that the shared modules had, in English as well. 2026-12-29.

* [ ] **A language of a host's own** — the behaviour is internal. To make it public its tables need documentation, one by one.
