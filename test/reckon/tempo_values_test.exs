defmodule Reckon.TempoValuesTest do
  use ExUnit.Case, async: true

  # A date, a length or a repeat is made from its parts, with `Tempo.new/1` and what is
  # beside it. A text that is written to be parsed again has to be taken apart by
  # whatever changes it, and a part that it does not find is dropped.

  @from_text ~r/Tempo\.(?:from_iso8601|parse)|Tempo\.RRule\.parse|~o["\[({]|"(?:RRULE|FREQ)[:=]|;BY[A-Z]+=/

  test "no value of Tempo is made from text" do
    written =
      for file <- Path.wildcard("lib/**/*.ex"),
          {line, number} <- Enum.with_index(File.stream!(file), 1),
          line =~ @from_text,
          not (line =~ ~r/^\s*(?:#|iex>|\.\.\.>)/) do
        {file, number, line}
      end

    assert written == []
  end
end
