defmodule Reckon.Tokenizer.SaidLengths do
  @moduledoc false

  # Lengths that are said or written as something else is, put into figures and a
  # unit: `Viertelstunde`, `a quarter of an hour`, `hora y media` with no `una` before it, the hyphen of a
  # `12-hour shift`, and what is written as a clock has it.
  #
  # `1:30` is a time of day, and a length only where nothing else can be meant:
  # added to others like it, multiplied, or asked for in minutes. In `5:30 per km`
  # the first is minutes. `1:30 - 0:45` is from one time to the other.

  alias Reckon.{Language, Locales, Plain}
  alias Reckon.Tokenizer.Spelled

  @clock "\\d{1,3}:[0-5]\\d"
  @number "\\d(?:[\\d.,\\x{A0}\\x{202F}’' ]*\\d)?"
  @plus "(?:\\s*\\+\\s*|\\s+(?:#{Enum.join(Language.words(:said_lengths_plus), "|")})\\s+)"
  @divided "(?:\\s*[\\/÷]\\s*|\\s+(?:#{Enum.join(Language.words(:said_lengths_divided), "|")})\\s+)"
  @into Enum.join(Language.words(:said_lengths_into), "|")
  @units Enum.join(Language.words(:said_lengths_units), "|")
  @asked Enum.join(Language.words(:said_lengths_asked), "|")
  @per Enum.join(Language.words(:said_lengths_per), "|")
  @distances Enum.join(Language.words(:said_lengths_distances), "|")

  # The whole of a line whose clock times are lengths.
  @clocks_as_lengths [
    ~r/^\s*#{@clock}(?:#{@plus}#{@clock})+[\s.?!？！。]*$/iu,
    ~r/^\s*#{@clock}#{@divided}#{@number}[\s.?!？！。]*$/iu,
    ~r/^\s*#{@clock}\s+(?:#{@into})\s+(?:#{@units})[\s.?!？！。]*$/iu,
    ~r/^\s*#{@clock}(?:#{@asked})[\s.?!？！。]*$/u
  ]

  # `1:30 times 3`. The words are those of the line's own language, since the Italian
  # `per` of `1:30 per 3` is another word in English.
  @multiplied Map.new(Language.codes(), fn language ->
                words =
                  Enum.join(["times" | Language.get(:said_lengths_times, language, [])], "|")

                times = "(?:\\s*[*×·x]\\s*|\\s+(?:#{words})\\s+)"

                {language,
                 [
                   ~r/^\s*#{@clock}#{times}#{@number}[\s.?!？！。]*$/iu,
                   ~r/^\s*#{@number}#{times}#{@clock}[\s.?!？！。]*$/iu
                 ]}
              end)

  @one_clock ~r/(\d{1,3}):([0-5]\d)/u

  # `5:30 per km`
  @pace ~r/(?<![\p{N}.,:])(\d{1,2}):([0-5]\d)(?=(?:\s*\/\s*| (?:#{@per}) )(?:#{@distances})(?!\p{L}))/iu

  @doc false
  @spec digits(String.t(), Locales.tag()) :: {String.t(), [Plain.replacement()]}
  def digits(text, locale) do
    language = Locales.language(locale)
    lengths = Language.get(:said_lengths_lengths, language, [])

    replacements =
      for {pattern, length} <- lengths,
          [{start, count}] <- Regex.scan(pattern, text, return: :index) do
        {start, count, length}
      end

    [replacements, clocks(text, language), paces(text)]
    |> Enum.concat()
    |> Enum.sort()
    |> Spelled.written(text)
  end

  defp clocks(text, language) do
    patterns = Map.get(@multiplied, language, []) ++ @clocks_as_lengths

    if Enum.any?(patterns, &Regex.match?(&1, text)) do
      in_figures(@one_clock, text, "h")
    else
      []
    end
  end

  defp paces(text) do
    in_figures(@pace, text, "min")
  end

  # Twelve places, and never three, which some languages would read as a thousand.
  defp in_figures(pattern, text, unit) do
    for [{start, length}, whole, sixtieths] <- Regex.scan(pattern, text, return: :index) do
      amount = number(text, whole) + number(text, sixtieths) / 60

      {start, length, "#{:erlang.float_to_binary(amount, [:compact, decimals: 12])} #{unit}"}
    end
  end

  defp number(text, {start, length}) do
    text
    |> binary_part(start, length)
    |> String.to_integer()
  end
end
