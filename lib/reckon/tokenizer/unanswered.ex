defmodule Reckon.Tokenizer.Unanswered do
  @moduledoc false

  # A line whose tree has left out what it is about. `how many meetings at 9am` is no nine
  # o'clock, and `every day at 9 45` has an hour that its days have not.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.Weekdays
  alias Reckon.{Language, Lexicon, Locales, Sky, Token, Tree}
  alias Reckon.Sky.Phases
  alias Reckon.Temporal.Recurrence.{DayParts, LeftOut}
  alias Reckon.Tokenizer.Unanswered.{Beside, Edges, Endings, Often, Particles, Parts}
  alias Reckon.Tree.Fields

  # A time wherever it is, and what gives one a day.
  @clocks ~w(convert in_zone time)a
  @dated ~w(at date holiday sky repeat quantity)a

  # What answers with a day or a time and is no moment itself.
  @days ~w(sky workdays weekday_of span both together)a

  @sides [:before, :after]

  # `9-17`
  @month_and_year ~r/(?<!\d)\d{1,2}[-–—]\d\d$/u

  @marks ~w(am pm AM PM a.m. p.m. A.M. P.M. a.m p.m)

  @hours_of %{"hour" => 1, "day" => 24, "week" => 7 * 24}

  @doc false
  # The words that the tree has no answer to.
  @spec word([Token.t()], Reckon.Tree.t(), Locales.tag()) :: String.t() | nil
  def word(tokens, tree, locale) do
    Endings.lost(tokens, tree, locale) || Parts.lost(tokens, tree, locale) ||
      left_out(tokens, tree, locale)
  end

  defp left_out(tokens, {:repeat, _every, _which, bounds} = repeat, locale) do
    asked(tokens, locale) || part_of_every(tokens, repeat, locale) ||
      Beside.every(tokens, repeat, locale) ||
      lost_hour(tokens, bounds, locale) || Often.lost(tokens, repeat, locale) ||
      left_out_of_a_period(tokens, repeat, locale) || unused(tokens, repeat, locale)
  end

  defp left_out(tokens, {:number, year} = number, locale) when is_integer(year) do
    if year > 1900 do
      year_of_a_day(Enum.reverse(tokens), year, locale)
    else
      Beside.every(tokens, number, locale) || every_part(tokens, locale) ||
        no_such_hour(tokens, locale) || hour_of_a_part(tokens, locale)
    end
  end

  # `15-9 weekdays`, and `call Bob 9-5 weekdays` with another word before it.
  defp left_out(tokens, {:sub, {:number, _from}, {:number, _to}}, locale) do
    workdays =
      :habits_workdays
      |> Language.get(Locales.language(locale), [])
      |> Enum.map(&List.last/1)

    Enum.find_value(tokens, fn token ->
      if token.kind == :word and
           (spoken(token) in workdays or weekday?(token.source, locale)) do
        token.source
      end
    end)
  end

  # `giovedì 9.10`
  defp left_out(tokens, {:number, number}, _locale) when not is_integer(number) do
    tokens
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.find_value(fn
      [%Token{value: %{day_of_week: _weekday}} = day, %Token{kind: :number}] -> day.source
      _others -> nil
    end)
  end

  defp left_out(tokens, {:quantity, _count, _unit} = quantity, locale) do
    Often.lost(tokens, quantity, locale) || Beside.every(tokens, quantity, locale) ||
      day_ago(tokens, locale)
  end

  # `Monday 2 days ago`, which may be a Tuesday, and `Monday 5 months ago`.
  defp left_out(tokens, {_sign, {:relative, :day, 0}, {:quantity, _count, _unit}} = day, locale) do
    weekday(tokens, locale) || of_a_moment(tokens, day, locale)
  end

  defp left_out(tokens, {:sub, {:weekday, _which, _day}, {:quantity, _, unit}} = day, locale)
       when unit != "week" do
    ago(tokens, locale) || day_before(tokens, locale) || of_a_moment(tokens, day, locale)
  end

  # `Jan thirty-one + one month`
  defp left_out(tokens, {sign, {:month, _year, _month}, {:quantity, _, _}} = day, locale)
       when sign in [:add, :sub] do
    lost_word(tokens, day, numbers(day), locale)
  end

  # `20 pages a day for 300 pages`
  defp left_out(tokens, {:div, amount, {:unit, _unit}} = rate, locale)
       when elem(amount, 0) in [:number, :quantity] do
    count_beside(tokens, numbers(amount), locale) || of_a_moment(tokens, rate, locale)
  end

  defp left_out(tokens, {:span, _from, _to} = span, locale) do
    Often.lost(tokens, span, locale) || of_a_moment(tokens, span, locale)
  end

  defp left_out(tokens, tree, locale) do
    of_a_moment(tokens, tree, locale)
  end

  # A weekday is a word where the line is read again as prose.
  defp weekday(tokens, locale) do
    Enum.find_value(tokens, fn
      %Token{value: %{day_of_week: _weekday}, source: source} -> source
      %Token{kind: :word, source: source} -> weekday?(source, locale) && source
      _another -> nil
    end)
  end

  # `hace 5 meses el lunes`
  defp day_ago(tokens, locale) do
    if ago(tokens, locale) do
      weekday(tokens, locale)
    end
  end

  # `Montag vor 5 Monaten`, where `5 Monate vor Montag` is counted from it.
  defp day_before([%Token{value: %{day_of_week: _}} = day, next | rest], locale) do
    sides = Language.get(:beside_days_sides, Locales.language(locale), %{})

    if spoken(next) in Map.get(sides, :before, []) do
      day.source
    else
      day_before([next | rest], locale)
    end
  end

  defp day_before([_token | rest], locale) do
    day_before(rest, locale)
  end

  defp day_before([], _locale) do
    nil
  end

  # `5 months ago on Monday`, where `5 months before Monday` is counted from it.
  defp ago(tokens, locale) do
    Enum.find_value(tokens, fn token ->
      if Language.word?(:ago, spoken(token), locale) do
        token.source
      end
    end)
  end

  # `Monday morning 9 people`, which is no nine. The day is a word in a line of prose.
  defp hour_of_a_part(tokens, locale) do
    tokens
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.find_value(fn
      [%Token{value: {:day_part, _day, _part}, source: source}, %Token{kind: :number}] ->
        source

      [%Token{kind: :word, source: source}, %Token{kind: :number}] ->
        (source =~ ~r/\s/u and weekday?(hd(String.split(source)), locale)) && source

      _others ->
        nil
    end)
  end

  defp count_beside([before, %Token{kind: :number, value: count} = token | rest], used, locale) do
    if Language.word?(:rate_first, spoken(before), locale) and count not in used do
      token.source
    else
      count_beside([token | rest], used, locale)
    end
  end

  defp count_beside([_token | rest], used, locale) do
    count_beside(rest, used, locale)
  end

  defp count_beside([], _used, _locale) do
    nil
  end

  defp of_a_moment(tokens, tree, locale) do
    moment? = Fields.moment?(tree)

    asked =
      if moment? do
        asked(tokens, locale) || lost_phase(tokens, tree, locale) ||
          one_side(List.last(tokens), locale)
      end

    if is_nil(asked) and (moment? or head(tree) in @days or clock?(tree)) do
      unused(tokens, tree, locale)
    else
      asked || second_of_many(tokens, tree, locale)
    end
  end

  # `the banana of every month` is no month, and neither is `die Banane jedes Monats`.
  defp part_of_every(tokens, {:repeat, {1, _unit}, [], _bounds}, locale) do
    tokens
    |> Enum.chunk_every(3, 1, :discard)
    |> Enum.find_value(fn [part, of, every] ->
      cond do
        of?(of) and Lexicon.every?(spoken(every), locale) and part.kind == :word ->
          part.source

        Language.word?(:genitive_periods, spoken(every), locale) and every_word?(of, locale) ->
          part.source

        true ->
          nil
      end
    end)
  end

  defp part_of_every(_tokens, _repeat, _locale) do
    nil
  end

  defp of?(%Token{value: value, said: said}) do
    value == :of or said == :of
  end

  defp every_word?(token, locale) do
    Lexicon.every?(spoken(token), locale)
  end

  # `every first Monday of the week` is nothing that comes round each month.
  defp placed_in_week(tokens, {:repeat, {_count, "month"}, which, _bounds}) do
    placed? =
      which
      |> Keyword.get(:weekdays, [])
      |> Enum.any?(fn {position, _weekday} -> not is_nil(position) end)

    week_of(placed? or Keyword.has_key?(which, :position), tokens)
  end

  defp placed_in_week(_tokens, _repeat) do
    nil
  end

  # `first Monday of June 2027 3 times` is one day, and not that of three years.
  defp one_in_a_year(tokens, {:repeat, {_count, "year"}, which, bounds}) do
    weekdays = Keyword.get(which, :weekdays, [])

    placed? =
      Keyword.has_key?(which, :position) or Keyword.has_key?(which, :days) or
        Enum.any?(weekdays, fn {position, _weekday} -> not is_nil(position) end)

    if placed? and Keyword.has_key?(bounds, :times) do
      Enum.find_value(tokens, &month_of_a_year/1)
    end
  end

  defp one_in_a_year(_tokens, _repeat) do
    nil
  end

  # `jeden Monat vom 5. bis 10. Juni` comes round in no other month.
  defp within_a_month(tokens, {:repeat, {_count, "month"}, [], bounds}, locale) do
    from = Keyword.get(bounds, :from)
    until = Keyword.get(bounds, :until)

    if is_struct(from, Date) and is_struct(until, Date) and
         Date.beginning_of_month(from) == Date.beginning_of_month(until) do
      Enum.find_value(tokens, &(Lexicon.every?(spoken(&1), locale) && &1.source))
    end
  end

  defp within_a_month(_tokens, _repeat, _locale) do
    nil
  end

  # The `9-17` of `um 9 Uhr jeden Montag 9-17` is no September.
  defp years_in_two_digits(tokens, {:repeat, _every, _which, bounds}) do
    if Keyword.has_key?(bounds, :at) do
      Enum.find_value(tokens, fn
        %Token{value: %{day_of_week: _, month: _, year: _}, source: source} ->
          source =~ @month_and_year && source

        _another ->
          nil
      end)
    end
  end

  # The 9 of `Tuesday 9–5, Wednesday 10–4` is an hour and no day of the month.
  defp hours_as_a_day(tokens, {:repeat, :several, _which, _bounds}, locale) do
    # `13日の金曜日を3回` counts them, and has a particle and no dash.
    if not trait?(Locales.language(locale), :particles) do
      tokens
      |> Enum.chunk_every(3, 1, :discard)
      |> Enum.find_value(&hour_as_a_day/1)
    end
  end

  defp hours_as_a_day(_tokens, _repeat, _locale) do
    nil
  end

  defp hour_as_a_day([
         %Token{value: %{day_of_week: _, day: _}, source: source},
         %Token{value: :to},
         to
       ]) do
    (to.kind in [:number, :ordinal] or day_alone?(to.value)) && source
  end

  defp hour_as_a_day(_others) do
    nil
  end

  # The end of `jeden Freitag, den 13. bis 1. März` has a month.
  defp day_alone?(fields) do
    match?(%{day: _day}, fields) and not is_map_key(fields, :month)
  end

  defp month_of_a_year(%Token{value: %{month: _month, year: _year} = fields, source: source}) do
    if not is_map_key(fields, :day) do
      source
    end
  end

  defp month_of_a_year(_token) do
    nil
  end

  defp week_of(true, [before, %Token{} = token | rest]) do
    week? = (token.kind == :unit and token.value == "week") or token.said == :every_week

    if week? and not match?(%Token{kind: :number}, before) do
      token.source
    else
      week_of(true, [token | rest])
    end
  end

  defp week_of(_placed, _tokens) do
    nil
  end

  # `is there a full moon on Friday` is no Friday, and `full moon party on Friday` is one.
  defp lost_phase(tokens, tree, locale) do
    if not Enum.any?(Tree.nodes(tree), &(head(&1) == :sky)) do
      phase_unused(tokens, locale)
    end
  end

  defp phase_unused([token | rest] = tokens, locale) do
    {named, others} = Enum.split(tokens, Sky.event_length(tokens, locale))

    if match?([_ | _], others) and Phases.named?(Enum.map(named, &spoken/1), locale) and
         asks?(hd(others), locale) do
      token.source
    else
      phase_unused(rest, locale)
    end
  end

  defp phase_unused([], _locale) do
    nil
  end

  defp asks?(%Token{kind: kind, value: value} = token, locale) do
    (kind in [:keyword, :temporal, :zone] and value not in [:of, :of_reversed]) or
      Enum.any?(
        [:phases_around, :phases_from, :phases_before],
        &Language.word?(&1, spoken(token), locale)
      )
  end

  defp spoken(%Token{source: source}) do
    String.downcase(source)
  end

  # `every evening of the 5th` is no five.
  defp every_part([every, part | rest], locale) do
    if Lexicon.every?(spoken(every), locale) and not is_nil(DayParts.named_by(part, locale)) do
      every.source
    else
      every_part([part | rest], locale)
    end
  end

  defp every_part(_tokens, _locale) do
    nil
  end

  # `13 pm`, where `13 am Montag` is on a Monday.
  defp no_such_hour([%Token{kind: :number}, %Token{kind: :word, source: source} | _rest], locale)
       when source in @marks do
    if trait?(Locales.language(locale), :am_and_pm) do
      source
    end
  end

  defp no_such_hour([_token | rest], locale) do
    no_such_hour(rest, locale)
  end

  defp no_such_hour([], _locale) do
    nil
  end

  # The year of `venerdì nel 2027`, which says when the Friday is.
  defp year_of_a_day([%Token{value: year, source: source}, before | rest], year, locale) do
    if Particles.beside_days?(before, locale) and Enum.any?(rest, &(&1.kind == :temporal)) do
      source
    end
  end

  defp year_of_a_day(_tokens, _year, _locale) do
    nil
  end

  @doc false
  # What is at either end of a line about days or times, with the rest of the line.
  @spec at_the_ends([Token.t()], Reckon.Tree.t(), Locales.tag()) :: [Edges.edge()]
  def at_the_ends(tokens, tree, locale) do
    if head(tree) in [:repeat | @days] or Fields.moment?(tree) do
      Edges.candidates(tokens, tree, locale)
    else
      []
    end
  end

  # `6pm Berlin in Tokyo`
  defp clock?(tree) do
    match?({:convert, _time, {:zone, _place}}, tree)
  end

  defp left_out_of_a_period(tokens, repeat, locale) do
    placed_in_week([nil | tokens], repeat) || one_in_a_year(tokens, repeat) ||
      within_a_month(tokens, repeat, locale) || years_in_two_digits(tokens, repeat) ||
      hours_as_a_day(tokens, repeat, locale)
  end

  defp head(tree) when is_tuple(tree) do
    elem(tree, 0)
  end

  defp head(_atom) do
    nil
  end

  # A number, a time or an exception that the answer has nothing of.
  defp unused(tokens, tree, locale) do
    used = moved(tokens, numbers(tree))

    lost_number([nil | sky_named(tokens, locale)], used, locale) ||
      lost_word(tokens, tree, used, locale) || lost_time(tokens, used) ||
      lost_day(tokens, tree, used) || lost_exception(tokens, tree, locale) ||
      lost_money(tokens, tree) || lost_day_or_period(tokens, tree, used, locale)
  end

  defp lost_day_or_period(tokens, tree, used, locale) do
    lost_weekday(tokens, locale) ||
      weekday_of_month(tokens, tree, locale) || in_a_month(tokens, tree, locale) ||
      lost_weekend(tokens, tree, locale) || lost_year(tokens, used, locale)
  end

  # `the two Tuesdays of March` is more than the month.
  defp weekday_of_month([day, link | rest], {:month, _year, _month} = month, locale) do
    if day.kind == :word and (link.value == :of or in?(link, locale)) and
         weekday?(day.source, locale) do
      day.source
    else
      weekday_of_month([link | rest], month, locale)
    end
  end

  defp weekday_of_month(_tokens, _tree, _locale) do
    nil
  end

  # `Friday in March` is on one of its Fridays, and not from one to the other. The word of
  # `venerdì a marzo` is that of a span as well.
  defp in_a_month([link, month | rest], {:span, _day, {:month, _year, _number}} = tree, locale) do
    if in?(link, locale) and not Language.word?(:span_to, spoken(link), locale) and
         match?(%Token{kind: :temporal, value: %{month: _month}}, month) and
         not is_map_key(month.value, :day) do
      link.source
    else
      in_a_month([month | rest], tree, locale)
    end
  end

  defp in_a_month(_tokens, _tree, _locale) do
    nil
  end

  # `Tuesdays`, and `Dienstage`
  defp weekday?(source, locale) do
    singular =
      case Language.get(:habits_plural, Locales.language(locale)) do
        nil -> source
        ending -> String.replace(source, ending, "")
      end

    Enum.any?([source, singular], &match?({:ok, _weekday}, Weekdays.resolve(&1, locale)))
  end

  defp in?(link, locale) do
    Language.word?(:left_out_in, spoken(link), locale)
  end

  # `nel 2027 alle 18`
  defp lost_year(tokens, used, locale) do
    tokens
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.find_value(fn [before, year] ->
      if year.kind == :word and year.source =~ ~r/^20\d\d$/ and
           String.to_integer(year.source) not in used and
           Particles.beside_days?(before, locale) do
        year.source
      end
    end)
  end

  # `second meeting after June 5` is no second of time.
  defp second_of_many(tokens, tree, locale) do
    if {:quantity, 1, "second"} in Tree.nodes(tree) do
      tokens
      |> Enum.chunk_every(2, 1, :discard)
      |> Enum.find_value(&second_of(&1, locale))
    end
  end

  defp second_of([second, next], locale) do
    if second.value == "second" and next.kind == :word and
         Lexicon.ordinal(spoken(second), locale) != :error do
      second.source
    end
  end

  # `first weekend after June 5` is no fifth of June.
  defp lost_weekend(tokens, tree, locale) do
    if head(tree) != :repeat and not Enum.any?(Tree.nodes(tree), &weekend?/1) do
      weekend_beside(tokens, locale)
    end
  end

  defp weekend_beside([token | rest] = tokens, locale) do
    named =
      tokens
      |> Enum.map(&spoken/1)
      |> Lexicon.weekend(locale)

    if named && match?([%Token{value: side} | _] when side in @sides, Enum.drop(tokens, named)) do
      token.source
    else
      weekend_beside(rest, locale)
    end
  end

  defp weekend_beside([], _locale) do
    nil
  end

  defp weekend?({:relative, :weekend, _offset}) do
    true
  end

  defp weekend?({:nth, _position, :weekend, _period}) do
    true
  end

  defp weekend?(_node) do
    false
  end

  # The 15 of `3 days before every 15th` is the 12 of the tree, and the 2 of `5 days before
  # every 2nd` is counted from the end of the month before.
  defp moved(tokens, used) do
    away =
      tokens
      |> Enum.chunk_every(2, 1, :discard)
      |> Enum.flat_map(&days_away/1)

    away = away ++ Enum.map(away, &(-&1))

    used ++ for(number <- used, number in -31..31, days <- away, do: from(number, days))
  end

  defp days_away([%Token{kind: :number, value: count}, %Token{kind: :unit, value: unit}])
       when is_integer(count) and is_map_key(@hours_of, unit) do
    days = div(count * Map.fetch!(@hours_of, unit), 24)

    # A day later or earlier than the hours are whole days.
    if unit == "hour" do
      [days, days + 1]
    else
      [days]
    end
  end

  defp days_away(_tokens) do
    []
  end

  defp from(number, days) when number > 0 do
    number + days
  end

  defp from(number, days) do
    number + 1 + days
  end

  # The words of `full moon` as those of a day, which is what they are beside a number.
  defp sky_named([token | rest] = tokens, locale) do
    case Sky.event_length(tokens, locale) do
      0 ->
        [token | sky_named(rest, locale)]

      count ->
        {named, rest} = Enum.split(tokens, count)

        Enum.map(named, &%{&1 | kind: :temporal}) ++ sky_named(rest, locale)
    end
  end

  defp sky_named([], _locale) do
    []
  end

  # `before noon 9:30 to 5`, `every Monday at 9am 11am`. The nine of `2 hours before every
  # Monday at 9am` has become seven.
  defp lost_time(tokens, used) do
    if Enum.any?(tokens, &(&1.kind == :unit and &1.value in ["hour", "minute", "second"])) do
      nil
    else
      time_unused(tokens, used)
    end
  end

  defp time_unused(tokens, used) do
    Enum.find_value(tokens, fn
      %Token{kind: :temporal, value: %{hour: hour}, source: source} when hour in 1..23 ->
        if not used?(hour, used) and (hour - 12) not in used do
          source
        end

      _no_time ->
        nil
    end)
  end

  # `Monday week 10 of 2027`, which is read as its week.
  defp lost_weekday(tokens, locale) do
    Enum.find_value(tokens, fn
      %Token{value: {:week_of, _year, _position, _week}, source: source} ->
        first = List.first(String.split(source))

        if match?({:ok, _weekday}, Weekdays.resolve(first || "", locale)) do
          first
        end

      _another ->
        nil
    end)
  end

  # `€20 10 working days after June 1`
  defp lost_money(tokens, tree) do
    if head(tree) == :workdays do
      Enum.find_value(tokens, &(&1.kind == :money && &1.source))
    end
  end

  # `18 Uhr Berlin in Tokio am Montag`
  defp lost_day(tokens, tree, used) do
    if head(tree) in @clocks and not Enum.any?(Tree.nodes(tree), &(head(&1) in @dated)) do
      day_unused(tokens, used)
    end
  end

  defp day_unused(tokens, used) do
    Enum.find_value(tokens, fn
      %Token{kind: :temporal, value: %{day_of_week: weekday} = fields, source: source}
      when not is_map_key(fields, :day) ->
        if weekday not in used do
          source
        end

      _another ->
        nil
    end)
  end

  # `except Christmas 10 working days after June 1`
  defp lost_exception(tokens, tree, locale) do
    if not excepting?(tree) and match?([_ | _], tokens) and LeftOut.opens?(tokens, locale) do
      hd(tokens).source
    end
  end

  defp excepting?({:repeat, _every, _which, bounds}) do
    Keyword.has_key?(bounds, :except)
  end

  defp excepting?(_tree) do
    false
  end

  # `19時以降` is from seven on, and not at seven. `18時まで` is said of a time to be done by.
  defp one_side(%Token{kind: :word, source: source}, locale) do
    language = Locales.language(locale)
    sides = Language.fetch!(:times_of_day_sides_after, language)

    if Enum.any?(sides, fn {_side, words} -> source in words end) and
         source not in Language.get(:times_of_day_until_after, language, []) do
      source
    end
  end

  defp one_side(_no_word, _locale) do
    nil
  end

  # The `de` of `combien de` asks nothing where a line begins with it.
  defp asked([%Token{kind: :word, source: source} | _rest], locale) do
    if Lexicon.how_many?(String.downcase(source), locale) do
      source
    end
  end

  defp asked(_tokens, _locale) do
    nil
  end

  # `at 1400` and `at 9 45`, and not the `at 3 sites` of a remark.
  defp lost_hour(tokens, bounds, locale) do
    if not Keyword.has_key?(bounds, :at) and not Keyword.has_key?(bounds, :during) do
      lost(tokens, Lexicon.at(locale))
    end
  end

  # The 5 of `5 Monday to Friday` and the 9 of `every year 9-5`, which stand beside days and
  # periods and are no part of a remark, as that of `room 5` is. An answer that has not used
  # one has misread the line.
  defp lost_number([before, %Token{kind: kind, value: number} = token | rest], used, locale)
       when kind in [:number, :ordinal] and is_integer(number) and number > 1 do
    if Particles.beside_days?(before, locale) and Particles.leads_on?(rest, locale) and
         not used?(number, used) do
      token.source
    else
      lost_number([token | rest], used, locale)
    end
  end

  # `5 Monday`, which is read as Monday the fifth is.
  defp lost_number(
         [_before, %Token{value: %{day_of_week: _, day: day, repeats: true}} = token | rest],
         used,
         locale
       ) do
    if day in used do
      lost_number([token | rest], used, locale)
    else
      token.source
    end
  end

  defp lost_number([_before | rest], used, locale) do
    lost_number(rest, used, locale)
  end

  defp lost_number([], _used, _locale) do
    nil
  end

  # `until 2030` is as far as the last day of the year before.
  defp used?(number, used) do
    (number > 1900 and (number - 1) in used) or number in used or -number in used or
      (number in 1..12 and (number + 12) in used)
  end

  # The eight of `eight tomorrow`, the fourteen of `every fourteen March` and the seven of
  # `seven nights from December 28`, as in digits.
  defp lost_word(_tokens, {:repeat, _every, _which, _bounds}, _used, _locale) do
    nil
  end

  defp lost_word(tokens, _tree, used, locale) do
    tokens
    |> Enum.chunk_every(3, 1, [nil, nil])
    |> Enum.concat([first_on(tokens, locale)])
    |> Enum.find_value(fn
      [%Token{kind: :word} = word, %Token{value: :on}] ->
        number_unused(word, used, locale)

      [%Token{kind: :word} = word, %Token{kind: :temporal}, _next] ->
        number_unused(word, used, locale)

      [%Token{kind: :temporal}, %Token{kind: :word} = word, _next] ->
        number_unused(word, used, locale)

      [%Token{kind: :word} = word, %Token{kind: :word}, %Token{value: :after}] ->
        number_unused(word, used, locale)

      _others ->
        nil
    end)
  end

  # `seven on June 5`, whose seven is an hour. That of `chapter seven on June 5` is a part of
  # the remark.
  defp first_on([%Token{kind: :word} = first, next | rest], locale) do
    if next.value == :on or
         (match?({:ok, _number}, Lexicon.number(spoken(next), locale)) and
            match?([%Token{value: :on} | _], rest)) do
      [first, %{next | value: :on}]
    else
      []
    end
  end

  defp first_on(_tokens, _locale) do
    []
  end

  defp number_unused(%Token{source: source} = word, used, locale) do
    said = spoken(word)

    Enum.find_value([said, String.replace(said, "-", " ")], fn name ->
      case Lexicon.number(name, locale) do
        {:ok, number} when is_integer(number) and number > 1 ->
          not used?(number, used) && source

        _no_number ->
          nil
      end
    end)
  end

  # Every number that the tree has, wherever it is.
  defp numbers(number) when is_integer(number) do
    [number]
  end

  defp numbers(%Date{} = date) do
    [date.year, date.month, date.day]
  end

  # The 5 that a Friday is has not been said.
  defp numbers({:weekdays, days}) do
    Enum.flat_map(days, fn {position, _weekday} -> numbers(position) end)
  end

  defp numbers(list) when is_list(list) do
    Enum.flat_map(list, &numbers/1)
  end

  defp numbers(tuple) when is_tuple(tuple) do
    tuple
    |> Tuple.to_list()
    |> numbers()
  end

  defp numbers(_other) do
    []
  end

  defp lost([], _at) do
    nil
  end

  # The `à` of `de 2028 à 2030` goes from one number to another.
  defp lost([%Token{kind: :number}, _to | rest], at) do
    lost(rest, at)
  end

  defp lost([_token | rest] = tokens, at) do
    Enum.find_value(at, &after_words(tokens, &1)) || lost(rest, at)
  end

  defp after_words(tokens, words) do
    {said, rest} = Enum.split(tokens, length(words))

    if Enum.map(said, &String.downcase(&1.source)) == words do
      number_alone(rest)
    end
  end

  defp number_alone([%Token{kind: :number, source: source}]) do
    source
  end

  defp number_alone([%Token{kind: :number, source: source}, %Token{kind: :number} | _rest]) do
    source
  end

  defp number_alone(_tokens) do
    nil
  end
end
