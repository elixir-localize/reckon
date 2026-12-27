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
end
