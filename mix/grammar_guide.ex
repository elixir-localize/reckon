defmodule Reckon.GrammarGuide do
  @moduledoc """
  Writes `guides/grammar.md` from `Reckon.Grammar`.

  `mix reckon.generate_grammar_guide` calls it, and a test compares the guide
  with it, so that the guide is always the grammar that is tested.

  """

  alias Reckon.Grammar
  alias Reckon.Grammar.Words

  @languages %{
    en: "English",
    de: "German",
    fr: "French",
    es: "Spanish",
    it: "Italian",
    ja: "Japanese"
  }

  @sections %{
    amounts: "Numbers, units, percentages and money.",
    arithmetic: "Remainders, factorials, parts of a whole and products with no sign.",
    dates: "Days, weeks, months, quarters and years, and what is counted from them.",
    edges:
      "The start and the end of a period, which are days, and its early, middle and late parts, which are not.",
    times: "Times of day, the spans between them, and the time in another place.",
    counting: "How long it is between two days, and working days.",
    counts: "How many days of a kind a period has, and what is left of one.",
    repeats: "Days that come round.",
    repeat_times: "When in a day something comes round, and the days it leaves out.",
    repeat_ends:
      "Meetings and working weeks that come round, and where they begin or end, said first or last.",
    moments: "A time on a day beside another, and the hours from one.",
    parts_of_day: "A part of one day, an hour in it, and what is counted from it.",
    periods: "Weekends, weeks and halves of a year, decades and years before the common era.",
    questions: "Lines that ask something in so many words.",
    spoken: "Sums said in words.",
    everyday: "What is said rather than written: the clock read aloud, sizes and speeds.",
    measures: "Units as they are typed, and speeds, consumption and power.",
    prices: "Prices in a list or for several things, tips and discounts.",
    finance: "Pay, taxes and what they come to.",
    world: "The clocks of other places, the sun and the moon.",
    sheets: "What depends on the lines above, the sky, and other calendars.",
    refused: "Lines that have a number in them and no answer."
  }

  @introduction """
  # Grammar

  This is what Reckon reads, as rules that hold in every language. Each rule is one thing that can be asked. It has the ways each language says it and the tree it makes, which is a [`Reckon.Tree`](https://hexdocs.pm/reckon/Reckon.Tree.html) and the same whatever the language. The guide is written from `Reckon.Grammar`, and the tests read every phrase that the rules make, in every language, and check both the tree and the answer.

  ## Notation

  * **`{day}`** — a slot, whose values are listed with the rule. A form of it is written after a point, `{day.many}`.

  * **`[the]`** — can be left out.

  * **`(of|in)`** — one of these has to be there.

  * **`⏎`** — begins another line of the sheet.

  * **`\\(`** — a bracket that is part of the phrase.

  In a tree, a slot is written `{:slot, :day}` and stands for the tree of its value.

  ## What is around a phrase

  A line may have a label, `Lunch: $20`, words around the phrase, `$20 with Ana`, a tag, `$20 #food`, and a comment, `$20 // cash`. It may begin with a capital and end in a mark. None of them changes the tree.
  """

  @doc """
  The text of the guide.

  ### Returns

  * A string.

  """
  @spec render() :: String.t()
  def render do
    sections = Enum.map(Grammar.sections(), &section/1)

    Enum.join([String.trim(@introduction), slots() | sections], "\n\n") <> "\n"
  end

  # How each kind of slot is written, by the first value that a rule tries.
  defp slots do
    kinds =
      for %{slots: slots} <- Grammar.rules(), {_name, {kind, values}} <- slots, kind != :choice do
        {kind, Enum.at(values, 0)}
      end

    rows =
      kinds
      |> Enum.uniq_by(&elem(&1, 0))
      |> Enum.sort()
      |> Enum.map_join("\n", &slot_row/1)

    names = Enum.map_join(Grammar.languages(), " | ", &@languages[&1])
    rule = String.duplicate("---|", length(Grammar.languages()) + 1)

    """
    ## Slots

    Each kind of slot is written as the language writes it. This is one value of each.

    | Kind | #{names} |
    |#{rule}
    #{rows}
    """
    |> String.trim()
  end

  defp slot_row({kind, value}) do
    said =
      Enum.map_join(Grammar.languages(), " | ", fn language ->
        kind
        |> Words.said(value, language, form(kind))
        |> Enum.map_join(", ", &code/1)
      end)

    "| `#{kind}` | #{said} |"
  end

  # A conversion is written in two parts.
  defp form(:conversion) do
    "from"
  end

  defp form(:position) do
    "digits"
  end

  defp form(_kind) do
    nil
  end

  defp section(section) do
    rules =
      Grammar.rules()
      |> Enum.filter(&(&1.section == section))
      |> Enum.map(&rule/1)

    heading = "## #{String.capitalize(Atom.to_string(section))}"

    Enum.join([heading, Map.fetch!(@sections, section) | rules], "\n\n")
  end

  defp rule(rule) do
    parts =
      ["### `#{rule.name}`", sentence(rule.means)] ++
        slot_values(rule.slots) ++
        Enum.map(Grammar.languages(), &said(&1, List.wrap(rule.said[&1]))) ++
        ["```elixir\n#{tree(rule.tree)}\n```"]

    Enum.join(parts, "\n\n")
  end

  defp sentence(<<first::utf8, rest::binary>>) do
    "#{String.upcase(<<first::utf8>>)}#{rest}."
  end

  defp slot_values(slots) do
    for {name, {kind, values}} <- slots do
      written =
        values
        |> Enum.to_list()
        |> inspect(limit: 12, charlists: :as_lists)

      "* `{#{name}}` is a `#{kind}`: `#{written}`."
    end
  end

  defp said(language, [{:not_said, reason}]) do
    "* **#{@languages[language]}** — not said: #{reason}."
  end

  defp said(language, templates) do
    "* **#{@languages[language]}** — #{Enum.map_join(templates, "; ", &template/1)}."
  end

  defp template({:not_said, reason}) do
    "otherwise not said: #{reason}"
  end

  defp template({values, {:not_said, reason}}) do
    "where #{conditions(values)}, not said: #{reason}"
  end

  defp template({values, templates}) do
    said =
      templates
      |> List.wrap()
      |> Enum.map_join(", ", &code/1)

    "where #{conditions(values)}, #{said}"
  end

  defp template(template) do
    code(template)
  end

  defp conditions(values) do
    Enum.map_join(values, " and ", fn {name, value} -> "`#{name}` is #{one_of(value)}" end)
  end

  defp one_of([_ | _] = values) do
    Enum.map_join(values, " or ", &code(inspect(&1)))
  end

  defp one_of(value) do
    code(inspect(value))
  end

  defp code(text) do
    text = String.replace(text, "\n", " ⏎ ")

    if String.contains?(text, "`") do
      "`` #{text} ``"
    else
      "`#{text}`"
    end
  end

  defp tree(:refused) do
    ":refused"
  end

  defp tree([_ | _] = trees) do
    Enum.map_join(trees, "\n\n", fn {values, tree} ->
      where =
        Enum.map_join(values, " and ", fn {name, value} -> "#{name} is #{inspect(value)}" end)

      "# where #{where}\n#{formatted(tree)}"
    end)
  end

  defp tree(tree) do
    formatted(tree)
  end

  defp formatted(tree) do
    tree
    |> inspect(limit: :infinity, charlists: :as_lists, custom_options: [sort_maps: true])
    |> Code.format_string!()
    |> IO.iodata_to_binary()
  end
end
