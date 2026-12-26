defmodule Reckon.Tokenizer.TimeOfDay do
  @moduledoc false

  # Reads the word that says when, `um 18 Uhr` or `tomorrow at 6 PM`.
  #
  # The scanner reads `June 15 at 6 PM` as one date, but only where the parser
  # knows the whole phrase. It does not know `morgen`, which is the lexicon's,
  # nor `um 18 Uhr` after a date. So a date and the time that follows it, with
  # that word, a comma or nothing between them, are joined here.
  #
  # German's word is also what people type for `µm`, so `um` is a unit only
  # after a number or where one is asked for: `5 um`, `10 mm in um`.

  # `tomorrow at 14.30` has a time where `at 2.30` alone may have a price, so a
  # number with a point is one only here.

  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Temporal.PointedTime

  @days [:today, :tomorrow, :yesterday, :day_after_tomorrow, :day_before_yesterday]

  @date_fields [:year, :quarter, :month, :week, :day, :day_of_week]

  @afternoon 13..23

  @doc false
  @spec join([Token.t()], String.t(), Locales.locale()) :: [Token.t()]
  def join(tokens, text, lexicon) do
    phrases = Lexicon.at(lexicon)

    tokens
    |> whole_hours(%{
      phrases: phrases,
      on: Lexicon.on_day(lexicon),
      bare?: Locales.language(lexicon) in [:fr, :es]
    })
    |> pointed_times(text, phrases)
    |> words(nil, List.flatten(phrases))
    |> join_times(%{
      phrases: phrases,
      openings: Lexicon.range_openings(lexicon),
      on: Lexicon.on_day(lexicon)
    })
  end

  # `demain à 18h`, `lundi 9h` and `à 18h vendredi`, where `18h` alone is a length.
  # A day and nothing but the hour is a time where the language writes one so.
  defp whole_hours([], _words) do
    []
  end

  defp whole_hours([token | rest] = tokens, words) do
    phrase = Enum.find(words.phrases, &(opening(tokens, &1) == &1))

    range = hour_range(tokens, words)

    cond do
      is_list(range) -> range
      spaced_clock?(tokens, words) -> clock_time(tokens, words)
      day?(token) -> [token | hour_after(rest, words)]
      is_nil(phrase) -> [token | whole_hours(rest, words)]
      true -> hour_before_day(tokens, length(phrase), words)
    end
  end

  defp hour_after(tokens, words) do
    phrase = Enum.find(words.phrases, [], &(opening(tokens, &1) == &1))
    {opening, rest} = Enum.split(tokens, length(phrase))

    case {phrase, whole_hour(rest, words)} do
      {[_word | _], {:ok, hour, rest}} -> opening ++ [hour | whole_hours(rest, words)]
      {[], {:ok, hour, []}} when words.bare? -> [hour]
      {[], {:ok, hour, [%Token{kind: :word} | _] = rest}} when words.bare? -> [hour | rest]
      _no_hour -> whole_hours(tokens, words)
    end
  end

  defp hour_before_day([token | rest] = tokens, length, words) do
    {opening, after_phrase} = Enum.split(tokens, length)

    case whole_hour(after_phrase, words) do
      {:ok, hour, more} -> on_day(tokens, opening ++ [hour], more, words)
      :error -> [token | whole_hours(rest, words)]
    end
  end

  defp on_day([token | rest], read, more, words) do
    day = Enum.find(more, &(String.downcase(&1.source) not in words.on))

    if not is_nil(day) and day?(day) do
      read ++ whole_hours(more, words)
    else
      [token | whole_hours(rest, words)]
    end
  end

  # `9 h 30 - 17 h` and `de 9 h 30 à 17 h`, one of whose ends has minutes. What
  # ends before it starts takes one length from another.
  defp hour_range(tokens, %{bare?: true} = words) do
    with {:ok, from, [%Token{value: joiner} = join | rest]} when joiner in [:minus, :to] <-
           end_of_range(tokens, words),
         {:ok, to, rest} <- end_of_range(rest, words) do
      if minutes(from) < minutes(to) and rem(minutes(from), 60) + rem(minutes(to), 60) > 0 do
        [from, %{join | kind: :keyword, value: :to}, to | whole_hours(rest, words)]
      end
    end
  end

  defp hour_range(_tokens, _words) do
    :error
  end

  defp end_of_range([%Token{} = token | rest] = tokens, words) do
    if time?(token) and is_map_key(token.value, :minute) do
      {:ok, token, rest}
    else
      whole_hour(tokens, words)
    end
  end

  defp end_of_range([], _words) do
    :error
  end

  defp minutes(%Token{value: %{hour: hour, minute: minute}}) do
    hour * 60 + minute
  end

  # `18 h 30` and `9 h 00` are times by themselves, as `Reckon.Temporal.LetteredTime`
  # has it of `18h30` and `9h00`, and `2 h 30` is a length.
  defp spaced_clock?(
         [
           %Token{kind: :number, value: hour},
           %Token{kind: :unit, source: "h"},
           %Token{kind: :number, value: minute, length: digits},
           %Token{kind: :unit, value: "minute", source: ""} | _rest
         ],
         words
       ) do
    words.bare? and
      (hour in @afternoon or (hour in 0..23 and minute == 0 and digits == 2))
  end

  defp spaced_clock?(_tokens, _words) do
    false
  end

  defp clock_time(tokens, words) do
    {:ok, time, rest} = whole_hour(tokens, words)

    [time | whole_hours(rest, words)]
  end

  # `18 h` and `18 h 30`, whose minutes have a unit that was never written.
  defp whole_hour(
         [
           %Token{kind: :number, value: hour} = number,
           %Token{kind: :unit, source: "h"} = letter,
           %Token{kind: :number, value: minute} = more,
           %Token{kind: :unit, value: "minute", source: ""} | rest
         ],
         words
       )
       when hour in 0..23 do
    clock(%{hour: hour, minute: minute}, [number, letter, more], rest, words)
  end

  defp whole_hour(
         [
           %Token{kind: :number, value: hour} = number,
           %Token{kind: :unit, source: "h"} = letter | rest
         ],
         words
       )
       when hour in 0..23 do
    clock(%{hour: hour, minute: 0}, [number, letter], rest, words)
  end

  defp whole_hour(_tokens, _words) do
    :error
  end

  # The languages that write a time so also set the letter apart.
  defp clock(fields, [number, letter | _minutes] = written, rest, words) do
    if words.bare? or Token.flush?(number, letter) do
      time = Token.new(:temporal, fields, Enum.map_join(written, & &1.source))

      {:ok, Token.covering(time, written), rest}
    else
      :error
    end
  end

  defp words([], _previous, _at) do
    []
  end

  defp words([%Token{kind: :unit} = token | rest], previous, at) do
    if String.downcase(token.source) in at and not measured?(previous, rest) do
      [%{token | kind: :word, value: token.source} | words(rest, token, at)]
    else
      [token | words(rest, token, at)]
    end
  end

  defp words([token | rest], _previous, at) do
    [token | words(rest, token, at)]
  end

  # `Tisch für 5 um 18 Uhr` is a table for five, so what follows is asked first.
  defp measured?(previous, [next | _rest]) do
    not time?(next) and measured?(previous)
  end

  defp measured?(previous, []) do
    measured?(previous)
  end

  defp measured?(%Token{kind: kind, source: source}) do
    kind in [:number, :keyword, :operator] or source == ")"
  end

  defp measured?(nil) do
    false
  end

  defp pointed_times([], _text, _phrases) do
    []
  end

  defp pointed_times([token | rest], text, phrases) do
    if day?(token) do
      [token | time_on_day(rest, text, phrases)]
    else
      [token | pointed_times(rest, text, phrases)]
    end
  end

  defp time_on_day(tokens, text, phrases) do
    phrase = Enum.find(phrases, [], &(opening(tokens, &1) == &1))
    {opening, rest} = Enum.split(tokens, length(phrase))

    rest =
      rest
      |> pointed_time(phrase, text)
      |> pointed_times(text, phrases)

    opening ++ rest
  end

  defp pointed_time([%Token{kind: :number, start: start} = number | rest], [_ | _], text)
       when is_integer(start) do
    source = binary_part(text, start, number.length)

    case PointedTime.fields(source) do
      {:ok, fields} -> pointed_range(number, fields, source, rest, text)
      :error -> [number | rest]
    end
  end

  defp pointed_time(tokens, _phrase, _text) do
    tokens
  end

  # `tomorrow at 14.30-16.00`
  defp pointed_range(
         number,
         fields,
         source,
         [%Token{value: joiner} = join, %Token{kind: :number, start: start} = far | rest] =
           after_time,
         text
       )
       when joiner in [:minus, :to] and is_integer(start) do
    far_source = binary_part(text, start, far.length)
    far_fields = PointedTime.fields(far_source)

    if match?({:ok, _fields}, far_fields) and ends?(rest) do
      {:ok, far_fields} = far_fields

      [
        %{number | kind: :temporal, value: fields, source: source},
        %{join | kind: :keyword, value: :to},
        %{far | kind: :temporal, value: far_fields, source: far_source} | rest
      ]
    else
      [as_time(number, fields, source, after_time) | after_time]
    end
  end

  defp pointed_range(number, fields, source, rest, _text) do
    [as_time(number, fields, source, rest) | rest]
  end

  # `tomorrow at 2.50 km` is no time.
  defp as_time(number, fields, source, rest) do
    if ends?(rest) do
      %{number | kind: :temporal, value: fields, source: source}
    else
      number
    end
  end

  defp ends?([%Token{kind: :operator, value: operator} | _rest]) do
    operator in [:plus, :minus, :rparen]
  end

  defp ends?([%Token{kind: kind, source: source} | _rest]) do
    kind in [:word, :keyword, :temporal] and source =~ ~r/^[\p{L},;!?]/u
  end

  defp ends?([]) do
    true
  end

  defp opening(tokens, phrase) do
    tokens
    |> Enum.take(length(phrase))
    |> Enum.map(&String.downcase(&1.source))
  end

  defp join_times([], _words) do
    []
  end

  defp join_times([token | rest] = tokens, words) do
    case time_after(token, rest, words) do
      {:ok, count} ->
        {covered, rest} = Enum.split(rest, count)

        [joined(token, covered) | join_times(rest, words)]

      :error ->
        join_day(tokens, words)
    end
  end

  # `9am to 5pm tomorrow` is on the day from its start, and its end is left a
  # time, which `22:00 to 6:00 tomorrow` has on the day after.
  defp join_day([from, %Token{value: :to} = to, far | rest], words) do
    count = day_after(rest, words)

    if time?(from) and time?(far) and count > 0 do
      {covered, rest} = Enum.split(rest, count)
      day = List.last(covered)
      source = Enum.map_join([far | covered], " ", & &1.source)

      [
        %{from | value: at(day.value, from.value)},
        to,
        Token.covering(Token.new(:temporal, far.value, source), [far | covered])
        | join_times(rest, words)
      ]
    else
      join_day_to(from, [to, far | rest], words)
    end
  end

  defp join_day([token | rest], words) do
    join_day_to(token, rest, words)
  end

  # `6 PM tomorrow`, `6 PM on June 15, 2026`.
  defp join_day_to(token, rest, words) do
    count = day_after(rest, words)

    if time?(token) and count > 0 do
      {covered, rest} = Enum.split(rest, count)
      day = List.last(covered)
      all = [token | covered]
      source = Enum.map_join(all, " ", & &1.source)

      [
        Token.covering(Token.new(:temporal, at(day.value, token.value), source), all)
        | join_times(rest, words)
      ]
    else
      [token | join_times(rest, words)]
    end
  end

  # How many tokens it takes to reach the end of the day a time is on. One with
  # a time of its own after it is that time's: `6 PM, June 16 7 PM`.
  defp day_after([%Token{} = word | rest], words) do
    cond do
      day?(word) -> day_alone(rest, 1, words)
      String.downcase(word.source) in ["," | words.on] -> day_after_word(rest, words)
      true -> 0
    end
  end

  defp day_after([], _words) do
    0
  end

  defp day_after_word([%Token{} = day | rest], words) do
    if day?(day) do
      day_alone(rest, 2, words)
    else
      0
    end
  end

  defp day_after_word([], _words) do
    0
  end

  defp day_alone(rest, count, words) do
    if time_after_phrase(rest, []) || Enum.any?(words.phrases, &time_after_phrase(rest, &1)) do
      0
    else
      count
    end
  end

  # How many tokens it takes to reach the end of the time a day is given.
  defp time_after(token, rest, words) do
    if day?(token) do
      Enum.find_value(
        [[], [","] | words.phrases],
        range_after(rest, words),
        &time_after_phrase(rest, &1)
      )
    else
      :error
    end
  end

  defp time_after_phrase(tokens, phrase) do
    rest = Enum.drop(tokens, length(phrase))

    if opening(tokens, phrase) == phrase and match?([_ | _], rest) and time?(hd(rest)) do
      {:ok, length(phrase) + 1}
    end
  end

  # `tomorrow from 9:00 to 17:00`. The word opens a range here and nothing else.
  defp range_after([opening, from, %Token{value: :to}, to | _rest], words) do
    if String.downcase(opening.source) in words.openings and time?(from) and time?(to) do
      {:ok, 2}
    else
      :error
    end
  end

  defp range_after(_tokens, _words) do
    :error
  end

  # A date in full is a map of fields as a time is, so the two make one map,
  # which is what the parser gives for a phrase it reads whole. A day named
  # from today has no fields until the line is worked out.
  defp joined(%Token{value: day} = token, covered) do
    %Token{value: time} = List.last(covered)
    all = [token | covered]

    :temporal
    |> Token.new(at(day, time), Enum.map_join(all, " ", & &1.source))
    |> Token.covering(all)
  end

  defp at(day, time) when is_map(day) do
    Map.merge(day, time)
  end

  defp at(day, time) do
    {:at, day, time}
  end

  defp day?(%Token{kind: :temporal, value: {:deictic, moment}}) do
    moment in @days
  end

  defp day?(%Token{kind: :temporal, value: {:period_day, _period, _day}}) do
    true
  end

  defp day?(%Token{kind: :temporal, value: %{day: _day} = fields}) do
    not is_map_key(fields, :hour)
  end

  # A weekday that `Reckon.Tokenizer.NamedDays` has read as one day.
  defp day?(%Token{kind: :temporal, value: %{day_of_week: _weekday, relative: _side} = fields}) do
    not is_map_key(fields, :hour)
  end

  defp day?(_token) do
    false
  end

  defp time?(%Token{kind: :temporal, value: %{hour: _hour} = fields}) do
    not Enum.any?(@date_fields, &is_map_key(fields, &1))
  end

  defp time?(_token) do
    false
  end
end
