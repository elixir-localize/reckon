defmodule Reckon.Tokenizer.SaidLengths do
  @moduledoc false

  # Lengths that are said or written as something else is, put into figures and a
  # unit: `Viertelstunde`, `a quarter of an hour`, `hora y media` with no `una` before it, the hyphen of a
  # `12-hour shift`, and what is written as a clock has it.
  #
  # `1:30` is a time of day, and a length only where nothing else can be meant:
  # added to others like it, multiplied, or asked for in minutes. In `5:30 per km`
  # the first is minutes. `1:30 - 0:45` is from one time to the other.

  alias Reckon.{Locales, Plain}
  alias Reckon.Tokenizer.Spelled

  @lengths %{
    en: [
      {~r/(?<![\p{L}\p{N}])(?:three|3)[ -]quarters of an hour(?!\p{L})/iu, "45 minutes"},
      {~r/(?<![\p{L}\p{N}])(?:(?:a|one|1) )?quarter of an hour(?!\p{L})/iu, "15 minutes"},
      {~r/(?<=\d)-(?=(?:hour|minute|day|week|month|night|mile|km)\s+\p{L})/iu, " "}
    ],
    de: [
      {~r/(?<!\p{L})(?:(?:eine[rn]?|1) )?(?:Dreiviertelstunde|drei ?viertel Stunden?|drei Viertelstunden)(?!\p{L})/iu,
       "45 Minuten"},
      {~r/(?<!\p{L})(?<!drei )(?:(?:eine[rn]?|1) )?Viertelstunde(?!\p{L})/iu, "15 Minuten"},
      {~r/(?<=\d)-(?=(?:Stunden|Minuten|Tage|Wochen|Monate|Nächte)-\p{Lu})/u, " "},
      {~r/(?<=\d-Stunden|\d-Minuten|\d-Tage|\d-Wochen|\d-Monate|\d-Nächte)-(?=\p{Lu})/u, " "}
    ],
    fr: [
      {~r/(?<![\p{L}\p{N}])(?:trois|3) quarts d['’]heure(?!\p{L})/iu, "45 minutes"},
      {~r/(?<![\p{L}\p{N}])(?:(?:un|1) )?quart d['’]heure(?!\p{L})/iu, "15 minutes"}
    ],
    es: [
      {~r/(?<![\p{L}\p{N}])(?:tres|3) cuartos de hora(?!\p{L})/iu, "45 minutos"},
      {~r/(?<![\p{L}\p{N}])(?:(?:un|1) )?cuarto de hora(?!\p{L})/iu, "15 minutos"},
      {~r/(?<![\p{L}\p{N}] )(?<!\p{L})(?=hora y (?:media|cuarto)(?!\p{L}))/iu, "una "}
    ]
  }

  @clock "\\d{1,3}:[0-5]\\d"
  @number "\\d(?:[\\d.,\\x{A0}\\x{202F}’' ]*\\d)?"
  @plus "(?:\\s*\\+\\s*|\\s+(?:plus|más)\\s+)"
  @times "(?:\\s*[*×·x]\\s*|\\s+(?:times|mal|fois|por)\\s+)"
  @divided "(?:\\s*[\/÷]\\s*|\\s+(?:divided by|(?:geteilt )?durch|divisé par|dividido (?:por|entre)|entre)\\s+)"

  # The whole of a line whose clock times are lengths.
  @clocks_as_lengths [
    ~r/^\s*#{@clock}(?:#{@plus}#{@clock})+[\s.?!？！。]*$/iu,
    ~r/^\s*#{@clock}(?:#{@times}|#{@divided})#{@number}[\s.?!？！。]*$/iu,
    ~r/^\s*#{@number}#{@times}#{@clock}[\s.?!？！。]*$/iu,
    ~r/^\s*#{@clock}\s+(?:in|to|as|en)\s+(?:minutes?|mins?|seconds?|hours?|Minuten|Sekunden|Stunden|secondes?|heures?|minutos?|segundos?|horas?)[\s.?!？！。]*$/iu,
    ~r/^\s*#{@clock}(?:は|を)何?(?:分|秒|時間)(?:に|で)?[\s.?!？！。]*$/u
  ]

  @one_clock ~r/(\d{1,3}):([0-5]\d)/u

  # `5:30 per km`
  @pace ~r/(?<![\p{N}.,:])(\d{1,2}):([0-5]\d)(?=(?:\s*\/\s*| (?:per|a|an|pro|je|par|por|al|au) )(?:km|mi|miles?|kilomet(?:er|re)s?|kilomètres?|kilómetros?|Kilometer)(?!\p{L}))/iu

  @doc false
  @spec digits(String.t(), Locales.tag()) :: {String.t(), [Plain.replacement()]}
  def digits(text, locale) do
    lengths = Map.get(@lengths, Locales.language(locale), [])

    replacements =
      for {pattern, length} <- lengths,
          [{start, count}] <- Regex.scan(pattern, text, return: :index) do
        {start, count, length}
      end

    [replacements, clocks(text), paces(text)]
    |> Enum.concat()
    |> Enum.sort()
    |> Spelled.written(text)
  end

  defp clocks(text) do
    if Enum.any?(@clocks_as_lengths, &Regex.match?(&1, text)) do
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
