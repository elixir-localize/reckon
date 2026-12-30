defmodule Reckon.Temporal.Recurrence.Unread do
  @moduledoc false

  # Whether a line that says `every` has a day in it that the repeat does not
  # use: `June 5 every Monday`, `tomorrow every Monday`, `the 5th every Monday`.
  # The day would be dropped, or be taken for a position or a Sunday, so the
  # line is refused.
  #
  # It is asked once the bounds have been taken out, so a day the repeat begins
  # or ends on is not here any more.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token, Tokenizer}
  alias Reckon.Temporal.Recurrence.{PeriodEnds, WeekdayList}

  @near_days [:today, :tomorrow, :yesterday, :day_after_tomorrow, :day_before_yesterday]

  # `next Friday`, `el próximo viernes`, `来週の金曜日`
  @longest_weekday 3

  @articles Language.words(:unread_articles)

  @day_articles Language.words(:unread_day_articles)
  @ends Language.words(:unread_ends)
  @period_ends Language.words(:unread_period_ends)

  @doc false
  @spec day?([Token.t()], {String.t(), pos_integer()} | nil, Locales.tag()) :: boolean()
  def day?(tokens, spacing, locale) do
    tokens = without_plurals(tokens, locale)
    weekday? = Enum.any?(tokens, &(weekday?(&1, locale) or weekday_on_date?(&1)))
    yearly? = not weekday? and (is_nil(spacing) or match?({:year, _interval}, spacing))

    unused_day?(tokens, yearly?, locale) or misplaced?(tokens, locale) or
      by_particles?(tokens, spacing, locale)
  end

  # Only a repeat by the year has a use for a date.
  defp unused_day?(tokens, yearly?, locale) do
    Enum.any?(tokens, &near_day?/1) or
      (not yearly? and
         (Enum.any?(tokens, &date?/1) or PeriodEnds.of_a_month?(tokens, locale)))
  end

  defp misplaced?(tokens, locale) do
    placed?(tokens, locale) or number?(tokens, locale) or one_weekday?(tokens, locale) or
      nth_weekday?(tokens, locale)
  end

  @doc false
  # Whether all that is before `every Monday`, or all that is after it, is one
  # day: `the first day of the week every Monday`. `every Monday the 13th` is
  # each Monday that is one.
  @spec beside_a_day?([Token.t()], Locales.tag()) :: boolean()
  def beside_a_day?(tokens, locale) do
    Enum.any?(0..(length(tokens) - 1)//1, fn index ->
      {before, rest} = Enum.split(tokens, index)

      case after_every_weekday(rest, locale) do
        {:ok, rest} -> one_day?(before, locale) or one_date?(rest, locale)
        :error -> false
      end
    end)
  end

  defp after_every_weekday([every, article_or_weekday | rest], locale) do
    cond do
      not every?(every, locale) -> :error
      weekday?(article_or_weekday, locale) -> {:ok, rest}
      plural?(article_or_weekday, locale) -> after_weekday(rest, locale)
      true -> :error
    end
  end

  defp after_every_weekday(_tokens, _locale) do
    :error
  end

  defp after_weekday([weekday | rest], locale) do
    if weekday?(weekday, locale) do
      {:ok, rest}
    else
      :error
    end
  end

  defp after_weekday([], _locale) do
    :error
  end

  # `vendredi dernier 13`
  defp one_date?([_, _, %Token{kind: :number}] = tokens, locale) do
    tokens
    |> Enum.take(2)
    |> one_day?(locale)
  end

  defp one_date?(tokens, locale) do
    day = day_alone(tokens, locale)

    single?(day) and
      not match?(%Token{value: %{day: _}} when not is_map_key(day.value, :month), day)
  end

  defp one_day?(tokens, locale) do
    tokens
    |> day_alone(locale)
    |> single?()
  end

  # The day that the tokens are, whatever articles are around it.
  defp day_alone(tokens, locale) do
    tokens =
      tokens
      |> without_articles(locale)
      |> Enum.reverse()
      |> without_articles(locale)
      |> Enum.reverse()

    Tokenizer.one_day(tokens, locale)
  end

  defp without_articles(tokens, locale) do
    Enum.drop_while(tokens, fn token ->
      token.said == :of or word(token) in [",", "、" | Lexicon.date_articles(locale)] or
        word(token) in @articles
    end)
  end

  defp single?(%Token{value: {:period_day, _period, _day}}) do
    true
  end

  defp single?(%Token{value: %{day: _day} = fields}) do
    not is_map_key(fields, :hour)
  end

  defp single?(%Token{value: %{relative: side, day_of_week: _weekday}}) do
    side in [:next, :last]
  end

  defp single?(_period) do
    false
  end

  # `last 13th every Monday`
  defp near_day?(%Token{value: %{day: _day, relative: _side} = fields})
       when not is_map_key(fields, :month) and not is_map_key(fields, :day_of_week) do
    true
  end

  defp near_day?(%Token{kind: :temporal, value: {:deictic, day}}) do
    day in @near_days
  end

  defp near_day?(_token) do
    false
  end

  # The full moon of `full moon every month` comes round with the months.
  defp date?(%Token{value: %{holiday: {_phase, {:sky, _zone}}}}) do
    false
  end

  defp date?(%Token{kind: :temporal, value: %{month: _, day: _}}) do
    true
  end

  defp date?(_token) do
    false
  end

  # `every Monday June 5`
  defp weekday_on_date?(%Token{value: %{day_of_week: _, month: _, day: _}}) do
    true
  end

  defp weekday_on_date?(_token) do
    false
  end

  # `the 5th every Monday`, which is no fifth Monday.
  defp placed?(tokens, locale) do
    tokens
    |> Enum.chunk_every(3, 1, :discard)
    |> Enum.any?(fn [position, every, weekday] ->
      (position?(position, locale) or day_number?(position)) and every?(every, locale) and
        weekday?(weekday, locale)
    end)
  end

  # `loyer dû le 15`, beside a repeat that is no `chaque vendredi le 13`, and the 325
  # of `June 5 AD 325`.
  defp number?(tokens, locale) do
    year? = Enum.any?(tokens, &match?(%Token{value: %{year: _year}}, &1))

    (year? and Enum.any?(tokens, &(&1.kind == :number and &1.value > 31))) or
      (every_weekday?(tokens, locale) and
         tokens
         |> Enum.chunk_every(3, 1, :discard)
         |> Enum.any?(fn [before, article, number] ->
           word(article) in @day_articles and day_number?(number) and not weekday?(before, locale)
         end))
  end

  defp day_number?(%Token{kind: kind, value: value}) do
    kind == :number and value in 1..31
  end

  # `tous les lundis` without its article.
  defp without_plurals([every, article | rest], locale) do
    if every?(every, locale) and plural?(article, locale) do
      [every | without_plurals(rest, locale)]
    else
      [every | without_plurals([article | rest], locale)]
    end
  end

  defp without_plurals(tokens, _locale) do
    tokens
  end

  defp plural?(token, locale) do
    Language.word?(:plural_articles, word(token), locale)
  end

  defp position?(%Token{kind: :ordinal}, _locale) do
    true
  end

  defp position?(token, locale) do
    match?({:ok, _position}, Lexicon.ordinal(word(token), locale))
  end

  # `every Monday the first Friday` is no Friday that is a 1st.
  defp nth_weekday?(tokens, locale) do
    tokens = Enum.reject(tokens, &(&1.source == "" or &1.said == :of))

    every_weekday?(tokens, locale) and
      [nil | tokens]
      |> Enum.chunk_every(3, 1, :discard)
      |> Enum.any?(fn [before, position, weekday] ->
        position?(position, locale) and weekday?(weekday, locale) and
          (is_nil(before) or not every?(before, locale))
      end)
  end

  # `next Friday every Monday` is one Friday, and not every one.
  defp one_weekday?(tokens, locale) do
    Enum.any?(0..(length(tokens) - 2)//1, fn index ->
      {before, rest} = Enum.split(tokens, index)

      one_at?(rest, List.last(before), locale)
    end) and every_weekday?(tokens, locale)
  end

  defp one_at?(tokens, before, locale) do
    Enum.any?(2..min(@longest_weekday, length(tokens))//1, fn count ->
      tokens
      |> Enum.take(count)
      |> Tokenizer.one_day(locale)
      |> one?(before, locale)
    end)
  end

  defp one?(%Token{value: %{relative: side, day_of_week: _weekday}}, before, locale)
       when side in [:next, :last] do
    is_nil(before) or not every?(before, locale)
  end

  defp one?(%Token{value: {:period_day, {:week, _, _}, {:weekday, _weekday}}}, before, locale) do
    is_nil(before) or not (every?(before, locale) or joins?(before, locale))
  end

  defp one?(_token, _before, _locale) do
    false
  end

  defp joins?(token, locale) do
    WeekdayList.link(word(token), locale) != :error
  end

  defp every_weekday?(tokens, locale) do
    tokens
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.any?(fn [every, weekday] -> every?(every, locale) and weekday?(weekday, locale) end)
  end

  defp by_particles?(tokens, spacing, locale) do
    trait?(Locales.language(locale), :particles) and
      (Enum.any?(tokens, &(&1.source in @period_ends)) or weekday_of_a_week?(tokens, locale) or
         by_the_week?(tokens, spacing, locale))
  end

  defp by_the_week?(tokens, spacing, locale) do
    match?({unit, _} when unit in [:day, :week], spacing) and
      (Enum.any?(tokens, &(&1.source in @ends)) or day_before?(tokens, locale))
  end

  # `来週の金曜日毎週月曜日`, whose week has been read as the one the repeat keeps to.
  defp weekday_of_a_week?(tokens, locale) do
    every_weekday?(tokens, locale) and
      tokens
      |> Enum.chunk_every(3, 1, :discard)
      |> Enum.any?(fn [week, of, weekday] ->
        week.source == "" and of.said == :of and weekday?(weekday, locale)
      end)
  end

  # `5日毎週月曜日`, where `毎週月曜日5日` is a Monday the 5th.
  defp day_before?(tokens, locale) do
    tokens
    |> Enum.reject(&(&1.said in [:of, :at]))
    |> Enum.chunk_every(3, 1, :discard)
    |> Enum.any?(fn [number, day, every] ->
      number.kind == :number and day.said == :day and every?(every, locale)
    end)
  end

  defp weekday?(token, locale) do
    WeekdayList.weekday?(word(token), locale)
  end

  defp every?(token, locale) do
    Lexicon.every?(word(token), locale)
  end

  defp word(%Token{source: source}) do
    String.downcase(source)
  end
end
