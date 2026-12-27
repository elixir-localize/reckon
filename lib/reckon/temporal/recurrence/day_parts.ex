defmodule Reckon.Temporal.Recurrence.DayParts do
  @moduledoc false

  # The part of the day a repeat comes in: `every Monday morning`, `jeden
  # Montagabend`, `chaque lundi matin`, `todos los lunes por la noche`, `毎朝`.
  #
  # `Reckon.Tokenizer.PartsOfDay` reads the part of a single day with the same words.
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
  # the first is what an answer says. `午前` and `午後` are the halves of a day, whose
  # hours CLDR does not give.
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
      {:forenoon, {0, 720}, ~w(午前)},
      {:midday, :afternoon1, ~w(昼)},
      {:afternoon, {720, 1440}, ~w(午後)},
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
    es: [~w(por la), ~w(en la), ~w(de la), ~w(de)],
    ja: [~w(の)]
  }

  @links ~w(and or und oder et ou y o e , & と)

  # Seven at night is before midnight, and four is after it.
  @night_from 6

  # CLDR's night begins at midnight in German and French. It is that of the day before,
  # since `Freitagnacht` is the night from Friday to Saturday.
  @small_hours 6 * 60

  # The hours a part can have, which are looser than CLDR's: eight is as often in
  # the afternoon in Spanish as at night. An hour from 24 is on the next day.
  @hours %{
    small_hours: 0..7,
    morning: 0..12,
    forenoon: 0..12,
    midday: 10..16,
    afternoon: 12..23,
    evening: 15..24,
    night: 17..29,
    late_night: 21..29
  }

  @day %{en: "day", de: "Tag", fr: "jour", es: "día", ja: "日"}

  # `Monday mornings` and `montagabends` are every one of them.
  @plural %{
    en: ~w(mornings afternoons evenings nights),
    de: ~w(morgens vormittags mittags nachmittags abends nachts)
  }
  @every %{en: "every", de: "jeden"}
  @between_days ~w(and und or oder , &)

  # What a part of the day may come after, besides the name of a day.
  # `毎週末` is cut after the `週`.
  @whole_days ~w(weekend weekends wochenende week-end 週末 末 毎日
    weekdays werktags wochentags 平日)

  # `en semaine`, `entre semana`
  @working_week ~w(semaine semana)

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
  # begins ends on the next day, and one that is after 1440 is on it.
  @spec minutes(part(), Locales.tag()) :: {0..1800, 0..1800}
  def minutes(part, locale) do
    {from, before} = clock_minutes(part, locale)

    if part == :night and from < @small_hours do
      {from + @minutes_in_a_day, before + @minutes_in_a_day}
    else
      {from, before}
    end
  end

  defp clock_minutes(part, locale) do
    parts = Map.fetch!(@parts, Locales.language(locale))
    rules = Localize.SupplementalData.day_period_rules(locale)

    case List.keyfind(parts, part, 0) do
      {_part, {from, before}, _words} -> {from, before}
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
  # The hour that a time is in a part of the day: seven in the evening is 19, and
  # the one of `Friday night at 1` is 25, which is on the Saturday. A time that says
  # which half of the day it is in, `7pm` or `19 Uhr`, is `settled?`.
  @spec hour(part(), 0..24, boolean()) :: 0..29
  def hour(part, hour, settled?) do
    hour =
      if settled? do
        hour
      else
        hour(part, hour)
      end

    cond do
      hour == 0 and part in [:evening, :night, :late_night] -> 24
      hour in 1..5 and part in [:night, :late_night] -> hour + 24
      true -> hour
    end
  end

  @doc false
  # Whether an hour can be in a part: nine in the morning is not in the evening.
  @spec fits?(part(), 0..29) :: boolean()
  def fits?(part, hour) do
    hour in Map.fetch!(@hours, part)
  end

  @doc false
  # The hour that a number is in a part of the day, on the day itself.
  @spec hour(part(), 0..24) :: 0..24
  def hour(part, 12) when part in [:evening, :night, :late_night] do
    24
  end

  def hour(part, hour) when part in [:afternoon, :evening] and hour in 1..11 do
    hour + 12
  end

  def hour(:night, hour) when hour in @night_from..11 do
    hour + 12
  end

  def hour(:midday, hour) when hour in 1..4 do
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
    context = %{
      locale: locale,
      language: Locales.language(locale),
      dayed?: Enum.any?(tokens, &placed?(&1, locale))
    }

    tokens
    |> Enum.flat_map(&joined_part/1)
    |> Enum.flat_map(&apart(&1, context))
    |> with_every_of_several(context)
    |> marked(nil, context)
  end

  @doc false
  # Whether the tokens after a weekday make every one of them of it: `Montag abends`.
  @spec habit?(Token.t(), [Token.t()], Locales.tag()) :: boolean()
  def habit?(day, [%Token{source: part} | rest], locale) do
    language = Locales.language(locale)

    String.downcase(part) in Map.get(@plural, language, []) and
      (one_weekday?(day, %{locale: locale}) or spoken(day) == "weekday") and
      bounded?(rest, %{locale: locale})
  end

  def habit?(_day, [], _locale) do
    false
  end

  defp with_every([%Token{} = day | [part | rest] = after_day] = tokens, context) do
    %{language: language, locale: locale} = context

    if habit?(day, after_day, locale) do
      every = Map.fetch!(@every, language)

      [Token.new(:word, every, every), %{day | value: without_side(day.value)}, part | rest]
    else
      tokens
    end
  end

  defp with_every(tokens, _context) do
    tokens
  end

  # `Saturday and Sunday mornings`, `Samstag und Sonntag morgens`
  defp with_every_of_several([%Token{} = day, %Token{} = link | [_ | _] = rest] = tokens, context) do
    if one_weekday?(day, context) and spoken(link) in @between_days do
      every_of([day, link], rest, with_every(rest, context), tokens)
    else
      with_every(tokens, context)
    end
  end

  defp with_every_of_several(tokens, context) do
    with_every(tokens, context)
  end

  defp every_of(_before, rest, rest, tokens) do
    tokens
  end

  defp every_of([day, link], _rest, [every | days], _tokens) do
    [every, %{day | value: without_side(day.value)}, link | days]
  end

  defp without_side(%{} = fields) do
    Map.delete(fields, :relative)
  end

  defp without_side(word) do
    word
  end

  # `nächsten Montag abends` is one Monday.
  defp one_weekday?(%Token{kind: :temporal, value: %{day_of_week: _day} = fields}, _context) do
    fields[:relative] in [nil, :this] and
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

  @doc false
  # The part of the day that tokens after a day begin with, and how many they are.
  @spec beside_day([Token.t()], Locales.tag()) :: {part(), pos_integer()} | nil
  def beside_day(tokens, locale) do
    context = %{locale: locale, language: Locales.language(locale)}

    words = before_part(tokens, context)

    case Enum.drop(tokens, length(words)) do
      [%Token{source: source} | _rest] -> counted(named(source, context), length(words) + 1)
      [] -> nil
    end
  end

  defp counted(nil, _count) do
    nil
  end

  defp counted(part, count) do
    {part, count}
  end

  defp before_part(tokens, context) do
    Enum.find(Map.fetch!(@before, context.language), [], &starts?(tokens, &1))
  end

  @doc false
  # The part of the day a word is for.
  @spec named_by(Token.t(), Locales.tag()) :: part() | nil
  def named_by(%Token{source: source}, locale) do
    named(source, %{language: Locales.language(locale)})
  end

  @doc false
  @spec link?(Token.t()) :: boolean()
  def link?(token) do
    spoken(token) in @links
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

  # The `Monday morning` of `6月の第1月曜日の朝` is one token by now.
  defp joined_part(%Token{value: {:day_part, day, part}} = token) do
    [%{token | value: day}, token(part)]
  end

  defp joined_part(token) do
    [token]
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
    words = before_part(tokens, context)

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

  # The month of `first Monday of June in the morning` ends what says the day.
  defp day?(%Token{kind: :temporal, value: %{month: _month} = fields}, %{dayed?: dayed?}) do
    not is_map_key(fields, :hour) and (is_map_key(fields, :day) or dayed?)
  end

  defp day?(%Token{kind: :temporal, value: %{} = fields}, _context) do
    not is_map_key(fields, :hour) and
      Enum.any?([:day_of_week, :day, :holiday], &is_map_key(fields, &1))
  end

  defp day?(%Token{kind: :temporal, value: value}, _context) do
    match?({:weekend, _offset, _days}, value)
  end

  defp day?(%Token{kind: :unit, value: unit} = token, context) do
    unit == "day" or (unit in ["month", "quarter", "year"] and context.dayed?) or
      spoken(token) in @working_week
  end

  defp day?(%Token{} = token, context) do
    said = spoken(token)

    said in @whole_days or
      Lexicon.weekday?(said, context.locale) or
      Enum.any?([said, String.trim_trailing(said, "s")], &weekday?(&1, context.locale))
  end

  # Whether a word says which day of a longer time is meant.
  defp placed?(%Token{kind: kind, value: value, source: source}, locale) do
    kind == :ordinal or (is_map(value) and is_map_key(value, :day_of_week)) or
      weekday?(source, locale)
  end

  defp weekday?(word, locale) do
    match?({:ok, _weekday}, Weekdays.resolve(word, locale))
  end

  defp spoken(%Token{source: source}) do
    String.downcase(source)
  end
end
