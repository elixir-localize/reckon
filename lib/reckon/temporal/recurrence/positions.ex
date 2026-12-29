defmodule Reckon.Temporal.Recurrence.Positions do
  @moduledoc false

  # The positions and the months a line names together: `first and third Monday`,
  # `the 1st, 10th and 20th`, `第2・第4土曜日`, `June, July and August`,
  # `Juni bis August`.
  #
  # One rule keeps one list of each. A position or a month that stands outside
  # the list, `first Monday and third Friday`, belongs to a second rule, so the
  # line is refused rather than answered with half of it.

  alias Almanac.Months
  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.WeekdayList

  # An ordinal written in digits — `4th`, `13th`. No locale spells these, and
  # the date scanner hands `4th Thursday` over as one token.
  @written_ordinal ~r/^(\d+)(?:#{Language.pattern(:ordinal_suffixes)})$/u

  @type named :: {value :: integer(), first :: non_neg_integer(), width :: 1 | 2}

  @doc false
  # The positions, and where in the words the first of them is.
  @spec ordinals([String.t()], [Token.t()], Locales.tag()) ::
          {:ok, [integer()], non_neg_integer() | nil} | :error
  def ordinals(words, tokens, locale) do
    case ordinal_run(named(words, &ordinal(&1, locale)), words, tokens, locale) do
      {[], []} ->
        {:ok, [], nil}

      {[{_value, first, _width} | _more] = run, []} ->
        {:ok, Enum.uniq(values(run)), first}

      {_run, _outside} ->
        :error
    end
  end

  @doc false
  @spec ordinal?([String.t()], Locales.tag()) :: boolean()
  def ordinal?(words, locale) do
    match?([_ | _], named(words, &ordinal(&1, locale)))
  end

  @doc false
  @spec written(String.t()) :: integer() | nil
  def written(word) do
    case Regex.run(@written_ordinal, word) do
      [_whole, digits] -> String.to_integer(digits)
      nil -> nil
    end
  end

  @doc false
  # The months the line keeps to, and the words that name them.
  #
  # A month it runs up to is not one of them: `every Monday until June` has no
  # Monday in June.
  @spec months([String.t()], [Token.t()], Locales.tag()) ::
          {:ok, [1..12], [non_neg_integer()]} | :error
  def months(words, tokens, locale) do
    named = named(words, &month(&1, locale)) || []
    {run, _outside} = run(named, words, locale)
    months = spanned(run, words, locale)

    cond do
      run_up_to?(run, words, locale) -> {:ok, [], indices(run)}
      Enum.all?(scanned_months(tokens), &(&1 in months)) -> {:ok, months, indices(run)}
      match?([_ | _], months) -> :error
      true -> {:ok, Enum.uniq(scanned_months(tokens)), []}
    end
  end

  # What each word names, or each pair of them. Japanese joins an ordinal to
  # its number (`第4`) and a month number to its counter (`11月`), and the
  # segmenter hands both over in two pieces.
  defp named(words, name) do
    pairs = Enum.zip(words, Enum.drop(words, 1) ++ [""])

    {named, _taken} =
      pairs
      |> Enum.with_index()
      |> Enum.flat_map_reduce(0, fn {{word, next}, index}, taken ->
        name_at(name.(word), name, word <> next, index, taken)
      end)

    case named do
      [] -> nil
      [_ | _] -> named
    end
  end

  defp name_at(_value, _name, _pair, index, taken) when index < taken do
    {[], taken}
  end

  defp name_at(nil, name, pair, index, taken) do
    case name.(pair) do
      nil -> {[], taken}
      value -> {[{value, index, 2}], index + 2}
    end
  end

  defp name_at(value, _name, _pair, index, _taken) do
    {[{value, index, 1}], index + 1}
  end

  defp ordinal(word, locale) do
    case Lexicon.ordinal(word, locale) do
      {:ok, value} -> value
      :error -> written(word)
    end
  end

  defp month(word, locale) do
    case Months.resolve(word, locale) do
      {:ok, month} -> month
      :error -> nil
    end
  end

  # Where no word names a position, a token may: the `15` of `毎月15日`.
  defp ordinal_run(nil, _words, tokens, locale) do
    tokens
    |> ordinal_tokens()
    |> run(Enum.map(tokens, & &1.source), locale)
  end

  defp ordinal_run(named, words, _tokens, locale) do
    run(named, words, locale)
  end

  defp ordinal_tokens(tokens) do
    for {%Token{kind: :ordinal, value: value}, index} <- Enum.with_index(tokens) do
      {value, index, 1}
    end
  end

  # Those joined to the first by nothing but words and marks that join, and
  # the rest.
  defp run([], _words, _locale) do
    {[], []}
  end

  defp run([first | rest], words, locale) do
    {run, outside} = joined(rest, first, words, locale)

    {[first | run], outside}
  end

  defp joined([next | rest], previous, words, locale) do
    if together?(previous, next, words, locale) do
      {run, outside} = joined(rest, next, words, locale)

      {[next | run], outside}
    else
      {[], [next | rest]}
    end
  end

  defp joined([], _previous, _words, _locale) do
    {[], []}
  end

  defp together?({_value, first, width}, {_next, start, _width}, words, locale) do
    words
    |> Enum.slice((first + width)..(start - 1)//1)
    |> Enum.all?(&(&1 == "" or WeekdayList.link(&1, locale) != :error))
  end

  defp values(run) do
    Enum.map(run, fn {value, _first, _width} -> value end)
  end

  defp indices(run) do
    Enum.flat_map(run, fn {_value, first, width} -> Enum.to_list(first..(first + width - 1)) end)
  end

  # `June to August` has July in it.
  defp spanned([{value, _first, _width}], _words, _locale) do
    [value]
  end

  defp spanned([{value, first, width}, {next, start, _width} = second | rest], words, locale) do
    between = Enum.slice(words, (first + width)..(start - 1)//1)

    months =
      if Enum.any?(between, &(WeekdayList.link(&1, locale) == {:ok, :span})) do
        span(value, next)
      else
        [value]
      end

    Enum.uniq(months ++ spanned([second | rest], words, locale))
  end

  defp spanned([], _words, _locale) do
    []
  end

  defp span(first, last) when first <= last do
    Enum.to_list(first..last)
  end

  defp span(first, last) do
    Enum.to_list(first..12) ++ Enum.to_list(1..last)
  end

  # The `a` of `ogni lunedì a giugno` is no `to`.
  defp run_up_to?([{_value, first, _width} | _rest], words, locale) when first > 0 do
    before = Enum.at(words, first - 1)
    in_month = Language.get(:positions_in_month, Locales.language(locale), [])

    Lexicon.link(before, locale) == {:ok, :span} and before not in in_month
  end

  defp run_up_to?(_run, _words, _locale) do
    false
  end

  # The date scanner may have claimed a month already.
  defp scanned_months(tokens) do
    for %Token{kind: :temporal, value: %{month: month}} <- tokens, is_integer(month) do
      month
    end
  end
end
