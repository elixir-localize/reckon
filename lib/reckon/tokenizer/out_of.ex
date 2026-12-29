defmodule Reckon.Tokenizer.OutOf do
  @moduledoc false

  # `30 out of 120`, `30 von 120`, `30 sur 120` and `120のうち30` ask how large a
  # part the first is, and are answered in percent.
  #
  # The line has to begin with the first of the two, but in English: `page 3 sur
  # 10` and `Kapitel 3 von 12` are where something is. What follows the second is
  # what is counted, `30 out of 120 people`.
  #
  # The words become one operator that `Reckon.Inversion` reads.

  import Reckon.Language, only: [said?: 3, trait?: 2]

  alias Reckon.{Language, Locales, Token}

  # `10 m sur 12 m` is how large a room is.
  @sides ~w(meter centimeter millimeter kilometer foot inch yard)

  # Words that may be before the first.
  @plainly Language.words(:out_of_plainly)

  @doc false
  @spec arrange([Token.t()], Locales.tag()) :: [Token.t()]
  def arrange(tokens, locale) do
    language = Locales.language(locale)

    Enum.find_value(Language.fetch!(:out_of_words, language), tokens, fn words ->
      arranged(tokens, words, language)
    end)
  end

  defp arranged(tokens, words, language) do
    index = index_of(tokens, words, language)

    if is_nil(index) do
      nil
    else
      {first, rest} = Enum.split(tokens, index)
      {said, second} = Enum.split(rest, length(words))

      together(first_amount(first, words, language), said, {first, second})
    end
  end

  defp index_of(tokens, words, language) do
    said = Enum.map(tokens, &spoken(&1, language))

    Enum.find(1..(length(tokens) - length(words))//1, fn index ->
      Enum.slice(said, index, length(words)) == words
    end)
  end

  # `120人中30人`, whose counter is one word with what follows it.
  defp spoken(%Token{kind: :word, source: source}, language) do
    case Language.fetch(:out_of_in_a_word, language) do
      {:ok, pattern} -> last_in(Regex.run(pattern, source), source)
      :error -> String.downcase(source)
    end
  end

  defp spoken(%Token{source: source}, _language) do
    String.downcase(source)
  end

  defp last_in([_word, last], _source) do
    last
  end

  defp last_in(nil, source) do
    String.downcase(source)
  end

  defp together({:ok, kind, []}, said, {first, second}) do
    case amount(second) do
      {:ok, ^kind, rest} ->
        if words?(rest) do
          first ++ [operator(said) | second]
        end

      _another_kind ->
        nil
    end
  end

  defp together(_no_amount, _said, _sides) do
    nil
  end

  defp first_amount(tokens, @plainly, _language) do
    tokens
    |> Enum.drop_while(&(&1.kind == :word))
    |> amount()
  end

  # `120人中30人`
  defp first_amount(tokens, _words, language) when trait?(language, :particles) do
    with {:ok, kind, rest} <- amount(tokens) do
      {:ok, kind, Enum.reject(rest, &(&1.kind == :word))}
    end
  end

  defp first_amount([_number, %Token{kind: :unit, value: unit}], words, language)
       when unit in @sides and said?(language, words, :out_of_by) do
    :error
  end

  defp first_amount(tokens, _words, _language) do
    amount(tokens)
  end

  # A value, what kind it is, and what comes after it.
  defp amount([%Token{kind: :number}, %Token{kind: :unit} | rest]) do
    {:ok, :measure, rest}
  end

  defp amount([%Token{kind: kind} | rest]) when kind in [:number, :money] do
    {:ok, kind, rest}
  end

  defp amount(_tokens) do
    :error
  end

  defp words?(tokens) do
    Enum.all?(tokens, &(&1.kind == :word))
  end

  defp operator(said) do
    source = Enum.map_join(said, " ", & &1.source)

    Token.covering(Token.new(:operator, :out_of, source), said)
  end
end
