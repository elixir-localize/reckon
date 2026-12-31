defmodule Reckon.Tokenizer.WeekdayOnDay do
  @moduledoc false

  # A weekday and a day of the month with no month, `Friday the 13th`, `Freitag,
  # der 13.`, `vendredi 13`, `13日の金曜日`. It is the next day that is both, or the
  # one before today where the line says `last`, and stands wherever a day does.
  #
  # `Friday the 13th in 2027` is a repeat, and `1st Monday` is a place in a month and
  # no day of it. Each is marked with `:repeats`, so that it is no one day.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.Weekdays
  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.WeekdayList
  alias Reckon.Tokenizer.BareDays

  @days 1..31
  @years 1000..9999
  @begins_with_number ~r/^\d/
  # `金曜日` of `13日金曜日`, and `vendredi` of `vendredi 13`.
  @weekday ~r/(?:#{Enum.join(Language.words(:weekday_on_day_last), "|")})$|^\p{L}+/u
  @day_mark Language.words(:scanner_day_mark)

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join([_token | _rest] = tokens, locale) do
    tokens = no_hour(tokens, Locales.language(locale))

    case beside(tokens, locale) || day(tokens, locale) do
      {:ok, day, rest} -> [day | join(rest, locale)]
      :error -> [hd(tokens) | join(tl(tokens), locale)]
    end
  end

  def join([], _locale) do
    []
  end

  # The 13 of `vendredi 13 à 9h`, which the scanner has as the hour that `9h` is. An hour
  # has an `h` in French, and `lundi de 9 à 11h` has a word before its first.
  defp no_hour(
         [%Token{value: %{day_of_week: _, hour: day} = fields} = weekday, to, time | rest],
         language
       )
       when not is_map_key(fields, :day) and trait?(language, :hour_in_h) do
    if day in @days and at?(to, time, language) and weekday.source =~ ~r/\p{L} \d{1,2}$/u do
      {:ok, on_day, rest} = on_day(weekday, day, [weekday], rest)

      [on_day, to, time | rest]
    else
      [weekday, to, time | rest]
    end
  end

  defp no_hour(
         [
           %Token{value: %{day_of_week: _} = fields} = weekday,
           %Token{} = number,
           to,
           time | rest
         ],
         language
       )
       when not is_map_key(fields, :day) and not is_map_key(fields, :hour) and
              trait?(language, :hour_in_h) do
    case Integer.parse(number.source) do
      {day, ""} when day in @days ->
        if at?(to, time, language) do
          [weekday, %{number | kind: :ordinal, value: day}, to, time | rest]
        else
          [weekday, number, to, time | rest]
        end

      _no_number ->
        [weekday, number, to, time | rest]
    end
  end

  defp no_hour(tokens, _language) do
    tokens
  end

  defp at?(%Token{source: to}, %Token{value: value}, language) do
    to in Language.fetch!(:weekday_on_day_at, language) and is_map(value) and
      is_map_key(value, :hour)
  end

  @doc false
  # The weekday and the day apart again, for a repeat that takes a word for each.
  @spec apart(Token.t()) :: [Token.t()]
  def apart(%Token{value: %{day_of_week: _, day: day} = fields, source: source} = token)
      when not is_map_key(fields, :month) do
    numbered? = source =~ @begins_with_number and not String.contains?(source, @day_mark)

    case Regex.run(@weekday, source) do
      [weekday] when not numbered? ->
        [
          %{token | value: Map.delete(fields, :day), source: weekday},
          Token.new(:ordinal, day, "#{day}th")
        ]

      # `13` alone, which is a day by what was written beside it.
      _no_weekday ->
        [token]
    end
  end

  def apart(token) do
    [token]
  end

  # `last Friday 13th`, `vendredi 13 dernier`, and `next Friday 13th`, which is the
  # coming one.
  defp beside([%Token{} = word, %Token{} = first | rest], locale) do
    case side(word, :before, locale) do
      {:ok, side} -> on_side(day([first | rest], locale), side, word)
      :error -> before_side(day([word, first | rest], locale), locale)
    end
  end

  defp beside(_tokens, _locale) do
    nil
  end

  defp before_side({:ok, day, [%Token{} = word | rest]}, locale) do
    case side(word, :after, locale) do
      {:ok, side} -> on_side({:ok, day, rest}, side, word)
      :error -> nil
    end
  end

  defp before_side(_no_day, _locale) do
    nil
  end

  defp side(%Token{source: source}, position, locale) do
    source
    |> String.downcase()
    |> Lexicon.relative_month(position, locale)
  end

  defp on_side({:ok, %Token{value: fields} = day, rest}, side, word)
       when not is_map_key(fields, :month) and not is_map_key(fields, :repeats) do
    {:ok,
     :temporal
     |> Token.new(of_side(fields, side), day.source)
     |> Token.covering([day, word]), rest}
  end

  defp on_side(_no_day, _side, _word) do
    nil
  end

  # `Thursday, January 15, 2027`, which is a Friday. The scanner leaves the year of
  # a date that is not on its weekday, and it has to be refused with its year.
  defp day(
         [
           %Token{value: %{day_of_week: _, day: _, month: _} = fields} = day,
           %Token{value: :comma} = comma,
           %Token{kind: :number, value: year} = number | rest
         ],
         _locale
       )
       when not is_map_key(fields, :year) and year in @years do
    in_its_year(day, [comma, number], rest)
  end

  defp day(
         [
           %Token{value: %{day_of_week: _, day: _, month: _} = fields} = day,
           %Token{kind: :number, value: year} = number | rest
         ],
         _locale
       )
       when not is_map_key(fields, :year) and year in @years do
    in_its_year(day, [number], rest)
  end

  # `Friday 15th of January`, `vendredi 13 en juin`
  defp day(
         [
           %Token{value: %{day_of_week: _, day: _} = fields} = day,
           %Token{value: joined} = of,
           %Token{kind: :temporal, value: %{month: _} = month} = last | rest
         ],
         locale
       )
       when joined in [:of, :to] and not is_map_key(fields, :month) and
              not is_map_key(month, :day) do
    cond do
      joined == :to and not Language.word?(:phases_around, String.downcase(of.source), locale) ->
        whole(day, [of, last | rest], locale)

      placed?(day, locale) ->
        repeating(day, [of, last | rest])

      true ->
        {:ok,
         :temporal
         |> Token.new(Map.merge(month, fields), day.source)
         |> Token.covering([day, of, last]), rest}
    end
  end

  # What the scanner has read whole.
  defp day([%Token{value: %{day_of_week: _, day: _} = fields} = day | rest], locale)
       when not is_map_key(fields, :month) do
    whole(day, rest, locale)
  end

  defp day([%Token{} | _rest] = tokens, locale) do
    said(tokens, Locales.language(locale), locale)
  end

  defp whole(day, rest, locale) do
    if placed?(day, locale) or in_year?(rest) do
      repeating(day, rest)
    else
      {:ok, day, rest}
    end
  end

  defp in_its_year(%Token{value: fields, source: source} = day, after_it, rest) do
    %Token{value: year} = List.last(after_it)

    {:ok,
     :temporal
     |> Token.new(Map.put(fields, :year, year), source)
     |> Token.covering([day | after_it]), rest}
  end

  # `3rd Friday` and `3. Freitag`, which the scanner reads as `Friday 3rd`.
  defp placed?(%Token{source: source}, locale) do
    not trait?(Locales.language(locale), :particles) and source =~ @begins_with_number
  end

  defp repeating(%Token{value: fields} = day, rest) do
    {:ok, %{day | value: Map.put(fields, :repeats, true)}, rest}
  end

  # `15日の金曜日`, `15日金曜日`
  defp said(
         [%Token{kind: :number, value: day} = number, %Token{said: :day} = unit | rest],
         language,
         locale
       )
       when day in @days and trait?(language, :particles) do
    {of, rest} = Enum.split_while(rest, &(&1.value == :of_reversed))

    with {:ok, weekday, rest} <- weekday_by_particles(rest, locale) do
      on_day(weekday, day, [number, unit | of] ++ [weekday], rest)
    end
  end

  defp said(
         [%Token{value: %{day_of_week: _} = fields} = weekday | rest],
         language,
         locale
       )
       when not trait?(language, :particles) and not is_map_key(fields, :hour) and
              not is_map_key(fields, :day) do
    {between, rest} = Enum.split_while(rest, &between?(&1, locale))

    with {:ok, number, taken, rest} <- BareDays.numbered(rest, language),
         {:ok, day, rest} <- on_day(weekday, number, [weekday | between] ++ taken, rest) do
      day = with_comma(day, between, number, language)

      if in_year?(rest) do
        repeating(day, rest)
      else
        {:ok, day, rest}
      end
    end
  end

  # `tous les vendredis 13`
  defp said([%Token{kind: :word, source: source} = word | rest], language, locale)
       when not trait?(language, :particles) and byte_size(source) > 4 do
    case WeekdayList.find([String.downcase(source)], locale) do
      {[weekday], _position} -> said([named(word, weekday) | rest], language, locale)
      _no_weekday -> :error
    end
  end

  defp said(_tokens, _language, _locale) do
    :error
  end

  # The comma of `every Monday, the 1st and the 15th` may be that of a list, which only
  # the rest of the line tells. That of `Freitag, den 13.` is always written, and `am`
  # begins another day.
  defp with_comma(day, between, number, language) do
    articles = Language.get(:weekday_on_day_articles, language, [])
    one? = Enum.any?(between, &(&1.source in articles))

    if Enum.any?(between, &(&1.value == :comma)) and not one? do
      %{day | source: "#{day.source}, #{number}"}
    else
      day
    end
  end

  defp named(word, weekday) do
    %{word | value: %{day_of_week: weekday}}
  end

  # A weekday is a word in a line that repeats.
  defp weekday_by_particles(
         [%Token{value: %{day_of_week: _} = fields} = weekday | rest],
         _locale
       )
       when not is_map_key(fields, :day) and not is_map_key(fields, :hour) do
    {:ok, weekday, rest}
  end

  defp weekday_by_particles([%Token{kind: :word, source: source} = word | rest], locale) do
    with {:ok, weekday} <- Weekdays.resolve(source, locale) do
      {:ok, named(word, weekday), rest}
    end
  end

  defp weekday_by_particles(_tokens, _locale) do
    :error
  end

  # `in 2027`
  defp in_year?([%Token{value: :to}, %Token{kind: :number, value: year} | _rest]) do
    year in @years
  end

  defp in_year?(_tokens) do
    false
  end

  defp between?(%Token{value: :comma}, _locale) do
    true
  end

  defp between?(%Token{kind: :word, source: source}, locale) do
    String.downcase(source) in Lexicon.date_articles(locale)
  end

  defp between?(_token, _locale) do
    false
  end

  defp on_day(%Token{value: fields, source: source}, day, covered, rest) do
    value = %{day_of_week: fields.day_of_week, day: day, calendar: Calendar.ISO}

    {:ok,
     :temporal
     |> Token.new(of_side(value, fields[:relative]), source)
     |> Token.covering(covered), rest}
  end

  defp of_side(value, :last) do
    Map.put(value, :relative, :last)
  end

  defp of_side(value, _coming) do
    value
  end
end
