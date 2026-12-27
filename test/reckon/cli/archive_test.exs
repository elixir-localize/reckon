defmodule Reckon.CLI.ArchiveTest do
  use ExUnit.Case, async: true

  alias Reckon.CLI.Archive

  @moduletag :tmp_dir

  defp escript(folder, text) do
    path = Path.join(folder, "command")
    files = [{~c"nothing/priv/data.txt", text}]

    :ok = :escript.create(String.to_charlist(path), [:shebang, {:archive, files, []}])
    path
  end

  defp copies(cache) do
    cache
    |> Path.join("*/*/nothing/priv/data.txt")
    |> Path.wildcard()
    |> Enum.map(&File.read!/1)
  end

  test "nothing is unpacked outside an escript", %{tmp_dir: folder} do
    cache = Path.join(folder, "cache")

    assert Archive.unpack(cache) == :ok
    refute File.exists?(cache)
  end

  test "an escript is unpacked once, and a new build takes its place", %{tmp_dir: folder} do
    cache = Path.join(folder, "cache")
    command = escript(folder, "first")

    assert Archive.unpack(command, cache) == :ok
    assert Archive.unpack(command, cache) == :ok
    assert copies(cache) == ["first"]

    command = escript(folder, "the second")

    assert Archive.unpack(command, cache) == :ok
    assert copies(cache) == ["the second"]
  end

  test "several at once leave one whole copy", %{tmp_dir: folder} do
    cache = Path.join(folder, "cache")
    command = escript(folder, "first")

    results =
      1..8
      |> Task.async_stream(fn _run -> Archive.unpack(command, cache) end)
      |> Enum.map(fn {:ok, result} -> result end)

    assert Enum.uniq(results) == [:ok]
    assert copies(cache) == ["first"]
  end

  test "a file that is no escript, and a cache that cannot be written, are errors",
       %{tmp_dir: folder} do
    text = Path.join(folder, "text")
    File.write!(text, "not an escript")

    assert {:error, _reason} = Archive.unpack(text, Path.join(folder, "cache"))
    assert {:error, _reason} = Archive.unpack(escript(folder, "first"), text)
    assert {:error, :enoent} = Archive.unpack(Path.join(folder, "none"), folder)
  end
end
