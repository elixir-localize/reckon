defmodule Reckon.CLITest do
  use ExUnit.Case, async: true

  import ExUnit.CaptureIO

  alias Reckon.CLI

  doctest Reckon.CLI

  defp run(arguments) do
    with_io(fn -> CLI.run(["--locale", "en"] ++ arguments) end)
  end

  test "a line is answered, whole or in several words" do
    assert run(["20% of 700"]) == {:ok, "140\n"}
    assert run(["20%", "of", "700"]) == {:ok, "140\n"}
  end

  test "a line that begins with a negative number is no option" do
    assert run(["-5 + 3"]) == {:ok, "-2\n"}
    assert run(["--", "-5", "+", "3"]) == {:ok, "-2\n"}
  end

  test "the last locale is the one that is read" do
    assert run(["-l", "de", "1.234,5 Meter in Kilometer"]) == {:ok, "1,2345 Kilometer\n"}
  end

  test "with no locale a line is read in its own language" do
    assert with_io(fn -> CLI.run(["1.234,5 Meter in Kilometer"]) end) ==
             {:ok, "1,2345 Kilometer\n"}
  end

  test "the zone is where the reader is" do
    here = ["--zone", "Asia/Tokyo", "how long until 6pm"]
    before = run(here)
    assert {:ok, _length} = answer = run(["--zone", "Asia/Tokyo", "how long until 6pm in Tokyo"])

    # A minute may pass between two of them, and not between all three.
    assert answer in [before, run(here)]
  end

  test "the tree is shown where it is asked for" do
    assert run(["--tree", "2 + 3"]) == {:ok, "{:add, {:number, 2}, {:number, 3}}\n"}
  end

  test "a line that is refused fails and says why" do
    assert {{:error, 1, "there is no calculation in that"}, ""} = run(["a note"])
    assert {{:error, 1, message}, ""} = run(["100 EUR in bananas"])
    assert message == "what is bananas? — write a unit or a currency code"
  end

  test "what cannot be read of the arguments fails with a status of its own" do
    assert {{:error, 2, "no such locale: xx"}, ""} = run(["-l", "xx", "1"])
    assert {{:error, 2, "no such time zone: Mars"}, ""} = run(["-z", "Mars", "1"])
    assert {{:error, 2, "cannot read --nothing." <> _advice}, ""} = run(["--nothing", "1"])
  end

  test "the version and the help need no line" do
    assert {:ok, "Reckon v" <> _version} = run(["--version"])
    assert {:ok, "Usage: reckon" <> _usage} = run(["--help"])
  end

  test "a sheet is read from standard input, and a line that is refused is left out" do
    sheet = "# Trip\nhotel = $120\nhotel * 3\n100 USD in bananas\nsum\n"

    refused =
      capture_io(:stderr, fn ->
        answers =
          capture_io([input: sheet], fn ->
            assert CLI.run(["--locale", "en"]) == :ok
          end)

        assert answers == "$120.00\n$360.00\n$360.00\n"
      end)

    assert refused =~ "reckon: line 4: what is bananas?"
  end
end
