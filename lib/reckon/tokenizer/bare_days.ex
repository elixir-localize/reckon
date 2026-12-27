defmodule Reckon.Tokenizer.BareDays do
  @moduledoc false

  # A day of the month with no month, `rent due on the 1st`, `am 15.`, `le 15`,
  # `el día 15`. It is the next day with that number, today among them.
  #
  # The number has to be the last of what is said, or be moved or measured from:
  # `the 2nd attempt` and `le 15 euros` count something. `every month on the 15th`
  # is a repeat, which reads its days itself.

  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.Habits

  # What a day follows. One of `:after` follows anything, and one of `:opens` has
  # to begin the line or come after one of `:leads`: `Henry the 8th` is no day.
  @articles %{
    en: %{
      after: [],
      opens: ["the"],
      leads: ~w(on by until till from to since before after between due is and -)
    },
    de: %{
      after: ~w(am zum vom),
      opens: ~w(der den dem),
      leads: ~w(bis ab seit vor nach auf ist war)
    },
    fr: %{after: ~w(le au du jusqu'au jusqu’au), opens: [], leads: []},
    es: %{after: ~w(el al del día), opens: [], leads: []}
  }

  @going_on [:plus, :minus, :to, :rparen]
  # What joins two of them, `du 15 au 20`, `vom 15. bis 20.`
  @joins %{en: ~w(and), de: ~w(bis und), fr: ~w(au et), es: ~w(al y)}

  @at %{en: [["at"]], de: [["um"]], fr: [["à"]], es: [["a", "las"], ["a", "la"]]}
  # `is the 15th a workday`
  @asked %{en: ["a"], de: ["ein"], fr: ["un", "est-il"], es: ["un"]}
  @workdays %{
    en: ~w(workday weekday working business),
    de: ~w(arbeitstag werktag),
    fr: ~w(ouvrable ouvré),
    es: ~w(laborable hábil)
  }

  @before [:word, :keyword, :operator, :unit]
  @days 1..31

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    if repeats?(tokens, locale) do
      tokens
    else
      days(tokens, nil, Locales.language(locale))
    end
  end

  @doc false
  # Whether a line says of itself that it repeats.
  @spec repeats?([Token.t()], Locales.tag()) :: boolean()
  def repeats?(tokens, locale) do
    Enum.any?(tokens, &every?(&1, locale)) or Habits.adverb_on_a_day?(tokens, locale)
  end

  @doc false
  # The number of a day that begins the tokens and is not of anything more.
  @spec numbered([Token.t()], atom()) :: {:ok, 1..31, [Token.t()], [Token.t()]} | :error
  def numbered(tokens, language) do
    with {:ok, day, taken, rest} <- day(tokens, language),
         :ok <- ends(rest, language) do
      {:ok, day, taken, rest}
    end
  end

  defp every?(%Token{source: source}, locale) do
    source
    |> String.downcase()
    |> Lexicon.every?(locale)
  end

  defp days([], _before, _language) do
    []
  end

  # `15日に`, `15日まで`
  defp days(
         [
           %Token{kind: :number, value: day} = number,
           %Token{source: "日"} = unit,
           %Token{source: particle} = last
         ],
         nil,
         :ja
       )
       when day in @days and particle in ["に", "まで"] do
    [on_day(day, [number, unit]), %{last | kind: :word, alternatives: []}]
  end

  # `1日20ユーロ 15日まで`
  defp days(
         [%Token{value: 1} = one, %Token{source: "日"} = unit, paid | [_, _, _ | _] = rest],
         nil,
         :ja
       )
       when paid.kind in [:number, :currency] do
    {more, last} = Enum.split(rest, -3)

    [one, unit, paid | more] ++ days(last, nil, :ja)
  end

  # `15日は何曜日`, `15日の午前9時`, `15日の3日後`, `15日まで何日`
  defp days(
         [
           %Token{kind: :number, value: day} = number,
           %Token{source: "日"} = unit,
           %Token{} = particle | rest
         ],
         nil,
         :ja
       )
       when day in @days do
    if japanese_day?(particle.source, rest) do
      [on_day(day, [number, unit]), particle | rest]
    else
      [number, unit, particle | rest]
    end
  end

  # `bis 20.` of `vom 15. bis 20.`
  defp days([%Token{} = join | rest], %Token{kind: :temporal} = first, language)
       when language != :ja do
    joins = Map.fetch!(@joins, language)

    case String.downcase(join.source) in joins and day(rest, language) do
      {:ok, day, taken, rest} ->
        last = on_day(day, taken)

        [joined(join), last | days(rest, last, language)]

      _another ->
        article([join | rest], first, language)
    end
  end

  defp days([%Token{} | _rest] = tokens, before, language) when language != :ja do
    article(tokens, before, language)
  end

  defp days(tokens, _before, _language) do
    tokens
  end

  # `1日は何分` is a day in minutes.
  defp japanese_day?("は", [%Token{source: "何"}, %Token{source: "曜日"} | _rest]) do
    true
  end

  defp japanese_day?("は", [%Token{source: asked} | _rest]) do
    asked in ["営業日", "平日", "何曜日"]
  end

  defp japanese_day?("まで", [%Token{source: "何"} | _rest]) do
    true
  end

  # `15日まで1日20ユーロ`
  defp japanese_day?("まで", rest) do
    match?([%Token{value: 1}, %Token{source: "日"}, _amount, _currency | _more], rest)
  end

  defp japanese_day?("の", [%Token{kind: :temporal, value: %{hour: _hour}} | _rest]) do
    true
  end

  defp japanese_day?("の", [%Token{kind: :number}, %Token{kind: :unit}, %Token{value: side} | _]) do
    side in [:after, :before]
  end

  defp japanese_day?(_particle, _rest) do
    false
  end

  defp article([article | rest], before, language) do
    case day_after(article, before, rest, language) do
      {:ok, day, taken, rest} ->
        day = on_day(day, taken)

        [%{article | kind: :word, alternatives: []}, day | days(rest, day, language)]

      :error ->
        [article | days(rest, article, language)]
    end
  end

  # `au` and `al` are `to` here.
  defp joined(%Token{source: source} = join) when source in ["au", "al"] do
    %{join | kind: :keyword, value: :to, alternatives: []}
  end

  defp joined(join) do
    join
  end

  defp day_after(article, before, rest, language) do
    with :ok <- opens(article, before, Map.fetch!(@articles, language)) do
      numbered(rest, language)
    end
  end

  defp opens(%Token{source: source, kind: kind}, before, articles) when kind in @before do
    article = String.downcase(source)

    if article in articles.after or (article in articles.opens and led?(before, articles.leads)) do
      :ok
    else
      :error
    end
  end

  defp opens(_article, _before, _articles) do
    :error
  end

  defp led?(nil, _leads) do
    true
  end

  defp led?(%Token{source: source}, leads) do
    String.downcase(source) in leads
  end

  defp day([%Token{kind: :ordinal, value: day} = ordinal | rest], language)
       when day in @days and language in [:en, :fr] do
    {:ok, day, [ordinal], rest}
  end

  # `am 15.`, whose point says that it is no number.
  defp day([%Token{kind: :number, value: day} = number, %Token{source: "."} = point | rest], :de)
       when day in @days do
    if Token.flush?(number, point) do
      {:ok, day, [number, point], rest}
    else
      :error
    end
  end

  defp day([%Token{kind: :number, value: day, length: length} = number | rest], language)
       when day in @days and length <= 2 and language in [:fr, :es] do
    {:ok, day, [number], rest}
  end

  # `hasta el día 15`
  defp day([%Token{kind: kind, value: "day"} = word | rest], :es) when kind in [:word, :unit] do
    with {:ok, day, taken, rest} <- day(rest, :es) do
      {:ok, day, [word | taken], rest}
    end
  end

  defp day(_tokens, _language) do
    :error
  end

  defp ends([], _language) do
    :ok
  end

  defp ends([%Token{value: role} | _rest], _language) when role in @going_on do
    :ok
  end

  defp ends([%Token{source: mark} | _rest], _language)
       when mark in [",", ".", ";", "!", "?", ")"] do
    :ok
  end

  defp ends(tokens, language) do
    if joins?(tokens, language) or workday_asked?(tokens, language) or
         Enum.any?(Map.fetch!(@at, language), &time_at?(tokens, &1)) do
      :ok
    else
      :error
    end
  end

  defp workday_asked?([%Token{source: asked} | rest], language) do
    asked in Map.fetch!(@asked, language) and
      rest
      |> Enum.take(3)
      |> Enum.any?(&(String.downcase(&1.source) in Map.fetch!(@workdays, language)))
  end

  defp joins?([%Token{source: join}, article | rest], language) do
    join in Map.fetch!(@joins, language) and
      (match?({:ok, _day, _taken, _rest}, day([article | rest], language)) or
         match?({:ok, _day, _taken, _rest}, day(rest, language)))
  end

  defp joins?(_tokens, _language) do
    false
  end

  # `the 15th at 3pm`
  defp time_at?(tokens, words) do
    {at, rest} = Enum.split(tokens, length(words))

    Enum.map(at, &String.downcase(&1.source)) == words and
      match?([%Token{kind: :temporal, value: %{hour: _hour}} | _rest], rest)
  end

  defp on_day(day, taken) do
    source = Enum.map_join(taken, "", & &1.source)

    :temporal
    |> Token.new(%{day: day, calendar: Calendar.ISO}, source)
    |> Token.covering(taken)
  end
end
