defmodule Reckon.Tokenizer.SaidWith do
  @moduledoc false

  # What is said with an amount in the way people write one down: so many of a
  # measure, `6 bottles of 750 ml` and `5 weeks of 38 hours`; a price a head; a
  # discount after a comma, `€120, 25% off`; and a day's work with its break,
  # `9am to 5pm with a 30 min break`.
  #
  # `2 weeks from June 1 to June 15` says a length twice, and is refused, as is
  # `€45 per person for 3 people for 2 nights`, which does not say whether the
  # price is for each night.

  alias Reckon.{Locales, Token}

  # What stands between how many there are and how much each is.
  @each_of %{
    en: ["of"],
    de: ["à", "a", "von", "zu", "mit"],
    fr: ["de", "à"],
    es: ["de"],
    ja: []
  }

  @for %{en: "for", de: "für", fr: "pour", es: "para", ja: nil}

  @heads ~w(head kopf nase tête cabeza)

  @off %{
    en: ~w(off discount),
    de: ~w(rabatt nachlass skonto),
    fr: ~w(remise réduction rabais),
    es: ~w(descuento rebaja),
    ja: ~w(引き オフ 割引 off)
  }

  @breaks %{
    en: ~w(break lunch),
    de: ~w(pause mittagspause),
    fr: ~w(pause),
    es: ~w(pausa descanso),
    ja: ~w(休憩)
  }

  @with ~w(with including mit inklusive avec con)

  # A period worked in, and what is worked in each.
  @inside %{
    "day" => ["hour", "minute"],
    "night" => ["hour"],
    "week" => ["day", "hour", "minute"],
    "month" => ["day", "hour", "minute"]
  }

  @commas [",", "、", "，"]
  @linking ~w(de)
  @less ["-", "minus", "less", "weniger", "abzüglich", "moins", "menos"]
  @several 1..999

  # `20 out of 30 km` counts nothing.
  @no_thing ~w(out more less each all)

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    language = Locales.language(locale)

    context = %{
      each_of: Map.fetch!(@each_of, language),
      for: Map.fetch!(@for, language),
      off: Map.fetch!(@off, language),
      breaks: Map.fetch!(@breaks, language)
    }

    tokens
    |> priced_periods()
    |> said_twice()
    |> for_twice(context.for)
    |> joined(context)
  end

  # English `night` is a word until a line says otherwise, which `€80 a night for
  # 5 nights` does.
  defp priced_periods(
         [
           %Token{kind: :money} = price,
           %Token{value: role} = per,
           %Token{kind: :word} = period,
           %Token{} = for,
           %Token{kind: :number} = count,
           %Token{kind: :word} = periods | rest
         ] = tokens
       )
       when role in [:divide, :per] do
    case {Token.as(period, :unit), Token.as(periods, :unit)} do
      {{:ok, unit}, {:ok, unit}} ->
        [price, per, unit(period, unit), for, count, unit(periods, unit) | rest]

      _no_period ->
        tokens
    end
  end

  defp priced_periods([token | rest]) do
    [token | priced_periods(rest)]
  end

  defp priced_periods([]) do
    []
  end

  defp unit(token, unit) do
    %{token | kind: :unit, value: unit, alternatives: []}
  end

  # Up to the dates only, since `June 1 to June 15 + 2 weeks` is a sum.
  defp said_twice([
         %Token{kind: :number} = number,
         %Token{kind: :unit} = unit,
         %Token{} = from,
         %Token{kind: :temporal, value: %{day: _}} = first,
         %Token{value: :to} = to,
         %Token{kind: :temporal, value: %{day: _}} = last | rest
       ]) do
    [number, %{unit | kind: :malformed}, from, first, to, last | rest]
  end

  defp said_twice([token | rest]) do
    [token | said_twice(rest)]
  end

  defp said_twice([]) do
    []
  end

  # The second count that a price is for.
  defp for_twice(tokens, for) do
    {before, after_price} = Enum.split_while(tokens, &(&1.kind != :money))

    case Enum.split_while(after_price, &(lower(&1) != for)) do
      {price, [first, %Token{kind: :number} = count | rest]} ->
        before ++ price ++ [first, count | second(rest, for)]

      _no_count ->
        tokens
    end
  end

  defp second([%Token{} = word, %Token{kind: :number} = count | rest], for) do
    if lower(word) == for do
      [%{word | kind: :malformed}, count | rest]
    else
      [word | second([count | rest], for)]
    end
  end

  defp second([token | rest], for) do
    [token | second(rest, for)]
  end

  defp second([], _for) do
    []
  end

  # `80 € por noche para 5 noches`
  defp joined(
         [
           %Token{kind: :money} = price,
           %Token{value: role} = per,
           %Token{kind: :unit, value: period} = unit,
           %Token{} = for,
           %Token{kind: :number} = count,
           %Token{kind: :unit, value: period} = periods | rest
         ],
         context
       )
       when role in [:divide, :per] do
    [price, per, unit, paid(for, context), count, periods | joined(rest, context)]
  end

  # `€1,200/month rent for 6 months`
  defp joined(
         [
           %Token{kind: :money} = price,
           %Token{value: role} = per,
           %Token{kind: :unit, value: period} = unit,
           %Token{kind: :word} = what,
           %Token{} = for,
           %Token{kind: :number} = count,
           %Token{kind: :unit, value: period} = periods | rest
         ],
         context
       )
       when role in [:divide, :per] do
    [price, per, unit, what, paid(for, context), count, periods | joined(rest, context)]
  end

  # `6 bottles of 750 ml`
  defp joined(
         [
           %Token{kind: :number, value: count} = number,
           %Token{} = thing,
           %Token{} = of,
           %Token{kind: :number} = measure,
           %Token{kind: :unit} = unit | rest
         ] = tokens,
         context
       )
       when is_integer(count) and count in @several do
    if several?(thing, unit) and lower(of) in context.each_of and closed?(rest) do
      [number, word(thing), times(of), measure, unit | joined(rest, context)]
    else
      [number | joined(tl(tokens), context)]
    end
  end

  # `€35 a head`
  defp joined(
         [%Token{kind: :money} = price, %Token{value: :per} = per, %Token{} = head | rest],
         context
       ) do
    if lower(head) in @heads do
      [price, Token.covering(%{per | source: "#{per.source} #{head.source}"}, [per, head])] ++
        joined(rest, context)
    else
      [price | joined([per, head | rest], context)]
    end
  end

  # `€120, 25% off`
  defp joined(
         [%Token{kind: :money} = price, %Token{source: source} = comma | rest],
         context
       )
       when source in @commas do
    if discount?(rest, context.off) do
      [price | joined(rest, context)]
    else
      [price, comma | joined(rest, context)]
    end
  end

  # `9am to 5pm with a 30 min break`
  defp joined(
         [
           %Token{kind: :temporal} = from,
           %Token{value: :to} = to,
           %Token{kind: :temporal, value: %{hour: _}} = until | rest
         ],
         context
       ) do
    [from, to, until | rested(rest, context)]
  end

  defp joined([token | rest], context) do
    [token | joined(rest, context)]
  end

  defp joined([], _context) do
    []
  end

  defp paid(for, context) do
    if lower(for) == context.for do
      times(for)
    else
      for
    end
  end

  defp several?(%Token{kind: :word, source: source}, _unit) do
    source =~ ~r/^\p{L}{2}/u and String.downcase(source) not in @no_thing
  end

  defp several?(%Token{kind: :unit, value: period}, %Token{value: worked}) do
    worked in Map.get(@inside, period, [])
  end

  defp several?(_thing, _unit) do
    false
  end

  # `5 weeks of 38 hours left` is about something else.
  defp closed?([]) do
    true
  end

  defp closed?([%Token{kind: kind} | _rest]) do
    kind in [:operator, :keyword]
  end

  defp discount?([%Token{} = less, %Token{kind: :percentage}], _off) do
    lower(less) in @less
  end

  defp discount?([%Token{kind: :percentage} | said], off) do
    match?([_ | _], said) and
      Enum.all?(said, &(lower(&1) in off or lower(&1) in @linking))
  end

  defp discount?(_tokens, _off) do
    false
  end

  defp rested([%Token{} = joiner | rest] = tokens, %{breaks: breaks}) do
    words = Enum.map(rest, &lower/1)
    rest = without_article(rest)

    if (lower(joiner) in @with or joiner.source in @commas) and
         Enum.any?(words, &(&1 in breaks)) and one_length?(rest) do
      [%{joiner | kind: :operator, value: :minus, alternatives: []} | Enum.map(rest, &linked/1)]
    else
      tokens
    end
  end

  defp rested([], _context) do
    []
  end

  defp without_article([%Token{value: :per} = article | rest]) do
    [word(article) | rest]
  end

  defp without_article(tokens) do
    tokens
  end

  # One length of time, and otherwise words.
  defp one_length?(tokens) do
    {values, words} = Enum.split_with(tokens, &(&1.kind in [:number, :unit]))

    match?([%Token{kind: :number}, %Token{kind: :unit}], values) and
      Enum.all?(words, &(&1.kind == :word or lower(&1) in @linking))
  end

  defp linked(%Token{kind: :keyword} = token) do
    word(token)
  end

  defp linked(token) do
    token
  end

  defp times(token) do
    %{token | kind: :operator, value: :times, alternatives: []}
  end

  defp word(token) do
    %{token | kind: :word, value: token.source, alternatives: []}
  end

  defp lower(%Token{source: source}) do
    String.downcase(source)
  end
end
