defmodule Reckon.CLI do
  @moduledoc """
  The `reckon` command, which answers a line, a sheet or an interactive session.

      reckon "3 weeks from Tuesday"
      reckon --locale de "1.234,5 Meter in Kilometer"
      reckon < sheet.txt
      reckon

  It is an escript, built with `MIX_ENV=prod mix escript.build`. A line is read in the
  language and on the clock of the machine unless it is given others.

  A line that converts a currency needs an [Open Exchange Rates](https://openexchangerates.org)
  app id in the environment variable `OPEN_EXCHANGE_RATES_APP_ID`. The rates are asked for
  the first time a line needs one.

  """

  alias Reckon.CLI.{Archive, Rates, Reader}
  alias Reckon.{Detection, Locales, Refusal, Repl, Tree}

  @version Mix.Project.config()[:version]

  @switches [
    locale: :string,
    zone: :string,
    local: :boolean,
    tree: :boolean,
    quiet: :boolean,
    version: :boolean,
    help: :boolean
  ]

  @aliases [l: :locale, z: :zone, t: :tree, q: :quiet, v: :version, h: :help]

  # What keeps a name in its own direction in a sentence of the other, which a terminal
  # may show as a box.
  @isolates ["\u2066", "\u2067", "\u2068", "\u2069"]

  @usage """
  Usage: reckon [options] [line]

  With a line, answers it. With none, reads a sheet from standard input, or starts an
  interactive session on a terminal.

  Options:
    -l, --locale <id>   The language to read and answer in: en, en-GB, en-AU, de, fr, es, it, ja.
                        Without it, the language of the line
    -z, --zone <name>   Your time zone, such as Europe/Berlin
        --local         Answer in the units that are used where the locale is
    -t, --tree          Show how the line is read, and not its answer
    -q, --quiet         Start the session with no greeting
    -v, --version       Show the version
    -h, --help          Show this help

  Set OPEN_EXCHANGE_RATES_APP_ID to convert currencies.

  Examples:
    reckon "$25/hour * 14 hours"
    reckon "1 hour before sunset in Munich"
    reckon "20 % von 700"
    printf 'hotel = $120\\nhotel * 3\\n' | reckon
  """

  @doc """
  Runs the `reckon` escript with its arguments.

  ### Arguments

  * `arguments` is the list of command-line arguments. `--help` describes them.

  ### Returns

  * `:ok` once the answer is written. A line that is refused ends the escript with a
    status of 1, and arguments that are not understood with a status of 2. A line of a
    sheet that is refused is written to standard error, and the rest are answered.

  ### Example

      iex> ExUnit.CaptureIO.capture_io(fn -> Reckon.CLI.main(["--locale", "en", "20% of 700"]) end)
      "140\\n"

  """
  @spec main([String.t()]) :: :ok
  def main(arguments) do
    case run(arguments) do
      :ok ->
        :ok

      {:error, status, message} ->
        IO.puts(:stderr, "reckon: " <> message)
        System.halt(status)
    end
  end

  @doc false
  # What `main/1` does, without ending the program where it fails.
  @spec run([String.t()]) :: :ok | {:error, 1..2, String.t()}
  def run(arguments) do
    case OptionParser.parse(arguments, strict: @switches, aliases: @aliases) do
      {options, words, []} -> dispatch(options, words)
      {_options, _words, [{option, _value} | _rest]} -> misused(option)
    end
  end

  defp misused(option) do
    {:error, 2, "cannot read #{option}. Put `--` before a line that begins with a dash."}
  end

  defp dispatch(options, words) do
    cond do
      options[:version] -> IO.puts("Reckon v#{@version}")
      options[:help] -> IO.puts(String.trim_trailing(@usage))
      true -> start(options, words)
    end
  end

  defp start(options, words) do
    :io.setopts(:standard_io, encoding: :unicode)

    with :ok <- applications(),
         {:ok, reader} <- reader(options) do
      answer(words, reader, options)
    end
  end

  # The escript starts none of them itself, since they are not where they can be started
  # from until they are unpacked.
  defp applications do
    with :ok <- unpacked(Archive.unpack()) do
      started(Application.ensure_all_started(:reckon))
    end
  end

  defp unpacked(:ok) do
    :ok
  end

  defp unpacked({:error, reason}) do
    {:error, 1, "could not unpack itself into your cache folder: #{inspect(reason)}"}
  end

  defp started({:ok, _applications}) do
    :ok
  end

  defp started({:error, reason}) do
    {:error, 1, "could not start: #{inspect(reason)}"}
  end

  defp reader(options) do
    with {:ok, locale} <- locale(options[:locale]),
         {:ok, zone} <- zone(options[:zone]) do
      local? = Keyword.get(options, :local, false)

      {:ok, [locale: locale, zone: zone, prefer_local: local?, rates: &Rates.retrieve/0]}
    end
  end

  defp locale(nil) do
    {:ok, Reader.locale()}
  end

  defp locale(name) do
    case Locales.resolve(name) do
      {:ok, locale} -> {:ok, locale}
      {:error, _reason} -> {:error, 2, "no such locale: #{name}"}
    end
  end

  defp zone(nil) do
    {:ok, Reader.zone()}
  end

  defp zone(name) do
    if Reader.zone?(name) do
      {:ok, name}
    else
      {:error, 2, "no such time zone: #{name}"}
    end
  end

  defp answer([_ | _] = words, reader, options) do
    source = Enum.join(words, " ")

    with {:ok, reader} <- in_its_language(source, reader, options) do
      [line] = Rates.sheet(source, reader).lines

      case said(line, reader, options) do
        {:ok, answer} -> IO.puts(answer)
        {:error, message} -> {:error, 1, message}
        :none -> {:error, 1, "there is no calculation in that"}
      end
    end
  end

  defp answer([], reader, options) do
    if Repl.terminal?() do
      Repl.start([quiet: Keyword.get(options, :quiet, false)] ++ reader)
    else
      sheet(IO.read(:stdio, :eof), reader, options)
    end
  end

  defp sheet(source, reader, options) when is_binary(source) do
    with {:ok, reader} <- in_its_language(source, reader, options) do
      Enum.each(Rates.sheet(source, reader).lines, &write(&1, reader, options))
    end
  end

  defp sheet(_nothing, _reader, _options) do
    :ok
  end

  defp write(line, reader, options) do
    case said(line, reader, options) do
      {:ok, answer} -> IO.puts(answer)
      {:error, message} -> IO.puts(:stderr, "reckon: line #{line.index + 1}: #{message}")
      :none -> :ok
    end
  end

  # `--locale` is what the reader says. Without it the words do, and the machine's own
  # locale where they do not.
  defp in_its_language(source, reader, options) do
    if is_nil(options[:locale]) do
      detected(Detection.locale(source, Keyword.delete(reader, :rates)), reader)
    else
      {:ok, reader}
    end
  end

  defp detected({:ok, locale}, reader) do
    {:ok, Keyword.put(reader, :locale, locale)}
  end

  defp detected({:error, {:unsupported, language}}, _reader) do
    {:error, 1, "that is in a language that is not configured: #{language}"}
  end

  @doc false
  # What a line of a sheet is answered with, for a terminal.
  @spec said(Reckon.Line.t(), Keyword.t(), Keyword.t()) ::
          {:ok, String.t()} | {:error, String.t()} | :none
  def said(line, reader, options \\ []) do
    cond do
      is_binary(line.formatted) -> {:ok, shown(line, options)}
      line.error in [nil, :no_expression] -> :none
      true -> {:error, refusal(line.error, reader)}
    end
  end

  defp shown(%{tree: tree} = line, options) do
    if options[:tree] && Tree.valid?(tree) do
      inspect(tree)
    else
      plain(line.formatted)
    end
  end

  defp refusal(reason, reader) do
    case {Refusal.message(reason, locale: reader[:locale]), reason} do
      {message, _reason} when is_binary(message) -> plain(message)
      {nil, {:unexpected, source}} when is_binary(source) -> "cannot read `#{source}` there"
      {nil, {:no_exchange_rate, _from, _to}} -> Rates.refusal()
      {nil, _reason} -> "cannot be worked out"
    end
  end

  defp plain(text) do
    String.replace(text, @isolates, "")
  end
end
