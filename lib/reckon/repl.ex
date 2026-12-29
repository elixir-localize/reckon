defmodule Reckon.Repl do
  @moduledoc """
  An interactive session: a sheet that is written a line at a time.

  Each line can use the names and the lines above it, as in any `Reckon.Sheet`. A line
  that is refused is not kept, so `@2` is the second that was.

      1> hotel = $120
      $120.00
      2> hotel * 3
      $360.00
      3> @2 / 2
      $180.00

  """

  alias Reckon.CLI
  alias Reckon.CLI.{Rates, Reader}
  alias Reckon.Locales

  @version Mix.Project.config()[:version]
  @history "~/.reckon_history"

  @help """
  Write a calculation the way you would say it:

    $25/hour * 14 hours         3 weeks from Tuesday
    5 km in miles               6pm Sydney in Chicago
    hotel = $120                1 hour before sunset in Munich
    hotel * 3                   how long until 5pm
    @2 + $15                    every Friday the 13th

  Commands:

    sheet            Show the lines so far, with their answers
    clear            Begin again
    locale <id>      Read and answer in another language: en, en-GB, en-AU, de, fr, es, it, ja
    zone <name>      Set your time zone, such as Europe/Berlin
    help             Show this help
    quit             End the session, as exit and Ctrl-D do
  """

  @doc """
  Starts the session, and reads lines from the terminal until it is ended.

  ### Arguments

  * `options` is a keyword list of options.

  ### Options

  * `:locale` is the locale the lines are read and answered in: a string, an atom or a
    `t:Localize.LanguageTag.t/0`. The default is `Localize.get_locale/0`.

  * `:zone` is the reader's own IANA time zone. The default is none.

  * `:prefer_local` is whether a quantity is answered in the units the reader's territory
    uses. The default is `false`.

  * `:quiet` is whether the session starts with no greeting. The default is `false`.

  * `:history` is the folder that the lines are kept in from one session to the next, or
    `nil` to keep none. The default is `"~/.reckon_history"`. IEx keeps its own.

  ### Returns

  * `:ok` when the session ends, or

  * `{:error, 1, message}` when it ends by itself.

  ### Example

  From `iex -S mix`:

      iex> Reckon.Repl.start(locale: :de, quiet: true)

  """
  @spec start(Keyword.t()) :: :ok | {:error, 1, String.t()}
  def start(options \\ []) do
    options = Keyword.put(options, :locale, Locales.from(options))

    if terminal?() and not iex?() do
      with_terminal(options)
    else
      session(options)
    end
  end

  @doc false
  # Whether standard input is a terminal.
  @spec terminal?() :: boolean()
  def terminal? do
    case :io.getopts(:standard_io) do
      options when is_list(options) -> Keyword.get(options, :stdin, false) == true
      _no_options -> false
    end
  end

  defp iex? do
    Code.ensure_loaded?(IEx) and IEx.started?()
  end

  # An escript has no line editing or history until the Erlang shell is started, and the
  # session is a process of that shell. It is watched, since the shell would wait for a
  # command of its own if the session ended by itself.
  defp with_terminal(options) do
    keep_history(Keyword.get(options, :history, @history))
    ended = make_ref()

    case :shell.start_interactive({__MODULE__, :__start__, [options, self(), ended]}) do
      :ok -> wait(ended)
      {:error, :already_started} -> session(options)
    end
  end

  defp wait(ended) do
    receive do
      {^ended, :started, session} ->
        monitor = Process.monitor(session)

        receive do
          {^ended, :done} ->
            Process.demonitor(monitor, [:flush])
            :ok

          {:DOWN, ^monitor, :process, ^session, _reason} ->
            {:error, 1, "the session ended by itself"}
        end
    end
  end

  defp keep_history(nil) do
    Application.put_env(:kernel, :shell_history, :disabled)
  end

  defp keep_history(folder) do
    path = Path.expand(folder)
    File.mkdir_p(path)

    Application.put_env(:kernel, :shell_history, :enabled)
    Application.put_env(:kernel, :shell_history_path, String.to_charlist(path))
  end

  @doc false
  # The shell makes the process that this returns its own, and is told of its end. It
  # announces every reason for one but `:terminated`.
  @spec __start__(Keyword.t(), pid(), reference()) :: pid()
  def __start__(options, parent, ended) do
    spawn(__MODULE__, :__session__, [options, parent, ended])
  end

  @doc false
  @dialyzer {:nowarn_function, __session__: 3}
  @spec __session__(Keyword.t(), pid(), reference()) :: no_return()
  def __session__(options, parent, ended) do
    send(parent, {ended, :started, self()})
    :io.setopts(:standard_io, binary: true, encoding: :unicode)
    session(options)
    send(parent, {ended, :done})
    exit(:terminated)
  end

  defp session(options) do
    if not Keyword.get(options, :quiet, false) do
      IO.puts("Reckon v#{@version} — `help` for help, `quit` to end")
    end

    reader = Keyword.take(options, [:locale, :zone, :prefer_local, :rates])

    loop([], reader)
  end

  # The lines are the last first.
  defp loop(lines, reader) do
    case IO.gets("#{length(lines) + 1}> ") do
      line when is_binary(line) -> next(String.trim(line), lines, reader)
      _ended -> IO.puts("")
    end
  end

  defp next(line, lines, reader) do
    case command(String.split(line), lines, reader) do
      :quit -> :ok
      {lines, reader} -> loop(lines, reader)
      :none -> loop(answer(line, lines, reader), reader)
    end
  end

  defp command([], lines, reader) do
    {lines, reader}
  end

  defp command([word], _lines, _reader) when word in ["quit", "exit"] do
    :quit
  end

  defp command(["help"], lines, reader) do
    IO.puts(String.trim_trailing(@help))
    {lines, reader}
  end

  defp command(["clear"], _lines, reader) do
    {[], reader}
  end

  defp command(["sheet"], lines, reader) do
    show(lines, reader)
    {lines, reader}
  end

  defp command(["locale", name], lines, reader) do
    case Locales.resolve(name) do
      {:ok, locale} ->
        {lines, Keyword.put(reader, :locale, locale)}

      {:error, _reason} ->
        IO.puts("no such locale: #{name}")
        {lines, reader}
    end
  end

  defp command(["zone", name], lines, reader) do
    if Reader.zone?(name) do
      {lines, Keyword.put(reader, :zone, name)}
    else
      IO.puts("no such time zone: #{name}")
      {lines, reader}
    end
  end

  defp command(_line, _lines, _reader) do
    :none
  end

  defp answer(line, lines, reader) do
    asked = List.last(sheet([line | lines], reader).lines)

    case CLI.said(asked, reader) do
      {:ok, answer} ->
        IO.puts(answer)
        [line | lines]

      {:error, message} ->
        IO.puts(message)
        lines

      # A heading or the start of a trip has no answer, and the lines after it need it.
      :none ->
        kept(asked, line, lines)
    end
  end

  defp kept(%{kind: :expression}, _line, lines) do
    IO.puts("there is no calculation in that")
    lines
  end

  defp kept(_heading, line, lines) do
    [line | lines]
  end

  defp show([], _reader) do
    IO.puts("nothing yet")
  end

  defp show(lines, reader) do
    for line <- sheet(lines, reader).lines do
      case CLI.said(line, reader) do
        {:ok, answer} -> IO.puts("#{line.index + 1}. #{line.source}  →  #{answer}")
        _no_answer -> IO.puts("#{line.index + 1}. #{line.source}")
      end
    end
  end

  defp sheet(lines, reader) do
    lines
    |> Enum.reverse()
    |> Enum.join("\n")
    |> Rates.sheet(reader)
  end
end
