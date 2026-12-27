defmodule Reckon.Tokenizer.PeriodEdges do
  @moduledoc false

  # The edges of a period, and the stretches of one.
  #
  # `end of March` and `Anfang 2027` are days, the last of March and the first
  # of 2027, so that `10 days after the end of March` is April 10. `early June`
  # and `a mediados de marzo` are no one day: they are answered with the period
  # and refused in a sum.
  #
  # This runs after `Reckon.Tokenizer.PeriodParts`, which makes one token of
  # `the second quarter of 2027`.

  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Tokenizer.PeriodParts

  @edges %{
    en: %{"start" => 1, "beginning" => 1, "end" => -1},
    de: %{"anfang" => 1, "beginn" => 1, "ende" => -1},
    fr: %{"début" => 1, "fin" => -1},
    es: %{
      "inicio" => 1,
      "comienzo" => 1,
      "principio" => 1,
      "fin" => -1,
      "final" => -1
    },
    ja: %{"初日" => 1, "末日" => -1, "末" => -1}
  }

  @stretches %{
    en: %{"early" => :early, "mid" => :middle, "middle" => :middle, "late" => :late},
    de: %{"mitte" => :middle},
    fr: %{"mi" => :middle, "milieu" => :middle},
    es: %{
      "principios" => :early,
      "comienzos" => :early,
      "inicios" => :early,
      "mediados" => :middle,
      "finales" => :late,
      "fines" => :late
    },
    ja: %{
      "初め" => :early,
      "始め" => :early,
      "はじめ" => :early,
      "上旬" => :early,
      "中旬" => :middle,
      "半ば" => :middle,
      "下旬" => :late
    }
  }

  # One word with the period in it, which is the one the line is read in.
  @one_word %{
    en: %{
      "month-end" => {:month, -1},
      "quarter-end" => {:quarter, -1},
      "year-end" => {:year, -1}
    },
    de: %{
      "monatsanfang" => {:month, 1},
      "monatsbeginn" => {:month, 1},
      "monatsende" => {:month, -1},
      "quartalsanfang" => {:quarter, 1},
      "quartalsbeginn" => {:quarter, 1},
      "quartalsende" => {:quarter, -1},
      "jahresanfang" => {:year, 1},
      "jahresbeginn" => {:year, 1},
      "jahresende" => {:year, -1}
    },
    ja: %{
      "月初" => {:month, 1},
      "月末" => {:month, -1},
      "年初" => {:year, 1},
      "年末" => {:year, -1}
    }
  }

  @units %{"week" => :week, "month" => :month, "quarter" => :quarter, "year" => :year}

  # `nach`, and not the `ab` that counts from the first day.
  @after_words %{en: "after", de: "nach", fr: "après", es: "después"}

  @ranks %{
    "minute" => 1,
    "hour" => 1,
    "day" => 1,
    "week" => 2,
    "month" => 3,
    "quarter" => 4,
    "half" => 5,
    "year" => 6
  }

  @years 1000..2999

  @maximum_bridge 2

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    language = Locales.language(locale)

    context = %{
      language: language,
      locale: locale,
      edges: Map.fetch!(@edges, language),
      stretches: Map.fetch!(@stretches, language),
      one_word: Map.get(@one_word, language, %{})
    }

    if Enum.any?(tokens, &Lexicon.every?(String.downcase(&1.source), locale)) do
      tokens
      |> repeated(language, context)
      |> in_part(nil, context)
    else
      tokens
      |> joined(nil, context)
      |> after_period(locale)
      |> spoken_of(nil, locale)
    end
  end

  # `every Monday in early November` is in no one stretch of days. `the middle of
  # every month` is one of each, which the repeat reads.
  defp in_part([], _before, _context) do
    []
  end

  defp in_part([token | rest] = tokens, before, context) do
    case part(tokens, before, context) do
      {:ok, {:stretch, _part, _period} = stretch, count} ->
        {taken, rest} = Enum.split(tokens, count)
        source = Enum.map_join(taken, " ", & &1.source)
        dated = Token.covering(Token.new(:temporal, stretch, source), taken)

        [dated | in_part(rest, dated, context)]

      _no_stretch ->
        [token | in_part(rest, token, context)]
    end
  end

  # `every Monday until the end of the month`: what a repeat runs to is an edge
  # like any other, where the rest of the line says what is repeated and
  # `Reckon.Temporal.Recurrence.PeriodEnds` reads it.
  defp repeated(tokens, :ja, context) do
    index = Enum.find_index(tokens, &(&1.source in ["まで", "から"]))

    if is_nil(index) do
      tokens
    else
      {edge, rest} = Enum.split(tokens, index)

      joined(edge, nil, context) ++ rest
    end
  end

  defp repeated(tokens, _language, context) do
    bounds =
      for {[word | _more], kind} <- Lexicon.bounds(context.locale).words,
          kind in [:from, :until, :through],
          do: word

    index = Enum.find_index(tokens, &(apostrophe(&1.source) in bounds))

    if is_nil(index) do
      tokens
    else
      {repeat, edge} = Enum.split(tokens, index + 1)
      edge = to_the_end(List.last(repeat), edge)

      repeat ++ joined(edge, List.last(repeat), context)
    end
  end

  # `hasta finales de marzo` has all of March in it, where `a finales de marzo` is
  # late in it.
  defp to_the_end(%Token{source: until}, [%Token{source: "finales"} = late | rest])
       when until in ["hasta", "Hasta"] do
    [%{late | source: "final"} | rest]
  end

  defp to_the_end(_until, edge) do
    edge
  end

  defp apostrophe(source) do
    source
    |> String.downcase()
    |> String.replace("’", "'")
  end

  # `the weekend` is this one in a line that asks about it, and a word in `the
  # weekend was fun`.
  defp spoken_of([], _before, _locale) do
    []
  end

  defp spoken_of([%Token{value: {:weekend, 0, _days}} = token | rest], before, locale) do
    if articled?(token, locale) and (word?(List.first(rest)) or prose?(before, locale)) do
      [%{token | kind: :word, value: nil} | spoken_of(rest, token, locale)]
    else
      [token | spoken_of(rest, token, locale)]
    end
  end

  defp spoken_of([token | rest], _before, locale) do
    [token | spoken_of(rest, token, locale)]
  end

  defp articled?(token, locale) do
    [first | _more] =
      token.source
      |> String.downcase()
      |> String.split()

    first in Lexicon.counting(:article, locale) or first in ["das", "dem"]
  end

  defp prose?(before, locale) do
    word?(before) and
      not Enum.any?(
        [:until, :since],
        &(String.downcase(before.source) in Lexicon.counting(&1, locale))
      )
  end

  defp word?(token) do
    match?(%Token{kind: :word}, token)
  end

  # `10 days after June` is counted from its last day, where `10 days from June`
  # is counted from its first and `a month after June` is July.
  defp after_period(
         [%Token{kind: :unit, value: unit} = length, %Token{value: :after} = joiner | rest],
         locale
       )
       when is_map_key(@ranks, unit) do
    {between, named} = Enum.split_while(rest, &(&1.kind != :temporal))

    # `3 days after first of February` is after a day of it.
    if String.downcase(joiner.source) == Map.get(@after_words, Locales.language(locale)) and
         not Enum.any?(between, &position?(&1, locale)) do
      [length, joiner | between] ++ from_the_end(named, unit, length(between))
    else
      [length, joiner | after_period(rest, locale)]
    end
  end

  defp after_period([token | rest], locale) do
    [token | after_period(rest, locale)]
  end

  defp after_period([], _locale) do
    []
  end

  # `3 days after 23rd of January`
  defp position?(%Token{kind: :ordinal}, _locale) do
    true
  end

  defp position?(%Token{source: source}, locale) do
    match?({:ok, _position}, Lexicon.ordinal(String.downcase(source), locale))
  end

  defp from_the_end([%Token{value: value} = named | rest], unit, between)
       when between <= @maximum_bridge do
    if rank(value) > Map.fetch!(@ranks, unit) do
      [%{named | value: within(value, -1)} | rest]
    else
      [named | rest]
    end
  end

  defp from_the_end(tokens, _unit, _between) do
    tokens
  end

  defp rank({:weekend, _offset, _days}) do
    @ranks["week"]
  end

  defp rank({:deictic, {period, _offset}}) do
    Map.fetch!(@ranks, Atom.to_string(period))
  end

  defp rank({:weekend_of, _period, _position, _days}) do
    @ranks["week"]
  end

  defp rank({:week_of, _period, _position, _week}) do
    @ranks["week"]
  end

  defp rank({:week, _offset, _first_day}) do
    @ranks["week"]
  end

  defp rank(%{} = fields) do
    smaller = Map.drop(fields, [:calendar, :year, :quarter, :half, :month, :relative])
    unit = Enum.find([:month, :quarter, :half, :year], &is_map_key(fields, &1))

    if Enum.empty?(smaller) and not is_nil(unit) do
      @ranks[Atom.to_string(unit)]
    else
      0
    end
  end

  defp rank(_value) do
    0
  end

  defp joined([], _before, _context) do
    []
  end

  defp joined([token | rest] = tokens, before, context) do
    case part(tokens, before, context) do
      {:ok, value, count} ->
        {taken, rest} = Enum.split(tokens, count)
        source = Enum.map_join(taken, " ", & &1.source)
        dated = Token.covering(Token.new(:temporal, value, source), taken)

        [dated | joined(rest, dated, context)]

      :error ->
        [token | joined(rest, token, context)]
    end
  end

  # `2027年初め` is the year and a word that the first of the year begins.
  defp part(
         [%Token{kind: :number, value: year}, %Token{source: "年初"}, %Token{source: "め"} | _rest],
         _before,
         %{language: :ja}
       )
       when year in @years do
    {:ok, {:stretch, :early, in_year(year)}, 3}
  end

  defp part([%Token{kind: :number, value: year}, %Token{source: source} | _rest], _before, %{
         language: :ja
       })
       when year in @years and source in ["年初", "年末"] do
    {_year, position} = @one_word.ja[source]

    {:ok, {:period_day, in_year(year), position}, 2}
  end

  # The period comes first in Japanese, `来月の初め`.
  defp part([%Token{kind: :temporal} = period | rest], _before, %{language: :ja} = context) do
    {possessive, named} = Enum.split_while(rest, &(&1.value == :of_reversed))

    with {:ok, period} <- period(period, context),
         {:ok, part} <- part_named(List.first(named), context) do
      {:ok, within(period, part), length(possessive) + 2}
    end
  end

  defp part([%Token{kind: kind, source: source} = word | rest], before, context)
       when kind in [:word, :unit] do
    case Map.fetch(context.one_word, String.downcase(source)) do
      {:ok, {unit, position}} ->
        in_one_word(unit, position, before, rest, context)

      :error ->
        with :error <- after_unit(word, rest, context) do
          before_period(word, rest, context)
        end
    end
  end

  defp part(_tokens, _before, _context) do
    :error
  end

  # `6月の月末` has its month before it, and `月末の売上` is about the sales.
  defp in_one_word(_unit, _position, %Token{}, _rest, %{language: :ja}) do
    :error
  end

  defp in_one_word(_unit, _position, nil, [%Token{source: "の"}, %Token{kind: :word} | _rest], _) do
    :error
  end

  defp in_one_word(unit, position, _before, _rest, _context) do
    {:ok, {:period_day, {unit, 0}, position}, 1}
  end

  # `month end`, `year end`
  defp after_unit(%Token{kind: :unit, value: unit}, [%Token{source: "end"} | _], %{language: :en})
       when is_map_key(@units, unit) do
    {:ok, {:period_day, {Map.fetch!(@units, unit), 0}, -1}, 2}
  end

  defp after_unit(_word, _rest, _context) do
    :error
  end

  defp before_period(word, rest, context) do
    {bridge, named} = Enum.split_while(rest, &PeriodParts.bridge?(&1.source, context.locale))

    with {:ok, part} <- part_named(word, context),
         {:ok, period} <- bridged(part, length(bridge), List.first(named), context) do
      {:ok, within(period, part), length(bridge) + 2}
    end
  end

  defp part_named(%Token{source: source}, context) do
    word = String.downcase(source)

    with :error <- Map.fetch(context.edges, word) do
      Map.fetch(context.stretches, word)
    end
  end

  defp part_named(nil, _context) do
    :error
  end

  # `end 2027 units` has an end of nothing, and `year` is no year with nothing
  # before it.
  defp bridged(_part, bridge, _period, _context) when bridge > @maximum_bridge do
    :error
  end

  defp bridged(part, 0, %Token{kind: :number}, %{language: :en}) when is_integer(part) do
    :error
  end

  defp bridged(_part, 0, %Token{kind: :unit}, _context) do
    :error
  end

  defp bridged(_part, _bridge, %Token{} = period, context) do
    period(period, context)
  end

  defp bridged(_part, _bridge, nil, _context) do
    :error
  end

  defp period(%Token{kind: :number, value: year}, _context) when year in @years do
    {:ok, in_year(year)}
  end

  defp period(%Token{kind: :unit, value: unit}, context) when is_map_key(@units, unit) do
    {:ok, this(Map.fetch!(@units, unit), context)}
  end

  # `l'année` and `d'année` are one word each.
  defp period(%Token{kind: :word, source: <<letter, mark::utf8, name::binary>>}, context)
       when letter in [?l, ?d, ?L, ?D] and mark in [?', ?’] do
    with {:ok, unit} <- Lexicon.unit_word(name, context.locale),
         {:ok, unit} <- Map.fetch(@units, unit) do
      {:ok, this(unit, context)}
    end
  end

  defp period(%Token{kind: :temporal, value: {:deictic, {_period, _offset}} = period}, _context) do
    {:ok, period}
  end

  defp period(%Token{kind: :temporal, value: {kind, _, _} = period}, _context)
       when kind in [:week, :weekend] do
    {:ok, period}
  end

  defp period(%Token{kind: :temporal, value: {:week_of, _, _, _} = week}, _context) do
    {:ok, week}
  end

  defp period(%Token{kind: :temporal, value: %{} = fields}, _context) do
    smaller = Map.drop(fields, [:calendar, :year, :quarter, :half, :month, :relative])

    if Enum.empty?(smaller) do
      {:ok, fields}
    else
      :error
    end
  end

  defp period(_token, _context) do
    :error
  end

  defp this(:week, context) do
    {:week, 0, PeriodParts.first_day(context.locale)}
  end

  defp this(unit, _context) do
    {:deictic, {unit, 0}}
  end

  defp in_year(year) do
    %{calendar: Calendar.ISO, year: year}
  end

  defp within(period, stretch) when is_atom(stretch) do
    {:stretch, stretch, period}
  end

  defp within(%{month: _month} = fields, position) do
    Map.put(fields, :day, position)
  end

  defp within({:deictic, period}, position) do
    {:period_day, period, position}
  end

  defp within({:week, offset, first_day}, position) do
    {:period_day, {{:week, first_day}, offset}, position}
  end

  defp within(period, position) do
    {:period_day, period, position}
  end
end
