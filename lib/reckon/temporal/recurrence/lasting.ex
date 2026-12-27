defmodule Reckon.Temporal.Recurrence.Lasting do
  @moduledoc false

  # How long a recurrence goes on: `every Monday for 3 weeks`, `jeden Montag drei
  # Wochen lang`, `tous les lundis, 4 fois`, `毎週月曜日を3週間`.
  #
  # A length is taken only with a word that makes it one, and any other in the
  # line refuses it: `every Monday 3 weeks` could be told in more than one way,
  # and dates that leave the 3 weeks out are a wrong answer.

  alias Reckon.{Lexicon, Locales, Token}

  # What comes before a length, longest first.
  @ahead %{
    en: [~w(for the next), ~w(over the next), ~w(during the next), ~w(for), ~w(over)],
    de: [~w(in den nächsten), ~w(die nächsten), ~w(für), ~w(über)],
    fr: [~w(pendant), ~w(durant), ~w(pour), ~w(sur)],
    es: [~w(durante los próximos), ~w(durante las próximas), ~w(durante), ~w(por)],
    ja: []
  }

  # What comes after one.
  @behind %{en: [], de: ["lang"], fr: [], es: [], ja: ["間"]}

  @one %{
    en: ~w(a an one),
    de: ~w(ein eine einen eines),
    fr: ~w(un une),
    es: ~w(un una),
    ja: []
  }

  @times %{
    en: ~w(times x),
    de: ~w(mal x),
    fr: ~w(fois x),
    es: ~w(veces x),
    ja: ~w(回)
  }

  @units ["day", "week", "month", "quarter", "year"]

  # `3週間ごと` and `every 3 weeks` are how far apart the dates are.
  @apart ~w(ごと 毎 おき)

  @most_times 10_000
  @last_year 9999

  @type t :: [for: {pos_integer(), String.t()}, times: pos_integer()]

  @doc false
  # The line with its length blanked out, and the length.
  @spec split([Token.t()], Locales.tag()) :: {:ok, [Token.t()], t()} | {:error, term()}
  def split(tokens, locale) do
    context = %{
      locale: locale,
      language: Locales.language(locale),
      every?: every?(tokens, locale)
    }

    tokens
    |> counted_days(context)
    |> take([], [], context)
  end

  @doc false
  # Whether a word is the one of `3 times`.
  @spec counting?(String.t(), Locales.tag()) :: boolean()
  def counting?(word, locale) do
    String.downcase(word) in Map.fetch!(@times, Locales.language(locale))
  end

  defp every?(tokens, locale) do
    words = Enum.map(tokens, &spoken/1)
    pairs = Enum.zip_with(words, Enum.drop(words, 1), &"#{&1} #{&2}")

    Enum.any?(words ++ pairs, &Lexicon.every?(&1, locale))
  end

  # The scanner reads `Monday, 4` in `every Monday, 4 times` as a Monday the 4th.
  defp counted_days(
         [%Token{value: %{day: day, day_of_week: weekday}} = token, times | rest],
         context
       ) do
    if times?(times, context) and written_last?(token, day) do
      monday = %{token | value: %{calendar: token.value.calendar, day_of_week: weekday}}

      [monday, Token.new(:number, day, Integer.to_string(day)), times | rest]
    else
      [token | counted_days([times | rest], context)]
    end
  end

  # `June 1, 2027 4 times`, whose 4 is no hour.
  defp counted_days([%Token{value: %{hour: hour}} = token, times | rest], context) do
    if times?(times, context) and token.source =~ ~r/\d\s+#{hour}$/u do
      date = %{token | value: Map.drop(token.value, [:hour, :minute, :second])}

      [date, Token.new(:number, hour, Integer.to_string(hour)), times | rest]
    else
      [token | counted_days([times | rest], context)]
    end
  end

  defp counted_days([token | rest], context) do
    [token | counted_days(rest, context)]
  end

  defp counted_days([], _context) do
    []
  end

  defp written_last?(token, day) do
    not is_map_key(token.value, :month) and String.ends_with?(token.source, "#{day}")
  end

  defp take([], seen, found, _context) do
    if length(found) > 1 do
      {:error, :no_dates}
    else
      {:ok, Enum.reverse(seen), found}
    end
  end

  defp take([token | rest] = tokens, seen, found, context) do
    case length_at(tokens, seen, context) do
      {:ok, length, taken} ->
        {spent, rest} = Enum.split(tokens, taken)
        take(rest, Enum.map(spent, &blank/1) ++ seen, [length | found], context)

      {:error, reason} ->
        {:error, reason}

      :error ->
        take(rest, [token | seen], found, context)
    end
  end

  defp blank(token) do
    %{token | kind: :word, value: "", source: "", alternatives: []}
  end

  defp length_at(tokens, seen, context) do
    marker = marker(tokens, context)

    with {:ok, length, taken} <- amount(Enum.drop(tokens, marker), context) do
      taken = marker + taken
      rest = Enum.drop(tokens, taken)
      ending = ending(rest, context)

      cond do
        apart?(rest) or spacing?(length, seen, context) -> :error
        marker > 0 or ending > 0 or marked?(tokens, context) -> said(length, taken + ending)
        day_of_month?(length, context) -> :error
        true -> unmarked(length, taken, seen, context, tokens)
      end
    end
  end

  defp spacing?({:times, _count}, _seen, _context) do
    false
  end

  defp spacing?({:for, _length}, seen, context) do
    spaced?(seen, context)
  end

  # `毎月1日と15日`
  defp day_of_month?(length, context) do
    context.language == :ja and match?({:for, {_day, "day"}}, length)
  end

  defp said({:for, {count, _unit}}, _taken) when count > @last_year do
    {:error, :too_many_days}
  end

  defp said({:times, count}, _taken) when count > @most_times do
    {:error, :too_many_days}
  end

  defp said(length, taken) do
    {:ok, length, taken}
  end

  # `every Monday 4 times` counts them. `3 times every Monday` is how often on one.
  defp unmarked({:times, _count} = length, taken, [_ | _], _context, _tokens) do
    said(length, taken)
  end

  # `June 15th + 1 day` is a sum, and no repeat.
  defp unmarked(_length, _taken, _seen, context, tokens) do
    if context.every? do
      {:error, {:unexpected, hd(tokens).source}}
    else
      :error
    end
  end

  # The number of tokens in the words before a length.
  defp marker(tokens, context) do
    @ahead
    |> Map.fetch!(context.language)
    |> Enum.find([], &starts?(tokens, &1))
    |> length()
  end

  defp starts?(tokens, words) do
    said =
      tokens
      |> Enum.take(length(words))
      |> Enum.map(&spoken/1)

    said == words
  end

  defp ending([%Token{} = word | _rest], context) do
    if spoken(word) in Map.fetch!(@behind, context.language) do
      1
    else
      0
    end
  end

  defp ending([], _context) do
    0
  end

  # `3週間`, whose unit has the word in it.
  defp marked?([_number, %Token{source: source} | _rest], %{language: :ja}) do
    String.ends_with?(source, "間")
  end

  defp marked?(_tokens, _context) do
    false
  end

  defp apart?([%Token{source: source} | _rest]) do
    source in @apart
  end

  defp apart?([]) do
    false
  end

  # Whether `every` is straight before, `every 3 weeks`, `toutes les 3 semaines`.
  defp spaced?([%Token{} = last | rest], context) do
    source = spoken(last)

    Lexicon.every?(source, context.locale) or
      (match?([_ | _], rest) and
         Lexicon.every?("#{spoken(hd(rest))} #{source}", context.locale))
  end

  defp spaced?([], _context) do
    false
  end

  # `4-mal`
  defp amount([number, %Token{value: :minus}, times | _rest], %{language: :de} = context) do
    if times?(times, context) do
      counted(count(number, context), :times, 3)
    else
      :error
    end
  end

  defp amount([number, %Token{} = unit | _rest], context) do
    cond do
      times?(unit, context) -> counted(count(number, context), :times, 2)
      unit.kind == :unit and unit.value in @units -> lasting(number, unit, context)
      true -> times_in_word(number, context)
    end
  end

  defp amount([number], context) do
    times_in_word(number, context)
  end

  defp amount([], _context) do
    :error
  end

  defp lasting(number, unit, context) do
    if spoken(number) in Map.fetch!(@one, context.language) do
      {:ok, {:for, {1, unit.value}}, 2}
    else
      with {:ok, {:times, count}, taken} <- counted(count(number, context), :times, 2) do
        {:ok, {:for, {count, unit.value}}, taken}
      end
    end
  end

  # `viermal`
  defp times_in_word(%Token{kind: :word} = word, %{language: :de} = context) do
    said = spoken(word)

    if String.ends_with?(said, "mal") do
      counted(Lexicon.interval(String.trim_trailing(said, "mal"), context.locale), :times, 1)
    else
      :error
    end
  end

  defp times_in_word(_token, _context) do
    :error
  end

  defp counted({:ok, count}, kind, taken) do
    {:ok, {kind, count}, taken}
  end

  defp counted(:error, _kind, _taken) do
    :error
  end

  defp count(%Token{kind: :number, value: value}, _context) do
    if is_integer(value) and value > 0 do
      {:ok, value}
    else
      :error
    end
  end

  defp count(%Token{} = word, context) do
    Lexicon.interval(spoken(word), context.locale)
  end

  defp times?(%Token{} = word, context) do
    spoken(word) in Map.fetch!(@times, context.language)
  end

  defp spoken(%Token{source: source}) do
    String.downcase(source)
  end

  # The last day of a length that begins on a day.
  @doc false
  @spec last_day(Date.t(), t()) :: Date.t() | nil
  def last_day(from, length) do
    case Keyword.get(length, :for) do
      {count, "quarter"} -> before(from, month: 3 * count)
      {count, "day"} -> before(from, day: count)
      {count, "week"} -> before(from, week: count)
      {count, "month"} -> before(from, month: count)
      {count, "year"} -> before(from, year: count)
      nil -> nil
    end
  end

  defp before(from, length) do
    from
    |> Date.shift(length)
    |> Date.add(-1)
  end
end
