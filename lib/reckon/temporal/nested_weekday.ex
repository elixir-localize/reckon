defmodule Reckon.Temporal.NestedWeekday do
  @moduledoc false

  # `the first Monday after June 2` is one day, and `Reckon.Temporal.Recurrence`
  # reads a line that says it and nothing more. In a longer phrase, `workdays
  # until the first Monday after June 2`, the weekday and the date would each be
  # taken for the day that is asked about, so the line is refused.

  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.WeekdayList

  @sides [:before, :after]
  @between ["の", "最初", "最後"]
  @japanese_ends ["から", "まで", "何", "曜日", "何曜日"]

  @doc false
  @spec nested?([Token.t()], Locales.tag()) :: boolean()
  def nested?(tokens, locale) do
    if Enum.any?(tokens, &(&1.kind == :money)) do
      false
    else
      0..(length(tokens) - 1)//1
      |> Enum.any?(fn index ->
        {before, rest} = Enum.split(tokens, index)

        beside_a_date?(rest, before, Locales.language(locale), locale)
      end)
    end
  end

  # `2027年6月2日の後の最初の月曜日`
  defp beside_a_date?([%Token{} = date | rest], before, :ja, locale) do
    rest = Enum.drop_while(rest, &(&1.source == "の"))
    {side, rest} = Enum.split(rest, 1)
    {weekday, rest} = split_weekday(rest)

    date?(date) and Enum.any?(side, &(&1.value in @sides)) and
      Enum.any?(weekday, &WeekdayList.weekday?(&1.source, locale)) and
      Enum.any?(before ++ rest, &(phrase?(&1) or &1.source in @japanese_ends))
  end

  defp beside_a_date?([%Token{} = weekday, %Token{} = side | rest], before, _language, locale) do
    articles = ["de", "del", "el" | Lexicon.date_articles(locale)]
    rest = Enum.drop_while(rest, &(String.downcase(&1.source) in articles))

    weekday?(weekday) and side.value in @sides and date?(List.first(rest)) and
      (Enum.any?(before, &(phrase?(&1) or bound?(&1, locale))) or
         Enum.any?(Enum.drop(rest, 1), &(phrase?(&1) or bound?(&1, locale))))
  end

  defp beside_a_date?(_tokens, _before, _language, _locale) do
    false
  end

  defp split_weekday(tokens) do
    tokens
    |> Enum.drop_while(&(&1.source in @between))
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

  # What says that the line asks for something else than the day.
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
