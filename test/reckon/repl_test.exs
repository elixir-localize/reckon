defmodule Reckon.ReplTest do
  use ExUnit.Case, async: true

  import ExUnit.CaptureIO

  alias Reckon.Repl

  # What is answered, without the prompts.
  defp session(lines, options \\ []) do
    options = Keyword.merge([locale: :en, quiet: true], options)

    [input: Enum.join(lines, "\n") <> "\n", capture_prompt: false]
    |> capture_io(fn -> assert Repl.start(options) == :ok end)
    |> String.split("\n", trim: true)
  end

  test "each line has the ones above it" do
    assert session(["hotel = $120", "hotel * 3", "sum", "@2 / 2", "quit"]) ==
             ["$120.00", "$360.00", "$360.00", "$180.00"]
  end

  test "a line that is refused is not kept" do
    assert session(["2 + 2", "a note", "5 + 5", "sheet"]) ==
             ["4", "there is no calculation in that", "10", "1. 2 + 2  →  4", "2. 5 + 5  →  10"]
  end

  test "a heading is kept and has no answer" do
    assert session(["# Trip", "$5", "sheet"]) == ["$5.00", "1. # Trip", "2. $5  →  $5.00"]
  end

  test "the lines are begun again" do
    assert ["$5.00", "nothing yet"] = session(["price = $5", "clear", "sheet"])
  end

  test "the locale and the zone are changed" do
    assert session(["locale de", "2,5 * 2", "locale xx", "zone Mars", "zone Asia/Tokyo"]) ==
             ["5", "no such locale: xx", "no such time zone: Mars"]
  end

  test "the session greets, helps, and ends where its input does" do
    assert ["Reckon v" <> _greeting, "Write a calculation" <> _help | _rest] =
             session(["help"], quiet: false)
  end
end
