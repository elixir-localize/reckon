defmodule Reckon.CLI.Archive do
  @moduledoc false

  # An escript keeps its applications in an archive, where no `File` function can read
  # their data and no NIF can load. Almanac, Astro, Localize, the dictionaries for
  # Japanese and SQLite all need one or the other, so the archive is unpacked into the
  # user's cache the first time it runs, and the applications are started from there.
  #
  # A copy is of one build of one escript. A new build replaces it.

  @doc false
  # Does nothing where Reckon is not in an escript.
  @spec unpack(Path.t()) :: :ok | {:error, term()}
  def unpack(cache \\ to_string(:filename.basedir(:user_cache, ~c"reckon"))) do
    case enclosing_file(to_string(:code.lib_dir(:reckon))) do
      {:ok, escript} -> unpack(escript, cache)
      :error -> :ok
    end
  end

  @doc false
  @spec unpack(Path.t(), Path.t()) :: :ok | {:error, term()}
  def unpack(escript, cache) do
    with {:ok, stat} <- File.stat(escript, time: :posix),
         directory = directory(escript, stat, cache),
         :ok <- extract(escript, directory) do
      load_from(directory)
    end
  end

  # The first part of the path that is a file and not a directory.
  defp enclosing_file(path) do
    cond do
      File.regular?(path) -> {:ok, path}
      File.dir?(path) or Path.dirname(path) == path -> :error
      true -> enclosing_file(Path.dirname(path))
    end
  end

  defp directory(escript, stat, cache) do
    Path.join([cache, digest(Path.expand(escript)), digest("#{stat.size}-#{stat.mtime}")])
  end

  defp digest(text) do
    :sha256
    |> :crypto.hash(text)
    |> binary_part(0, 8)
    |> Base.encode16(case: :lower)
  end

  defp extract(escript, directory) do
    if File.dir?(directory) do
      :ok
    else
      with {:ok, archive} <- archive(escript) do
        write(archive, directory)
      end
    end
  end

  defp archive(escript) do
    with {:ok, sections} <- :escript.extract(String.to_charlist(escript), []) do
      {:ok, Keyword.fetch!(sections, :archive)}
    end
  end

  # Unpacked beside its place and then moved there, so that a copy is whole or is not
  # there, whoever else is unpacking one.
  defp write(archive, directory) do
    unpacked = "#{directory}.#{System.pid()}.#{System.unique_integer([:positive])}"

    with :ok <- File.mkdir_p(unpacked),
         {:ok, _files} <- :zip.unzip(archive, cwd: String.to_charlist(unpacked)),
         :ok <- move(unpacked, directory) do
      remove_earlier(directory)
    end
  end

  # The builds before this one, and not what another run is unpacking of it.
  defp remove_earlier(directory) do
    directory
    |> Path.dirname()
    |> Path.join("*")
    |> Path.wildcard()
    |> Enum.reject(&String.starts_with?(&1, directory))
    |> Enum.each(&File.rm_rf/1)
  end

  defp move(unpacked, directory) do
    case File.rename(unpacked, directory) do
      :ok ->
        :ok

      {:error, reason} ->
        File.rm_rf(unpacked)

        if File.dir?(directory) do
          :ok
        else
          {:error, reason}
        end
    end
  end

  defp load_from(directory) do
    directory
    |> Path.join("*/ebin")
    |> Path.wildcard()
    |> Enum.map(&String.to_charlist/1)
    |> :code.add_pathsa()
  end
end
