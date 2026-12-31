defmodule Reckon.GrammarTest do
  use ExUnit.Case, async: true

  # Every phrase of a language is read, which takes a while where cores are few.
  @moduletag timeout: 1_800_000

  alias Reckon.{Grammar, Reference, Tree}

  doctest Reckon.Grammar
  doctest Reckon.Grammar.Template
  doctest Reckon.Grammar.Words

  # The parts of a tree that no phrase of the grammar makes. A date of another
  # calendar written as one, `15 Tishri 5788[u-ca=hebrew]`, is in the notation of
  # IXDTF and not in a language. A name for a time that was counted from now, `start in
  # Berlin`, has in its tree the moment that it came to, which is another at every reading.
  @unsaid [:in_calendar, :here]

  test "a rule has a name of its own" do
    names = Enum.map(Grammar.rules(), & &1.name)

    assert names -- Enum.uniq(names) == []
  end

  # A cell with nothing in it is a language nobody has asked about.
  test "every rule is said in every language, or has the reason that it is not" do
    empty =
      for rule <- Grammar.rules(),
          slots <- Grammar.cells(rule),
          locale <- Grammar.languages(),
          Grammar.phrases(rule, slots, locale) == [] do
        {rule.name, locale, slots}
      end

    assert empty == []
  end

  test "every language that a sheet can be in is in the grammar" do
    languages =
      Reckon.Gettext
      |> Gettext.known_locales()
      |> Enum.map(&String.to_existing_atom/1)

    assert Enum.sort(languages) == Enum.sort(Grammar.languages())
  end

  test "every kind of tree is said by some rule, or has the reason that none is" do
    said =
      for rule <- Grammar.rules(), slots <- Grammar.cells(rule), reduce: MapSet.new() do
        said -> MapSet.union(said, kinds(Grammar.tree(rule, slots)))
      end

    missing = Enum.reject(Tree.kinds(), &(&1 in said))

    assert missing == @unsaid
  end

  test "the order of a date in figures is the place's" do
    for {written, locale} <- [{"6/5/2027", :en}, {"5/6/2027", :"en-GB"}, {"05/06/2027", :"en-AU"}] do
      assert Reckon.parse(written, locale: locale) == {:ok, {:date, 2027, 6, 5}}
    end
  end

  test "a dollar is the place's own" do
    assert Reckon.parse("$20", locale: :en) == {:ok, {:money, :USD, 20}}
    assert Reckon.parse("$20", locale: :"en-AU") == {:ok, {:money, :AUD, 20}}
  end

  # CI runs what is tagged `:laws` in a job for each language, and nowhere else.
  test "CI runs the laws of every language" do
    workflow = File.read!(".github/workflows/ci.yml")
    [_line, listed] = Regex.run(~r/^ +language: \[(.+)\]$/m, workflow)

    jobs = Enum.sort(String.split(listed, ", "))

    for languages <- [
          Grammar.languages(),
          Reckon.JoinedDays.locales(),
          Reckon.Connectives.locales()
        ] do
      assert Enum.sort(Enum.map(languages, &Atom.to_string/1)) == jobs
    end
  end

  # Run `mix reckon.generate_grammar_guide` and read what changed.
  test "the guide is what the rules say" do
    assert File.read!("guides/grammar.md") == Reckon.GrammarGuide.render()
  end

  test "the reference has a value for what the grammar says" do
    context = %{now: ~U[2026-12-27 12:00:00Z], locale: :en, names: %{}, lines: %{}}

    assert Reference.value({:add, {:number, 2}, {:number, 3}}, context) == {:number, 5}
    refute Reference.same?({:number, 5}, {:number, 6})
    refute Reference.same?({:number, 5}, {:percent, 5})
  end

  defp kinds(tree) when is_tuple(tree) do
    tree
    |> Tuple.to_list()
    |> Enum.map(&kinds/1)
    |> Enum.reduce(MapSet.new(), &MapSet.union/2)
  end

  defp kinds(tree) when is_list(tree) do
    kinds(List.to_tuple(tree))
  end

  defp kinds(tree) when is_atom(tree) do
    MapSet.new([tree])
  end

  defp kinds(tree) when is_map(tree) and not is_struct(tree) do
    kinds(Map.values(tree))
  end

  defp kinds(_leaf) do
    MapSet.new()
  end
end

# One module for each section in each language, so that they run at the same time.
for section <- Reckon.Grammar.sections(), locale <- Reckon.Grammar.languages() do
  name = Macro.camelize("#{section}_#{locale}")

  defmodule Module.concat(Reckon.GrammarTest, name) do
    use ExUnit.Case, async: true

    # Every phrase of a language is read, which takes a while where cores are few.
    @moduletag timeout: 1_800_000

    alias Reckon.GrammarCase

    @section section
    @locale locale
    @moduletag language: locale, laws: locale

    test "#{section} in #{locale}: every phrase has the tree of its rule" do
      assert GrammarCase.wrong_trees(@section, @locale) == []
    end

    test "#{section} in #{locale}: every answer is the one worked out apart" do
      assert GrammarCase.wrong_answers(@section, @locale) == []
    end

    test "#{section} in #{locale}: a tree has the answer of its line" do
      assert GrammarCase.wrong_evaluations(@section, @locale) == []
    end

    test "#{section} in #{locale}: a phrase is read the same in a sentence" do
      assert GrammarCase.wrong_variants(@section, @locale) == []
    end

    test "#{section} in #{locale}: nothing added to a phrase is left out" do
      assert GrammarCase.wrong_additions(@section, @locale) == []
    end

    test "#{section} in #{locale}: a name reads as its value does" do
      assert GrammarCase.wrong_names(@section, @locale) == []
    end

    test "#{section} in #{locale}: what is said of numbers is said of money and measures" do
      assert GrammarCase.wrong_kinds(@section, @locale) == []
    end

    test "#{section} in #{locale}: a period beside another phrase is all of it" do
      assert GrammarCase.wrong_periods(@section, @locale) == []
    end

    test "#{section} in #{locale}: a named place is the same wherever it is read" do
      assert GrammarCase.wrong_places(@section, @locale) == []
    end
  end
end

# Every day in every phrase is the longest of the laws, so it is in several modules.
for section <- Reckon.Grammar.sections(),
    locale <- Reckon.Grammar.languages(),
    share <- Reckon.GrammarCase.shares_of_days() do
  name = Macro.camelize("#{section}_#{locale}_days_#{share}")

  defmodule Module.concat(Reckon.GrammarTest, name) do
    use ExUnit.Case, async: true

    # Every phrase of a language is read, which takes a while where cores are few.
    @moduletag timeout: 1_800_000

    alias Reckon.GrammarCase

    @section section
    @locale locale
    @moduletag language: locale, laws: locale
    @share share

    test "#{section} in #{locale}: a day beside another phrase is that day, share #{share}" do
      assert GrammarCase.wrong_days(@section, @locale, @share) == []
    end
  end
end

# The weeks of a year are counted in another way in each of these,
# which are run with the laws of English.
for section <- Reckon.Grammar.sections(), {locale, name} <- ["en-GB": "GB", "en-AU": "AU"] do
  defmodule Module.concat(Reckon.GrammarTest, Macro.camelize("#{section}") <> name) do
    use ExUnit.Case, async: true

    # Every phrase of a language is read, which takes a while where cores are few.
    @moduletag timeout: 1_800_000

    alias Reckon.GrammarCase

    @section section
    @locale locale
    @moduletag language: locale, laws: :en

    test "#{section} in #{locale}: every answer is the one worked out apart" do
      assert GrammarCase.wrong_answers(@section, @locale) == []
    end
  end
end
