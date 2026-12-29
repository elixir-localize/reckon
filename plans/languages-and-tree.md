# Languages and the tree

**Status:** draft, 2026-12-29

A review of the grammar, the tree and the evaluator, asking two things: whether somebody else can build on them, and whether a sixth language can be added without rewriting the engine. The first is partly so. The second is not yet.

## What is there to build on

* **The tree is public and has no language in it** — `Reckon.parse/2` gives it, `Reckon.Line` holds it, `Reckon.Tree` documents every node, and its shape is kept within a major version.

* **The grammar is data** — `Reckon.Grammar` has 808 rules, each with its phrases in every language and its tree, and the guide and the tests are made from it.

* **Answers are apart from their text** — a line has a value and a formatted answer.

## What stands in the way of building on it

* **A tree cannot be evaluated** — the parser makes a syntax tree of its own, the evaluator runs that, and `Reckon.Tree.from_ast/2` makes the public tree beside it. The answer and the tree are two readings of a line which only the tests hold together. A host cannot make or change a tree and have its answer.

* **The grammar does not read anything** — the rules describe the parser and check it. A host cannot add a rule and have it read.

* **A repeat is loosely typed** — `which` and `bounds` of `{:repeat, every, which, bounds}` are `keyword()` in the type, and the shapes that they allow are in prose.

* **A tree has no walker** — a host that looks for the dates or the names in one writes its own.

## What stands in the way of a language

Outside the grammar there are 182 files, and 103 of them name a language. They hold 184 tables with an entry for each language, looked up in about 195 places. Of those, 105 raise for a language with no entry, and 90 fall back without a word, some of them to English. 50 files have a branch for Japanese alone.

So a new language is an edit to about a hundred files, and nothing says which have been missed. An Italian trial, with the locale configured and no words written, answered `20% di 700` with 20%. `Reckon.Locales.resolve/1` now refuses a language that Reckon has no words for. `Reckon.calculate/2` never refuses a locale, and reads such a line in English, so it still gives that answer.

Two lists say which languages there are, `Reckon.Grammar.languages/0` and the tables of `Reckon.Lexicon`.

## The proposal

### A language is one module

`Reckon.Language` is a behaviour, and `Reckon.Language.German` has everything the engine knows of German: the words by their role, the tables that are in 184 places now, and its traits. The engine asks the language and names none.

* **Completeness is checked while compiling** — each table is a callback or a required key. What a language has no way to say is written as such, as `{:not_said, reason}` is in the grammar, so that nothing falls back in silence.

* **A branch on a language becomes a trait** — `language == :ja` stands for several things: words written without spaces, a qualifier before its noun, a preposition that is after its noun, numbers in 万. Korean shares some of those and Italian none, which a name for each trait says and a name of a language does not.

* **The list of languages is the list of modules.**

### The grammar is the acceptance test

The laws run for any language in the list. A language is done when each rule has its phrases or its reason, and every law passes. Italian is a good first one, since it is near to French and Spanish, and so tests the move and not the engine.

### The evaluator runs the tree

`Reckon.evaluate/2` takes a tree and gives the value, and `calculate/2` is `parse/2` and then that. `from_ast/2` and the parser's own tree go. The reference calculator of the tests already works from the tree, which shows that a tree has enough in it.

What the parser's tree has that the public one has not is to be found first: the original unit of a money or mass word, the zone of an anchored time, and the names of a sheet.

## The order

1. Before 0.1.0, nothing here has to be done. None of it changes the shape of a tree or the result of a public function: `Reckon.evaluate/2` is an addition, and the modules of a language are internal until a host may write one.

2. The language modules are first after it, a table at a time, with the laws run after each. The words of `Reckon.Lexicon` move first and the Japanese branches last.

3. The evaluator follows, a kind of node at a time, with the old path beside it and the two answers compared for every phrase of the grammar.

4. Italian is then the proof of the first, and a host's own language the reason to make the behaviour public.

## Tasks

* [ ] **One module for each language** — with its tables checked while compiling, and its traits in place of `language == :ja`.

* [ ] **Evaluate a tree** — `Reckon.evaluate/2`, and one tree in place of two.

* [ ] **Types for a repeat, and a walker** — `t:Reckon.Tree.which/0`, `t:Reckon.Tree.bounds/0` and `Reckon.Tree.prewalk/2`.

* [ ] **Italian** — the acceptance test of the first task.
