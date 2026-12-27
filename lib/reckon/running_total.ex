defmodule Reckon.RunningTotal do
  @moduledoc false

  # `10% of total`, `total / 3` and `合計の10%`: the sum of the lines above, as a
  # value in a line of its own. `total` alone on a line is an aggregate, and is
  # `Reckon.Sheet`'s; `total: €50` and `total €50` are labels.

  alias Reckon.{Lexicon, Locales}

  # What goes before a value that a sum is done with.
  @before %{
    en: "of|of the|of our|on|on the|off|off the|from|plus|minus|times|split|divide|share",
    de: "von|vom|von der|der|auf|auf die|plus|minus|mal|teile",
    fr: "de|du|de la|sur|sur le|sur la|plus|moins|fois|partager|diviser",
    es: "de|del|de la|sobre|sobre el|sobre la|más|menos|por|dividir|repartir",
    ja: ""
  }

  # What goes after one.
  @following %{
    en: "split|shared|divided|between|among|plus|minus|less|times|in|per|with|as",
    de: "geteilt|aufgeteilt|durch|auf|zwischen|plus|minus|mal|in|pro|mit",
    fr: "divisé|divisée|partagé|partagée|entre|plus|moins|fois|en|par|avec",
    es: "dividido|dividida|repartido|entre|más|menos|por|en|con",
    ja: "の|を|から|に|×"
  }

  @doc false
  # The word for the total, as it is written, where a sum is done with it.
  @spec word(String.t(), Locales.tag(), [String.t()]) :: {:ok, String.t()} | :error
  def word(source, locale, names) do
    language = Locales.language(locale)

    locale
    |> Lexicon.totals()
    |> Enum.find_value(:error, &operand(&1, source, language, names))
  end

  defp operand(word, source, language, names) do
    # `week total + 1` is of a name with the word in it.
    declared? = Enum.any?(names, &named?(String.downcase(&1), word, String.downcase(source)))

    case parts(source, word, language) do
      {:ok, before, written, following} ->
        if not declared? and summed?(before, following, language) do
          {:ok, written}
        end

      :error ->
        nil
    end
  end

  defp named?(name, word, source) do
    name == word or (String.contains?(name, word) and String.contains?(source, name))
  end

  # The line around the word, which stands alone in a language with spaces.
  defp parts(source, word, language) do
    word = Regex.escape(word)

    pattern =
      if language == :ja do
        ~r/^(.*?)(#{word})(.*)$/su
      else
        ~r/^(.*?)(?<![\p{L}\p{N}_-])(#{word})(?![\p{L}\p{N}_])(.*)$/isu
      end

    case Regex.run(pattern, source, capture: :all_but_first) do
      [before, written, following] -> {:ok, before, written, following}
      nil -> :error
    end
  end

  defp summed?(before, following, language) do
    Regex.match?(~r/[-+*×\/÷(−]\s*$/u, before) or
      Regex.match?(~r/^\s*[-+*×\/÷−^]/u, following) or
      said?(~r/(?:^|\s)(?:#{@before[language]})\s+$/iu, before, language) or
      followed?(following, language)
  end

  defp said?(_pattern, _before, :ja) do
    false
  end

  defp said?(pattern, before, _language) do
    Regex.match?(pattern, before)
  end

  defp followed?(following, :ja) do
    Regex.match?(~r/^\s*(?:#{@following[:ja]})/u, following)
  end

  defp followed?(following, language) do
    Regex.match?(~r/^\s+(?:#{@following[language]})(?!\p{L})/iu, following)
  end
end
