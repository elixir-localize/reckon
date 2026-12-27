defmodule Reckon.Tokenizer.UnknownTargets do
  @moduledoc false

  # `100 EUR in bananas` and `5 miles in kilometrs`, which ask for something
  # that is no unit and no currency. Passing over the word would answer with
  # what was to be converted, as though nothing had been asked.
  #
  # But `$20 in tips` and `5 km in rain` are remarks, and nothing in the word
  # says so. Two things do say that a conversion was meant: a word one slip away
  # from a unit or a currency, and money written with its code at the head of
  # the line, which is how a conversion is asked for and hardly how a tip is
  # noted.

  alias Reckon.{Lexicon, Locales, Token}

  # `dolars` is 0.95 from `dollars` and `celcius` 0.90 from `celsius`. Shorter
  # words are too near one another to tell, as `paint` is to `pint`.
  @near 0.9
  @shortest_slip 6

  # The words that make a day a working one, on either side of it.
  @working ~w(work working business ouvrables ouvrés ouvrable ouvré laborables laborable
    hábiles hábil)

  @working_days ~w(Arbeitstagen Arbeitstage Werktagen Werktage workdays weekdays 営業日 平日)

  # A metric horsepower, which no unit here is.
  @horses ~w(PS ps)

  @code ~r/(?:^|[^\p{L}])\p{Lu}{3}(?:$|[^\p{L}])/u

  @doc false
  @spec check([Token.t()], MapSet.t(String.t()), Locales.tag()) ::
          :ok | {:error, {:unknown_target, String.t(), String.t() | nil}}
  def check(tokens, variables, locale) do
    {before, rest} = Enum.split_while(tokens, &(&1.kind != :keyword or &1.value != :to))

    if amount?(before) do
      target(rest, before, variables, locale)
    else
      :ok
    end
  end

  # `500 hours in work days`, which nobody has said the length of.
  defp target(
         [_to, %Token{} = first, %Token{} = second | _rest] = tokens,
         before,
         variables,
         locale
       ) do
    if working?(first, second) or working?(second, first) do
      {:error, {:unknown_target, first.source <> " " <> second.source, nil}}
    else
      unknown_word(tokens, before, variables, locale)
    end
  end

  # `500 Stunden in Arbeitstagen`
  defp target([_to, %Token{source: word}], _before, _variables, _locale)
       when word in @working_days do
    {:error, {:unknown_target, word, nil}}
  end

  defp target([_to, %Token{source: word}], [_ | _] = before, _variables, _locale)
       when word in @horses do
    if match?(%Token{kind: :unit}, List.last(before)) do
      {:error, {:unknown_target, word, nil}}
    else
      :ok
    end
  end

  defp target(tokens, before, variables, locale) do
    unknown_word(tokens, before, variables, locale)
  end

  defp working?(%Token{source: word}, %Token{kind: :unit, value: "day"}) do
    String.downcase(word) in @working
  end

  defp working?(_word, _unit) do
    false
  end

  defp unknown_word([_to, %Token{kind: :word, source: word} | rest], before, variables, locale) do
    if ends?(rest) and unknown?(word, variables) do
      refuse(near(word, locale), word, asked?(before, word, locale))
    else
      :ok
    end
  end

  defp unknown_word(_tokens, _before, _variables, _locale) do
    :ok
  end

  defp refuse(nil, _word, false) do
    :ok
  end

  defp refuse(near, word, _asked?) do
    {:error, {:unknown_target, word, near}}
  end

  defp amount?(tokens) do
    Enum.any?(tokens, &(&1.kind in [:number, :money]))
  end

  defp unknown?(word, variables) do
    Regex.match?(~r/^\p{L}/u, word) and not MapSet.member?(variables, word)
  end

  defp ends?([]) do
    true
  end

  defp ends?([%Token{kind: :operator, value: value} | _rest]) do
    value not in [:comma, :lparen]
  end

  # `100 EUR をバナナに`.
  defp ends?([%Token{kind: :word, source: "に"}]) do
    true
  end

  defp ends?(_more) do
    false
  end

  # `100 EUR in bananas`, and not `spent 100 EUR in food` or `100 EUR in cash`.
  # A capital is a name, `20 EUR in Lidl`, except in German, where every noun
  # has one.
  defp asked?(before, word, locale) do
    Enum.any?(before, &coded?/1) and not Enum.any?(before, &(&1.kind == :word)) and
      not Lexicon.money_form?(word, locale) and not name?(word, locale)
  end

  defp name?(word, locale) do
    Locales.language(locale) != :de and Regex.match?(~r/^\p{Lu}/u, word)
  end

  defp coded?(%Token{kind: :money, source: source}) do
    Regex.match?(@code, source)
  end

  defp coded?(_token) do
    false
  end

  # The name one slip away from a word, or `nil`.
  defp near(word, locale) do
    word = String.downcase(word)

    if String.length(word) >= @shortest_slip and not Lexicon.money_form?(word, locale) do
      near_currency(word, locale) || near_unit(word)
    end
  end

  defp near_currency(word, locale) do
    locale
    |> Lexicon.currency_nouns()
    |> Map.values()
    |> List.flatten()
    |> Enum.filter(&(same_start?(&1, word) and String.jaro_distance(&1, word) >= @near))
    |> Enum.max_by(&String.jaro_distance(&1, word), fn -> nil end)
  end

  defp near_unit(word) do
    word
    |> Unity.Aliases.suggest(threshold: @near, max_results: 3)
    |> Enum.map(fn {name, _distance} -> name end)
    |> Enum.find(&same_start?(&1, word))
  end

  # `monthly` is a word made from `month`, and no slip.
  defp same_start?(name, word) do
    String.first(name) == String.first(word) and not String.starts_with?(word, name)
  end
end
