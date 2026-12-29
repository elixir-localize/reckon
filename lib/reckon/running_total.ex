defmodule Reckon.RunningTotal do
  @moduledoc false

  # `10% of total`, `total / 3` and `合計の10%`: the sum of the lines above, as a
  # value in a line of its own. `total` alone on a line is an aggregate, and is
  # `Reckon.Sheet`'s; `total: €50` and `total €50` are labels.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Lexicon, Locales}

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
      if trait?(language, :unspaced) do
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
      said?(
        ~r/(?:^|\s)(?:#{Language.get(:running_total_before, language)})\s+$/iu,
        before,
        language
      ) or
      followed?(following, language)
  end

  defp said?(_pattern, _before, language) when trait?(language, :particles) do
    false
  end

  defp said?(pattern, before, _language) do
    Regex.match?(pattern, before)
  end

  defp followed?(following, language) when trait?(language, :particles) do
    Regex.match?(~r/^\s*(?:#{Language.get(:running_total_following, language)})/u, following)
  end

  defp followed?(following, language) do
    Regex.match?(
      ~r/^\s+(?:#{Language.get(:running_total_following, language)})(?!\p{L})/iu,
      following
    )
  end
end
