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
