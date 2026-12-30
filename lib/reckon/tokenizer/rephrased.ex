defmodule Reckon.Tokenizer.Rephrased do
  @moduledoc false

  # What a language says in a way of its own, written in one that is read: `dell'anno`
  # as `del' anno`, `un lunedì sì e uno no` as `ogni 2 lunedì`, and `what time is it` as
  # `now`. The language says which in its table `:rephrased`, as pairs of a pattern and
  # what stands in place of it.
  #
  # It is the first thing to reach for in a new language, since nothing outside of the
  # language's own module changes. `\\1` in what is written is the first group of the
  # pattern. Two that overlap are settled for the one that begins first.

  alias Reckon.{Language, Locales, Plain}
  alias Reckon.Temporal.ClockWords
  alias Reckon.Tokenizer.{Spelled, WeekHours}

  @doc false
  @spec replaced(String.t(), Locales.tag()) :: {String.t(), [Plain.replacement()]}
  def replaced(text, locale) do
    rephrased = Language.get(:rephrased, Locales.language(locale), [])

    replacements =
      for {pattern, plainer} <- rephrased,
          [{start, length} | groups] <- Regex.scan(pattern, text, return: :index) do
        {start, length, filled(plainer, groups, text)}
      end

    replacements =
      replacements ++
        WeekHours.replacements(text, locale) ++ ClockWords.late_minutes(text, locale)

    # OTP 27 finds a pattern that matches nothing after its `\K` twice in one place.
    replacements
    |> Enum.uniq()
    |> Enum.sort()
    |> Spelled.written(text)
  end

  defp filled(plainer, groups, text) do
    groups
    |> Enum.with_index(1)
    |> Enum.reduce(plainer, fn {{start, length}, number}, filled ->
      String.replace(filled, "\\#{number}", binary_part(text, max(start, 0), length))
    end)
  end
end
