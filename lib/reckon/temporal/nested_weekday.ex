defmodule Reckon.Temporal.NestedWeekday do
  @moduledoc false

  # `the first Monday after June 2` is one day, and `Reckon.Temporal.Recurrence`
  # reads a line that says it and nothing more. In a longer phrase, `workdays
  # until the first Monday after June 2`, the weekday and the date would each be
  # taken for the day that is asked about, so the words for it are made the one
  # day that they say.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence
  alias Reckon.Temporal.Recurrence.{Habits, WeekdayList}
  alias Reckon.Tokenizer.PeriodParts

  # `the first Monday after the 2nd of June 2027`
  @longest 9

  @sides [:before, :after]
  @between [:of, :first, :last]
  @articles Language.words(:nested_weekday_articles)
  @contracted Language.words(:nested_weekday_contracted)
  @before_time Language.words(:nested_weekday_before_time)
  @date_articles Language.words(:nested_weekday_date_articles)
  @ends Language.words(:nested_weekday_ends)

  @doc false
  @spec arrange([Token.t()], keyword()) :: {:ok, [Token.t()]} | {:error, :not_a_day}
  def arrange(tokens, options) do
    options = Keyword.take(options, [:locale, :reference_date, :zone])

    if not remark?(tokens) and nested?(tokens, Keyword.fetch!(options, :locale)) do
      in_place(tokens, options)
    else
      {:ok, tokens}
    end
  end

  # `€50 due the first Monday after June 2` is an amount, whatever day it is due.
  defp remark?(tokens) do
    Enum.any?(tokens, &(&1.kind == :money)) and
      not Enum.any?(tokens, &(&1.value in [:per, :divide]))
  end

  defp nested?(tokens, locale) do
    said = Enum.map(tokens, &String.downcase(&1.source))

    0..(length(tokens) - 1)//1
    |> Enum.any?(fn index ->
      {before, rest} = Enum.split(tokens, index)

      not repeated?(before, rest, locale) and
        beside_a_date?(rest, before, Locales.language(locale), locale)
    end) or (Lexicon.day_of_week?(said, locale) and beside_each_other?(tokens))
  end

  # `welcher Wochentag ist der erste Montag nach dem 2. Juni`
  defp beside_each_other?(tokens) do
    Enum.any?(tokens, &(&1.value in @sides)) and Enum.any?(tokens, &weekday?/1) and
      Enum.any?(tokens, &date?/1)
  end

  # The most words that say one day.
  defp in_place(tokens, options) do
    runs =
      for length <- @longest..3//-1, start <- 0..(length(tokens) - length)//1 do
        {start, length}
      end

    Enum.find_value(runs, {:error, :not_a_day}, fn {start, length} ->
      {before, rest} = Enum.split(tokens, start)
      {run, rest} = Enum.split(rest, length)
      day = one_day(run, options)

      if not is_nil(day) and not repeated?(before, run, options[:locale]) do
        {:ok, PeriodParts.weeks(at_its_time(before, day, rest), options[:locale])}
      end
    end)
  end

  # The Monday of `every other Monday from June 1 until December 25` is the one that
  # comes round, and that of `every Friday until the first Monday after June 2` is
  # where it ends.
  defp repeated?(before, [day | _rest], locale) do
    before
    |> Enum.reverse()
    |> without_first_day(day)
    |> Enum.take_while(&(not bound?(&1, locale) and &1.value not in [:to | @sides]))
    |> Enum.any?(
      &(Lexicon.every?(String.downcase(&1.source), locale) or Habits.word?(&1, locale))
    )
  end

  # `every Monday to Friday from June 5`, and not `jeden Montag bis erster Freitag nach` it.
  defp without_first_day(
         [%Token{value: :to}, %Token{value: %{day_of_week: first}} | before],
         %Token{value: %{day_of_week: last}}
       )
       when first != last do
    before
  end

  defp without_first_day(tokens, _day) do
    tokens
  end

  # `9am on` the day and the day `at 9am` are one moment, as they are beside a date.
  defp at_its_time(before, day, rest) do
    case Enum.reverse(before) do
      [%Token{kind: kind}, %Token{value: %{hour: _hour}} = time | before]
      when kind in [:word, :keyword] ->
        Enum.reverse(before) ++ [moment(day, time) | rest]

      [%Token{value: %{hour: _hour}} = time | before] ->
        Enum.reverse(before) ++ [moment(day, time) | rest]

      _no_time ->
        before ++ with_time_after(day, rest)
    end
  end

  defp with_time_after(day, [%Token{} = at, %Token{value: %{hour: _hour}} = time | rest])
       when at.kind == :word or at.said == :of do
    [moment(day, time) | rest]
  end

  defp with_time_after(day, [%Token{value: %{hour: _hour}} = time | rest]) do
    [moment(day, time) | rest]
  end

  defp with_time_after(day, rest) do
    [day | rest]
  end

  defp moment(day, time) do
    Token.covering(%{day | value: Map.merge(time.value, day.value)}, [day, time])
  end

  defp one_day(run, options) do
    locale = Keyword.fetch!(options, :locale)

    if weekday_and_date?(run, locale) and Enum.all?(run, &part?(&1, locale)) do
      case Recurrence.match(Enum.map(run, &untimed/1), options) do
        {:ok, {:temporal, %{year: year, month: month, day: number} = day}} ->
          # The words would say a repeat again.
          source = "#{year}-#{month}-#{number}"

          Token.covering(Token.new(:temporal, timed(day, run), source), run)

        _no_day ->
          nil
      end
    end
  end

  # `月曜日の午前9時` is one token, and only the weekday is looked for.
  defp untimed(%Token{kind: :temporal, value: %{} = value, source: source} = token) do
    [day | _time] = String.split(source, @before_time)

    %{token | source: day, value: Map.drop(value, [:hour, :minute, :second])}
  end

  defp untimed(token) do
    token
  end

  # `the first Monday after June 2 at 9am`, whose time was read with the date.
  defp timed(day, run) do
    run
    |> Enum.filter(&(is_map(&1.value) and is_map_key(&1.value, :hour)))
    |> Enum.reduce(day, fn time, day ->
      Map.merge(Map.take(time.value, [:hour, :minute, :second]), day)
    end)
  end

  # Nothing but the two of them, with the second one last, and no word in front
  # that belongs to what is before them: `until the first Monday after June 2`, `à
  # partir du premier lundi`.
  defp weekday_and_date?([first | _rest] = run, locale) do
    begins?(first) and day?(List.last(run), locale) and two_days?(run, locale)
  end

  defp begins?(%Token{value: value, source: source}) do
    value not in [:of, :of_reversed | @sides] and String.downcase(source) not in @contracted
  end

  defp two_days?(run, locale) do
    Enum.any?(run, &date?/1) and Enum.count(run, &day?(&1, locale)) == 2 and
      Enum.count(run, &(&1.value in @sides)) == 1
  end

  defp day?(%Token{kind: kind, source: source}, locale) do
    kind == :temporal or WeekdayList.weekday?(source, locale)
  end

  # The date, the weekday, the word between them, which of them it is, and
  # articles.
  defp part?(%Token{kind: :temporal}, _locale) do
    true
  end

  defp part?(%Token{value: value}, _locale) when value in [:of, :of_reversed | @sides] do
    true
  end

  defp part?(%Token{source: source, said: said}, locale) do
    word = String.downcase(source)

    word in @articles or said in @between or word in Lexicon.date_articles(locale) or
      WeekdayList.weekday?(source, locale) or
      match?({:ok, _position}, Lexicon.ordinal(word, locale))
  end

  # `2027年6月2日の後の最初の月曜日`
  defp beside_a_date?([%Token{} = date | rest], before, language, locale)
       when trait?(language, :particles) do
    rest = Enum.drop_while(rest, &(&1.said == :of))
    {side, rest} = Enum.split(rest, 1)
    {weekday, rest} = split_weekday(rest)

    date?(date) and Enum.any?(side, &(&1.value in @sides)) and
      Enum.any?(weekday, &(weekday?(&1) or WeekdayList.weekday?(&1.source, locale))) and
      Enum.any?(weekday ++ before ++ rest, &(phrase?(&1) or &1.source in @ends))
  end

  defp beside_a_date?([%Token{} = weekday, %Token{} = side | rest], before, _language, locale) do
    articles = @date_articles ++ Lexicon.date_articles(locale)
    rest = Enum.drop_while(rest, &(String.downcase(&1.source) in articles))

    weekday?(weekday) and side.value in @sides and date?(List.first(rest)) and
      not between?(side, rest) and
      (phrase?(List.first(rest)) or Enum.any?(before, &(phrase?(&1) or bound?(&1, locale))) or
         Enum.any?(Enum.drop(rest, 1), &(phrase?(&1) or bound?(&1, locale))))
  end

  defp beside_a_date?(_tokens, _before, _language, _locale) do
    false
  end

  # `quanti lunedì tra il 1 giugno e il 31 agosto`
  defp between?(%Token{kind: :word}, [_date, %Token{value: :to} | _rest]) do
    true
  end

  defp between?(_side, _rest) do
    false
  end

  defp split_weekday(tokens) do
    tokens
    |> Enum.drop_while(&(&1.said in @between))
    |> Enum.split(1)
  end

  defp weekday?(%Token{kind: :temporal, value: %{day_of_week: _weekday} = fields}) do
    not is_map_key(fields, :day)
  end

  defp weekday?(_token) do
    false
  end

  defp date?(%Token{kind: :temporal, value: %{day: _day, month: _month}}) do
    true
  end

  defp date?(_token) do
    false
  end

  # What says that the line asks for something else than the day. A time is said of
  # it: `9am on the first Monday after June 2`.
  defp phrase?(%Token{kind: :temporal, value: value}) do
    is_map(value) and is_map_key(value, :hour)
  end

  defp phrase?(%Token{kind: :operator, value: value}) do
    value != :comma
  end

  defp phrase?(%Token{kind: kind, value: value}) do
    kind == :unit or (kind == :keyword and value in [:to | @sides])
  end

  # `from` and `workdays` are words.
  defp bound?(%Token{source: source}, locale) do
    word = String.downcase(source)

    Lexicon.weekday?(word, locale) or
      Enum.any?(Lexicon.bounds(locale).words, &match?({[^word], kind} when kind != :pair, &1))
  end
end
