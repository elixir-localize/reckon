defmodule Reckon.Listed do
  @moduledoc false

  # A list of values and what is wanted of them: `average of 10, 20 and 30`, `the
  # sum of $5 and $7`, `el máximo de 3, 7 y 5`, `10と20と30の平均`.
  #
  # The values are numbers, amounts of money and quantities. `Reckon.Aggregate`
  # works out the answer, as it does for the lines of a sheet.

  alias Reckon.{Lexicon, Locales, Token}

  # Before the word for what is wanted.
  @openings %{
    en: ~w(the what what's is calculate find),
    de: ~w(der die das was ist wie hoch),
    fr: ~w(la le quelle quel est calculer),
    es: ~w(el la cuál cuánto es calcular),
    ja: []
  }

  # Between the word and the values.
  @of ~w(of from between von aus zwischen de des entre)

  @products %{
    en: "product",
    de: "produkt",
    fr: "produit",
    es: "producto",
    ja: "積"
  }

  # A comma, `and`, and what Japanese lists things with.
  @separators [:comma, :list, :intersect]

  @doc false
  @spec match([Token.t()], keyword()) :: {:ok, tuple()} | :error
  def match(tokens, options) do
    locale = Keyword.fetch!(options, :locale)
    language = Locales.language(locale)
    tokens = Enum.reject(tokens, &(&1.source in ["?", "？", "="]))

    with {:ok, wanted, values} <- wanted(tokens, language, locale),
         {:ok, nodes} <- listed(values, []) do
      together(wanted, nodes)
    end
  end

  # Whether a line lists values, so that `10 km and 600 m` in it are two.
  @doc false
  @spec listed?([Token.t()], Locales.tag()) :: boolean()
  def listed?(tokens, locale) do
    match?({:ok, _wanted, _values}, wanted(tokens, Locales.language(locale), locale))
  end

  # `10と20と30の平均`
  defp wanted(tokens, :ja, locale) do
    index = Enum.find_index(tokens, &(&1.value == :of_reversed))

    if is_nil(index) do
      :error
    else
      {values, [_of | words]} = Enum.split(tokens, index)
      name = Enum.map_join(words, & &1.source)

      with {:ok, wanted} <- named(String.trim_trailing(name, "は"), :ja, locale) do
        {:ok, wanted, values}
      end
    end
  end

  defp wanted(tokens, language, locale) do
    openings = Map.fetch!(@openings, language)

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
    if name == Map.fetch!(@products, language) do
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
      {:ok, {:neg, value}, rest}
    end
  end

  defp one([%Token{kind: :number} = number, %Token{kind: :unit} = unit | rest]) do
    {:ok, {:binary, :mul, {:number, number.value}, {:unit, unit.value}}, rest}
  end

  defp one([%Token{kind: kind, value: value} | rest]) when kind in [:number, :money] do
    {:ok, {kind, value}, rest}
  end

  defp one(_tokens) do
    :error
  end

  defp together(:product, [first | rest]) do
    {:ok, Enum.reduce(rest, first, &{:binary, :mul, &2, &1})}
  end

  defp together(wanted, nodes) do
    {:ok, {:aggregate, wanted, nodes}}
  end

  defp spoken(%Token{source: source}) do
    String.downcase(source)
  end
end
