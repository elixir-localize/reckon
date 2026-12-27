defmodule Reckon.Temporal.Recurrence.DayParts do
  @moduledoc false

  # The part of the day a repeat comes in: `every Monday morning`, `jeden
  # Montagabend`, `chaque lundi matin`, `todos los lunes por la noche`, `毎朝`.
  #
  # The hours of each part are CLDR's, which has them for every language: the
  # evening begins at six in English and at four in Japanese. An answer names the
  # part and not its hours, since the line named no hour.
  #
  # A part is one of the repeat only beside its days. `Morning standup every
  # Monday` begins with a word of prose.

  alias Almanac.Weekdays
  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.Lasting

  # Each part with the name CLDR has for its hours and the words for it, of which
  # the first is what an answer says.
  @parts %{
    en: [
      {:morning, :morning1, ~w(morning mornings)},
      {:afternoon, :afternoon1, ~w(afternoon afternoons)},
      {:evening, :evening1, ~w(evening evenings)},
      {:night, :night1, ~w(night nights)}
    ],
    de: [
      {:morning, :morning1, ~w(Morgen morgens früh)},
      {:forenoon, :morning2, ~w(Vormittag vormittags)},
      {:midday, :afternoon1, ~w(Mittag mittags)},
      {:afternoon, :afternoon2, ~w(Nachmittag nachmittags)},
      {:evening, :evening1, ~w(Abend abends)},
      {:night, :night1, ~w(Nacht nachts)}
    ],
    fr: [
      {:morning, :morning1, ~w(matin matins)},
      {:afternoon, :afternoon1, ~w(après-midi après-midis)},
      {:evening, :evening1, ~w(soir soirs)},
      {:night, :night1, ~w(nuit nuits)}
    ],
    es: [
      {:small_hours, :morning1, ~w(madrugada madrugadas)},
      {:morning, :morning2, ~w(mañana mañanas)},
      {:afternoon, :evening1, ~w(tarde tardes)},
      {:night, :night1, ~w(noche noches)}
    ],
    ja: [
      {:morning, :morning1, ~w(朝)},
      {:midday, :afternoon1, ~w(昼)},
      {:evening, :evening1, ~w(夕方 夕)},
      {:night, :night1, ~w(夜 晩)},
      {:late_night, :night2, ~w(深夜 夜中)}
    ]
  }

  # What may stand between the days and the part, longest first.
  @before %{
    en: [~w(in the), ~w(at)],
    de: [~w(in der), ~w(am)],
    fr: [~w(dans la), ~w(le), ~w(au), ~w(la)],
    es: [~w(por la), ~w(en la), ~w(de la)],
    ja: [~w(の)]
  }

  @links ~w(and or und oder et ou y o e , & と)

  # Seven at night is before midnight, and four is after it.
  @night_from 6

  @day %{en: "day", de: "Tag", fr: "jour", es: "día", ja: "日"}

  # `Monday mornings` and `montagabends` are every one of them.
  @plural %{
    en: ~w(mornings afternoons evenings nights),
    de: ~w(morgens vormittags mittags nachmittags abends nachts)
  }
  @every %{en: "every", de: "jeden"}

  # What may come after those, where a word of prose may not.
  @bounding ~w(at from until till between except starting in on um von ab bis zwischen außer im am)

  @minutes_in_a_day 1440

  @type part ::
          :small_hours
          | :morning
          | :forenoon
          | :midday
          | :afternoon
          | :evening
          | :night
          | :late_night

  @doc false
  # Every part of the day a tree may have.
  @spec parts() :: [part()]
  def parts do
    for {_language, parts} <- @parts, {part, _name, _words} <- parts, uniq: true, do: part
  end

  @doc false
  @spec name(part(), Locales.tag()) :: String.t()
  def name(part, locale) do
    parts = Map.fetch!(@parts, Locales.language(locale))

    case List.keyfind(parts, part, 0) do
      {_part, _name, [word | _others]} -> word
      nil -> Atom.to_string(part)
    end
  end

  @doc false
  # The minutes of the day a part begins and ends at. One that ends before it
  # begins ends on the next day.
  @spec minutes(part(), Locales.tag()) :: {0..1440, 0..1440}
  def minutes(part, locale) do
    parts = Map.fetch!(@parts, Locales.language(locale))
    rules = Localize.SupplementalData.day_period_rules(locale)

    case List.keyfind(parts, part, 0) do
      {_part, name, _words} -> from_and_before(rules[name])
      nil -> from_and_before(nil)
    end
  end

  defp from_and_before(%{from: from, before: before}) do
    {from, before}
  end

  defp from_and_before(_no_rule) do
    {0, @minutes_in_a_day}
  end

  @doc false
  # The hour that a number is in a part of the day: seven in the evening is 19, and
  # two at night is 2.
  @spec hour(part(), 0..24) :: 0..24
  def hour(part, 12) when part in [:evening, :night, :late_night] do
    24
  end

  def hour(part, hour) when part in [:afternoon, :evening] and hour < 12 do
    hour + 12
  end

  def hour(:night, hour) when hour in @night_from..11 do
    hour + 12
  end

  def hour(:midday, hour) when hour < 5 do
    hour + 12
  end

  def hour(_part, hour) do
    hour
  end

  @doc false
  # The line with each part as one token, and `every morning` as every day in the
  # morning. The words before a part go with it.
  @spec mark([Token.t()], Locales.tag()) :: [Token.t()]
  def mark(tokens, locale) do
    context = %{locale: locale, language: Locales.language(locale)}

    tokens
    |> Enum.flat_map(&apart(&1, context))
    |> with_every(context)
    |> marked(nil, context)
  end

  defp with_every(
         [%Token{} = day, %Token{} = part | rest] = tokens,
         %{language: language} = context
       ) do
    plural? = String.downcase(part.source) in Map.get(@plural, language, [])

    if plural? and one_weekday?(day, context) and bounded?(rest, context) do
      every = Map.fetch!(@every, language)

      [Token.new(:word, every, every), %{day | value: without_side(day.value)}, part | rest]
    else
      tokens
    end
  end

  defp with_every(tokens, _context) do
    tokens
  end

  defp without_side(%{} = fields) do
    Map.delete(fields, :relative)
  end

  defp without_side(word) do
    word
  end

  defp one_weekday?(%Token{kind: :temporal, value: %{day_of_week: _day} = fields}, _context) do
    Enum.empty?(Map.keys(fields) -- [:calendar, :day_of_week, :relative])
  end

  defp one_weekday?(%Token{kind: kind, source: source}, context) do
    kind == :word and weekday?(source, context.locale)
  end

  # `2 times`, a date, a sum or nothing.
  defp bounded?([%Token{kind: :number}, %Token{source: times} | _rest], context) do
    Lasting.counting?(times, context.locale)
  end

  defp bounded?([%Token{kind: kind} = next | _rest], _context) do
    kind in [:temporal, :operator] or spoken(next) in @bounding
  end

  defp bounded?([], _context) do
    true
  end

  @doc false
  @spec part(Token.t()) :: part() | nil
  def part(%Token{value: {:part_of_day, part}}) do
    part
  end

  def part(_token) do
    nil
  end

  defp token(part) do
    %Token{Token.new(:word, "", "") | value: {:part_of_day, part}}
  end

  # `Montagabend` and `毎朝` are a day and its part in one word.
  defp apart(%Token{kind: :word, source: source} = token, %{language: :de} = context) do
    case Regex.run(~r/^(\p{L}+tag|\p{L}+woch|\p{L}+abend)(\p{L}+)$/iu, source) do
      [_all, day, rest] -> weekday_and_part(token, day, rest, context)
      nil -> [token]
    end
  end

  defp apart(%Token{kind: :word, source: "毎" <> rest} = token, %{language: :ja} = context) do
    case named(rest, context) do
      nil -> [token]
      _part -> [Token.new(:word, "毎日", "毎日"), %{token | value: rest, source: rest}]
    end
  end

  defp apart(token, _context) do
    [token]
  end

  defp weekday_and_part(token, day, rest, context) do
    if weekday?(day, context.locale) and not is_nil(named(rest, context)) do
      [Token.new(:word, day, day), %{token | value: rest, source: rest}]
    else
      [token]
    end
  end

  # `last` is the token before, and what a part has to be beside.
  defp marked([], _last, _context) do
    []
  end

  defp marked([token | rest] = tokens, last, context) do
    case part_at(tokens, last, context) do
      {:every, part, rest} -> day(context) ++ [token(part) | marked(rest, token(part), context)]
      {:beside, part, rest} -> [token(part) | marked(rest, token(part), context)]
      nil -> [token | marked(rest, token, context)]
    end
  end

  defp day(%{language: language}) do
    [Token.new(:unit, "day", Map.fetch!(@day, language))]
  end

  defp part_at(tokens, last, context) do
    cond do
      is_nil(last) -> nil
      day?(last, context) -> of_day(tokens, context)
      every?(last, context) -> of_every(tokens, context)
      not is_nil(part(last)) -> another(tokens, context)
      true -> nil
    end
  end

  defp of_every([token | rest], context) do
    case read(token, context) do
      {part, time} -> {:every, part, time ++ rest}
      nil -> nil
    end
  end

  defp of_day(tokens, context) do
    words = Enum.find(Map.fetch!(@before, context.language), [], &starts?(tokens, &1))

    case Enum.drop(tokens, length(words)) do
      [token | rest] -> beside(read(token, context), rest)
      [] -> nil
    end
  end

  # `every Monday morning and evening`
  defp another([link | rest], context) do
    if spoken(link) in @links do
      of_day(rest, context)
    end
  end

  defp beside(nil, _rest) do
    nil
  end

  defp beside({part, time}, rest) do
    {:beside, part, time ++ rest}
  end

  # `cada mañana a las 7`, whose morning is written as tomorrow is.
  defp read(%Token{value: {:at, {:deictic, :tomorrow}, time}} = token, %{language: language})
       when language in [:de, :es] do
    {:morning, [%{token | value: time}]}
  end

  defp read(%Token{source: source}, context) do
    part = named(source, context)

    if not is_nil(part) do
      {part, []}
    end
  end

  defp starts?(tokens, words) do
    said =
      tokens
      |> Enum.take(length(words))
      |> Enum.map(&spoken/1)

    said == words
  end

  defp named(source, context) do
    said = String.downcase(source)

    Enum.find_value(Map.fetch!(@parts, context.language), fn {part, _name, words} ->
      if Enum.any?(words, &(String.downcase(&1) == said)) do
        part
      end
    end)
  end

  # `every`, and the `les` of `tous les`.
  defp every?(%Token{} = token, context) do
    said = spoken(token)

    Lexicon.every?(said, context.locale) or
      Enum.any?(~w(tous toutes todos todas), &Lexicon.every?("#{&1} #{said}", context.locale))
  end

  defp day?(%Token{kind: :temporal, value: %{} = fields}, _context) do
    not is_map_key(fields, :hour) and
      Enum.any?([:day_of_week, :day, :holiday], &is_map_key(fields, &1))
  end

  defp day?(%Token{kind: :temporal, value: value}, _context) do
    match?({:weekend, _offset, _days}, value)
  end

  defp day?(%Token{kind: :unit, value: unit}, _context) do
    unit == "day"
  end

  defp day?(%Token{} = token, context) do
    said = spoken(token)

    said in ["weekend", "weekends", "wochenende", "week-end", "毎日"] or
      Lexicon.weekday?(said, context.locale) or
      Enum.any?([said, String.trim_trailing(said, "s")], &weekday?(&1, context.locale))
  end

  defp weekday?(word, locale) do
    match?({:ok, _weekday}, Weekdays.resolve(word, locale))
  end

  defp spoken(%Token{source: source}) do
    String.downcase(source)
  end
end
