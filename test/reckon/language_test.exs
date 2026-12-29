defmodule Reckon.LanguageTest do
  use ExUnit.Case, async: true

  alias Reckon.Language
  alias Reckon.Language.Tables

  doctest Reckon.Language

  @so Tables.traits()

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
end
