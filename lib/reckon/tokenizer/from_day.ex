defmodule Reckon.Tokenizer.FromDay do
  @moduledoc false

  # A length of time counted from a day that is written before it, with no word
  # that says `after`: `heute in einer Woche`, `Freitag in 2 Wochen` and the
  # British `Friday week`. And `a week on Friday`, which is written after it.
  #
  # `in` at the head of a line, `in March`, is no conversion and no inch.

  import Reckon.Language, only: [said?: 3, trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token}

  @lengths ~w(day week month quarter year)
  @short_lengths ~w(hour minute second)
  @weeks_long ~w(week fortnight)

  # What may stand between the `in` and its period.
  @maximum_words 3

  @years 1900..2199

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  # `in 2027`, `en 2027`.
  def join(
        [%Token{kind: :keyword, value: :to} = word, %Token{kind: :number, value: year} = number],
        locale
      )
      when year in @years do
    # `vers 1955` is about that year.
    if String.downcase(word.source) in Lexicon.uncertainty(locale).approximate do
      [%{word | kind: :word}, number]
    else
      [%{number | kind: :temporal, value: %{calendar: Calendar.ISO, year: year}}]
    end
  end

  def join([%Token{kind: :keyword, value: :to} = opening | rest] = tokens, _locale) do
    if period_next?(rest) do
      [%{opening | kind: :word, value: opening.source, alternatives: []} | rest]
    else
      tokens
    end
  end

  # `nel 1999`
  def join([%Token{kind: :word} = word, %Token{kind: :number, value: year} = number], locale)
      when year in @years do
    if in_year?(word, locale) do
      [%{number | kind: :temporal, value: %{calendar: Calendar.ISO, year: year}}]
    else
      [word, number]
    end
  end

  def join(tokens, locale) do
    language = Locales.language(locale)

    tokens
    |> week_apart(language)
    |> from_now(language)
    |> from_today(locale)
  end

  defp in_year?(%Token{source: source}, locale) do
    String.downcase(source) in Language.get(:from_day_in_year, Locales.language(locale), [])
  end

  # `the Monday after next` and `übernächster Montag` are a week after the next
  # one, and `the Monday before last` a week before the last.
  defp week_apart([%Token{source: source} = opening | rest], language)
       when said?(language, source, :from_day_openings) do
    [opening | week_apart(rest, language)]
  end

  defp week_apart([%Token{} = day, %Token{} = side, %Token{} = which], language) do
    further = Language.get(:from_day_week_further, language, %{})
    said = {side.value, String.downcase(which.source)}

    case further do
      %{^said => {relative, sign}} ->
        a_week_on(day, relative, sign, [side, which])

      _another ->
        [day, side, which]
    end
  end

  # `second to last Friday`
  defp week_apart([%Token{} = second, %Token{} = to, %Token{} = last | [_ | _] = rest], language) do
    {phrases, one_word} = Language.get(:from_day_next_to_last, language, {[], nil})
    taken = [second, to, last]

    if Enum.map(taken, &String.downcase(&1.source)) in phrases do
      [Token.covering(Token.new(:word, one_word, one_word), taken) | rest]
    else
      taken ++ rest
    end
  end

  defp week_apart([%Token{} = which, %Token{} = day], language) do
    word = String.downcase(which.source)
    prefixes = Language.get(:from_day_week_prefixes, language, %{})

    case Enum.find(prefixes, fn {prefix, _apart} -> String.starts_with?(word, prefix) end) do
      {_prefix, {relative, sign}} -> placed(weekday?(day), which, day, {relative, sign})
      nil -> [which, day]
    end
  end

  defp week_apart(tokens, _language) do
    tokens
  end

  defp a_week_on(day, relative, sign, words) do
    if weekday?(day) do
      apart(day, relative, sign, words)
    else
      [day | words]
    end
  end

  defp placed(true, which, day, {relative, sign}) do
    before(which, apart(day, relative, sign, []))
  end

  defp placed(false, which, day, _apart) do
    [which, day]
  end

  # The word is part of the day, and places no weekday in a month.
  defp before(which, [day | rest]) do
    [Token.covering(day, [which, day]) | rest]
  end

  defp apart(day, relative, side, words) do
    operator =
      :operator
      |> Token.new(side, words |> Enum.take(1) |> Enum.map_join(& &1.source))
      |> covering(words)

    [
      %{day | value: Map.put(day.value, :relative, relative)},
      operator,
      Token.new(:number, 1, ""),
      Token.new(:unit, "week", "")
    ]
  end

  defp covering(token, []) do
    token
  end

  defp covering(token, words) do
    Token.covering(token, words)
  end

  defp from_now(tokens, language) do
    {before, last} = Enum.split(tokens, -1)
    phrase = Enum.find(Language.get(:from_day_from_now, language, []), &ends_with?(before, &1))

    if match?([%Token{value: {:deictic, :now}}], last) and not is_nil(phrase) do
      {length, words} = Enum.split(before, -length(phrase))
      word = Token.new(:keyword, :after, Enum.map_join(words, " ", & &1.source))

      length ++ [Token.covering(word, words) | last]
    else
      tokens
    end
  end

  defp ends_with?(tokens, phrase) do
    match?([_length, _unit | _], Enum.drop(tokens, -length(phrase))) and
      Enum.map(Enum.take(tokens, -length(phrase)), &String.downcase(&1.source)) == phrase
  end

  defp from_today(tokens, locale) do
    if from_now?(tokens, locale) do
      Enum.map(tokens, &today/1)
    else
      counted(tokens, Locales.language(locale), locale)
    end
  end

  # `2 weeks from now` is a day, as `in 2 weeks` is, where `2 hours from now` is a
  # time of one.
  defp from_now?(tokens, locale) do
    Enum.any?(tokens, &(&1.value == :after)) and
      Enum.any?(tokens, &(&1.value == {:deictic, :now})) and
      Enum.any?(tokens, &day_long?(&1, locale)) and not half_a_day?(tokens) and
      not Enum.any?(tokens, &(&1.kind == :unit and &1.value in @short_lengths))
  end

  # `half a day from now` is 12 hours.
  defp half_a_day?(tokens) do
    Enum.any?(tokens, &(is_float(&1.value) and trunc(&1.value) != &1.value)) and
      Enum.any?(tokens, &(&1.value == "day"))
  end

  defp day_long?(%Token{kind: :unit, value: unit}, _locale) do
    unit in @lengths
  end

  defp day_long?(%Token{source: source}, locale) do
    Lexicon.weekday?(String.downcase(source), locale)
  end

  defp today(%Token{value: {:deictic, :now}} = token) do
    %{token | value: {:deictic, :today}}
  end

  defp today(token) do
    token
  end

  defp counted([%Token{} = day, %Token{kind: :unit, value: "week"} = week], language, _locale)
       when trait?(language, :day_and_length) do
    if weekday?(day) do
      [day | later(week, week)]
    else
      [day, week]
    end
  end

  # `Friday in 2 weeks`
  defp counted([%Token{} = day, %Token{source: within}, count, unit] = tokens, language, locale)
       when said?(language, within, :from_day_weeks_in) do
    if weekday?(day) and count?(count, locale) and unit.kind == :unit and
         unit.value in @weeks_long do
      [day | later(count, unit)]
    else
      tokens
    end
  end

  # `2 weeks Friday`, as `2 weeks on Friday`.
  defp counted([%Token{} = count, %Token{kind: :unit} = unit, %Token{} = day], language, locale)
       when trait?(language, :day_and_length) do
    if weekday?(day) and unit.value in @weeks_long and count?(count, locale) do
      [day | later(count, unit)]
    else
      counted_on([count, unit, day], locale)
    end
  end

  defp counted([_one, _another | _rest] = tokens, language, locale)
       when trait?(language, :day_and_length) do
    counted_on(tokens, locale)
  end

  # `el viernes dentro de 2 semanas`
  defp counted([%Token{source: article} = the | rest], language, locale)
       when said?(language, article, :from_day_articles) do
    [the | counted(rest, language, locale)]
  end

  defp counted(
         [%Token{} = day, %Token{source: inside}, %Token{value: :of}, count, unit] = tokens,
         language,
         locale
       )
       when said?(language, inside, :from_day_inside) do
    if day?(day) and count?(count, locale) and unit.kind == :unit and unit.value in @lengths do
      [day | later(count, unit)]
    else
      tokens
    end
  end

  # `vendredi en huit jours`
  defp counted(
         [%Token{} = day, %Token{value: :to}, %Token{value: 8}, %Token{value: "day"} = unit],
         language,
         _locale
       )
       when trait?(language, :day_and_weeks) do
    [day, plus(), Token.new(:number, 1, ""), %{unit | value: "week"}]
  end

  # `heute vor drei Wochen`
  defp counted(
         [%Token{} = day, %Token{source: ago} = before, count, unit] = tokens,
         language,
         locale
       )
       when said?(language, ago, :from_day_ago) do
    if day?(day) and count?(count, locale) and unit.kind == :unit and unit.value in @lengths do
      [plus, count, unit] = later(count, unit)

      [
        day,
        %{
          plus
          | value: :minus,
            source: before.source,
            start: before.start,
            length: before.length
        },
        count,
        unit
      ]
    else
      tokens
    end
  end

  defp counted([%Token{} = day, %Token{value: :to}, count, unit] = tokens, language, locale)
       when trait?(language, :day_in_a_length) do
    if day?(day) and count?(count, locale) and unit.kind == :unit and unit.value in @lengths do
      [day | later(count, unit)]
    else
      tokens
    end
  end

  defp counted(
         [%Token{} = day, %Token{value: :to} = en, %Token{} = days | rest],
         language,
         _locale
       )
       when trait?(language, :day_and_weeks) do
    weeks = Map.get(Language.fetch!(:from_day_weeks, language), days.source)

    if day?(day) and not is_nil(weeks) and not match?([%Token{kind: :unit} | _], rest) do
      [day, plus(), %{days | kind: :number, value: weeks}, Token.new(:unit, "week", "") | rest]
    else
      [day, en, days | rest]
    end
  end

  # `3日` after a sign is three days, and the 3rd nowhere there.
  defp counted(tokens, language, _locale) when trait?(language, :particles) do
    lengths_after_signs(tokens)
  end

  # `venerdì tra 2 settimane`
  defp counted([%Token{} = day, %Token{} = within, count, unit] = tokens, language, locale) do
    if String.downcase(within.source) in Language.get(:from_day_in, language, []) and
         day?(day) and count?(count, locale) and unit.kind == :unit and unit.value in @lengths do
      [day | later(count, unit)]
    else
      tokens
    end
  end

  defp counted(tokens, _language, _locale) do
    tokens
  end

  # `a week on Friday`, `a fortnight tomorrow`.
  defp counted_on([%Token{} = count, %Token{kind: :unit} = unit | rest] = tokens, locale) do
    counted? = unit.value in @weeks_long and count?(count, locale)

    case counted_from(rest) do
      {:ok, day, rest} when counted? -> [day | later(count, unit)] ++ rest
      _another -> tokens
    end
  end

  defp counted_on(tokens, _locale) do
    tokens
  end

  defp counted_from([%Token{value: :on}, %Token{} = day | rest]) do
    if weekday?(day) do
      {:ok, day, rest}
    else
      :error
    end
  end

  defp counted_from([%Token{kind: :temporal, value: {:deictic, moment}} = day | rest])
       when moment in [:today, :tomorrow] do
    {:ok, day, rest}
  end

  defp counted_from(_tokens) do
    :error
  end

  defp lengths_after_signs([
         %Token{value: sign} = operator,
         %Token{kind: :temporal, value: %{day: day} = fields} = days | rest
       ])
       when sign in [:plus, :minus] and not is_map_key(fields, :month) and
              not is_map_key(fields, :day_of_week) do
    mark = String.last(days.source)
    size = byte_size(mark)
    number = %{days | kind: :number, value: day, length: days.length - size}

    unit = %{
      days
      | kind: :unit,
        value: "day",
        source: mark,
        said: :day,
        start: days.start + number.length
    }

    [operator, number, %{unit | length: size} | lengths_after_signs(rest)]
  end

  defp lengths_after_signs([token | rest]) do
    [token | lengths_after_signs(rest)]
  end

  defp lengths_after_signs([]) do
    []
  end

  # `+ 1 week`, which is what a line that says so has.
  defp later(%Token{kind: :number} = count, unit) do
    [plus(), count, unit]
  end

  defp later(count, unit) do
    [plus(), %{count | kind: :number, value: 1, alternatives: []}, unit]
  end

  defp plus do
    Token.new(:operator, :plus, "")
  end

  defp count?(%Token{kind: :number, value: count}, _locale) do
    is_integer(count)
  end

  defp count?(%Token{source: source}, locale) do
    Lexicon.article?(String.downcase(source), locale)
  end

  defp weekday?(%Token{kind: :temporal, value: %{day_of_week: _, relative: _} = fields}) do
    not is_map_key(fields, :hour)
  end

  defp weekday?(_token) do
    false
  end

  defp day?(%Token{kind: :temporal, value: {:deictic, moment}}) do
    moment in [:today, :tomorrow]
  end

  defp day?(token) do
    weekday?(token)
  end

  # `in the last week of June`, `in early March`.
  defp period_next?(tokens) do
    tokens
    |> Enum.take(@maximum_words + 1)
    |> Enum.drop_while(&(&1.kind == :word or &1.value == :of))
    |> Enum.take(1)
    |> Enum.any?(&period?/1)
  end

  # A time is not one: `in 5 pm` says nothing.
  defp period?(%Token{kind: :temporal, value: %{} = fields}) do
    not is_map_key(fields, :hour) and
      Enum.any?([:year, :quarter, :month], &is_map_key(fields, &1))
  end

  defp period?(%Token{kind: :temporal, value: {:deictic, {_period, _offset}}}) do
    true
  end

  defp period?(%Token{kind: :temporal, value: value}) when is_tuple(value) do
    elem(value, 0) in [
      :week,
      :week_of,
      :week_with,
      :quarter_of,
      :weekend_of,
      :period_day,
      :stretch
    ]
  end

  defp period?(_token) do
    false
  end
end
