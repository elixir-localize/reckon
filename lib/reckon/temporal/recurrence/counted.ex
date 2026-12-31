defmodule Reckon.Temporal.Recurrence.Counted do
  @moduledoc false

  # A repeat that says how far apart it is after the day or the period, put into
  # the order the rest of the matcher reads: `un lundi sur deux`, `un día de cada
  # tres`, `2日ごとに`, `1日おきに`.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Said, Token}
  alias Reckon.Temporal.Recurrence.WeekdayList

  @weekends Language.words(:counted_weekends)

  # `2日毎`, whose unit the dictionary joins to the word after it.
  @joined Language.entries(:counted_unit_and_every)

  @doc false
  @spec arrange([Token.t()], Locales.tag()) :: [Token.t()]
  def arrange(tokens, locale) do
    tokens
    |> whole_weeks(locale)
    |> arranged(Locales.language(locale), locale)
  end

  # `alle 14 Tage dienstags`, and `tous les 15 jours le mardi`, which is every
  # second Tuesday too.
  defp whole_weeks(tokens, locale) do
    {before, rest} = Enum.split_while(tokens, &(&1.kind != :number))

    if Enum.any?(before, &every?(&1, locale)) do
      before ++ in_weeks(rest, locale)
    else
      tokens
    end
  end

  defp in_weeks([%Token{value: days} = count, %Token{value: "day"} = unit | on], locale) do
    words = Enum.map(on, &String.downcase(&1.source))

    weekday? = match?({[_ | _], _index}, WeekdayList.find(words, locale))

    case weeks(days, Locales.language(locale)) do
      {:ok, weeks} when weekday? -> [%{count | value: weeks}, %{unit | value: "week"} | on]
      _no_weeks -> [count, unit | on]
    end
  end

  defp in_weeks(tokens, _locale) do
    tokens
  end

  defp weeks(8, language) when trait?(language, :weeks_of_eight_days) do
    {:ok, 1}
  end

  defp weeks(15, language) when trait?(language, :weeks_of_eight_days) do
    {:ok, 2}
  end

  defp weeks(days, _language) do
    if is_integer(days) and days > 0 and rem(days, 7) == 0 do
      {:ok, div(days, 7)}
    else
      :error
    end
  end

  defp every?(%Token{source: source}, locale) do
    Lexicon.every?(String.downcase(source), locale)
  end

  defp arranged([%Token{} = article, %Token{} = day | rest] = tokens, language, locale)
       when trait?(language, :article_for_every) do
    words = Language.fetch!(:counted_after_day, language)
    {between, rest} = Enum.split(rest, length(words))

    if String.downcase(article.source) in Language.fetch!(:counted_articles, language) and
         repeats?(day) and
         Enum.map(between, &String.downcase(&1.source)) == words do
      counted(day, rest, tokens, language, locale)
    else
      tokens
    end
  end

  defp arranged(
         [%Token{kind: :number} = count, %Token{source: joined} | rest],
         language,
         locale
       )
       when is_map_key(@joined, joined) and trait?(language, :particles) do
    {unit, source} = Map.fetch!(@joined, joined)

    arranged([count, Token.new(:unit, unit, source), every(language) | rest], language, locale)
  end

  # `2日ごと`. `1日おき` leaves one day out, so it is every second one.
  defp arranged(
         [%Token{kind: :number} = count, %Token{kind: :unit} = unit, %Token{} = apart | rest] =
           tokens,
         language,
         _locale
       )
       when trait?(language, :particles) do
    rest = Enum.reject(rest, &(&1.said == :at))

    cond do
      # `1週間ごと100` is a hundred for each.
      amount?(rest, unit) ->
        tokens

      apart.said in [:each, :every] ->
        [every(language), count, unit | rest]

      apart.said == :apart and unit.value == "day" ->
        [every(language), one_more(count), unit | rest]

      true ->
        tokens
    end
  end

  # `四半期ごとの第1月曜日`
  defp arranged([%Token{kind: :unit} = unit, %Token{said: :each} | rest] = tokens, language, _)
       when trait?(language, :particles) do
    if amount?(rest, unit) do
      tokens
    else
      [every(language), unit | rest]
    end
  end

  # `次の3回の月曜日`
  defp arranged(
         [
           %Token{said: next},
           %Token{value: :of_reversed},
           %Token{kind: :number} = count,
           %Token{said: :times} = times,
           %Token{value: :of_reversed},
           %Token{kind: :temporal, value: %{day_of_week: _weekday}} = weekday | rest
         ],
         language,
         _locale
       )
       when next in [:next, :from_now] and trait?(language, :particles) do
    [%{every(language) | said: :every_week}, weekday | rest] ++ [count, times]
  end

  # `6月1日から3日ごと`
  defp arranged(
         [%Token{kind: :temporal} = from, %Token{said: :from} = particle | [_ | _] = rest],
         language,
         locale
       )
       when trait?(language, :particles) do
    [from, particle | arranged(rest, language, locale)]
  end

  defp arranged(tokens, _language, _locale) do
    tokens
  end

  # The 15 of `2ヶ月ごとの15日` is a day of the month, and the 3 of `3回` how often.
  defp amount?([%Token{kind: :number}, %Token{said: :day} | rest], %Token{value: "month"} = unit) do
    amount?(rest, unit)
  end

  defp amount?([%Token{kind: :number}, %Token{said: :times} | rest], unit) do
    amount?(rest, unit)
  end

  # `3か月ごとの第1月曜日`
  defp amount?([%Token{said: :ordinal}, %Token{kind: :number} | rest], unit) do
    amount?(rest, unit)
  end

  defp amount?([%Token{kind: kind} | rest], unit) do
    kind in [:number, :money] or amount?(rest, unit)
  end

  defp amount?([], _unit) do
    false
  end

  defp counted(day, [%Token{} = count | rest], tokens, language, locale) do
    case count(count, locale) do
      {:ok, number} -> [every(language), %{count | kind: :number, value: number}, day | rest]
      :error -> tokens
    end
  end

  defp counted(_day, [], tokens, _language, _locale) do
    tokens
  end

  defp count(%Token{kind: :number, value: count}, _locale) when is_integer(count) and count > 1 do
    {:ok, count}
  end

  defp count(%Token{source: source}, locale) do
    Lexicon.interval(String.downcase(source), locale)
  end

  defp one_more(%Token{value: count} = token) when is_integer(count) do
    %{token | value: count + 1}
  end

  defp one_more(token) do
    token
  end

  # `une personne sur deux` is no repeat.
  defp repeats?(%Token{kind: :temporal, value: %{day_of_week: _weekday}}) do
    true
  end

  # `un 5 juin sur deux`, `un Noël sur deux`
  defp repeats?(%Token{kind: :temporal, value: %{month: _month, day: _day}}) do
    true
  end

  defp repeats?(%Token{kind: :temporal, value: {:weekend, 0, _days}}) do
    true
  end

  defp repeats?(%Token{kind: :word, source: source}) do
    String.downcase(source) in @weekends
  end

  defp repeats?(%Token{kind: kind, value: value}) do
    kind == :unit and value in ~w(day week month quarter year)
  end

  defp every(language) do
    every = Language.fetch!(:counted_every, language)

    %{Token.new(:word, "", every) | said: Said.role(every, language)}
  end
end
