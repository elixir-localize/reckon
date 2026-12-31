defmodule Reckon.Tokenizer.SeveralEvents do
  @moduledoc false

  # Two things to do and when each is, `meeting at 9am and dinner at 6pm`, as the two times
  # alone, `at 9am and at 6pm`, which `Reckon.Tokenizer.SeveralTimes` reads. It is asked only
  # of a line that is refused, since a word may be more than what is done then.
  #
  # `9am and 5pm tomorrow` has its day after the last time, and is on that day for both.

  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.Habits
  alias Reckon.Tokenizer.SeveralDays

  # The words a time has before it that say more than when it is.
  @others [:times_of_day_from, :times_of_day_to]

  @clock [:hour, :minute, :second]
  @commas [",", "、", "&"]

  @lengths ["hour", "minute"]

  @doc false
  # `meeting at 2pm for 90 minutes` as `2pm for 90 minutes`.
  @spec without_first_words([Token.t()], Locales.tag()) :: {:ok, [Token.t()]} | :error
  def without_first_words(tokens, locale) do
    {before, rest} = Enum.split_while(tokens, &(remark?(&1, locale) or at_a_time?(&1, locale)))

    if match?([_ | _], before) and lasts?(rest) and not repeats?(tokens, before, locale) do
      {:ok, rest}
    else
      :error
    end
  end

  defp at_a_time?(%Token{source: source, value: value}, locale) do
    word = String.downcase(source)

    value in [:to, :on] or at?(word, locale) or
      Language.word?(:times_of_day_from, word, locale)
  end

  defp lasts?([%Token{} = moment | rest]) do
    time?(moment) and Enum.any?(rest, &(&1.kind == :unit and &1.value in @lengths))
  end

  defp lasts?([]) do
    false
  end

  @doc false
  @spec without_words([Token.t()], Locales.tag()) :: {:ok, [Token.t()]} | :error
  def without_words(tokens, locale) do
    {remarks, said} = Enum.split_with(tokens, &remark?(&1, locale))

    if several?(tokens, remarks, locale) and not repeats?(tokens, remarks, locale) and
         Enum.all?(said, &known?(&1, locale)) do
      said
      |> joined(length(said) < length(tokens))
      |> bare(locale)
      |> day_first()
      |> changed(tokens)
    else
      :error
    end
  end

  # Two times, or the time of two days, `gym Tue, Thu and Sat at 7am`. That of `dentist
  # Tuesday and gym Thursday at 7am` is of the second alone.
  defp several?(tokens, remarks, locale) do
    times = Enum.count(tokens, &time?/1)
    {_before, days} = Enum.split_while(tokens, &(&1.kind != :temporal))

    times > 1 or
      (times == 1 and Enum.count(days, &(&1.kind == :temporal)) > 1 and
         not Enum.any?(days, &(&1 in remarks and not article?(&1, locale))))
  end

  defp article?(%Token{source: source}, locale) do
    Language.word?(:several_days_articles, String.downcase(source), locale)
  end

  # `daily meeting at 9am and 5pm` is no two times, and nor is `every Monday`.
  defp repeats?(tokens, remarks, locale) do
    time = Enum.find(tokens, &clock?/1)

    SeveralDays.repeats?(tokens, locale) or
      (not is_nil(time) and
         Enum.any?(remarks, &(Habits.arrange([&1, time], locale) != [&1, time])))
  end

  defp changed(tokens, tokens) do
    :error
  end

  defp changed(said, _tokens) do
    {:ok, said}
  end

  defp remark?(%Token{kind: :word, said: nil, source: source}, locale) do
    word = String.downcase(source)

    word =~ ~r/^\p{L}/u and not at?(word, locale) and Lexicon.role(word, locale) == :error and
      not Enum.any?(@others, &Language.word?(&1, word, locale))
  end

  defp remark?(_token, _locale) do
    false
  end

  defp known?(%Token{kind: :temporal}, _locale) do
    true
  end

  defp known?(%Token{value: value}, _locale) when value in [:intersect, :to, :on] do
    true
  end

  # `lunch 9am and 5pm in Berlin`
  defp known?(%Token{kind: :zone}, _locale) do
    true
  end

  defp known?(%Token{source: source}, locale) do
    source in @commas or at?(String.downcase(source), locale)
  end

  defp at?(word, locale) do
    word in List.flatten(Lexicon.at(locale))
  end

  # `meeting at 9am, dinner at 6pm`
  defp joined(tokens, true) do
    Enum.map(tokens, fn token ->
      if token.source in @commas do
        %{token | kind: :keyword, value: :intersect}
      else
        token
      end
    end)
  end

  defp joined(tokens, false) do
    tokens
  end

  # `um 9 Uhr und um 18 Uhr` as `9 Uhr und 18 Uhr`, which a day may be before.
  defp bare([%Token{kind: kind} = before, %Token{kind: :temporal} = moment | rest], locale)
       when kind != :temporal do
    if before.value in [:to, :on] or at?(String.downcase(before.source), locale) do
      [moment | bare(rest, locale)]
    else
      [before, moment | bare(rest, locale)]
    end
  end

  defp bare([token | rest], locale) do
    [token | bare(rest, locale)]
  end

  defp bare([], _locale) do
    []
  end

  defp day_first(tokens) do
    {last, others} = List.pop_at(tokens, -1)

    case day_and_time(last) do
      {day, time} ->
        if Enum.any?(others, &(&1.kind == :temporal and not clock?(&1))) do
          tokens
        else
          [%{last | value: day, source: last_word(last)} | others] ++
            [%{last | value: time, source: ""}]
        end

      nil ->
        tokens
    end
  end

  # `morgen` of `18 Uhr morgen`, whose hour is no part of the name of the day.
  defp last_word(%Token{source: source}) do
    source
    |> String.split()
    |> List.last(source)
  end

  defp day_and_time(%Token{kind: :temporal, value: {:at, day, time}}) do
    {day, time}
  end

  # `5pm on Monday`
  defp day_and_time(%Token{kind: :temporal, value: %{hour: _hour} = value} = token) do
    if not clock?(token) do
      {Map.drop(value, @clock), Map.take(value, @clock)}
    end
  end

  defp day_and_time(_token) do
    nil
  end

  defp time?(%Token{kind: :temporal, value: {:at, _day, _time}}) do
    true
  end

  defp time?(%Token{kind: :temporal, value: value}) do
    is_map(value) and is_map_key(value, :hour)
  end

  defp time?(_token) do
    false
  end

  defp clock?(%Token{kind: :temporal, value: %{hour: _hour} = value}) do
    Enum.empty?(Map.drop(value, @clock))
  end

  defp clock?(_token) do
    false
  end
end
