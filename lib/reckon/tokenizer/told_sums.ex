defmodule Reckon.Tokenizer.ToldSums do
  @moduledoc false

  # A sum told as something to do: `add 3 to 4`, `subtract 3 from 10`,
  # `multipliziere 3 mit 4`, `resta 3 de 10`, `3と4を足す`.
  #
  # What is taken away is said first, so the two change places. That is done as
  # the line is parsed, and not in its tokens, which a highlighter reads in the
  # order they are written.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Locales, Token}

  @amounts [:number, :money, :unit, :percentage, :line_ref, :temporal, :duration]

  # `add 10% to $50` is $50 and a tenth of it.
  @onto Language.words(:told_sums_onto)

  # `3と4を足す`, whose verb is last.
  @japanese %{
    "足す" => :plus,
    "たす" => :plus,
    "足した" => :plus,
    "掛ける" => :times,
    "かける" => :times
  }

  # `10より3多い`
  @japanese_compared %{
    "多い" => :plus,
    "大きい" => :plus,
    "少ない" => :minus,
    "小さい" => :minus
  }

  @doc false
  @spec arrange([Token.t()], Locales.tag()) :: [Token.t()]
  def arrange(tokens, locale) do
    language = Locales.language(locale)

    if trait?(language, :particles) do
      japanese(tokens)
    else
      with :error <- compared(tokens, Language.fetch!(:told_sums_compared, language)) do
        told(tokens, Language.fetch!(:told_sums_told, language))
      end
    end
  end

  # A percentage more than an amount is a question of its own.
  defp compared(tokens, phrases) do
    {first, rest} = Enum.split_while(tokens, &compared?/1)
    {words, second} = Enum.split_while(rest, &(not compared?(&1)))
    said = Enum.map_join(words, " ", &String.downcase(&1.source))

    if is_map_key(phrases, said) and two?(first, second) and Enum.all?(second, &compared?/1) do
      in_order({:turned, Map.fetch!(phrases, said)}, first, hd(words), second)
    else
      :error
    end
  end

  defp compared?(%Token{kind: kind}) do
    kind in [:number, :money, :unit]
  end

  defp told([%Token{source: verb} | rest] = tokens, sums) do
    verb = String.downcase(verb)

    case Enum.find(sums, fn {verbs, _between, _sum} -> verb in verbs end) do
      {_verbs, between, sum} -> apart(rest, between, sum, tokens)
      nil -> tokens
    end
  end

  defp told([], _sums) do
    []
  end

  defp apart(rest, between, sum, tokens) do
    {first, rest} = Enum.split_while(rest, &(String.downcase(&1.source) not in between))

    {word, second} = Enum.split(rest, 1)
    {second, after_sum} = Enum.split_while(second, &amount?/1)

    if two?(first, second) and Enum.all?(first, &amount?/1) do
      in_order(sum, first, hd(word), second) ++ after_sum
    else
      tokens
    end
  end

  defp two?(first, second) do
    match?([_ | _], first) and match?([_ | _], second)
  end

  defp in_order({:turned, operator}, first, word, second) do
    second ++ [operator(word, operator) | first]
  end

  defp in_order(operator, first, word, second) do
    if operator == :plus and String.downcase(word.source) in @onto do
      in_order({:turned, operator}, first, word, second)
    else
      first ++ [operator(word, operator) | second]
    end
  end

  defp japanese([first, %Token{source: "と"} = word, second, %Token{source: "を"}, verb | rest])
       when is_map_key(@japanese, verb.source) do
    [first, operator(word, Map.fetch!(@japanese, verb.source)), second | rest]
  end

  defp japanese([%Token{} = first, %Token{source: "より"} = word, second, %Token{source: said}])
       when is_map_key(@japanese_compared, said) and second.kind != :percentage do
    [first, operator(word, Map.fetch!(@japanese_compared, said)), second]
  end

  defp japanese(tokens) do
    tokens
  end

  defp operator(word, value) do
    %{word | kind: :operator, value: value, alternatives: []}
  end

  defp amount?(%Token{kind: kind}) do
    kind in @amounts
  end
end
