defmodule Reckon.LocaleContractTest do
  use ExUnit.Case, async: true

  # The public API resolves a locale, once, and everything it calls takes a
  # language tag. A name for a locale that gets any further is read as another
  # language, or as English, and nothing says so.

  @public [
    Reckon,
    Reckon.Grammar,
    Reckon.Highlight,
    Reckon.Line,
    Reckon.Locales,
    Reckon.Refusal,
    Reckon.Sheet,
    Reckon.Timeline,
    Reckon.Value
  ]

  @names [:en, :de, :fr, :es, :it, :ja]

  defp internal do
    {:ok, modules} = :application.get_key(:reckon, :modules)

    # The grammar is written by language, and has no locale in it.
    for module <- modules -- @public,
        name = inspect(module),
        String.starts_with?(name, "Reckon."),
        not String.starts_with?(name, "Reckon.Grammar"),
        source(module) =~ ~r{/lib/reckon} do
      module
    end
  end

  defp source(module) do
    module.module_info(:compile)
    |> Keyword.fetch!(:source)
    |> to_string()
  end

  test "no internal function has a spec that takes a name for a locale" do
    named =
      for module <- internal(),
          {:ok, specs} <- [Code.Typespec.fetch_specs(module)],
          {{name, arity}, clauses} <- specs,
          clause <- clauses,
          clause
          |> then(&Code.Typespec.spec_to_quoted(name, &1))
          |> Macro.to_string()
          |> String.contains?("Locales.locale()") do
        {module, name, arity}
      end

    assert named == []
  end

  test "every locale in the head of an internal function is a tag in its spec" do
    untyped =
      for module <- internal(),
          tree = module |> source() |> File.read!() |> Code.string_to_quoted!(),
          specs = specs(tree),
          {name, arguments} <- heads(tree),
          {{:locale, _meta, context}, type} when is_atom(context) <-
            Enum.zip(arguments, Map.get(specs, {name, length(arguments)}, [])),
          type = Macro.to_string(type),
          type not in ["Locales.tag()", "Reckon.Locales.tag()", "tag()"] do
        {module, name, type}
      end

    assert Enum.uniq(untyped) == []
  end

  defp specs(tree) do
    for {:@, _, [{:spec, _, [{:"::", _, [{name, _, arguments}, _result]}]}]} <- nodes(tree),
        into: %{} do
      {{name, length(arguments)}, arguments}
    end
  end

  defp heads(tree) do
    for {:def, _, [head | _body]} <- nodes(tree),
        {name, _, [_ | _] = arguments} <- [without_guard(head)] do
      {name, arguments}
    end
  end

  defp without_guard({:when, _, [head, _guard]}) do
    head
  end

  defp without_guard(head) do
    head
  end

  defp nodes(tree) do
    tree
    |> Macro.prewalker()
    |> Enum.to_list()
  end

  test "no internal function has a locale to use where it is given none" do
    defaulted =
      for module <- internal(),
          path = source(module),
          {line, number} <- path |> File.read!() |> String.split("\n") |> Enum.with_index(1),
          line =~ ~r/get_locale\(\)|&Localize\.get_locale|locale \\\\|:locale, :[a-z]{2}\b/ or
            line =~ ~r/(?<!Localize\.)validate_locale\(/ do
        {Path.basename(path), number, String.trim(line)}
      end

    assert Enum.uniq(defaulted) == []
  end

  test "a name for a locale is refused where a tag is wanted" do
    for name <- @names ++ ["de", nil] do
      assert_raise FunctionClauseError, fn -> Reckon.Locales.language(name) end
    end
  end

  test "every form of a locale is read alike by the public API" do
    for name <- @names do
      {:ok, tag} = Reckon.Locales.resolve(name)

      for source <- ["2 + 3", "20 €/m", "1 kg"] do
        answers =
          for locale <- [name, to_string(name), tag] do
            Reckon.calculate(source, locale: locale)
          end

        assert [_one] = Enum.uniq(answers), "#{source} in #{name}"
      end
    end
  end
end
