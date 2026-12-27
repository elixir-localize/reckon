defmodule Reckon.Unread do
  @moduledoc false

  # The last value of a line, for a phrase that takes the whole line to be read
  # without it. A phrase that means the same either way has not read the value,
  # and an answer that leaves part of a line out is a wrong one.

  alias Reckon.{Lexicon, Locales, Token, Tokenizer}

  @values [:percentage, :duration, :share, :ordinal]

  @longest_day 6

  @time [:hour, :minute, :second, :calendar]

  # Today is what a phrase is counted from where nothing is said.
  @understood [{:deictic, :today}, {:deictic, :now}]

  # Whether a phrase says the same with a value and without it.
  @spec same?(term(), term()) :: boolean()
  def same?({:ok, node}, node) do
    true
  end

  def same?({:ok, {:workdays, kind, slots}}, {:workdays, kind, others}) do
    Map.delete(slots, :said) == Map.delete(others, :said) or
      (is_map_key(slots, :to) and ends(slots) == ends(others))
  end

  def same?(_read, _node) do
    false
  end

  # The days as they were said, which are resolved only where nothing else is on
  # the line.
  defp ends(slots) do
    Map.get_lazy(slots, :said, fn -> {Map.get(slots, :from), Map.get(slots, :to)} end)
  end

  # Whether a value left out of an answer is a remark there. The answer to a
  # repeat is its days, so `every Monday at 9` says when on them.
  @spec remark?(Token.t(), term(), [Token.t()]) :: boolean()
  def remark?(
        %Token{kind: :temporal, value: %{hour: _hour} = time} = value,
        {:recurrence, _, _, _},
        tokens
      ) do
    before = Enum.take_while(tokens, &(&1 != value))

    Enum.empty?(Map.keys(time) -- @time) and
      not match?(%Token{value: :minus}, List.last(before))
  end

  def remark?(_value, _node, _tokens) do
    false
  end

  # The value, and what may be left of the line without it: `前` ends a phrase of
  # its own, where `at` only leads to the value.
  @spec last_value([Token.t()], Locales.tag()) :: {:ok, Token.t(), [[Token.t()]]} | :error
  def last_value(tokens, locale) do
    sums = for {word, role} <- Lexicon.operator_words(locale), role in [:plus, :minus], do: word

    tokens
    |> last_day(locale)
    |> Enum.map(&spoken(&1, sums))
    |> Enum.reverse()
    |> last([])
  end

  # The `next year` of `until June 1 next year` is a part of its day, which may be
  # the same one without it.
  defp last_day(tokens, locale) do
    Enum.find_value(@longest_day..2//-1, tokens, fn count ->
      {before, last} = Enum.split(tokens, -count)
      day = Tokenizer.one_day(last, locale)

      if match?([_ | _], before) and not is_nil(day) do
        before ++ [day]
      end
    end)
  end

  # `plus` is a word of prose where nothing before it is a value.
  defp spoken(%Token{kind: :word, source: source} = token, sums) do
    if String.downcase(source) in sums do
      %{token | kind: :operator}
    else
      token
    end
  end

  defp spoken(token, _sums) do
    token
  end

  defp last([], _after) do
    :error
  end

  defp last([token | before], after_it) do
    if value?(token, before, after_it) do
      {:ok, token, left(before)}
    else
      last(before, [token | after_it])
    end
  end

  # `every Monday in room 5` has a number that is a name, and `1234-56-78` is a
  # code.
  defp value?(%Token{kind: :number} = last, [%Token{} = dash, %Token{kind: :number} | _], _) do
    not (dash.value == :minus and Token.flush?(dash, last))
  end

  defp value?(%Token{kind: kind}, [%Token{kind: :operator} | _], _after)
       when kind in [:number, :money, :unit] do
    true
  end

  defp value?(%Token{kind: :number}, _before, [%Token{kind: :unit} | _after]) do
    true
  end

  defp value?(%Token{kind: :temporal, value: value}, _before, _after) do
    value not in @understood
  end

  defp value?(%Token{kind: kind}, _before, _after) do
    kind in @values
  end

  defp left(before) do
    without = Enum.drop_while(before, &(&1.kind == :operator))
    all_without = Enum.drop_while(before, &(&1.kind in [:operator, :keyword]))

    [Enum.drop(before, 1), without, all_without]
    |> Enum.uniq()
    |> Enum.map(&Enum.reverse/1)
  end
end
