defmodule Reckon.Tokenizer.EveryOther do
  @moduledoc false

  # `un lundi sur deux` and `un lunes de cada dos`, which say `every` after the day, are
  # made `chaque deux lundi` and `cada dos lunes`. What reads the line after this finds the
  # word where the other languages have it, so that nothing takes the Monday for one day.
  #
  # The tokenizer changes the French `un` alone, by `mark/2`, since its words have to stay
  # in the order written; `cada` is in the Spanish line already.

  alias Reckon.{Lexicon, Locales, Token}

  # `chaque lundi sur deux` is said too.
  @ones ~w(un chaque)

  @doc false
  @spec mark([Token.t()], Locales.tag()) :: [Token.t()]
  def mark([%Token{} = one, %Token{kind: :temporal, value: %{}} = day, on, two | rest], locale) do
    one =
      if word(one) == "un" and word(on) == "sur" and interval?(two, locale) and
           Locales.language(locale) == :fr do
        %{one | source: "chaque", value: "chaque"}
      else
        one
      end

    [one | mark([day, on, two | rest], locale)]
  end

  def mark([token | rest], locale) do
    [token | mark(rest, locale)]
  end

  def mark([], _locale) do
    []
  end

  @doc false
  @spec arrange([Token.t()], Locales.tag()) :: [Token.t()]
  def arrange(tokens, locale) do
    every_other(tokens, locale)
  end

  defp every_other([%Token{} = one, %Token{kind: :temporal, value: %{}} = day | rest], locale) do
    case word(one) in @ones and not is_map_key(day.value, :hour) and out_of(rest, locale) do
      {:ok, every, two, rest} ->
        day = %{day | value: Map.delete(day.value, :relative)}

        [Token.new(:word, every, every), two, day | every_other(rest, locale)]

      _one_day ->
        [one | every_other([day | rest], locale)]
    end
  end

  defp every_other([token | rest], locale) do
    [token | every_other(rest, locale)]
  end

  defp every_other([], _locale) do
    []
  end

  # `sur deux`, `de cada dos`
  defp out_of([%Token{} = on, %Token{} = two | rest], locale) do
    case {word(on), word(two), rest} do
      {"sur", _two, rest} -> interval("chaque", two, rest, locale)
      {"de", "cada", [two | rest]} -> interval("cada", two, rest, locale)
      _another -> :error
    end
  end

  defp out_of(_tokens, _locale) do
    :error
  end

  defp interval(every, two, rest, locale) do
    if interval?(two, locale) do
      {:ok, every, two, rest}
    else
      :error
    end
  end

  defp interval?(%Token{kind: :number, value: count}, _locale) do
    count in 2..100
  end

  defp interval?(two, locale) do
    match?({:ok, _interval}, Lexicon.interval(word(two), locale))
  end

  defp word(%Token{source: source}) do
    String.downcase(source)
  end
end
