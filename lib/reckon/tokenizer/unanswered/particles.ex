defmodule Reckon.Tokenizer.Unanswered.Particles do
  @moduledoc false

  # What a number stands beside where it is about the days and times of a line, and is no
  # part of a remark, as that of `room 5` is.

  alias Almanac.Weekdays
  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Temporal.Recurrence.Lasting

  # Words before a number that is no part of a remark.
  @particles ~w(times_of_day_from times_of_day_to times_of_day_at left_out_in from_day_in_year)a

  @doc false
  @spec beside_days?(Token.t() | nil, Locales.tag()) :: boolean()
  def beside_days?(nil, _locale) do
    true
  end

  def beside_days?(%Token{kind: kind} = token, locale) do
    kind in [:temporal, :unit, :operator, :number, :zone] or of_days?(token, locale)
  end

  @doc false
  @spec leads_on?([Token.t()], Locales.tag()) :: boolean()
  def leads_on?([], _locale) do
    true
  end

  # The `ore` of `3 ore dopo ogni lunedì` is said of a time as well.
  def leads_on?([%Token{kind: :unit} | _rest], _locale) do
    false
  end

  def leads_on?([%Token{kind: kind, value: value} = token | _rest], locale) do
    kind == :temporal or value in [:minus, :to] or of_days?(token, locale) or
      String.downcase(token.source) in Lexicon.on_day(locale)
  end

  # `every`, the `times` of `3 times`, and a weekday that a line that repeats has as a word.
  defp of_days?(%Token{kind: kind, source: source}, locale) do
    (kind == :word and match?({:ok, _weekday}, Weekdays.resolve(source, locale))) or
      Lexicon.every?(String.downcase(source), locale) or Lasting.counting?(source, locale) or
      particle?(String.downcase(source), Locales.language(locale))
  end

  @doc false
  # The `nel` of `nel 2027`.
  @spec particle?(String.t(), atom()) :: boolean()
  def particle?(word, language) do
    Enum.any?(@particles, &(word in Language.get(&1, language, []))) or
      Enum.any?(Language.get(:times_of_day_open, language, []), &(List.last(&1) == word))
  end
end
