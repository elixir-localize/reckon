defmodule Reckon.Temporal.Recurrence.SkyRepeats do
  @moduledoc false

  # `every full moon`, `summer solstice every year`, `full moons in 2027`: a day that no
  # calendar has, and that comes round with the moon or the sun.
  #
  # It is a day with a name, as Christmas is, so its token is that of a holiday, and what is
  # said beside it is read as beside any other: `every full moon at 8pm until June`. In the
  # place of the territory it has `{:sky, zone}`, the zone in which it is on a day.

  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Sky.Phases
  alias Reckon.Temporal.Recurrence.{DayParts, Lasting}
  alias Reckon.Temporal.Window
  alias Reckon.Tokenizer.EveryOther

  @type day :: {atom(), {:sky, String.t()}}
  @type limit :: {:count, pos_integer()} | {:until, Date.t()}

  # The moment is looked for from the day after the last.
  @most 1_000

  @doc false
  # The line with the phase that comes round as a day, or with each of several, `every full
  # moon and new moon`. One that a repeat of other days begins or ends with, `every Monday
  # until the full moon`, is the date it is on, and any other is left as it is.
  @spec mark([Token.t()], Keyword.t()) :: [Token.t()]
  def mark(tokens, options) do
    locale = Keyword.fetch!(options, :locale)

    case Phases.name_in(tokens, options) do
      {before, event, plural?, rest} ->
        {before, days, rest} =
          before
          |> all_named([day(event) | rest], options)
          |> in_a_row(locale)

        marked({before, days, rest}, plural?, tokens, options)

      nil ->
        tokens
    end
  end

  defp marked({before, [first | _more] = days, rest}, plural?, tokens, options) do
    locale = Keyword.fetch!(options, :locale)

    rest = Enum.map(rest, &year/1)

    if Enum.any?(rest, &phase?/1) do
      tokens
    else
      with nil <- one_out_of(before, days ++ rest, locale),
           nil <- coming_round({before, days, rest}, event(first), plural?, locale),
           nil <- dated(before, days, rest, options) do
        tokens
      end
    end
  end

  # The year of `full moons 2027 at 9pm`, which is a word before a time.
  defp year(%Token{kind: :word, source: source} = token) do
    if source =~ ~r/^(?:19|20)\d\d$/ do
      %{token | kind: :number, value: String.to_integer(source)}
    else
      token
    end
  end

  defp year(token) do
    token
  end

  # The line with every other phase as a day too, before the first that was found and after it.
  defp all_named(before, after_it, options) do
    named(before, options) ++ named(after_it, options)
  end

  defp named(tokens, options) do
    case Phases.name_in(tokens, options) do
      {before, event, _plural?, rest} -> all_named(before, [day(event) | rest], options)
      nil -> tokens
    end
  end

  # What is before the first of them, those that a link or a comma joins, and the rest.
  defp in_a_row(tokens, locale) do
    {before, [first | rest]} = Enum.split_while(tokens, &(not phase?(&1)))
    {days, rest} = joined(rest, [first], locale)

    {before, days, rest}
  end

  defp joined(tokens, days, locale) do
    {between, rest} = Enum.split_while(tokens, &(link?(&1) or before_a_day?(&1, locale)))

    case rest do
      [%Token{} = next | rest] ->
        if phase?(next) and Enum.any?(between, &link?/1) do
          joined(rest, days ++ between ++ [next], locale)
        else
          {days, tokens}
        end

      [] ->
        {days, tokens}
    end
  end

  defp link?(%Token{value: value, source: source}) do
    value in [:intersect, :comma] or source in [",", "、"]
  end

  # `every full moon and every new moon`, `la pleine lune et la nouvelle lune`
  defp before_a_day?(%Token{source: source} = token, locale) do
    every?(token, locale) or
      Language.word?(:phases_around, String.downcase(source), locale)
  end

  defp phase?(%Token{value: %{holiday: {_event, {:sky, _zone}}}}) do
    true
  end

  defp phase?(_token) do
    false
  end

  defp event(%Token{value: %{holiday: {event, _sky}}}) do
    event
  end

  defp day(event) do
    # It has no month, and one is here for what tells a day by that.
    Token.new(
      :temporal,
      %{calendar: Calendar.ISO, month: 1, day: 1, holiday: {event, {:sky, "Etc/UTC"}}},
      ""
    )
  end

  # `une pleine lune sur deux`, `満月1回おき`, `満月2回に1回`
  defp one_out_of(before, [day | rest], locale) do
    said = before ++ [day | rest]

    case {EveryOther.arrange(said, locale), counted(rest)} do
      {^said, nil} -> nil
      {^said, {count, rest}} -> before ++ [every(event(day), locale), count, day | rest]
      {arranged, _counted} -> arranged
    end
  end

  defp counted([%Token{kind: :number, value: count} = number, times, apart | rest])
       when is_integer(count) and times.said == :times do
    cond do
      apart.said == :apart -> {%{number | value: count + 1}, without_at(rest)}
      apart.said == :at and count > 1 -> once(number, rest)
      true -> nil
    end
  end

  defp counted(_tokens) do
    nil
  end

  defp once(number, [%Token{kind: :number, value: 1}, times | rest]) when times.said == :times do
    {number, rest}
  end

  defp once(_number, _rest) do
    nil
  end

  defp without_at([%Token{said: :at} | rest]) do
    rest
  end

  defp without_at(tokens) do
    tokens
  end

  defp coming_round({before, days, rest}, event, plural?, locale) do
    {months, begins} = months_last(without_of(before))

    cond do
      match?([_ | _], months) and after_every?(begins, locale) ->
        begins ++ days ++ months ++ rest

      after_every?(without_of(before), locale) ->
        without_of(before) ++ days ++ rest

      true ->
        said_by_the_event(before, days, rest, {event, plural?}, locale)
    end
  end

  # `full moon every month`, `every` before the phase alone, and `full moons in 2027`
  defp said_by_the_event(before, days, rest, {event, plural?}, locale) do
    cond do
      match?([%Token{said: :each} | _], rest) ->
        before ++ [every(event, locale)] ++ days ++ tl(rest)

      Enum.empty?(before) and every?(List.first(rest), locale) ->
        before ++ days ++ rest

      plural? and Enum.empty?(before) and
          Enum.all?(without_sides(rest, every(event, locale), locale), &around?(&1, locale)) ->
        [every(event, locale)] ++ days ++ rest

      true ->
        nil
    end
  end

  # The evening of `full moons in 2027 in the evening` and the length of `full moons in 2027
  # for 3 weeks`, which are read later.
  defp without_sides(tokens, every, locale) do
    tokens
    |> without_length(every, locale)
    |> DayParts.mark(locale)
    |> Enum.filter(&is_nil(DayParts.part(&1)))
  end

  # A length is one of a repeat, which has its `every`.
  defp without_length(tokens, every, locale) do
    case Lasting.split([every | tokens], locale) do
      {:ok, [_every | rest], [_ | _]} -> Enum.reject(rest, &(&1.source == ""))
      _no_length -> tokens
    end
  end

  # `毎年6月の満月`
  defp months_last(tokens) do
    {months, before} =
      tokens
      |> Enum.reverse()
      |> Enum.split_while(&(is_map(&1.value) and month?(&1.value)))

    {Enum.reverse(months), Enum.reverse(before)}
  end

  # `every Monday until the full moon` ends on the day that is, as it does with a date.
  defp dated(before, [day], rest, options) do
    locale = Keyword.fetch!(options, :locale)
    others = before ++ rest

    if Enum.any?(others, &every?(&1, locale)) and bound?(before, rest, locale) do
      case next(event(day), options) do
        {:ok, date} -> without_around(before, locale) ++ [date(date)] ++ rest
        {:error, _reason} -> nil
      end
    end
  end

  defp dated(_before, _several, _rest, _options) do
    nil
  end

  defp bound?(before, rest, locale) do
    %{words: phrases, side: side} = Lexicon.bounds(locale)

    said =
      if side == :before do
        before
        |> without_around(locale)
        |> sources()
      else
        sources(rest)
      end

    Enum.any?(phrases, fn {phrase, kind} ->
      kind in [:until, :through, :from, :to] and beside?(said, phrase, side)
    end)
  end

  defp beside?(said, phrase, :before) do
    Enum.take(said, -length(phrase)) == phrase
  end

  defp beside?(said, phrase, :after) do
    Enum.take(said, length(phrase)) == phrase
  end

  # The `the next` of `until the next full moon`. The `au` of `jusqu'au` stays.
  defp without_around(tokens, locale) do
    %{words: phrases} = Lexicon.bounds(locale)
    last = List.last(tokens)
    said = sources(tokens)

    if not is_nil(last) and not Enum.any?(phrases, &beside?(said, elem(&1, 0), :before)) and
         Language.word?(:phases_around, String.downcase(last.source), locale) do
      without_around(Enum.drop(tokens, -1), locale)
    else
      tokens
    end
  end

  # The first there is from the day of the reader.
  defp next(event, options) do
    zone = Keyword.get(options, :zone) || "Etc/UTC"
    today = Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)

    with {:ok, start} <- Window.at(today, ~T[00:00:00], zone),
         {:ok, at} <- Phases.next(event, start),
         {:ok, there} <- DateTime.shift_zone(at, zone) do
      {:ok, DateTime.to_date(there)}
    end
  end

  defp date(%Date{} = date) do
    value = %{calendar: Calendar.ISO, year: date.year, month: date.month, day: date.day}

    Token.new(:temporal, value, Date.to_iso8601(date))
  end

  @doc false
  # The months that a line keeps to, `every full moon in June and July`, and the line without
  # them. Their year is that of the line.
  @spec months([Token.t()]) :: {[1..12], [Token.t()]}
  def months(tokens) do
    if Enum.any?(tokens, &phase?/1) do
      months = for %Token{value: %{month: month} = fields} <- tokens, month?(fields), do: month

      {Enum.uniq(months), Enum.map(tokens, &without_month/1)}
    else
      {[], tokens}
    end
  end

  defp month?(fields) do
    is_map_key(fields, :month) and Enum.empty?(Map.drop(fields, [:calendar, :month, :year]))
  end

  defp without_month(%Token{value: %{month: _month} = fields} = token) do
    cond do
      not month?(fields) -> token
      is_map_key(fields, :year) -> %{token | value: Map.delete(fields, :month), source: ""}
      true -> %{token | kind: :word, value: "", source: "", said: nil}
    end
  end

  defp without_month(token) do
    token
  end

  @doc false
  # The rule with the months that it keeps to, which one that leaves some out has not.
  @spec in_months(tuple(), [1..12]) :: {:ok, tuple()} | {:error, :not_a_day}
  def in_months(rule, []) do
    {:ok, rule}
  end

  def in_months({:holiday, _day, 1, _limit} = rule, months) do
    {:ok, {:in_months, rule, months}}
  end

  def in_months(_rule, _months) do
    {:error, :not_a_day}
  end

  # `full moons in 2027`, and not `full moons and tides`.
  defp around?(%Token{kind: kind, source: source}, locale) do
    word = String.downcase(source)

    kind != :word or
      word in Language.fetch!(:phases_around, Locales.language(locale)) or
      Language.word?(:times_of_day_at, word, locale) or
      Language.word?(:times_of_day_from, word, locale) or
      Language.word?(:day_numbers_articles, word, locale)
  end

  # `毎年の夏至`
  defp without_of(tokens) do
    case List.last(tokens) do
      %Token{value: :of_reversed} -> Enum.drop(tokens, -1)
      _another -> tokens
    end
  end

  # `every full moon`, `toutes les pleines lunes`, `every other full moon`
  defp after_every?(tokens, locale) do
    case Enum.reverse(tokens) do
      [] ->
        false

      [last | before] ->
        marked?([last | before], locale) or (spaced?(last, locale) and marked?(before, locale))
    end
  end

  # The last token first, since `tutte le` is two.
  defp marked?([last, first | _], locale) do
    every?(last, locale) or both_every?(first, last, locale)
  end

  defp marked?([last], locale) do
    every?(last, locale)
  end

  defp marked?([], _locale) do
    false
  end

  defp every?(nil, _locale) do
    false
  end

  defp every?(%Token{source: source}, locale) do
    Lexicon.every?(String.downcase(source), locale)
  end

  defp both_every?(first, last, locale) do
    Lexicon.every?(String.downcase("#{first.source} #{last.source}"), locale)
  end

  defp spaced?(%Token{kind: kind, value: count}, _locale) when kind in [:number, :ordinal] do
    is_integer(count) and count in 2..100
  end

  defp spaced?(%Token{source: source}, locale) do
    match?({:ok, count} when count > 1, Lexicon.interval(String.downcase(source), locale))
  end

  defp every(event, locale) do
    word =
      :phases_every
      |> Language.fetch!(Locales.language(locale))
      |> Map.fetch!(Phases.body(event))

    Token.new(:word, word, word)
  end

  @doc false
  # The place whose day it is on, `every full moon in Berlin`. Beside a time it has been read.
  @spec zone([Token.t()]) :: [zone: String.t()]
  def zone(tokens) do
    case Enum.find(tokens, &(&1.kind == :zone)) do
      %Token{value: %{name: zone}} -> [zone: zone]
      _no_place -> []
    end
  end

  defp sources(tokens) do
    Enum.map(tokens, &String.downcase(&1.source))
  end

  @doc false
  # How many of them it is from one to the next, by what the line says. The moon has a month
  # and the sun a year, and `every 2 years` counts no moons and no solstices of which there
  # are two in each.
  @spec apart(atom(), {atom(), pos_integer()} | nil, [Token.t()], Locales.tag()) ::
          {:ok, pos_integer()} | {:error, :not_a_day}
  def apart(_event, nil, _tokens, _locale) do
    {:ok, 1}
  end

  def apart(event, {unit, count}, tokens, locale) do
    {months, _others} = months(tokens)
    said? = Enum.any?(tokens, &(period?(&1, locale) or &1.said in [:every_month, :every_year]))

    cond do
      not said? -> {:ok, count}
      # `毎年6月の満月`
      match?([_ | _], months) and {unit, count} == {:year, 1} -> {:ok, 1}
      unit == Phases.body_unit(event) and (count == 1 or Phases.once?(event)) -> {:ok, count}
      true -> {:error, :not_a_day}
    end
  end

  # The `second` of `every second full moon` is no unit.
  defp period?(%Token{kind: kind} = token, locale) do
    kind == :unit and not spaced?(token, locale)
  end

  @doc false
  @spec days({:holiday, day(), pos_integer(), limit()}, Date.t()) ::
          {:ok, [Date.t()]} | {:error, term()}
  def days({:holiday, {event, {:sky, zone}}, interval, limit}, from) do
    wanted =
      case limit do
        {:count, count} -> count * interval
        {:until, _last} -> @most
      end

    with {:ok, found} <- found(event, zone, from, limit, wanted, []) do
      {:ok, Enum.take_every(found, interval)}
    end
  end

  @doc false
  # How many there are from one day to another.
  @spec count(atom(), {Date.t(), Date.t()}, String.t()) ::
          {:ok, non_neg_integer()} | {:error, term()}
  def count(event, {first, last}, zone) do
    with {:ok, days} <- days({:holiday, {event, {:sky, zone}}, 1, {:until, last}}, first) do
      {:ok, length(days)}
    end
  end

  defp found(_event, _zone, _from, {:until, _last}, 0, _found) do
    {:error, :too_many_days}
  end

  defp found(_event, _zone, _from, _limit, 0, found) do
    {:ok, Enum.reverse(found)}
  end

  defp found(event, zone, from, limit, wanted, found) do
    with {:ok, start} <- Window.at(from, ~T[00:00:00], zone),
         {:ok, at} <- Phases.next(event, start),
         {:ok, there} <- DateTime.shift_zone(at, zone) do
      day = DateTime.to_date(there)

      if over?(day, limit) do
        {:ok, Enum.reverse(found)}
      else
        found(event, zone, Date.add(day, 1), limit, wanted - 1, [day | found])
      end
    end
  end

  defp over?(day, {:until, last}) do
    Date.after?(day, last)
  end

  defp over?(_day, _count) do
    false
  end
end
