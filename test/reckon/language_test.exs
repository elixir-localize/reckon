defmodule Reckon.LanguageTest do
  use ExUnit.Case, async: true

  alias Reckon.Language
  alias Reckon.Language.Tables

  doctest Reckon.Language

  @so Tables.traits()

  # What is written the same in every language: the names of CLDR's units and their
  # symbols, the notations of a clock, a zone and a currency, and the engine's own marks.
  @notation ~w(
    square meter cubic kilobyte megabyte gigabyte terabyte megabit gigabit volt bar
    centimeter millimeter kilogram decade part und en au locale ps
    mother father may kw
  )

  test "every language has every table, or says that it has no use for it" do
    for language <- Language.codes(), name <- Tables.names() do
      assert Language.fetch(name, language) == :error or
               match?({:ok, _table}, Language.fetch(name, language))
    end
  end

  test "a table has one shape in every language" do
    wrong =
      for name <- Tables.names(),
          shapes =
            name
            |> Language.table()
            |> Map.values()
            |> Enum.reject(&is_nil/1)
            |> Enum.map(&shape/1)
            |> Enum.uniq(),
          length(shapes) > 1 do
        {name, shapes}
      end

    assert wrong == []
  end

  test "every list of languages is the one of this module" do
    codes = Enum.sort(Language.codes())

    assert Enum.sort(Reckon.Grammar.languages()) == codes
    assert Enum.sort(Reckon.Lexicon.known_locales()) == codes
  end

  test "no table is one that no language has" do
    assert Enum.filter(Tables.names(), &(Language.table(&1) == %{})) == []
  end

  test "a module that leaves a table out does not compile" do
    assert complaint(Enum.drop(Tables.names(), 1)) =~
             "has no table for [#{inspect(hd(Tables.names()))}]"
  end

  test "a module with a table twice, or with one that nothing asks for, does not compile" do
    assert complaint([hd(Tables.names()) | Tables.names()]) =~ "has more than one table"
    assert complaint([:no_such_table | Tables.names()]) =~ "has an unknown table"
  end

  test "a module that leaves a trait out, or has one there is none of, does not compile" do
    assert complaint(Tables.names(), tl(@so)) =~ "does not say whether it is so"
    assert complaint(Tables.names(), [:no_such_trait | @so]) =~ "has an unknown trait"
    assert complaint(Tables.names(), [hd(@so) | @so]) =~ "says both"
  end

  test "a trait that nobody has named cannot be asked for" do
    asks = """
    defmodule Reckon.LanguageTest.Asks do
      import Reckon.Language, only: [trait?: 2]

      def asks(language) do
        trait?(language, :no_such_trait)
      end
    end
    """

    assert_raise CompileError, ~r/unknown trait/, fn -> Code.compile_string(asks) end
  end

  test "a module that says all of it compiles" do
    assert is_nil(complaint(Tables.names(), @so))
  end

  # The engine asks for a trait or for a table. The languages that a caller may name are in
  # `Reckon.Language`, and the grammar has the phrases of each.
  test "nothing but a language's own module and the grammar names a language" do
    named =
      for file <- Path.wildcard("lib/**/*.ex"),
          not (file =~ ~r{^lib/(reckon/(language|grammar)|mix)[/.]}),
          {line, code} <- languages_in(File.read!(file)) do
        {file, line, code}
      end

    assert named == []
  end

  test "no shared module has a word that is written without spaces" do
    written =
      for {file, line, text} <- shared_texts(),
          bare = Regex.replace(~r/\\[pP]\{\w+\}|\\x\{\w+\}/, text, " "),
          [word] <- Regex.scan(~r/[\p{Han}\p{Hiragana}\p{Katakana}]+/u, bare),
          word =~ ~r/[\x{3041}-\x{3096}\x{30A1}-\x{30FA}\x{4E00}-\x{9FFF}]/u do
        {file, line, word}
      end

    assert written == []
  end

  # A word that English has as well may be the name of a unit, so it is not looked for. The
  # code of a city, `LA`, and the name of a time zone are of no language.
  test "no shared module has a word of a language in it" do
    english = words_of(:en)

    others =
      for code <- Language.codes() -- [:en], word <- words_of(code), into: MapSet.new(), do: word

    foreign =
      others
      |> MapSet.difference(english)
      |> MapSet.difference(MapSet.new(@notation))

    written =
      for {file, line, text} <- shared_texts(),
          bare =
            Regex.replace(
              ~r/\\[pP]\{\w+\}|\\.|\[[^\]]*\]|^\p{Lu}+$|^[A-Z]\w+\/\w+$/u,
              text,
              " "
            ),
          [word] <- Regex.scan(~r/\p{L}{2,}/u, String.downcase(bare)),
          word in foreign do
        {file, line, word}
      end

    assert written == []
  end

  # `Reckon.Locales.english/0` is the tag that a caller is given.
  test "no function of a shared module is named for a language" do
    named =
      for file <- shared_files() -- ["lib/reckon/locales.ex"],
          {:ok, tree} = Code.string_to_quoted(File.read!(file)),
          {name, line} <- defined(tree),
          name |> to_string() |> String.match?(~r/english|french|german|italian|japanese|spanish/) do
        {file, line, name}
      end

    assert named == []
  end

  test "a table of words may be asked for as the alternatives of a pattern" do
    assert "until" in String.split(Language.pattern(:spans_until), "|")
  end

  test "the entries of a table are those of every language" do
    entries = Language.entries(:scales_before_symbol)

    assert entries["Mrd"] == entries["Md"]
  end

  # OTP 28 takes `\\p{Lu}` for either case where a pattern is caseless, and OTP 27 does not.
  test "no pattern without regard to case asks for a capital or a small letter" do
    asks =
      for file <- Path.wildcard("lib/**/*.ex"),
          pattern <- caseless_patterns(File.read!(file)),
          pattern =~ ~r/\\p\{L[ul]\}/ do
        {file, pattern}
      end

    assert asks == []
  end

  test "words that no language has cannot be asked for" do
    asks = """
    defmodule Reckon.LanguageTest.AsksWords do
      import Reckon.Language, only: [said?: 3]

      def asks(language, word) when said?(language, word, :no_such_table) do
        word
      end
    end
    """

    assert_raise CompileError, fn -> Code.compile_string(asks) end
  end

  test "a word is looked for in the line's own language alone" do
    said = """
    defmodule Reckon.LanguageTest.Said do
      import Reckon.Language, only: [said?: 3]

      def said(language, word) when said?(language, word, :from_day_openings) do
        true
      end

      def said(_language, _word) do
        false
      end
    end
    """

    [{module, _code}] = Code.compile_string(said)

    assert module.said(:en, "the")
    assert module.said(:de, "am")
    refute module.said(:en, "am")
    refute module.said(:fr, "the")
  end

  defp shared_files do
    "lib/**/*.ex"
    |> Path.wildcard()
    |> Enum.reject(&(&1 =~ ~r{^lib/(reckon/(language|grammar|cli|repl)|mix)[/.]}))
  end

  # Every text in the shared modules but their documentation and the sentences that are
  # translated.
  defp shared_texts do
    for file <- shared_files(), {line, text} <- texts_in(File.read!(file)) do
      {file, line, text}
    end
  end

  defp texts_in(source) do
    {:ok, tree} =
      Code.string_to_quoted(source,
        literal_encoder: fn literal, meta -> {:ok, {:__block__, meta, [literal]}} end
      )

    {_tree, found} = Macro.prewalk(tree, [], &text/2)

    found
  end

  defp text({:@, _, [{name, _, _}]}, found) when name in [:moduledoc, :doc, :typedoc] do
    {nil, found}
  end

  defp text({:sigil_t, _, _}, found) do
    {nil, found}
  end

  defp text({:__block__, meta, [text]} = node, found) when is_binary(text) do
    {node, [{meta[:line], text} | found]}
  end

  defp text({:<<>>, meta, parts} = node, found) do
    {node, for(part <- parts, is_binary(part), do: {meta[:line], part}) ++ found}
  end

  defp text(node, found) do
    {node, found}
  end

  defp defined(tree) do
    {_tree, found} =
      Macro.prewalk(tree, [], fn
        {kind, meta, [head | _]} = node, found when kind in [:def, :defp, :defmacro] ->
          {node, [{name_of(head), meta[:line]} | found]}

        {:@, meta, [{name, _, [_value]}]} = node, found ->
          {node, [{name, meta[:line]} | found]}

        node, found ->
          {node, found}
      end)

    found
  end

  defp name_of({:when, _, [head | _]}) do
    name_of(head)
  end

  defp name_of({name, _, _}) do
    name
  end

  defp words_of(code) do
    for name <- Tables.names(),
        {:ok, table} <- [Language.fetch(name, code)],
        text <- texts_of(table),
        [word] <- Regex.scan(~r/\p{L}+/u, String.downcase(text)),
        into: MapSet.new() do
      word
    end
  end

  defp texts_of(text) when is_binary(text) do
    [text]
  end

  defp texts_of(%Regex{}) do
    []
  end

  defp texts_of(%{} = table) do
    table
    |> Map.to_list()
    |> texts_of()
  end

  defp texts_of(table) when is_list(table) do
    Enum.flat_map(table, &texts_of/1)
  end

  defp texts_of(table) when is_tuple(table) do
    table
    |> Tuple.to_list()
    |> texts_of()
  end

  defp texts_of(_other) do
    []
  end

  defp languages_in(source) do
    {:ok, tree} =
      Code.string_to_quoted(source,
        literal_encoder: fn literal, meta -> {:ok, {:__block__, meta, [literal]}} end
      )

    {_tree, found} =
      Macro.prewalk(tree, [], fn
        {:__block__, meta, [literal]} = node, found when is_atom(literal) ->
          {node, named(literal, meta, found)}

        node, found ->
          {node, found}
      end)

    found
  end

  defp named(literal, meta, found) do
    if literal in Language.codes() do
      [{meta[:line], literal} | found]
    else
      found
    end
  end

  defp shape(%Regex{}) do
    :pattern
  end

  defp shape(%{}) do
    :map
  end

  defp shape(table) when is_list(table) do
    :list
  end

  defp shape(table) when is_tuple(table) do
    {:tuple, tuple_size(table)}
  end

  defp shape(table) when is_binary(table) do
    :text
  end

  defp shape(table) when is_atom(table) do
    :atom
  end

  defp complaint(names, traits \\ @so) do
    name = "Reckon.LanguageTest.Made#{System.unique_integer([:positive])}"

    source = """
    defmodule #{name} do
      use Reckon.Language, code: :xx

      traits so: #{inspect(traits, limit: :infinity)}, not_so: []

      #{Enum.map_join(names, "\n  ", &"none #{inspect(&1)}")}
    end
    """

    Code.compile_string(source)

    nil
  rescue
    error in CompileError -> Exception.message(error)
  end

  defp caseless_patterns(source) do
    {_ast, patterns} =
      source
      |> Code.string_to_quoted!()
      |> Macro.prewalk([], fn
        {:sigil_r, _meta, [{:<<>>, _parts_meta, parts}, modifiers]} = node, patterns ->
          if ?i in modifiers do
            {node, [Enum.map_join(parts, &pattern_text/1) | patterns]}
          else
            {node, patterns}
          end

        node, patterns ->
          {node, patterns}
      end)

    patterns
  end

  defp pattern_text(text) when is_binary(text) do
    text
  end

  defp pattern_text(_interpolated) do
    ""
  end
end
