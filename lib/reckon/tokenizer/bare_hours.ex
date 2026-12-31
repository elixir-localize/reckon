defmodule Reckon.Tokenizer.BareHours do
  @moduledoc false

  # Two numbers after a day are the hours from one to the other: `every Monday 9 to 5`,
  # `mañana de 9 a 18`, `montags von 9 bis 18`. `9 to 5` alone is two numbers, and so are
  # those with anything after them that is not a place.
  #
  # Whoever says `9 to 5` of a day means five in the afternoon, and `22 to 6` is the night.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.Weekdays
  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.{DayParts, Habits, Lasting, LeftOut}
  alias Reckon.Tokenizer.SeveralDays

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    join(tokens, Enum.any?(tokens, &Lexicon.every?(word(&1), locale)), locale)
  end

  @doc false
  # The hours of a line that is refused as it is: `9 to 5`, `open 9 to 5`, `9 to 5 tomorrow`.
  # `10 to 5` may be ten minutes to it, and `9 to 17` and `from 10 to 20` are numbers.
  @spec alone([Token.t()], Locales.tag()) :: {:ok, [Token.t()]} | :error
  def alone(tokens, locale) do
    tokens = without_full_stop(tokens)

    case Enum.split_while(tokens, &(&1.kind != :number)) do
      {before, [one, to, %Token{kind: :number} = another | rest]} ->
        {said, from} = opened(before, locale)

        if Language.word?(until(from, locale), word(to), locale) do
          pair(said, from, [one, to, another], rest, locale)
        else
          :error
        end

      _no_pair ->
        :error
    end
  end

  # `von 9 bis 5.`, whose full stop may be that of `5.`, the fifth.
  defp without_full_stop(tokens) do
    case List.last(tokens) do
      %Token{kind: :word, source: "."} -> Enum.drop(tokens, -1)
      _no_full_stop -> tokens
    end
  end

  @doc false
  # The five of `9:30 to 5:30` is in the afternoon, as that of `9 to 5` is, where an hour is
  # said with AM and PM and neither of these is. On a clock of 24 hours only a bare one is,
  # `9:30 bis 5`.
  @spec after_noon([Token.t()], String.t(), Locales.tag()) :: [Token.t()]
  def after_noon([from, %Token{kind: :keyword, value: :to} = to | rest], text, locale) do
    # The `las` of `de las 9:30 a las 5`
    {articles, rest} =
      Enum.split_while(rest, &Language.word?(:moments_hour_articles, word(&1), locale))

    [from, to] ++ articles ++ after_noon(ended(from, rest, text, locale), text, locale)
  end

  def after_noon([token | rest], text, locale) do
    [token | after_noon(rest, text, locale)]
  end

  def after_noon([], _text, _locale) do
    []
  end

  defp ended(from, [until | rest], text, locale) do
    if later?(from, until, text) and bare?(written(until, text), locale) do
      [%{until | value: %{until.value | hour: until.value.hour + 12}} | rest]
    else
      [until | rest]
    end
  end

  defp ended(_from, [], _text, _locale) do
    []
  end

  defp later?(
         %Token{kind: :temporal, value: %{hour: from} = first} = token,
         %Token{kind: :temporal, value: %{hour: to} = last},
         text
       )
       when from in 5..12 and to in 1..11 and not is_map_key(last, :day_of_week) and
              not is_map_key(last, :day) do
    {to, Map.get(last, :minute, 0)} < {from, Map.get(first, :minute, 0)} and
      not String.starts_with?(written(token, text), "0")
  end

  defp later?(_from, _until, _text) do
    false
  end

  # `5` and `five`, and `5:30` where that is as good as `5:30 PM`.
  defp bare?(written, locale) do
    cond do
      written =~ ~r/^\d{1,2}$/ -> true
      written =~ ~r/^[1-9]\d?[:.]\d\d$/ -> trait?(Locales.language(locale), :am_and_pm)
      true -> in_words?(String.split(String.downcase(written), [" ", "-"]), locale)
    end
  end

  # `five`, and `five thirty` as `5:30`
  defp in_words?([hour | minutes], locale) do
    Enum.all?([hour | minutes], &match?({:ok, _number}, Lexicon.number(&1, locale))) and
      (Enum.empty?(minutes) or trait?(Locales.language(locale), :am_and_pm))
  end

  defp written(%Token{start: start, length: length}, text)
       when is_integer(start) and is_integer(length) and start + length <= byte_size(text) do
    binary_part(text, start, length)
  end

  defp written(_token, _text) do
    ""
  end

  @doc false
  # Whether what follows two numbers may follow the hours of a day: nothing, a place, or
  # what bounds a repeat.
  @spec after_hours?([Token.t()], Locales.tag()) :: boolean()
  def after_hours?(tokens, locale) do
    ends?(tokens, locale) or bounded?(tokens, locale)
  end

  # The words before the first number, without the `from` or `between` they end in.
  defp opened(before, locale) do
    last = List.last(before)

    if not is_nil(last) and
         (Language.word?(:times_of_day_from, word(last), locale) or
            Language.word?(:link_between, word(last), locale)) do
      {Enum.drop(before, -1), last}
    else
      {before, nil}
    end
  end

  defp pair(said, from, [one, to, another], rest, locale) do
    numbers = {one.value, another.value}

    if hour?(one) and hour?(another) and
         (hours?(said, from, numbers, locale) or on_a_day?(said, numbers, rest)) do
      to = %{to | kind: :keyword, value: :to}

      on_day([clock(one, one.value), to, clock(another, afternoon(one, another))], rest, locale)
    else
      :error
    end
  end

  defp hours?([], nil, {one, another}, _locale) do
    one in 8..9 and another in 4..6
  end

  # `from 9 to 17`, and `from 10 to 20` is as much an amount that has grown.
  defp hours?([], _from, {one, another}, _locale) do
    one in 5..11 and another != one and not (rem(one, 5) == 0 and rem(another, 5) == 0) and
      (another < one or another > 12)
  end

  # `open 10 to 6`, `hours from 9 to 5`
  defp hours?(said, _from, {one, another}, locale) do
    one != another and
      Enum.all?(said, &(&1.value == "hour" or Language.word?(:habits_closed, word(&1), locale)))
  end

  # `9 to 17 on Monday`: what follows says which two numbers these are.
  defp on_a_day?(said, {one, another}, rest) do
    one != another and Enum.empty?(said) and not Enum.empty?(rest)
  end

  # `9 to 5 tomorrow` and `9 to 5 on weekdays`, whose day comes first in any other line. `9
  # to 17 people` is a count of them.
  defp on_day(hours, [], _locale) do
    {:ok, hours}
  end

  defp on_day([one | others] = hours, rest, locale) do
    day = List.last(rest)

    cond do
      day?(day, locale) and day.kind == :temporal and Enum.all?(Enum.drop(rest, -1), &on?/1) ->
        {:ok, [%{one | value: SeveralDays.with_time(day.value, {:clock, one.value})} | others]}

      Habits.arrange(rest ++ [one], locale) != rest ++ [one] ->
        {:ok, rest ++ hours}

      true ->
        :error
    end
  end

  # `9 to 5 on Monday`
  defp on?(%Token{kind: kind, value: value}) do
    kind == :word or value == :on
  end

  # `Friday 9`, whose 9 was taken for the 9th.
  defp join(
         [
           %Token{kind: :temporal, value: %{day_of_week: _weekday, day: day} = fields} = named
           | rest
         ] =
           tokens,
         every?,
         locale
       )
       when not is_map_key(fields, :month) and not is_map_key(fields, :hour) do
    number = %{named | kind: :number, value: day}

    case from_to([number | rest], :times_of_day_to, every?, locale) do
      {:ok, joined} -> [%{named | value: weekday(fields), source: weekday_name(named)} | joined]
      :error -> [hd(tokens) | join(rest, every?, locale)]
    end
  end

  # `every Monday except June 7 to 21`
  defp join([%Token{} = except, %Token{value: %{month: _}} = month | rest], true, locale)
       when not is_map_key(month.value, :day) do
    if LeftOut.opens?([except], locale) do
      [except, month | rest]
    else
      [except | join([month | rest], true, locale)]
    end
  end

  # `every month from 5 to 10`, `chaque mois de 5 à 10`
  defp join([%Token{kind: :unit, value: "month"} = month | rest], true, locale) do
    case days_or_hours(rest, locale) do
      {:ok, said} -> [month | said]
      :error -> [month | join(rest, true, locale)]
    end
  end

  defp join([%Token{} = day | rest], every?, locale) do
    # `Mondays` and `daily` come round without an `every`.
    repeats? = every? or (day.kind == :word and day?(day, locale))

    case hours(rest, repeats?, locale) do
      {:ok, joined} ->
        if day?(day, locale) or (every? and repeated?(day, locale)) do
          [day | joined]
        else
          [day | join(rest, every?, locale)]
        end

      :error ->
        [day | join(rest, every?, locale)]
    end
  end

  defp join([], _every?, _locale) do
    []
  end

  # `every month from 5 to 10` is days, and `every first Monday of the month 9-5` is hours.
  defp days_or_hours(tokens, locale) do
    with :error <- days(tokens, locale) do
      hours(tokens, true, locale)
    end
  end

  defp days(tokens, locale) do
    {before, rest} = Enum.split_while(tokens, &(&1.kind != :number))

    case {opened(before, locale), rest} do
      {{[], from}, [one, to, %Token{kind: :number} = another | rest]} ->
        if in_order?(one.value, another.value) and
             (ends?(rest, locale) or bounded?(rest, locale) or said_of_days?(rest, locale)) and
             Language.word?(until(from, locale), word(to), locale) do
          {:ok, each(one, another) ++ rest}
        else
          :error
        end

      _no_days ->
        :error
    end
  end

  # `every month from the 5th to the 10th at 9am`, `chaque mois du 5 au 10 le soir`
  defp said_of_days?(rest, locale) do
    Enum.any?(rest, &is_map_key(fields(&1), :hour)) or
      rest
      |> DayParts.mark(locale)
      |> Enum.any?(&(not is_nil(DayParts.part(&1))))
  end

  defp fields(%Token{value: %{} = fields}) do
    fields
  end

  defp fields(_token) do
    %{}
  end

  defp in_order?(one, another) do
    is_integer(one) and is_integer(another) and one in 1..31 and another in 1..31 and
      one < another
  end

  # Each of them, as `every month from the 5th to the 10th` has them.
  defp each(one, another) do
    one.value..another.value
    |> Enum.map(&%{one | kind: :ordinal, value: &1, source: "#{&1}", alternatives: []})
    |> Enum.intersperse(Token.new(:keyword, :intersect, ","))
  end

  # `every Monday` has no `:relative`, and nor has the day of `Friday the 13th`.
  defp weekday(fields) do
    fields
    |> Map.delete(:day)
    |> Map.put(:relative, :this)
  end

  defp weekday_name(%Token{source: source}) do
    source
    |> String.split()
    |> List.first(source)
  end

  # `every day 9 to 5`, `tous les lundis de 9 à 18`. `ogni mese dal 5 al 10` is days.
  defp repeated?(%Token{value: "day"}, _locale) do
    true
  end

  defp repeated?(token, locale) do
    word = word(token)
    language = Locales.language(locale)
    workdays = Language.get(:habits_workdays, language, [])
    every = Language.get(:habits_every_workday, language, [])

    weekends = Language.get(:weekends, language, [])

    word in Enum.map(List.flatten([workdays, every, weekends]), &String.downcase/1) or
      Lexicon.weekday?(word, locale) or
      weekday?(word, language, locale)
  end

  defp weekday?(word, language, locale) do
    plural = Language.get(:habits_plural, language)

    singular =
      if is_nil(plural) do
        word
      else
        String.replace(word, plural, "")
      end

    match?({:ok, _day}, Weekdays.resolve(singular, locale))
  end

  defp hours([%Token{kind: :number} | _rest] = tokens, every?, locale) do
    from_to(tokens, :times_of_day_to, every?, locale)
  end

  defp hours([%Token{} = from | rest], every?, locale) do
    if Language.word?(:times_of_day_from, word(from), locale) do
      with {:ok, joined} <- from_to(rest, until(from, locale), every?, locale) do
        {:ok, [from | joined]}
      end
    else
      :error
    end
  end

  defp hours([], _every?, _locale) do
    :error
  end

  # `between 9 and 17`
  defp until(nil, _locale) do
    :times_of_day_to
  end

  defp until(from, locale) do
    if Language.word?(:link_between, word(from), locale) do
      :link_and
    else
      :times_of_day_to
    end
  end

  defp from_to(
         [%Token{kind: :number} = one, %Token{} = to, %Token{kind: :number} = another | rest],
         until,
         every?,
         locale
       ) do
    ends? = ends?(rest, locale) or (every? and bounded?(rest, locale))
    hours? = hours?(one, another)
    to? = Language.word?(until, word(to), locale) or (every? and dash?(one, to, another))

    if hours? and ends? and to? do
      to = %{to | kind: :keyword, value: :to, alternatives: []}

      {:ok, [clock(one, one.value), to, clock(another, afternoon(one, another)) | rest]}
    else
      :error
    end
  end

  defp from_to(_tokens, _until, _every?, _locale) do
    :error
  end

  defp hours?(one, another) do
    hour?(one) and hour?(another) and one.value != another.value
  end

  # `every weekday 9-5`
  defp dash?(one, to, another) do
    to.value == :minus and Token.flush?(one, to) and Token.flush?(to, another)
  end

  defp afternoon(%Token{value: from}, %Token{value: to}) do
    if to < from and from < 12 do
      to + 12
    else
      to
    end
  end

  defp hour?(%Token{value: value}) do
    is_integer(value) and value in 0..23
  end

  defp clock(token, hour) do
    %{token | kind: :temporal, value: %{hour: hour, minute: 0}, alternatives: []}
  end

  # `Monday 9 to 17 people` is no time, and nor is `Monday 9 to 17 June`.
  defp ends?([], _locale) do
    true
  end

  defp ends?([%Token{value: :to}, %Token{kind: :zone} | _rest], _locale) do
    true
  end

  # A city is made a zone after this.
  defp ends?([%Token{value: :to}, %Token{kind: :word, source: source} | _rest], _locale) do
    source =~ ~r/^\p{Lu}/u
  end

  defp ends?([%Token{kind: :zone} | _rest], _locale) do
    true
  end

  # `daily 9 to 5 open`
  defp ends?([last], locale) do
    Language.word?(:habits_closed, word(last), locale)
  end

  defp ends?(_rest, _locale) do
    false
  end

  # What may be said of a repeat after its hours: `for 3 weeks`, `3 times`, `except in
  # August`, `until June`, `starting June 1`.
  defp bounded?([%Token{} = first, %Token{} | _rest] = tokens, locale) do
    # `hasta el 1 de marzo`
    [next | _rest] =
      Enum.drop_while(tl(tokens), &(word(&1) in Lexicon.date_articles(locale))) ++ [first]

    cond do
      # `Monday to Friday 9 to 5, for 3 weeks`
      first.value == :comma or first.source == "," -> after_hours?(tl(tokens), locale)
      Lasting.ahead?(first, locale) -> true
      first.kind == :number -> Lasting.counting?(next.source, locale) or behind?(tokens, locale)
      first.kind in [:word, :keyword] and next.kind == :temporal -> true
      true -> LeftOut.opens?(tokens, locale)
    end
  end

  defp bounded?(_tokens, _locale) do
    false
  end

  # `3 Wochen lang`
  defp behind?([_count, %Token{kind: :unit}, %Token{} = last | _rest], locale) do
    Language.word?(:lasting_behind, word(last), locale)
  end

  defp behind?(_tokens, _locale) do
    false
  end

  defp day?(%Token{kind: :temporal, value: {:deictic, _day}}, _locale) do
    true
  end

  defp day?(%Token{kind: :temporal, value: %{hour: _hour}}, _locale) do
    false
  end

  defp day?(%Token{kind: :temporal, value: %{} = fields}, _locale) do
    is_map_key(fields, :day_of_week) or is_map_key(fields, :day)
  end

  # `Mondays 9 to 5`, `daily from 9 to 5`
  defp day?(%Token{} = token, locale) do
    time = Token.new(:temporal, %{hour: 9}, "9:00")

    Habits.arrange([token, time], locale) != [token, time]
  end

  defp word(%Token{source: source}) do
    String.downcase(source)
  end
end
