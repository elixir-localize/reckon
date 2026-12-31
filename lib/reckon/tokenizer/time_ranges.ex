defmodule Reckon.Tokenizer.TimeRanges do
  @moduledoc false

  # The hours from one time to another, in a sum: `2 hours + 9:00-12:30` and `9:00-12:30 +
  # 13:00-17:00`. A sum binds tighter than the word between two times, since `9am to 5pm - 30
  # min` ends half an hour sooner, so the two are put in brackets where they are added.

  alias Reckon.{Language, Locales, Token}

  @signs [:plus, :minus]
  @clock [:hour, :minute, :second]

  @doc false
  @spec group([Token.t()], Locales.tag()) :: [Token.t()]
  def group(tokens, locale) do
    to = Language.get(:times_of_day_to, Locales.language(locale), [])

    if added?(tokens, to) do
      grouped(tokens, nil, to)
    else
      tokens
    end
  end

  # Whether one of the ranges comes after a sign.
  defp added?([%Token{kind: :operator, value: sign} | rest], to) when sign in @signs do
    match?({:ok, _range, _rest}, range(rest, sign, to)) or added?(rest, to)
  end

  defp added?([_token | rest], to) do
    added?(rest, to)
  end

  defp added?([], _to) do
    false
  end

  defp grouped([token | rest] = tokens, before, to) do
    case range(tokens, before, to) do
      {:ok, range, rest} ->
        [bracket(:lparen)] ++ range ++ [bracket(:rparen) | grouped(rest, :range, to)]

      :error ->
        [token | grouped(rest, sign(token), to)]
    end
  end

  defp grouped([], _before, _to) do
    []
  end

  defp sign(%Token{kind: :operator, value: value}) when value in @signs do
    value
  end

  defp sign(_token) do
    :another
  end

  # The words before a time are part of its range: `de las 9:00 a las 12:00`.
  defp range(tokens, before, to) when before in [nil | @signs] do
    with {:ok, opening, one, rest} <- time(tokens),
         {:ok, link, rest} <- link(rest, before, to),
         {:ok, article, another, rest} <- time(rest) do
      {:ok, opening ++ [one, link] ++ article ++ [another], rest}
    end
  end

  defp range(_tokens, _before, _to) do
    :error
  end

  defp time(tokens) do
    {words, rest} = Enum.split_while(tokens, &word?/1)

    case rest do
      [%Token{} = time | rest] when length(words) <= 2 -> clock(words, time, rest)
      _no_time -> :error
    end
  end

  defp clock(words, time, rest) do
    if clock?(time) do
      {:ok, words, time, rest}
    else
      :error
    end
  end

  defp word?(%Token{kind: kind, value: value}) do
    kind == :word or {kind, value} == {:keyword, :of}
  end

  defp link([%Token{kind: :keyword, value: :to} = link | rest], _before, _to) do
    {:ok, link, rest}
  end

  # `9:00 - 12:30 + 13:00 - 17:00`, and not `17:00 - 9:00 - 1:00`.
  defp link([%Token{kind: :operator, value: :minus} = link | rest], before, _to)
       when before != :minus do
    {:ok, link, rest}
  end

  # `dalle 9 alle 12 + dalle 13 alle 17`
  defp link([%Token{kind: :word} = link | rest], _before, to) do
    if String.downcase(link.source) in to do
      {:ok, %{link | kind: :keyword, value: :to}, rest}
    else
      :error
    end
  end

  defp link(_tokens, _before, _to) do
    :error
  end

  defp clock?(%Token{kind: :temporal, value: %{hour: _hour} = value}) do
    value
    |> Map.keys()
    |> Enum.all?(&(&1 in @clock))
  end

  defp clock?(_token) do
    false
  end

  defp bracket(side) do
    Token.new(:operator, side, "")
  end
end
