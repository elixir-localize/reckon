defmodule Mix.Tasks.Reckon.GenerateGrammarGuide do
  @shortdoc "Writes the guide to the grammar from its rules"

  @moduledoc """
  Writes `guides/grammar.md` from the rules of `Reckon.Grammar`.

      mix reckon.generate_grammar_guide

  Run it after changing a rule: a test fails when the guide is not what the rules
  say.

  """

  use Mix.Task

  @requirements ["app.config"]

  @path "guides/grammar.md"

  @impl Mix.Task
  def run(_arguments) do
    File.mkdir_p!(Path.dirname(@path))
    File.write!(@path, Reckon.GrammarGuide.render())

    Mix.shell().info("Wrote #{length(Reckon.Grammar.rules())} rules to #{@path}")
  end
end
