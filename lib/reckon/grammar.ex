defmodule Reckon.Grammar do
  @moduledoc """
  The phrases that Reckon reads, as rules that hold in every language.

  A rule is one thing that can be asked. It has the slots that vary in it, how
  each language says it, and the tree it makes, which is a `t:Reckon.Tree.t/0` and
  the same whatever the language. The guide [Grammar](grammar.html) is written
  from these rules, and the tests read every phrase the rules make.

  ## How a phrase is written

  A phrase is a template:

  * `{length}` stands for a slot, and `{length.dative}` for a form of it.

  * `[the]` can be left out, and one of `(of|in)` has to be there.

  * Anything else stands for itself.

  Some phrases are for particular values of the slots. They are written as a pair
  of the values and the templates, `{[offset: 1], ["next {unit}"]}`.

  A language that has no way to say something has `{:not_said, reason}` in place of
  the templates.

  ## What the grammar is not

  Reckon also skips the words around a phrase, so that `lunch: $20 with Ana` is
  $20. The rules say what is read and not what is skipped.

  """

  alias Reckon.Grammar.{
    Amounts,
    Arithmetic,
    Counting,
    Counts,
    Dates,
    Edges,
    Everyday,
    Finance,
    Measures,
    Moments,
    PartsOfDay,
    Periods,
    Prices,
    Questions,
    Refused,
    RepeatEnds,
    Repeats,
    RepeatTimes,
    Sheets,
    Spoken,
    Template,
    Times,
    Words,
    World
  }

  alias Reckon.Temporal.Recurrence.DayParts

  @languages Reckon.Language.codes()

  # The locale of each language, validated once, while compiling.
  @tags Map.new(@languages, &{&1, Localize.LanguageTag.new!(Atom.to_string(&1))})

  @typedoc "The values of a rule's slots."
  @type slots :: %{atom() => term()}

  @typedoc """
  One rule.

  * `:name` is what the rule is called, and `:section` the part of the grammar it
    is in.

  * `:means` says what it is, in a few words.

  * `:slots` has a kind and the values it is tried with for each slot, in order.

  * `:said` has the templates of each language.

  * `:tree` is the tree, with `{:slot, name}` where a slot's own tree goes, and
    `{:hours, part}` where a part of the day goes with the hours of the language. It is
    a list of pairs where the tree's shape depends on the slots.

  """
  @type rule :: %{
          name: atom(),
          section: atom(),
          means: String.t(),
          slots: [{atom(), {atom(), Enumerable.t()}}],
          said: %{atom() => list()},
          tree: term()
        }

  @doc """
  The rules, in the order the grammar has them.

  ### Returns

  * A list of `t:rule/0`.

  ### Examples

      iex> Enum.find(Reckon.Grammar.rules(), &(&1.name == :after_now)).means
      "a length of time counted forward from now"

  """
  @spec rules() :: [rule()]
  def rules do
    Enum.flat_map(modules(), fn {section, module} ->
      Enum.map(module.rules(), &Map.put(&1, :section, section))
    end)
  end

  @doc """
  The sections the rules are in, in order.

  ### Returns

  * A list of names.

  ### Examples

      iex> :dates in Reckon.Grammar.sections()
      true

  """
  @spec sections() :: [atom()]
  def sections do
    Keyword.keys(modules())
  end

  defp modules do
    [
      amounts: Amounts,
      arithmetic: Arithmetic,
      dates: Dates,
      edges: Edges,
      times: Times,
      counting: Counting,
      counts: Counts,
      repeats: Repeats,
      repeat_times: RepeatTimes,
      repeat_ends: RepeatEnds,
      moments: Moments,
      parts_of_day: PartsOfDay,
      periods: Periods,
      questions: Questions,
      spoken: Spoken,
      everyday: Everyday,
      measures: Measures,
      prices: Prices,
      finance: Finance,
      world: World,
      sheets: Sheets,
      refused: Refused
    ]
  end

  @doc """
  The languages the grammar is written in.

  ### Returns

  * A list of language names.

  ### Examples

      iex> Reckon.Grammar.languages()
      [:en, :de, :fr, :es, :it, :ja]

  """
  @spec languages() :: [:de | :en | :es | :fr | :it | :ja, ...]
  def languages do
    @languages
  end

  @doc """
  Every combination of the values a rule's slots are tried with.

  ### Arguments

  * `rule` is a `t:rule/0`.

  ### Returns

  * A list of `t:slots/0`.

  ### Example

      iex> rule = Enum.find(Reckon.Grammar.rules(), &(&1.name == :day_until_a_time))
      iex> Reckon.Grammar.cells(rule)
      [%{}]

  """
  @spec cells(rule()) :: [slots()]
  def cells(%{slots: slots}) do
    combinations(slots)
  end

  defp combinations([]) do
    [%{}]
  end

  defp combinations([{name, {_kind, values}} | rest]) do
    others = combinations(rest)

    for value <- values, other <- others do
      Map.put(other, name, value)
    end
  end

  @doc """
  How a language asks what a rule says, for one combination of its slots.

  ### Arguments

  * `rule` is a `t:rule/0`.

  * `slots` is one of `cells/1`.

  * `language` is one of `languages/0`.

  ### Returns

  * A list of phrases, or

  * `{:not_said, reason}` where the language has no way to say it.

  ### Example

      iex> rule = Enum.find(Reckon.Grammar.rules(), &(&1.name == :day_until_a_time))
      iex> Reckon.Grammar.phrases(rule, %{}, :de)
      ["morgen bis 17 Uhr"]

  """
  @spec phrases(rule(), slots(), atom()) :: [String.t()] | {:not_said, String.t()}
  def phrases(rule, slots, language) do
    templates =
      rule.said
      |> Map.fetch!(language)
      |> List.wrap()
      |> Enum.flat_map(&fitting(&1, slots))

    filled =
      Map.new(rule.slots, fn {name, {kind, _values}} ->
        {Atom.to_string(name), {kind, slots[name]}}
      end)

    fill = fn name, form ->
      {kind, value} = Map.fetch!(filled, name)
      Words.said(kind, value, language, form)
    end

    case Enum.filter(templates, &is_binary/1) do
      [] -> Enum.find(templates, [], &match?({:not_said, _reason}, &1))
      phrases -> expanded(phrases, fill)
    end
  end

  defp expanded(phrases, fill) do
    phrases
    |> Enum.flat_map(&Template.expand(&1, fill))
    |> Enum.uniq()
  end

  defp fitting({:not_said, _reason} = reason, _slots) do
    [reason]
  end

  defp fitting({values, templates}, slots) do
    if fits?(values, slots) do
      List.wrap(templates)
    else
      []
    end
  end

  defp fitting(template, _slots) do
    [template]
  end

  defp fits?(values, slots) do
    Enum.all?(values, fn
      {name, [_ | _] = several} -> slots[name] in several
      {name, value} -> slots[name] == value
    end)
  end

  @doc """
  The tree of a rule, for one combination of its slots.

  ### Arguments

  * `rule` is a `t:rule/0`.

  * `slots` is one of `cells/1`.

  * `language` is one of `languages/0`. It makes a difference only to a rule with a
    name in it, `price` or `Preis`, that the sheet itself declares, and to one of the
    days of a week, which begins on another day in each.

  ### Returns

  * A `t:Reckon.Tree.t/0`, or `:refused` for what is read and has no answer.

  ### Example

      iex> rule = Enum.find(Reckon.Grammar.rules(), &(&1.name == :day_until_a_time))
      iex> Reckon.Grammar.tree(rule, %{})
      {:at, {:relative, :day, 1}, {:time, 17, 0, 0}}

  """
  @spec tree(rule(), slots(), atom()) :: Reckon.Tree.t() | :refused
  def tree(rule, slots, language \\ :en)

  def tree(%{tree: [_ | _] = trees} = rule, slots, language) do
    {_values, tree} =
      Enum.find(trees, fn {values, _tree} ->
        fits?(values, Map.put(slots, :language, language))
      end)

    tree(%{rule | tree: tree}, slots, language)
  end

  def tree(%{tree: tree} = rule, slots, language) do
    kinds = Map.new(rule.slots, fn {name, {kind, _values}} -> {name, kind} end)

    tree
    |> filled(fn
      {:name, name} -> hd(Words.said(:name, name, language, nil))
      name -> Words.tree(kinds[name], slots[name])
    end)
    |> with_hours(language)
  end

  # A part of the day has the hours of the language.
  defp with_hours({:hours, part}, language) do
    DayParts.hours(part, Map.fetch!(@tags, language))
  end

  defp with_hours(tuple, language) when is_tuple(tuple) do
    tuple
    |> Tuple.to_list()
    |> with_hours(language)
    |> List.to_tuple()
  end

  defp with_hours(list, language) when is_list(list) do
    Enum.map(list, &with_hours(&1, language))
  end

  defp with_hours(term, _language) do
    term
  end

  defp filled({:slot, name}, fill) do
    fill.(name)
  end

  defp filled(%{} = map, fill) when not is_struct(map) do
    Map.new(map, fn {key, value} -> {key, filled(value, fill)} end)
  end

  defp filled(tuple, fill) when is_tuple(tuple) do
    tuple
    |> Tuple.to_list()
    |> Enum.map(&filled(&1, fill))
    |> List.to_tuple()
  end

  defp filled(list, fill) when is_list(list) do
    Enum.map(list, &filled(&1, fill))
  end

  defp filled(term, _fill) do
    term
  end
end
