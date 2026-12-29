defmodule Reckon.EvaluateTest do
  use ExUnit.Case, async: true

  alias Reckon.{Grammar, Tree}

  @now ~U[2026-12-27 12:00:00Z]
  @options [locale: :en, reference_datetime: @now]

  # The trees of the grammar with one part of each put into another are most of them
  # nonsense, and an answer or a refusal is what each has to have.
  @swaps 6000

  test "the tree of a line in one language is answered in another" do
    {:ok, tree} = Reckon.parse("jeden Montag um 9 Uhr", locale: :de)

    assert Reckon.evaluate(tree, @options) ==
             Reckon.calculate("every Monday at 9am", @options)
  end

  test "the options are those of a line" do
    tree = {:quantity, 10, "mile"}

    assert Reckon.evaluate(tree, locale: :de, prefer_local: true) ==
             Reckon.calculate("10 Meilen", locale: :de, prefer_local: true)

    assert Reckon.evaluate({:relative, :day, 0}, [zone: "Pacific/Auckland"] ++ @options) ==
             {:ok, "December 28, 2026"}
  end

  test "what is no tree is refused" do
    for tree <- [nil, "2 + 3", %{}, [], {:add, 1, 2}, {:number, "2"}] do
      assert Reckon.evaluate(tree, @options) == {:error, :not_a_tree}
    end
  end

  test "a part of the wrong kind is refused" do
    june = {:month, 2027, 6}

    for tree <- [
          {:until, "day", {:number, 3}},
          {:workday?, {:money, :EUR, 3}},
          {:at, {:relative, :day, 1}, {:number, 9}},
          {:nth, 1, :day, {:weekday, :coming, 5}},
          {:workdays_between, {:time, 9, 0, 0}, june},
          {:lasting, {:relative, :day, 0}, {:quantity, 2, "meter"}},
          {:proportion, {:number, 1}, {:quantity, 5, "celsius"}, {:number, 6}},
          {:finance, :interest, %{}},
          {:repeat, {1, "week"}, [weekdays: [{2, 5}]], []},
          {:repeat, {1, "day"}, [], [at: {:time, 9, 0, 0}, part: :morning]},
          {:repeat, {1, "hour"}, [], [from: ~D[2027-06-01]]},
          {:repeat, :several, [any: [[days: [1]], [days: [2]]]], []},
          {:repeat, {1, "year"}, [holiday: "Easter Sunday", days: [3]], []}
        ] do
      assert Reckon.evaluate(tree, @options) == {:error, :not_a_tree}, inspect(tree)
    end
  end

  test "a name that nothing has is refused by that name" do
    for {tree, reason} <- [
          {{:variable, "rent"}, {:unbound_variable, "rent"}},
          {{:line, 3}, {:dangling_line_reference, 3}},
          {{:quantity, 3, "blorp"}, {:unknown_unit, "blorp"}},
          {{:money, :ZZQ, 3}, {:unknown_currency, :ZZQ}},
          {{:holiday, :nearest, "Foo Day"}, {:unknown_holiday, "Foo Day"}},
          {{:in_zone, {:time, 9, 0, 0}, "Mars/Base"}, {:unknown_zone, "Mars/Base"}},
          {{:date, 2027, 2, 30}, {:no_such_day, 30}},
          {{:repeat, {1, "year"}, [holiday: "Foo Day"], []}, {:unknown_holiday, "Foo Day"}}
        ] do
      assert Reckon.evaluate(tree, @options) == {:error, reason}
    end
  end

  test "no tree raises, whatever its parts are" do
    :rand.seed(:exsss, {1, 2, 3})

    trees =
      Enum.uniq(for rule <- Grammar.rules(), slots <- Grammar.cells(rule), do: tree(rule, slots))

    trees = Enum.filter(trees, &Tree.valid?/1)
    nodes = trees |> Enum.flat_map(&Tree.nodes/1) |> Enum.uniq() |> List.to_tuple()

    for _swap <- 1..@swaps do
      swapped = swapped(Enum.random(trees), elem(nodes, :rand.uniform(tuple_size(nodes)) - 1))

      assert {result, _answer} = Reckon.evaluate(swapped, @options)
      assert result in [:ok, :error], inspect(swapped)
    end
  end

  defp tree(rule, slots) do
    Grammar.tree(rule, slots, :en)
  end

  # A node that has the one it is put in place of would be walked for ever.
  defp swapped(tree, node) do
    part = Enum.random(Tree.nodes(tree))

    if part in Tree.nodes(node) do
      tree
    else
      Tree.prewalk(tree, &put(&1, part, node))
    end
  end

  defp put(part, part, node) do
    node
  end

  defp put(other, _part, _node) do
    other
  end

  # Each of these raised (2026-12-29).
  test "a rate is multiplied by a length in two units, and a day counts to the sun or the moon" do
    lengths = {:convert, {:quantity, 2.5, "hour"}, {:unit, "hour-and-minute"}}
    munich = {:point, {11.575, 48.1375}, "Europe/Berlin"}
    sunset = {:sky, :sunset, {:date, 2027, 6, 3}, munich}
    moons = {:sub, {:sky, :next_full_moon, nil, nil}, {:sky, :next_new_moon, nil, nil}}

    assert Reckon.evaluate({:mul, {:div, {:money, :EUR, 24}, {:unit, "hour"}}, lengths},
             locale: :en
           ) == {:ok, "€60.00"}

    assert {:ok, "2.79" <> _days} =
             Reckon.evaluate({:convert, {:span, {:date, 2027, 6, 1}, sunset}, {:unit, "day"}},
               locale: :en
             )

    assert {:ok, "15 days"} =
             Reckon.evaluate(moons,
               locale: :en,
               reference_datetime: ~U[2026-12-27 12:00:00Z]
             )
  end
end
