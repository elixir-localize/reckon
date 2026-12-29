defmodule Reckon.Temporal.Recurrence.CountedDay do
  @moduledoc false

  # A day that is counted from another, where a repeat begins or ends: `every
  # Monday starting in 10 days`, `jeden Montag ab 10 Tage nach dem 5. Juni`,
  # `3月末の10日後から毎週月曜日`.
  #
  # It is made the date it is before anything else is read in the line, since
  # the `日` of `10日後` is also a Sunday and `2週間` a length of time.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Said, Token}
  alias Reckon.Temporal.Recurrence.Bounds

  @units %{"day" => :day, "week" => :week, "month" => :month, "year" => :year}

  @most 100_000

  @last_year 9999

  @doc false
  @spec join([Token.t()], Locales.tag(), Date.t()) :: [Token.t()]
  def join(tokens, locale, today) do
    language = Locales.language(locale)
    context = %{language: language, locale: locale, today: today}

    cond do
      not Enum.any?(tokens, &every?(&1, locale)) -> tokens
      trait?(language, :particles) -> by_particles(tokens, [], context)
      true -> bounded(tokens, context)
    end
  end

  # Only behind a word that begins or ends the repeat, since `every 3 days
  # after June 5` is a spacing.
  defp bounded([], _context) do
    []
  end

  defp bounded([token | rest] = tokens, context) do
    case opened(tokens, context) do
      {:ok, words, date, rest} -> words ++ [dated(date) | bounded(rest, context)]
      :error -> [token | bounded(rest, context)]
    end
  end

  defp opened(tokens, context) do
    with {:ok, taken} <- Bounds.opening(tokens, context.locale) do
      {words, counted} = Enum.split(tokens, taken)

      with {:ok, date, rest} <- counted(counted, context) do
        {:ok, words, date, rest}
      end
    end
  end

  defp counted(tokens, context) do
    in_words = Language.fetch!(:counted_day_in_words, context.language)
    skipped = in_words ++ Lexicon.bounds(context.locale).skip
    {words, rest} = Enum.split_while(tokens, &(word(&1) in skipped))

    with {:ok, amount, rest} <- amount(rest, context.locale) do
      case from_a_day(amount, rest, context) do
        {:ok, date, rest} -> {:ok, date, rest}
        :error -> from_today(amount, rest, Enum.any?(words, &(word(&1) in in_words)), context)
      end
    end
  end

  defp from_today(amount, rest, true, context) do
    with {:ok, date} <- shift(context.today, amount, 1) do
      {:ok, date, rest}
    end
  end

  defp from_today(_amount, _rest, false, _context) do
    :error
  end

  defp from_a_day(amount, tokens, context) do
    with {:ok, side, taken} <- Bounds.side(tokens, context.locale),
         base = Enum.drop(tokens, taken),
         {:ok, days, length} <- Bounds.period(base, context.locale, context.today),
         {:ok, date} <- shift(nearer(days, side), amount, side) do
      {:ok, date, Enum.drop(base, length)}
    end
  end

  # Ten days after a month are counted from its last day, and before it from
  # its first.
  defp nearer({_first, last}, 1) do
    last
  end

  defp nearer({first, _last}, -1) do
    first
  end

  # `before` holds the tokens that have been passed, the latest first.
  defp by_particles(
         [%Token{kind: :number}, _unit, %Token{kind: :keyword, value: side} | rest] = tokens,
         before,
         context
       )
       when side in [:after, :before] do
    case amount(tokens, context.locale) do
      {:ok, amount, _side} ->
        day_by_particles(amount, sign(side), {tokens, rest}, before, context)

      :error ->
        by_particles(tl(tokens), [hd(tokens) | before], context)
    end
  end

  # `2027年毎週月曜日`
  defp by_particles(
         [%Token{kind: :number, value: year} = number, %Token{said: :year} = mark | rest],
         before,
         context
       )
       when is_integer(year) and year in 1901..@last_year do
    fields = %{calendar: Calendar.ISO, year: year}
    token = Token.new(:temporal, fields, number.source <> mark.source)

    by_particles(rest, [token | before], context)
  end

  defp by_particles([token | rest], before, context) do
    by_particles(rest, [token | before], context)
  end

  defp by_particles([], before, _context) do
    Enum.reverse(before)
  end

  defp day_by_particles(amount, sign, {tokens, rest}, [%Token{said: :of} = of | day], context) do
    if comes_round?(day, rest, context) or left_out?(rest, context) do
      {side, _rest} = Enum.split(tokens, 3)

      by_particles(rest, Enum.reverse(side, [of | day]), context)
    else
      from_by_particles(amount, sign, rest, day, context)
    end
  end

  # `毎年クリスマスの前日`, whose day has been put last.
  defp day_by_particles(
         _amount,
         _sign,
         {tokens, [%Token{kind: :temporal, value: %{day: _day}} | _] = rest},
         [every | _] = before,
         context
       ) do
    {side, _rest} = Enum.split(tokens, 3)

    if every?(every, context.locale) do
      by_particles(rest, Enum.reverse(side, before), context)
    else
      from_today_by_particles(tokens, rest, before, context)
    end
  end

  defp day_by_particles(_amount, _sign, {tokens, rest}, before, context) do
    from_today_by_particles(tokens, rest, before, context)
  end

  defp from_today_by_particles([token | others] = tokens, rest, before, context) do
    [_count, _unit, %Token{value: side} | _] = tokens

    {:ok, amount, _side} = amount(tokens, context.locale)

    case shift(context.today, amount, sign(side)) do
      {:ok, date} -> by_particles(rest, [dated(date) | before], context)
      :error -> by_particles(others, [token | before], context)
    end
  end

  # `クリスマスの3日前を除く毎日`
  defp left_out?(rest, context) do
    said = Enum.map(rest, &word/1)

    Enum.any?(Lexicon.exceptions(context.locale), fn {phrase, side} ->
      side == :after and List.starts_with?(said, phrase)
    end)
  end

  # `毎月末の3日前` is a day of every month, which `DaysAway` reads.
  defp comes_round?(day, rest, context) do
    Enum.any?(day, &every?(&1, context.locale)) and
      not match?([%Token{said: said} | _] when said in [:from, :until], rest)
  end

  defp from_by_particles(amount, sign, rest, before, context) do
    case from_before(amount, sign, before, context) do
      {:ok, date, length} ->
        by_particles(rest, [dated(date) | Enum.drop(before, length)], context)

      :error ->
        by_particles(
          rest,
          [%{Said.token(:after, Locales.language(context.locale)) | kind: :malformed} | before],
          context
        )
    end
  end

  defp from_before(amount, sign, before, context) do
    with {:ok, days, length} <- period_before(before, context),
         {:ok, date} <- shift(nearer(days, sign), amount, sign) do
      {:ok, date, length}
    end
  end

  # The longest run straight before that is one day or period.
  defp period_before(before, context) do
    Enum.find_value(length(before)..1//-1, :error, fn count ->
      run =
        before
        |> Enum.take(count)
        |> Enum.reverse()

      case Bounds.period(run, context.locale, context.today) do
        {:ok, days, ^count} -> {:ok, days, count}
        _shorter -> nil
      end
    end)
  end

  defp sign(:after) do
    1
  end

  defp sign(:before) do
    -1
  end

  @doc false
  # The length of whole days, weeks, months or years that the tokens open with.
  @spec amount([Token.t()], Locales.tag()) ::
          {:ok, {atom(), pos_integer()}, [Token.t()]} | :error
  def amount([%Token{kind: :number, value: count}, %Token{kind: :unit, value: unit} | rest], _)
      when is_integer(count) and count in 1..@most and is_map_key(@units, unit) do
    {:ok, {Map.fetch!(@units, unit), count}, rest}
  end

  # `a week from today`, `ten days from now`
  def amount([%Token{} = said, %Token{kind: :unit, value: unit} | rest], locale)
      when said.kind != :number and is_map_key(@units, unit) do
    with {:ok, count} <- in_words(word(said), locale) do
      {:ok, {Map.fetch!(@units, unit), count}, rest}
    end
  end

  def amount(_tokens, _locale) do
    :error
  end

  @doc false
  # A count that is said: `a`, `three`.
  @spec in_words(String.t(), Locales.tag()) :: {:ok, pos_integer()} | :error
  def in_words(said, locale) do
    if said in Language.get(:counted_day_one, Locales.language(locale), []) do
      {:ok, 1}
    else
      Lexicon.interval(said, locale)
    end
  end

  defp shift(date, {unit, count}, sign) do
    shifted = Date.shift(date, [{unit, sign * count}])

    if shifted.year in 1..@last_year do
      {:ok, shifted}
    else
      :error
    end
  end

  defp dated(date) do
    fields = %{calendar: Calendar.ISO, year: date.year, month: date.month, day: date.day}

    Token.new(:temporal, fields, Date.to_iso8601(date))
  end

  defp every?(token, locale) do
    Lexicon.every?(word(token), locale)
  end

  defp word(%Token{source: source}) do
    String.downcase(source)
  end
end
