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
    en: ~w(time times x),
    de: ~w(mal x),
    fr: ~w(fois x),
    es: ~w(vez veces x),
    ja: ~w(回)
  }

  # How often in one word. `once every Monday` is every Monday.
  @in_a_word %{
    en: %{"once" => 1, "twice" => 2, "thrice" => 3},
    de: %{"einmal" => 1}
  }

  @units ["day", "week", "month", "quarter", "year"]

  @minutes %{"minute" => 1, "hour" => 60}
  @minutes_a_day 24 * 60

  # `3週間ごと` and `every 3 weeks` are how far apart the dates are.
  @apart ~w(ごと 毎 おき)

  @most_times 10_000
  @last_year 9999

  @type t :: [for: {pos_integer(), String.t()}, times: pos_integer()]

  @doc false
  # The line with its length blanked out, and the length.
  @spec split([Token.t()], Locales.tag()) :: {:ok, [Token.t()], t()} | {:error, term()}
  def split(tokens, locale) do
    tokens
    |> counts_apart(locale)
    |> take([], [], context(tokens, locale))
  end

  @doc false
  # The count of `June 7 3 times` apart from the day that the scanner joined it to.
  @spec counts_apart([Token.t()], Locales.tag()) :: [Token.t()]
  def counts_apart(tokens, locale) do
    counted_days(tokens, context(tokens, locale))
  end

  @doc false
  # `every Monday at 9am for 8 hours`, which is from 9 to 5.
  @spec hours([Token.t()], keyword(), Locales.tag()) ::
          {:ok, [Token.t()], keyword()} | {:error, term()}
  def hours(tokens, stated, locale) do
    if Keyword.has_key?(stated, :at) do
      tokens
      |> hours_at([], context(tokens, locale))
      |> lasting_from(tokens, stated)
    else
      {:ok, tokens, stated}
    end
  end

  defp lasting_from({:ok, _tokens, minutes}, _all, _stated) when minutes >= @minutes_a_day do
    {:error, :not_a_span}
  end

  defp lasting_from({:ok, tokens, minutes}, _all, stated) do
    {times, stated} = Keyword.pop!(stated, :at)

    {:ok, tokens, [{:during, Enum.map(times, &{&1, after_minutes(&1, minutes)})} | stated]}
  end

  defp lasting_from(:error, tokens, stated) do
    {:ok, tokens, stated}
  end

  # Midnight is where a day ends, and an hour past it is on the next.
  defp after_minutes({hour, minute, second}, minutes) do
    case hour * 60 + minute + minutes do
      @minutes_a_day when second == 0 -> {24, 0, 0}
      total -> {total |> div(60) |> rem(24), rem(total, 60), second}
    end
  end

  # The minutes of the first length of hours that a word makes one, blanked out.
  defp hours_at([], _seen, _context) do
    :error
  end

  defp hours_at([token | rest] = tokens, seen, context) do
    marker = marker(tokens, context)

    case hours_said(Enum.drop(tokens, marker), marker > 0, context) do
      {:ok, minutes, taken} ->
        {spent, rest} = Enum.split(tokens, marker + taken)
        {:ok, Enum.reverse(seen, Enum.map(spent, &blank/1) ++ rest), minutes}

      :error ->
        hours_at(rest, [token | seen], context)
    end
  end

  defp hours_said([number, %Token{kind: :unit, value: unit} = hours | rest], ahead?, context)
       when is_map_key(@minutes, unit) do
    ending = ending(rest, context)

    if ahead? or ending > 0 or marked?([number, hours], context) do
      with {:ok, count} <- how_many(number, context) do
        {:ok, round(count * @minutes[unit]), 2 + ending}
      end
    else
      :error
    end
  end

  defp hours_said(_tokens, _ahead?, _context) do
    :error
  end

  # `1.5 hours`
  defp how_many(%Token{kind: :number, value: count}, _context) when is_float(count) do
    {:ok, count}
  end

  defp how_many(%Token{kind: :number, value: %Decimal{} = count}, _context) do
    {:ok, Decimal.to_float(count)}
  end

  defp how_many(number, context) do
    if spoken(number) in Map.fetch!(@one, context.language) do
      {:ok, 1}
    else
      count(number, context)
    end
  end

  defp context(tokens, locale) do
    %{
      locale: locale,
      language: Locales.language(locale),
      every?: every?(tokens, locale)
    }
  end

  @doc false
  # Whether a word says that a length comes next, `for 3 weeks`.
  @spec ahead?(Token.t(), Locales.tag()) :: boolean()
  def ahead?(token, locale) do
    [spoken(token)] in Map.fetch!(@ahead, Locales.language(locale))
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
      monday = %{
        token
        | value: %{calendar: token.value.calendar, day_of_week: weekday},
          source: String.replace(token.source, ~r/[\s,]*#{day}$/u, "")
      }

      [monday, Token.new(:number, day, Integer.to_string(day)), times | rest]
    else
      [token | counted_days([times | rest], context)]
    end
  end

  # `um 17 Uhr 3 Mal`, whose 3 is no minute.
  defp counted_days([%Token{value: %{minute: minute}} = token, times | rest], context) do
    if times?(times, context) and token.source =~ ~r/\p{L}\s+#{minute}$/u do
      time = %{token | value: Map.drop(token.value, [:minute, :second])}

      [time, Token.new(:number, minute, Integer.to_string(minute)), times | rest]
    else
      [token | counted_days([times | rest], context)]
    end
  end

  # `June 1, 2027 4 times`, whose 4 is no hour.
  defp counted_days([%Token{value: %{hour: hour}} = token, times | rest], context) do
    if times?(times, context) and token.source =~ ~r/[\d\p{L}]\s+#{hour}$/u do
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
  # `every day once` and `once every Monday` are every one of them.
  defp unmarked({:times, 1}, _taken, [], _context, _tokens) do
    :error
  end

  defp unmarked({:times, 1}, _taken, [%Token{kind: :unit} | _], _context, _tokens) do
    :error
  end

  # `every Monday 3 times`, where `3 times every Monday` is how often on each.
  defp unmarked({:times, count} = length, taken, [_ | _] = seen, context, tokens) do
    cond do
      begun?(seen, context) -> said(length, taken)
      count == 1 -> :error
      true -> {:error, {:unexpected, hd(tokens).source}}
    end
  end

  # `June 15th + 1 day` is a sum, and no repeat.
  defp unmarked(_length, _taken, _seen, context, tokens) do
    if context.every? do
      {:error, {:unexpected, hd(tokens).source}}
    else
      :error
    end
  end

  # Whether the repeat, or its day, is among the tokens before, last first.
  defp begun?(seen, context) do
    Enum.any?(seen, &(&1.kind == :temporal)) or every?(Enum.reverse(seen), context.locale)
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
      times?(unit, context) -> times(number, context)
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

  defp times(number, context) do
    if spoken(number) in Map.fetch!(@one, context.language) do
      {:ok, {:times, 1}, 2}
    else
      counted(count(number, context), :times, 2)
    end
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

  defp times_in_word(%Token{kind: :word} = word, context) do
    said = spoken(word)

    case @in_a_word[context.language][said] do
      nil -> many_times(said, context)
      count -> {:ok, {:times, count}, 1}
    end
  end

  defp times_in_word(_token, _context) do
    :error
  end

  # `viermal`
  defp many_times(said, %{language: :de} = context) do
    if String.ends_with?(said, "mal") do
      counted(Lexicon.interval(String.trim_trailing(said, "mal"), context.locale), :times, 1)
    else
      :error
    end
  end

  defp many_times(_said, _context) do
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
