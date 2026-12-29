defmodule Reckon.Listed do
  @moduledoc false

  # A list of values and what is wanted of them: `average of 10, 20 and 30`, `the
  # sum of $5 and $7`, `el máximo de 3, 7 y 5`, `10と20と30の平均`.
  #
  # The values are numbers, amounts of money and quantities. `Reckon.Aggregate`
  # works out the answer, as it does for the lines of a sheet.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales, Said, Token}
  alias Reckon.Tree.Build

  # Between the word and the values.
  @of Language.words(:listed_of)

  # A comma, `and`, and what Japanese lists things with.
  @separators [:comma, :list, :intersect]

  @doc false
  @spec match([Token.t()], keyword()) :: {:ok, tuple()} | :error
  def match(tokens, options) do
    locale = Keyword.fetch!(options, :locale)
    language = Locales.language(locale)
    tokens = Enum.reject(tokens, &(&1.source in ["?", "？", "="]))

    with {:ok, wanted, values} <- wanted(tokens, language, locale),
         {:ok, nodes} <- values(values, language) do
      together(wanted, nodes)
    end
  end

  defp values(tokens, language) do
    with :error <- through(tokens, language) do
      listed(tokens, [])
    end
  end

  # `sum of 1 to 10`, `sum of the numbers from 1 to 10`, `1から10までの合計`
  defp through([%Token{} = from, %Token{said: :from}, %Token{} = to | rest], language)
       when trait?(language, :particles) do
    if Enum.all?(rest, &(&1.said == :until)) do
      whole_numbers(from, to)
    else
      :error
    end
  end

  defp through(tokens, language) do
    words = Language.fetch!(:listed_numbers, language)

    case Enum.drop_while(tokens, &(spoken(&1) in words)) do
      [%Token{} = from, %Token{value: :to}, %Token{} = to] -> whole_numbers(from, to)
      _another -> :error
    end
  end

  defp whole_numbers(%Token{kind: :number, value: from}, %Token{kind: :number, value: to})
       when is_integer(from) and is_integer(to) and from < to do
    {:ok, {:through, from, to}}
  end

  # `del 1 al 10`, which Spanish says of days too.
  defp whole_numbers(%Token{value: %{day: from} = first}, %Token{value: %{day: to} = last})
       when map_size(first) == 2 and map_size(last) == 2 and from < to do
    {:ok, {:through, from, to}}
  end

  defp whole_numbers(_from, _to) do
    :error
  end

  # Whether a line lists values, so that `10 km and 600 m` in it are two.
  @doc false
  @spec listed?([Token.t()], Locales.tag()) :: boolean()
  def listed?(tokens, locale) do
    match?({:ok, _wanted, _values}, wanted(tokens, Locales.language(locale), locale))
  end

  # `10と20と30の平均`
  defp wanted(tokens, language, locale) when trait?(language, :particles) do
    index = Enum.find_index(tokens, &(&1.value == :of_reversed))

    if is_nil(index) do
      :error
    else
      {values, [_of | words]} = Enum.split(tokens, index)
      name = Enum.map_join(words, & &1.source)

      with {:ok, wanted} <- named(Said.without_last(name, :topic, language), language, locale) do
        {:ok, wanted, values}
      end
    end
  end

  defp wanted(tokens, language, locale) do
    openings = Language.fetch!(:listed_openings, language)

    case Enum.drop_while(tokens, &(spoken(&1) in openings)) do
      [%Token{} = name, %Token{} = of | values] ->
        with {:ok, wanted} <- named_of(name, of, language, locale) do
          {:ok, wanted, values}
        end

      _another ->
        :error
    end
  end

  defp named_of(name, of, language, locale) do
    if spoken(of) in @of do
      named(spoken(name), language, locale)
    else
      :error
    end
  end

  defp named(name, language, locale) do
    if name == Language.fetch!(:listed_products, language) do
      {:ok, :product}
    else
      case Lexicon.aggregate(name, locale) do
        {:ok, :count} -> :error
        found -> found
      end
    end
  end

  defp listed(tokens, read) do
    with {:ok, value, rest} <- one(tokens) do
      following(rest, [value | read])
    end
  end

  defp following([], [_last, _another | _more] = read) do
    {:ok, Enum.reverse(read)}
  end

  # `3, 4, and 5`
  defp following([%Token{value: first}, %Token{value: second} | rest], read)
       when first in @separators and second in @separators do
    listed(rest, read)
  end

  defp following([%Token{value: separator} | rest], read) when separator in @separators do
    listed(rest, read)
  end

  defp following(_tokens, _read) do
    :error
  end

  defp one([%Token{value: :minus} | rest]) do
    with {:ok, value, rest} <- one(rest) do
      {:ok, Build.negated(value), rest}
    end
  end

  defp one([%Token{kind: :number} = number, %Token{kind: :unit} = unit | rest]) do
    {:ok, Build.quantity(number.value, unit.value), rest}
  end

  defp one([%Token{kind: kind, value: value} | rest]) when kind in [:number, :money] do
    {:ok, Build.amount(value), rest}
  end

  defp one(_tokens) do
    :error
  end

  # `7 factorial` says the product.
  defp together(:product, {:through, _from, _to}) do
    :error
  end

  defp together(:product, [first | rest]) do
    {:ok, Enum.reduce(rest, first, &Build.operation(:mul, &2, &1))}
  end

  defp together(wanted, nodes) do
    {:ok, {:aggregate, wanted, nodes}}
  end

  defp spoken(%Token{source: source}) do
    String.downcase(source)
  end
end
