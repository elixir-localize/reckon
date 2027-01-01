defmodule Reckon.Answers do
  @moduledoc false

  # What a line answers with, on a clock that does not move: noon in UTC on Sunday,
  # December 27, 2026, late enough in the year that a June with no year is the
  # next one.

  import ExUnit.Assertions

  @folder Path.expand("../answers", __DIR__)
  @comment "#"

  @now ~U[2026-12-27 12:00:00Z]

  # Each line is a locale, what is written and what it answers, or `:refused`. The
  # spaces of the answer are plain ones.
  @spec assert_answers([{atom(), String.t(), String.t() | :refused}]) :: :ok
  def assert_answers(lines) do
    wrong =
      for {locale, source, expected} <- lines, got = answer(source, locale), got != expected do
        {locale, source, got: got, expected: expected}
      end

    assert wrong == []

    :ok
  end

  @spec answer(String.t(), atom()) :: String.t() | :refused
  def answer(source, locale) do
    line =
      source
      |> Reckon.Sheet.new(
        locale: locale,
        reference_datetime: @now,
        reference_date: DateTime.to_date(@now)
      )
      |> Map.fetch!(:lines)
      |> List.last()

    if is_nil(line.formatted) do
      :refused
    else
      # The dates of a repeat are kept apart from the text around them by marks.
      line.formatted
      |> String.replace(~r/[\x{A0}\x{202F}\x{2009}]/u, " ")
      |> String.replace(~r/[\x{2068}\x{2069}]/u, "")
    end
  end

  # The lines of `test/answers` of a language.
  @spec lines(atom()) :: [{atom(), String.t(), String.t() | :refused}]
  def lines(locale) do
    @folder
    |> Path.join("#{locale}.txt")
    |> File.read!()
    |> String.split("\n", trim: true)
    |> Enum.reject(&String.starts_with?(&1, @comment))
    |> Enum.map(&line(&1, locale))
  end

  # The same lines in parts of `size`, each with its number, for a test of each part.
  @spec parts(atom(), pos_integer()) ::
          [{[{atom(), String.t(), String.t() | :refused}], pos_integer()}]
  def parts(locale, size) do
    locale
    |> lines()
    |> Enum.chunk_every(size)
    |> Enum.with_index(1)
  end

  defp line(text, locale) do
    [source, answer] = String.split(text, " => ")

    if answer == "refused" do
      {locale, source, :refused}
    else
      {locale, source, answer}
    end
  end
end
