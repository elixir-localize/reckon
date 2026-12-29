defmodule Mix.Tasks.Reckon.Language do
  @shortdoc "Reports what a language has still to say"

  @moduledoc """
  Reports what a language that Reckon reads has still to say.

      mix reckon.language it

  The report has four parts, in the order they are worth looking at:

  * The lines of `test/parallel` that are not read as their English.

  * The meanings of `test/parallel/every_language.txt` that it does not say.

  * The rules of `Reckon.Grammar` that it does not say though most others do, each with the
    reason it gives.

  * The tables that it has as `none` though most others fill them. One may be right: a thing
    may be said another way, or by the table `:rephrased`.

  """

  use Mix.Task

  alias Reckon.{Grammar, Language, Parallel}
  alias Reckon.Language.Tables

  @requirements ["app.start"]

  @impl Mix.Task
  def run([code]) do
    case Enum.find(Language.codes(), &(Atom.to_string(&1) == code)) do
      nil -> Mix.raise("#{code} is not read. The languages are #{inspect(Language.codes())}.")
      language -> report(language)
    end
  end

  def run(_arguments) do
    Mix.raise("Give the code of one language: mix reckon.language it")
  end

  defp report(language) do
    part("Lines that are not read as their English", wrong(language))
    part("Meanings that it does not say", Parallel.missing(language))
    part("Rules that most others say", unsaid(language))
    part("Empty tables that most others fill", empty(language))
  end

  defp part(title, lines) do
    Mix.shell().info("\n#{title}: #{length(lines)}\n")
    Enum.each(lines, &Mix.shell().info("  #{&1}"))
  end

  defp wrong(language) do
    for {english, line, read: read, expected: expected} <- Parallel.wrong(language) do
      "#{line}  (#{english})\n    is   #{inspect(read)}\n    not  #{inspect(expected)}"
    end
  end

  defp unsaid(language) do
    for rule <- Grammar.rules(),
        {:not_said, why} <- List.wrap(rule.said[language]),
        most?(language, &says?(rule.said[&1])) do
      "#{rule.section}.#{rule.name}: #{why}"
    end
  end

  defp says?(phrases) do
    phrases
    |> List.wrap()
    |> Enum.any?(&(not match?({:not_said, _why}, &1)))
  end

  defp empty(language) do
    for name <- Tables.names(),
        not Language.has?(name, language),
        most?(language, &Language.has?(name, &1)) do
      inspect(name)
    end
  end

  defp most?(language, says?) do
    others = Language.codes() -- [language]

    Enum.count(others, says?) * 2 > length(others)
  end
end
