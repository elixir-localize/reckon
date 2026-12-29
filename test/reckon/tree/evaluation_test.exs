defmodule Reckon.Tree.EvaluationTest do
  use ExUnit.Case, async: true

  # Every tree of the grammar is run, which takes a while where cores are few.
  @moduletag timeout: 600_000

  import Reckon.Tags

  alias Reckon.{Grammar, Tree}
  alias Reckon.Tree.Evaluation

  @now ~U[2026-12-27 12:00:00Z]
  @clock [reference_datetime: @now, reference_date: ~D[2026-12-27]]

  # What reads a language. The executor has a tree, and nothing left to read.
  @readers [
    Reckon.Language,
    Reckon.Lexicon,
    Reckon.Parser,
    Reckon.Token,
    Reckon.Tokenizer
  ]

  describe "one executor for every language" do
    # Six languages in one place have one week, one currency and one set of holidays, so
    # whatever differs would be the language's doing.
    test "gives a tree one value, whatever language it was read in" do
      locales = Enum.map(Grammar.languages(), &tag("#{&1}-CH"))

      different =
        trees()
        |> Task.async_stream(&{&1, values(&1, locales)}, timeout: :infinity)
        |> Enum.map(fn {:ok, answered} -> answered end)
        |> Enum.reject(fn {_tree, values} -> length(values) == 1 end)

      assert different == []
    end

    test "asks for no word of any language" do
      trees = trees()
      locale = tag("fr-CH")

      asked = traced(fn -> Enum.each(trees, &value(&1, locale)) end)

      assert asked == []
    end

    test "names none of what reads a language" do
      files = ["lib/reckon/evaluator.ex" | Path.wildcard("lib/reckon/tree/*.ex")]

      named =
        for file <- files, reader <- @readers, reader in aliases(File.read!(file)) do
          {file, reader}
        end

      assert named == []
    end
  end

  describe "a part of a day" do
    test "has its hours in the tree, which each language has its own of" do
      assert {:ok, {:day_part, {:morning, {:time, 0, 0, 0}, {:time, 12, 0, 0}}, _day}} =
               Reckon.parse("tomorrow morning", locale: :en)

      assert {:ok, {:day_part, {:morning, {:time, 5, 0, 0}, {:time, 10, 0, 0}}, _day}} =
               Reckon.parse("morgen früh", locale: :de)
    end

    test "has the hours of its tree and not those of the reader" do
      {:ok, english} = Reckon.parse("every morning", locale: :en)

      assert value(english, tag("en-CH")) == value(english, tag("de-CH"))
    end
  end

  defp trees do
    trees =
      for rule <- Grammar.rules(),
          slots <- Grammar.cells(rule),
          language <- Grammar.languages(),
          tree = Grammar.tree(rule, slots, language),
          Tree.valid?(tree) do
        tree
      end

    Enum.uniq(trees)
  end

  defp values(tree, locales) do
    locales
    |> Enum.map(&value(tree, &1))
    |> Enum.uniq()
  end

  defp value(tree, locale) do
    Evaluation.value(tree, locale, @clock)
  end

  # The calls that this process makes of what reads a language, in order.
  defp traced(run) do
    Enum.each(@readers, fn reader ->
      Code.ensure_loaded!(reader)
      :erlang.trace_pattern({reader, :_, :_}, true, [:local])
    end)

    test = self()
    collector = start_supervised!({Task, fn -> collect(test, MapSet.new()) end})

    :erlang.trace(test, true, [:call, {:tracer, collector}])
    run.()
    :erlang.trace(test, false, [:call])
    Enum.each(@readers, &:erlang.trace_pattern({&1, :_, :_}, false, [:local]))

    collected(collector)
  end

  defp collect(test, called) do
    receive do
      {:trace, _process, :call, {module, function, arguments}} ->
        collect(test, MapSet.put(called, {module, function, length(arguments)}))

      :finish ->
        send(test, {:called, Enum.sort(called)})
    end
  end

  defp collected(collector) do
    reference = :erlang.trace_delivered(self())

    receive do
      {:trace_delivered, _process, ^reference} -> send(collector, :finish)
    end

    receive do
      {:called, called} -> called
    end
  end

  defp aliases(source) do
    {_tree, found} =
      source
      |> Code.string_to_quoted!()
      |> Macro.prewalk([], fn
        {:alias, _, [{{:., _, [{:__aliases__, _, base}, :{}]}, _, names}]} = node, found ->
          {node, Enum.map(names, fn {_, _, name} -> Module.concat(base ++ name) end) ++ found}

        {:__aliases__, _, [first | _rest] = name} = node, found when is_atom(first) ->
          {node, [Module.concat(name) | found]}

        node, found ->
          {node, found}
      end)

    found
  end
end
