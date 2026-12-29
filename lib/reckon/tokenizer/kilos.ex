defmodule Reckon.Tokenizer.Kilos do
  @moduledoc false

  # `キロ`, which is a kilometre in `時速80キロ` and a kilogram in `体重70キロ`.
  #
  # What it is has to be somewhere in the line: another length or weight, a
  # speed, or a word for one of them. Where nothing says, or both do, the line
  # is refused with the two to choose from, since `5キロ` as a plain 5 would
  # lose what was written.

  import Reckon.Language, only: [trait?: 2]

  alias Localize.Unit
  alias Reckon.{Language, Lexicon, Locales, Token}

  @words Language.words(:kilo_word)

  @doc false
  @spec mark([Token.t()], Locales.tag()) :: [Token.t()]
  def mark(tokens, locale) do
    if trait?(Locales.language(locale), :kanji) and Enum.any?(tokens, &kilo?/1) do
      tokens
      |> kinds(locale)
      |> as_unit(tokens)
    else
      tokens
    end
  end

  @doc false
  @spec check([Token.t()], MapSet.t(String.t())) ::
          :ok | {:error, {:several_units, String.t(), String.t(), String.t()}}
  def check(tokens, variables) do
    counted? =
      tokens
      |> Enum.zip(Enum.drop(tokens, 1))
      |> Enum.any?(fn {number, word} -> number.kind == :number and kilo?(word) end)

    word = Enum.find_value(tokens, &(kilo?(&1) && &1.source))

    if counted? and not MapSet.member?(variables, word) do
      {:error, {:several_units, word, "km", "kg"}}
    else
      :ok
    end
  end

  defp kilo?(%Token{kind: :word, source: source}) do
    source in @words
  end

  defp kilo?(_token) do
    false
  end

  defp as_unit([unit], tokens) do
    Enum.map(tokens, fn token ->
      if kilo?(token) do
        %{token | kind: :unit, value: unit}
      else
        token
      end
    end)
  end

  defp as_unit(_none_or_both, tokens) do
    tokens
  end

  defp kinds(tokens, locale) do
    tokens
    |> Enum.flat_map(&kind(&1, locale))
    |> Enum.concat(speed(tokens))
    |> Enum.uniq()
  end

  defp kind(%Token{kind: :unit, value: unit}, _locale) do
    cond do
      same_kind?(unit, "kilometer") or same_kind?(unit, "kilometer-per-hour") -> ["kilometer"]
      same_kind?(unit, "kilogram") -> ["kilogram"]
      true -> []
    end
  end

  defp kind(%Token{kind: :word, source: source}, locale) do
    Lexicon.kilo_of(source, locale)
  end

  defp kind(_token, _locale) do
    []
  end

  # `80キロ/時`.
  defp speed([%Token{} = kilo, %Token{value: role}, %Token{kind: :unit, value: unit} | rest])
       when role in [:divide, :per] do
    if kilo?(kilo) and same_kind?(unit, "hour") do
      ["kilometer"]
    else
      speed(rest)
    end
  end

  defp speed([_token | rest]) do
    speed(rest)
  end

  defp speed([]) do
    []
  end

  defp same_kind?(unit, other) do
    case Unit.new(1, unit) do
      {:ok, one} -> match?({:ok, _converted}, Unit.convert(one, other))
      {:error, _reason} -> false
    end
  end
end
