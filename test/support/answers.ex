defmodule Reckon.Answers do
  @moduledoc false

  # What a line answers with, on a clock that does not move: noon in UTC on Sunday,
  # December 27, 2026, late enough in the year that a June with no year is the
  # next one.

  import ExUnit.Assertions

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
      String.replace(line.formatted, ~r/[\x{A0}\x{202F}\x{2009}]/u, " ")
    end
  end
end
