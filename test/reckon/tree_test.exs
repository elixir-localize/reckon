defmodule Reckon.TreeTest do
  use ExUnit.Case, async: true

  alias Reckon.Tree

  doctest Reckon.Tree

  test "a tree that is no tree is not valid" do
    for tree <- [
          nil,
          :nothing,
          {:number, "2"},
          {:add, {:number, 2}},
          {:add, {:number, 2}, nil},
          {:money, "EUR", 2},
          {:date, 2027, "June", 5},
          {:nothing, {:number, 2}},
          %{},
          []
        ] do
      refute Tree.valid?(tree)
    end
  end

  describe "changing a tree" do
    test "what is put in place of a node is walked too, and what is in a repeat" do
      sum = {:add, {:variable, "rent"}, {:mul, {:variable, "rent"}, {:number, 2}}}

      replaced =
        Tree.prewalk(sum, fn
          {:variable, "rent"} -> {:money, :EUR, 900}
          node -> node
        end)

      assert replaced == {:add, {:money, :EUR, 900}, {:mul, {:money, :EUR, 900}, {:number, 2}}}
      assert Reckon.evaluate(replaced, locale: :en) == {:ok, "€2,700.00"}
    end

    test "a tree left as it is is the same tree" do
      for %{tree: tree} <- Reckon.Grammar.rules(), Tree.valid?(tree) do
        assert Tree.prewalk(tree, & &1) == tree
      end
    end
  end

  test "each line of a sheet has its tree" do
    sheet = Reckon.Sheet.new("rent = €900\nrent / 3\ncall Sam", locale: :en)

    assert [_declaration, share, prose] = sheet.lines
    assert share.tree == {:div, {:variable, "rent"}, {:number, 3}}
    assert is_nil(prose.tree)
  end

  test "every kind of node is listed and explained" do
    {:docs_v1, _, _, _, %{"en" => written}, _, _} = Code.fetch_docs(Tree)

    assert Enum.reject(Tree.kinds(), &(written =~ ":#{&1}")) == []

    for %{tree: tree} <- Reckon.Grammar.rules(),
        kind = kind(tree),
        is_atom(kind) and kind not in [:slot, :refused] do
      assert kind in Tree.kinds()
    end
  end

  defp kind(tree) when is_tuple(tree) do
    elem(tree, 0)
  end

  defp kind(tree) when is_atom(tree) do
    tree
  end

  defp kind(_several) do
    :slot
  end
end
