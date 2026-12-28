defmodule Reckon.Tokenizer.HolidayNames do
  @moduledoc false

  # `Christmas`, `Ostern 2027` and `クリスマス` as the day they are, before anything
  # reads the `Day` of `Mother's Day` as a unit or the `Friday` of `Good Friday` as
  # a weekday.
  #
  # The token is a date with the holiday in its fields, whose month and day are the
  # nearest one's. `Reckon.Temporal` works out the day again in the year that is
  # asked for.
  #
  # A holiday before another word is what that word is of, as in `Christmas dinner`,
  # and stays a word.

  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Temporal.Holidays
  alias Reckon.Temporal.Recurrence.{DayParts, Lasting}

  @years 1000..9999

  # The longest name that is looked for, in characters.
  @longest 40

  # Punctuation, and what Japanese writes after a noun, `クリスマスまであと何日`.
  @no_noun ~r/^(?:\p{P}+|\p{Hiragana}.*|[前後何毎今来昨].*)$/u

  # The mark before a name or after it is no part of it: `Christmas - today`.
  @whole ~r/^[\p{L}\p{N}](?:.*[\p{L}\p{N}])?$/u

  @with_year ~r/^(.*\D) ([1-9]\d{3})$/u

  # `Easter in 2027`
  @in_year %{en: ["in"], de: ["im", "in", "Jahr"], fr: ["en"], es: ["en", "de"], ja: []}

  # The words that may come after a day that is meant as one.
  @follows %{
    en:
      ~w(and or last next this of in is was falls on at will it for each every a holiday between from
      morning afternoon evening night),
    de:
      ~w(oder letztes letzten letzter nächstes nächsten nächster dieses diesen dieser im ist war und
      um von zwischen fällt auf herum vom für jedes jeden ein
      früh morgens abends morgen vormittag mittag nachmittag abend nacht),
    fr:
      ~w(ou dernier dernière prochain prochaine cet cette est en de et à tombe était pendant chaque tous un sur
        matin après-midi soir nuit au dans
        jusqu'en jusqu’en jusqu'au jusqu’au jusqu'à jusqu’à durant pour dès depuis entre),
    es:
      ~w(o pasado pasada próximo próxima este esta es en de del y a las cae fue que durante cada todos un hasta
        por entre desde al),
    ja: []
  }

  # What a day is moved by in Japanese: `母の日の翌朝`, `クリスマスの前の晩`.
  @beside_a_day ~w(前 後 次 翌 翌日 前日 翌朝 翌晩 前夜)

  @doc false
  @spec join([Token.t()], Locales.tag(), keyword()) :: [Token.t()]
  def join(tokens, locale, options) do
    if Enum.any?(tokens, &named_kind?/1) do
      context = %{
        locale: locale,
        every?: Enum.any?(tokens, &Lexicon.every?(String.downcase(&1.source), locale)),
        variables: Enum.map(Keyword.get(options, :variables, []), &spaced/1),
        follows: Map.fetch!(@follows, Locales.language(locale)) ++ excepting(locale),
        in_year: Map.fetch!(@in_year, Locales.language(locale)),
        today: Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)
      }

      joined(tokens, context)
    else
      tokens
    end
  end

  # `every Christmas except 2028`
  defp excepting(locale) do
    for {[word | _more], _kind} <- Lexicon.exceptions(locale), word != "を" do
      word
    end
  end

  # Every name has a word in it, though it may be read as something else by now.
  defp named_kind?(%Token{kind: kind}) do
    kind in [:word, :temporal, :unit]
  end

  # `Christmas budget = €500`: the name of a sheet is not taken apart.
  defp declared?(name, context) do
    Enum.any?(context.variables, &String.contains?(&1, spaced(name)))
  end

  defp spaced(name) do
    " " <> Holidays.folded(name) <> " "
  end

  defp joined([], _context) do
    []
  end

  defp joined([token | rest] = tokens, context) do
    case named(tokens, context) do
      {covered, holiday, year, rest} ->
        if day_meant?(rest, context) do
          day(covered, holiday, year, rest, context)
        else
          Enum.map(covered, &word/1) ++ joined(rest, context)
        end

      nil ->
        [token | joined(rest, context)]
    end
  end

  defp day(covered, holiday, nil, rest, context) do
    {taken, year, rest} = year(rest, context)

    [dated(covered ++ taken, holiday, year, context) | joined(rest, context)]
  end

  defp day(covered, holiday, year, rest, context) do
    [dated(covered, holiday, year, context) | joined(rest, context)]
  end

  # The `Friday` of `Black Friday deal` and the `Day` of `Labor Day sale` are no day
  # and no length of time.
  defp word(token) do
    %{token | kind: :word, value: token.source, alternatives: []}
  end

  # The longest name that begins with the first token.
  defp named(tokens, context) do
    tokens
    |> Token.runs(@longest)
    |> Enum.filter(fn {text, _count} -> Regex.match?(@whole, text) end)
    |> Enum.find_value(fn {text, count} ->
      {name, year} = apart(text)

      case called(name, context) do
        {:ok, holiday} ->
          {covered, rest} = Enum.split(tokens, count)

          {covered, holiday, year, rest}

        :error ->
          nil
      end
    end)
  end

  defp called(name, context) do
    with {:ok, holiday} <- Holidays.called(name, context.locale) do
      if declared?(name, context) do
        :error
      else
        {:ok, holiday}
      end
    end
  end

  # The scanner has the `Friday 2027` of `Good Friday 2027` as one token.
  defp apart(text) do
    case Regex.run(@with_year, text, capture: :all_but_first) do
      [name, year] -> {name, String.to_integer(year)}
      nil -> {text, nil}
    end
  end

  # `Easter 2027`, and `every Easter 3 times`.
  defp day_meant?([%Token{kind: :number, value: year} | rest], context) when year in @years do
    day_meant?(rest, context)
  end

  defp day_meant?([%Token{kind: :number}, %Token{} = next | _rest], context) do
    context.every? and Lasting.counting?(next.source, context.locale)
  end

  defp day_meant?([%Token{kind: :number} | _rest], _context) do
    false
  end

  # `母の日の花`, where `母の日の3日前` and `母の日の朝` are days.
  defp day_meant?(
         [%Token{source: "の"}, %Token{kind: :word, source: source} = word | _rest],
         context
       ) do
    source in @beside_a_day or
      not is_nil(DayParts.named_by(word, context.locale))
  end

  # The `um` of `Heiligabend um 18 Uhr` is a unit as well.
  defp day_meant?([%Token{kind: kind, source: source} | _rest], context)
       when kind in [:word, :unit] do
    String.downcase(source) in context.follows or
      (kind == :word and Regex.match?(@no_noun, source))
  end

  defp day_meant?([%Token{kind: kind} | _rest], _context) do
    kind not in [:money, :percentage]
  end

  defp day_meant?([], _context) do
    true
  end

  defp year([%Token{kind: :number, value: year} = number | rest], _context) when year in @years do
    {[number], year, rest}
  end

  defp year(tokens, context) do
    {between, rest} = Enum.split_while(tokens, &(&1.source in context.in_year))

    case rest do
      [%Token{kind: :number, value: year} = number | rest]
      when year in @years and between != [] ->
        {between ++ [number], year, rest}

      _no_year ->
        {[], nil, tokens}
    end
  end

  defp dated(covered, holiday, year, context) do
    # In one word, or the `Friday` of `last Good Friday` is one of a month.
    source =
      covered
      |> Enum.map_join(" ", & &1.source)
      |> String.replace(" ", "_")

    :temporal
    |> Token.new(fields(holiday, year, context.today), source)
    |> Token.covering(covered)
  end

  defp fields(holiday, nil, today) do
    holiday
    |> on(:nearest, today)
    |> Map.put(:holiday, holiday)
  end

  defp fields(holiday, year, today) do
    holiday
    |> on(year, today)
    |> Map.merge(%{holiday: holiday, year: year})
  end

  # One that is in no year near this one keeps the day it cannot be, and is refused
  # where it is resolved.
  defp on(holiday, year, today) do
    date =
      case Holidays.day(holiday, year, today) do
        {:ok, date} -> date
        {:error, _reason} -> today
      end

    %{calendar: Calendar.ISO, month: date.month, day: date.day}
  end
end
