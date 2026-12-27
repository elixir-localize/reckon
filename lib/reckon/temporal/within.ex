defmodule Reckon.Temporal.Within do
  @moduledoc false

  # The days that a count is made over: `in 2027`, `im Juni`, `cette année`,
  # `until June`, `from March to June`, `between June 1 and August 31`. What is
  # `left` of a period begins today.
  #
  # The tokens are those of the line without the thing that is counted, and have
  # to be read whole.

  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.Bounds
  alias Reckon.Temporal.Remaining

  # What is in such a question and says nothing about the days.
  @around %{
    en: ~w(are there do we i have in of during the),
    de: ~w(gibt es sind hat haben wir in im der des),
    fr: ~w(y a-t-il il a en au dans de du le la y-a-t-il),
    es: ~w(hay en de del tiene el la),
    ja: ~w(に の は が 何 回 数 あります か です 何回)
  }

  # `number of Mondays`, where `how many` is in the lexicon.
  @number_of %{
    en: [~w(number of), ~w(the number of)],
    de: [~w(anzahl der), ~w(anzahl), ~w(zahl der)],
    fr: [~w(nombre de), ~w(le nombre de)],
    es: [~w(número de), ~w(numero de), ~w(el número de)]
  }

  @between %{en: ["between"], de: ["zwischen"], fr: ["entre"], es: ["entre"]}

  @periods %{"week" => :week, "month" => :month, "quarter" => :quarter, "year" => :year}

  @today {:deictic, :today}

  @type days :: %{first: Date.t(), last: Date.t(), said: {term(), term()}}

  @doc false
  # The first and the last day, and how the line said them.
  @spec days([Token.t()], Locales.tag(), Date.t()) :: {:ok, days()} | {:error, term()} | :error
  def days(tokens, locale, today) do
    language = Locales.language(locale)

    context = %{
      language: language,
      locale: locale,
      today: today,
      around: Map.fetch!(@around, language)
    }

    {left, tokens} = Enum.split_with(tokens, &Remaining.left?(word(&1), locale))

    with {:ok, days} <- named(tokens, context) do
      in_order(remaining(days, left, today))
    end
  end

  defp remaining(days, [], _today) do
    days
  end

  defp remaining(days, _left, today) do
    if Date.after?(days.first, today) do
      days
    else
      %{days | first: today, said: {@today, elem(days.said, 1)}}
    end
  end

  defp in_order(%{first: first, last: last} = days) do
    if Date.before?(last, first) do
      {:error, {:interval, :order}}
    else
      {:ok, days}
    end
  end

  defp named(tokens, context) do
    with :error <- between(tokens, context),
         :error <- period(tokens, context) do
      up_to(tokens, context)
    end
  end

  defp between(tokens, context) do
    named = Enum.filter(tokens, &(&1.kind == :temporal))

    if Enum.any?(tokens, &(word(&1) in Map.get(@between, context.language, []))) do
      pair(named, context)
    else
      :error
    end
  end

  defp pair([from, to], context) do
    with {:ok, {first, _}, _length} <- Bounds.nearest([from], context.locale, context.today),
         {:ok, {_, last}, _length} <- Bounds.period([to], context.locale, first) do
      {:ok, %{first: first, last: last, said: {from.value, to.value}}}
    end
  end

  defp pair(_named, _context) do
    :error
  end

  defp period(tokens, context) do
    case Enum.reject(tokens, &(word(&1) in context.around)) do
      [%Token{kind: :unit, value: unit}] when is_map_key(@periods, unit) ->
        whole(Token.new(:temporal, {:deictic, {@periods[unit], 0}}, unit), context)

      [%Token{kind: :number} = year, %Token{source: "年"}] ->
        whole(year, context)

      [%Token{} = named] ->
        whole(named, context)

      _several ->
        :error
    end
  end

  defp whole(named, context) do
    case Bounds.nearest([named], context.locale, context.today) do
      {:ok, {day, day}, _length} ->
        :error

      {:ok, {first, last}, 1} ->
        {:ok, %{first: first, last: last, said: {said(named), said(named)}}}

      :error ->
        :error
    end
  end

  # `until June`, and `from March to June`, with nothing else in it: `3 workdays
  # before June 7` is no count of the days up to it.
  defp up_to(tokens, context) do
    joining =
      for {phrase, kind} <- Lexicon.bounds(context.locale).words,
          kind in [:until, :through, :from, :to, :pair],
          word <- phrase,
          do: word

    if Enum.all?(tokens, &(moment?(&1) or word(&1) in joining or word(&1) in context.around)) do
      bounded(tokens, context)
    else
      :error
    end
  end

  defp bounded(tokens, context) do
    case Bounds.split(tokens, context.locale, context.today) do
      {:ok, rest, %{start: start, finish: %Date{} = finish}} ->
        if Enum.all?(rest, &(&1.source == "" or word(&1) in context.around)) do
          ended(tokens, start, finish, context)
        else
          :error
        end

      {:ok, _rest, _no_end} ->
        :error

      {:error, _reason} = error ->
        error
    end
  end

  defp ended(tokens, start, finish, context) do
    case Enum.filter(tokens, &moment?/1) do
      [to] ->
        said = {@today, last_day(to, finish, context)}

        {:ok, %{first: context.today, last: finish, said: said}}

      [from, to] when is_struct(start, Date) ->
        {:ok, %{first: start, last: finish, said: {said(from), last_day(to, finish, context)}}}

      _no_ends ->
        :error
    end
  end

  # `until June` stops before June begins, and `until Friday` on the Friday.
  defp last_day(%Token{value: %{day_of_week: _weekday}} = to, _finish, _context) do
    said(to)
  end

  defp last_day(to, finish, context) do
    case Bounds.period([to], context.locale, context.today) do
      {:ok, {day, day}, _length} -> said(to)
      {:ok, {_first, ^finish}, _length} -> said(to)
      _begins_after -> {:day_before, said(to)}
    end
  end

  defp moment?(%Token{kind: :temporal}) do
    true
  end

  defp moment?(%Token{kind: :number, value: year}) do
    year in 1901..2999
  end

  defp moment?(_token) do
    false
  end

  defp said(%Token{kind: :number, value: year}) do
    %{calendar: Calendar.ISO, year: year}
  end

  defp said(%Token{value: value}) do
    value
  end

  @doc false
  # What is left of the line after the words that ask how many.
  @spec asked([Token.t()], Locales.tag()) :: [Token.t()]
  def asked(tokens, locale) do
    phrases = Map.get(@number_of, Locales.language(locale), [])

    case Enum.find(phrases, &opens?(tokens, &1)) do
      nil -> Enum.drop_while(tokens, &Lexicon.how_many?(word(&1), locale))
      phrase -> Enum.drop(tokens, length(phrase))
    end
  end

  defp opens?(tokens, phrase) do
    opening = Enum.take(tokens, length(phrase))

    Enum.map(opening, &word/1) == phrase
  end

  defp word(%Token{source: source}) do
    source
    |> String.downcase()
    |> String.replace("’", "'")
  end
end
