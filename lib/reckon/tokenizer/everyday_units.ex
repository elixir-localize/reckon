defmodule Reckon.Tokenizer.EverydayUnits do
  @moduledoc false

  # Units as they are typed, where CLDR and Unity have them under another name or
  # in more than one word: `12 sq ft`, `12 m2`, `10 fl oz`, `100 F`, `feet and
  # inches`.
  #
  # And the words between a unit and an amount of time, which make a speed of a
  # distance and a distance of a speed: `100 km in 2 hours`, `60 mph for 2 hours`.

  alias Almanac.Units
  alias Localize.Unit
  alias Reckon.{Locales, Token}

  @squares ~w(sq sq.)
  @cubes ~w(cu cu.)
  @powers %{"2" => "square-", "3" => "cubic-"}

  # What converts and says nothing of how long.
  @converting ~w(to as into until till nach zu als bis à a comme jusqu'à como hasta へ に まで は)

  @lengths ~w(
    meter kilometer centimeter millimeter decimeter inch foot yard mile nautical-mile
  )

  @temperatures %{"F" => "fahrenheit", "C" => "celsius"}

  # Beside one of these an `F` is a farad and a `C` a coulomb.
  @electric ~w(volt ampere ohm watt joule farad coulomb hertz henry siemens)

  # Units that are said together, the larger first.
  @together ~w(
    foot-and-inch yard-and-foot mile-and-foot pound-and-ounce stone-and-pound hour-and-minute
    minute-and-second day-and-hour week-and-day year-and-month meter-and-centimeter
    kilometer-and-meter kilogram-and-gram
  )

  @times ~w(second minute hour day week month year)
  @clock_times ~w(second minute hour day)

  @for %{
    en: ~w(for over during),
    de: ~w(für über während lang),
    fr: ~w(pendant durant),
    es: ~w(durante por para),
    ja: ~w(で)
  }

  @power_units ~w(watt kilowatt megawatt horsepower metric-horsepower)

  # `5 km = ? miles`, `5 km sind wie viele Meilen`.
  @asking %{
    en: [
      ["is", "how", "many"],
      ["equals", "how", "many"],
      ["are", "how", "many"],
      ["=", "how", "many"],
      ["=", "?"],
      ["is", "what", "in"],
      ["into"]
    ],
    de: [["sind", "wie", "viele"], ["sind", "wieviele"], ["=", "?"], ["ist", "wie", "viel"]],
    fr: [["font", "combien", "de"], ["fait", "combien", "de"], ["=", "?"]],
    es: [["son", "cuántas"], ["son", "cuántos"], ["=", "?"]],
    ja: [["=", "?"]]
  }

  # Before its number: `大さじ2`.
  @spoons ~w(大さじ 小さじ)

  # Units whose size is not one, which a line that converts to or from them is
  # refused for: the fiscal `CV`, and the mat of a Japanese room, which differs by
  # region.
  @unknown %{en: [], de: [], fr: ~w(cv), es: [], ja: ~w(畳)}

  # CLDR 48 gives the Japanese foot as 4/121 of a metre where it is 10/33, and all
  # of these are worked out from it.
  @wrong_in_cldr ~w(rin sun shaku-length shaku-cloth ken jo-jp ri-jp)

  # Where a Zentner is 100 kilograms and not 50.
  @heavy_zentner [:AT, :CH]

  # What a `PS` is beside, in the languages it does not belong to.
  @power_symbol "PS"

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    language = Locales.language(locale)

    context = %{
      language: language,
      locale: locale,
      for: Map.fetch!(@for, language),
      asking: Map.fetch!(@asking, language),
      electric?: Enum.any?(tokens, &electric?/1)
    }

    tokens
    |> unknown(Map.fetch!(@unknown, language), language)
    |> joined(nil, context)
  end

  defp electric?(%Token{kind: :unit, value: name, source: source}) when is_binary(name) do
    not is_map_key(@temperatures, source) and Enum.any?(@electric, &String.contains?(name, &1))
  end

  defp electric?(_token) do
    false
  end

  # Only a line that converts depends on how large they are.
  defp unknown(tokens, names, language) do
    if Enum.any?(tokens, &(&1.value == :to)) do
      Enum.map(tokens, &refused(&1, names, language))
    else
      tokens
    end
  end

  defp refused(%Token{kind: :unit, value: name} = token, _names, _language)
       when name in @wrong_in_cldr do
    %{token | kind: :malformed}
  end

  defp refused(%Token{kind: :word, source: @power_symbol} = token, _names, language)
       when language in [:en, :ja] do
    unit("metric-horsepower", [token])
  end

  defp refused(%Token{kind: :word, source: source} = token, names, _language) do
    if String.downcase(source) in names do
      %{token | kind: :malformed}
    else
      token
    end
  end

  defp refused(token, _names, _language) do
    token
  end

  # The token before is `nil` at the head of the line.
  defp joined([], _before, _context) do
    []
  end

  defp joined(tokens, before, context) do
    case read(tokens, before, context) do
      {:ok, [_ | _] = read, rest} -> read ++ joined(rest, List.last(read), context)
      :error -> [hd(tokens) | joined(tl(tokens), hd(tokens), context)]
    end
  end

  # ── Names ──

  # `metric horsepower`
  defp read(
         [
           %Token{source: metric} = word,
           %Token{kind: :unit, value: "horsepower"} = unit | rest
         ],
         _before,
         %{language: :en}
       )
       when metric in ["metric", "Metric"] do
    {:ok, [unit("metric-horsepower", [word, unit])], rest}
  end

  defp read(
         [%Token{kind: :unit, value: "zentner"} = unit | rest],
         _before,
         %{locale: %{territory: territory}}
       )
       when territory in @heavy_zentner do
    {:ok, [%{unit | kind: :malformed}], rest}
  end

  # `Pferdestärken` and `馬力` are the metric ones, and only `hp` is the other.
  defp read(
         [%Token{kind: :unit, value: "horsepower", source: source} = unit | rest],
         _before,
         %{language: language}
       )
       when language != :en and source not in ["hp", "HP"] do
    {:ok, [unit("metric-horsepower", [unit])], rest}
  end

  # `11 stone 4`, whose second number is pounds.
  defp read(
         [
           %Token{kind: :number, value: whole} = number,
           %Token{source: name} = stone,
           %Token{kind: :number, value: pounds} = small | rest
         ],
         _before,
         %{language: :en}
       )
       when name in ["stone", "st"] and is_integer(whole) and pounds in 1..13 do
    if match?([%Token{kind: :unit} | _more], rest) do
      :error
    else
      {:ok,
       [
         number,
         %{stone | kind: :unit, value: "stone", alternatives: []},
         small,
         Token.new(:unit, "pound", "")
       ], rest}
    end
  end

  # `12 sq ft`
  defp read(
         [%Token{source: word} = power, %Token{kind: :unit, value: length} = unit | rest],
         _,
         _
       )
       when length in @lengths and word in @squares do
    {:ok, [unit("square-" <> length, [power, unit])], rest}
  end

  defp read(
         [%Token{source: word} = power, %Token{kind: :unit, value: length} = unit | rest],
         _,
         _
       )
       when length in @lengths and word in @cubes do
    {:ok, [unit("cubic-" <> length, [power, unit])], rest}
  end

  # `10 fl oz`
  defp read(
         [%Token{source: fluid} = word, %Token{kind: :unit, value: "ounce"} = unit | rest],
         _before,
         %{locale: locale}
       )
       when fluid in ["fl", "fl."] do
    {:ok, [unit(Units.local("fluid-ounce", locale), [word, unit])], rest}
  end

  # `35 mpg to l/100 km`, which is one unit to convert to.
  defp read(
         [
           %Token{value: :to} = to,
           %Token{kind: :unit, value: used} = unit,
           %Token{value: role} = per,
           %Token{kind: :number, value: 100} = hundred,
           %Token{kind: :unit, value: "kilometer"} = kilometer | rest
         ],
         _before,
         _context
       )
       when role in [:divide, :per] and used in ["liter", "kilowatt-hour"] do
    {:ok, [to, unit(used <> "-per-100-kilometer", [unit, per, hundred, kilometer])], rest}
  end

  # A British mile per gallon is of a British gallon.
  defp read([%Token{kind: :unit, value: "mile-per-gallon"} = unit | rest], _before, %{
         locale: locale
       }) do
    {:ok, [%{unit | value: Units.local("mile-per-gallon", locale)}], rest}
  end

  # `6 ft 2 in cm`, whose `in` is the inch and the conversion.
  defp read(
         [
           %Token{kind: :unit, value: "foot"} = foot,
           %Token{kind: :number} = number,
           %Token{source: "in"} = inch,
           %Token{kind: :unit} = target | rest
         ],
         _before,
         _context
       ) do
    {:ok, [foot, number, unit("inch", [inch]), unwritten(:keyword, :to), target], rest}
  end

  # `12 m2`
  defp read(
         [
           %Token{kind: :unit, value: length} = unit,
           %Token{kind: :number, source: power} = digit | rest
         ],
         _before,
         _context
       )
       when length in @lengths and is_map_key(@powers, power) do
    if Token.flush?(unit, digit) and not measures?(digit, rest) do
      {:ok, [unit(@powers[power] <> length, [unit, digit])], rest}
    else
      :error
    end
  end

  # `100 F`
  defp read(
         [%Token{kind: :unit, source: letter} = unit | rest],
         %Token{kind: :number},
         %{electric?: false}
       )
       when is_map_key(@temperatures, letter) do
    {:ok, [unit(@temperatures[letter], [unit])], rest}
  end

  # `quarter mile`
  defp read(
         [
           %Token{kind: :unit, value: "quarter", source: "quarter"} = quarter,
           %Token{kind: :unit, value: length} = unit | rest
         ],
         before,
         _context
       )
       when length in @lengths do
    if is_nil(before) or before.kind in [:operator, :word, :keyword] do
      {:ok, [%{quarter | kind: :number, value: 0.25, alternatives: []}, unit], rest}
    else
      :error
    end
  end

  # `大さじ2`
  defp read(
         [%Token{kind: :unit, source: spoon} = unit, %Token{kind: :number} = number | rest],
         _before,
         _context
       )
       when spoon in @spoons do
    {:ok, [unit, unwritten(:operator, :times), number], rest}
  end

  # ── What is converted to ──

  # `in feet and inches`
  defp read(
         [
           %Token{value: :to} = to,
           %Token{kind: :unit, value: large} = first,
           %Token{value: :intersect} = joiner,
           %Token{kind: :unit, value: small} = second | rest
         ],
         _before,
         _context
       )
       when is_binary(large) and is_binary(small) do
    name = large <> "-and-" <> small

    if name in @together do
      {:ok, [to, unit(name, [first, joiner, second])], rest}
    else
      :error
    end
  end

  # `in ft and in`, whose last word is the inch.
  defp read(
         [
           %Token{value: :to} = to,
           %Token{kind: :unit, value: "foot"} = foot,
           %Token{value: :intersect} = joiner,
           %Token{source: "in"} = inch
         ],
         _before,
         _context
       ) do
    {:ok, [to, unit("foot-and-inch", [foot, joiner, inch])], []}
  end

  # The French `3 m par 4 m`
  defp read(
         [
           %Token{source: "par"} = by,
           %Token{kind: :number} = number,
           %Token{kind: :unit, value: length} = unit | rest
         ],
         %Token{kind: :unit, value: length},
         _context
       )
       when length in @lengths do
    # `20 km par 30 km/h` is no area.
    if match?([%Token{value: :divide} | _rest], rest) do
      {:ok, [%{by | kind: :malformed}, number, unit], rest}
    else
      {:ok, [%{by | kind: :operator, value: :times, alternatives: []}, number, unit], rest}
    end
  end

  # ── Speeds ──

  # The German `100 km mit 50 km/h`. Before a price `mit` is no `at`.
  defp read(
         [
           %Token{source: "mit"} = at,
           %Token{kind: :number} = number,
           %Token{} = unit,
           per,
           time | rest
         ],
         %Token{kind: :unit},
         %{language: :de}
       ) do
    if unit.value in @lengths and per.value == :divide and time.value in @clock_times do
      {:ok, [%{at | kind: :keyword, value: :at, alternatives: []}, number, unit, per, time], rest}
    else
      :error
    end
  end

  # `2時間で100km` and `10分で8GB`, which say the time first.
  defp read(
         [%Token{source: "で"} = word, %Token{kind: :number} = number, unit | rest],
         %Token{kind: :unit, value: time},
         %{language: :ja}
       )
       when time in @clock_times do
    if unit.kind == :unit and is_binary(unit.value) and unit.value not in @times and
         not String.contains?(unit.value, "-per-") and not divided?(rest) do
      {:ok, [%{word | kind: :operator, value: :per_reversed, alternatives: []}, number, unit],
       rest}
    else
      :error
    end
  end

  # `100 km in 2 hours` and `8 GB in 10 minutes`
  defp read(
         [%Token{value: :to} = to, %Token{kind: :number} = number, unit | rest],
         %Token{kind: :unit, value: measured},
         _context
       )
       when is_binary(measured) and measured not in @times do
    if unit.kind == :unit and unit.value in @clock_times and in?(to) and
         not String.contains?(measured, "-per-") do
      {:ok, [%{to | kind: :operator, value: :divide, alternatives: []}, number, unit], rest}
    else
      :error
    end
  end

  defp read([word | rest] = tokens, %Token{kind: :unit, value: value}, context)
       when is_binary(value) do
    with :error <- for_a_time(word, rest, value, context) do
      asked(tokens, context)
    end
  end

  defp read(_tokens, _before, _context) do
    :error
  end

  # `20 km to 20 hours` is no speed.
  defp in?(%Token{source: source}) do
    String.downcase(source) not in @converting
  end

  # `60 mph for 2 hours`, and `100 W for 5 hours`
  defp for_a_time(
         %Token{kind: kind, source: source} = word,
         [%Token{kind: :number} = number, %Token{kind: :unit, value: time} = unit | rest],
         value,
         context
       )
       when kind in [:word, :keyword] and time in @clock_times do
    if String.downcase(source) in context.for and timed?(value) do
      {:ok, [%{word | kind: :operator, value: :times, alternatives: []}, number, unit], rest}
    else
      :error
    end
  end

  defp for_a_time(_word, _rest, _value, _context) do
    :error
  end

  defp timed?(unit) do
    unit in @power_units or Enum.any?(@clock_times, &String.ends_with?(unit, "-per-" <> &1))
  end

  defp asked(tokens, context) do
    Enum.find_value(context.asking, :error, fn phrase ->
      {taken, rest} = Enum.split(tokens, length(phrase))

      if Enum.map(taken, &String.downcase(&1.source)) == phrase and
           match?([%Token{kind: :unit} | _rest], rest) do
        {:ok, [conversion(taken)], rest}
      end
    end)
  end

  defp conversion(taken) do
    :keyword
    |> Token.new(:to, Enum.map_join(taken, " ", & &1.source))
    |> Token.covering(taken)
  end

  # `5m2kg` is five metres and two kilograms.
  defp measures?(digit, [%Token{kind: :unit} = unit | _rest]) do
    Token.flush?(digit, unit)
  end

  defp measures?(_digit, _rest) do
    false
  end

  defp unit(name, taken) do
    name = known(name)

    :unit
    |> Token.new(name, Enum.map_join(taken, " ", & &1.source))
    |> Token.covering(taken)
  end

  defp known(name) do
    case Unit.new(1, name) do
      {:ok, unit} -> unit.name
      {:error, _reason} -> name
    end
  end

  defp unwritten(kind, value) do
    Token.new(kind, value, "")
  end

  # The speed of `20時間で30km/h` is one already.
  defp divided?([%Token{value: role} | _rest]) do
    role in [:divide, :per]
  end

  defp divided?([]) do
    false
  end
end
