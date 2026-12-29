# Languages and the tree

**Status:** implemented (v0.1.0), 2026-12-29

A review of the grammar, the tree and the evaluator asked two things: whether somebody else can build on them, and whether a sixth language can be added without rewriting the engine. This is what was found, what was done, and what differs from what was proposed.

## What was in the way

* **A language was in a hundred files** — 103 of the 182 files outside the grammar named a language. They held 184 tables with an entry for each, and 90 of the places that looked in them fell back without a word, some to English.

* **A tree could not be evaluated** — the parser made a syntax tree of its own, the evaluator ran that, and the public tree was made beside it. Only the tests held the two together.

* **A repeat was loosely typed** — `which` and `bounds` of `{:repeat, every, which, bounds}` were `keyword()`, and a host that looked for the dates of a tree wrote its own walker.

## A language is one module

`Reckon.Language.German` has every word that the engine knows of German, by the name of the table that it is in, and the traits of the language. The engine asks `Reckon.Language` for a table, and names no language but for the idioms below.

* **Completeness is checked while compiling** — `Reckon.Language.Tables` lists every table and trait. A module that has not given one does not compile, and neither does one that gives a table that is not listed. What a language has no way to say is `none(:name)`.

* **A branch on a language is a trait** — `:particles`, `:bare_day_numbers`, `:opened_plurals` and the others say what is so of a language, and each module says of each one whether it is.

* **The list of languages is the list of modules** — `Reckon.Grammar.languages/0` and `Reckon.Language.codes/0` are held together by a test.

* **Two ways to look for a word** — `Language.word?/3` looks in the line's own language, and `Language.words/1` has the words of all of them, for a sheet in two languages. A short word that means another thing elsewhere has to be looked for in its own: the Italian `le` of `le 9:00` is the French article of a day.

## A tree can be evaluated

`Reckon.evaluate/2` takes a tree and gives the value, and `Reckon.calculate/2` answers a line by the same way. `Reckon.Tree.prewalk/2` changes a tree and `Reckon.Tree.nodes/1` lists what is in one. `t:Reckon.Tree.which/0` and `t:Reckon.Tree.bounds/0` are the types of a repeat.

A tree with names in it is given their values with `prewalk/2` before it is evaluated.

## What differs from the proposal

* **The parser's own tree is still there** — it was to go. It is internal now: the public tree is made from it, and `Reckon.Tree.Lowering` turns a public tree back into what the evaluator runs. Every phrase of the grammar is evaluated from its tree in the tests, and has the answer of its line. To take it away would rewrite the parser for nothing that a host could see.

* **Some idioms are still read in the module that needs them** — a function clause that matches one phrase of one language, such as `las` before an hour, is where it was. A new language does not have to know of them, since they answer for no other.

## Italian

Italian is the acceptance test of the first part, and was added as a module and the phrases of the grammar. It passes every law. What it showed:

* **The lists of joining words were the hard part** — some 40 modules had one list for all the languages, which no table named. They are tables now.

* **Faults in the other languages** — `zweihunderttausend` was 1,200, `20 más de 30 km` was 600 kilometers, and `los lunes y los jueves` was refused. All are read or refused as they should be, and are tested.

* **`Reckon.Tokenizer.Elisions`** is the one new pass. It writes `dell'anno` and `un'ora` apart, and a few Italian phrases in the form that is read.

## Tasks

* [x] **One module for each language** — with its tables checked while compiling, and its traits in place of `language == :ja`. 2026-12-29.

* [x] **Evaluate a tree** — `Reckon.evaluate/2`. 2026-12-29.

* [x] **Types for a repeat, and a walker** — `t:Reckon.Tree.which/0`, `t:Reckon.Tree.bounds/0`, `Reckon.Tree.prewalk/2` and `Reckon.Tree.nodes/1`. 2026-12-29.

* [x] **Italian** — the acceptance test of the first task. 2026-12-29.

* [ ] **A language of a host's own** — the behaviour is internal. To make it public its tables need documentation, one by one.
