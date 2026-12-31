defmodule Reckon.Tokenizer.Rephrased do
  @moduledoc false

  # What a language says in a way of its own, written in one that is read: `dell'anno`
  # as `del' anno`, `un lunedì sì e uno no` as `ogni 2 lunedì`, and `what time is it` as
  # `now`. The language says which in its table `:rephrased`, as pairs of a pattern and
  # what stands in place of it.
  #
  # It is the first thing to reach for in a new language, since nothing outside of the
  # language's own module changes. `\\1` in what is written is the first group of the
  # pattern, and `\\+2` the second as the hour that a meeting ends, five in the afternoon where
  # the first is nine. Two that overlap are settled for the one that begins first.

  alias Reckon.{Language, Locales, Plain}
  alias Reckon.Temporal.ClockWords
  alias Reckon.Tokenizer.{ClockDays, DayHours, Spelled, WeekHours}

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
        DayHours.replacements(text, locale) ++ ClockWords.late_minutes(text, locale)

    # OTP 27 finds a pattern that matches nothing after its `\K` twice in one place. The days
    # of a week are written as a whole, before any name among them.
    text
    |> WeekHours.replacements(locale)
    |> Enum.concat(ClockDays.replacements(text, locale))
    |> Enum.concat(replacements |> Enum.uniq() |> Enum.sort())
    |> Enum.sort_by(&elem(&1, 0))
    |> Spelled.written(text)
  end

  defp filled(plainer, groups, text) do
    groups
    |> Enum.with_index(1)
    |> Enum.reduce(ending(plainer, groups, text), fn {{start, length}, number}, filled ->
      String.replace(filled, "\\#{number}", binary_part(text, max(start, 0), length))
    end)
  end

  defp ending(plainer, [from, until], text) do
    String.replace(plainer, "\\+2", fn _group ->
      Integer.to_string(until(hour(from, text), hour(until, text)))
    end)
  end

  defp ending(plainer, _groups, _text) do
    plainer
  end

  defp hour({start, length}, text) do
    case Integer.parse(binary_part(text, max(start, 0), length)) do
      {hour, _rest} -> hour
      :error -> 0
    end
  end

  defp until(from, until) when from in 7..12 and until in 1..6 do
    until + 12
  end

  defp until(_from, until) do
    until
  end
end
