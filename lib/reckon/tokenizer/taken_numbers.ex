defmodule Reckon.Tokenizer.TakenNumbers do
  @moduledoc false

  # A number that a date or a time ends in and that belongs to what comes next:
  # `June 5 at 20 dollars` and `Friday at 20 people` are no eight in the evening,
  # and `June 5, 30 km/h` is not in 2030. The line is refused.

  alias Reckon.{Currency, Locales, Token}

  @people ~w(people persons guests adults kids children
    personen leute gäste kinder erwachsene
    personnes invités enfants adultes
    personas invitados niños adultos)

  @last_number ~r/(?<![\d:.,\/-])\d{1,2}$/u
  @listed_year ~r/\d,\s*\d{2}$/u
  @short_year ~r/\D\s\d{2}$/u

  @doc false
  @spec refuse([Token.t()], Locales.tag()) :: [Token.t()]
  def refuse([%Token{kind: :temporal} = moment, %Token{} = next | rest], locale) do
    if taken?(moment, next, locale) do
      [%{moment | kind: :malformed}, next | rest]
    else
      [moment | refuse([next | rest], locale)]
    end
  end

  def refuse([token | rest], locale) do
    [token | refuse(rest, locale)]
  end

  def refuse([], _locale) do
    []
  end

  defp taken?(%Token{value: %{year: _year}, source: source}, %Token{kind: :unit}, _locale) do
    source =~ @short_year
  end

  defp taken?(%Token{source: source} = moment, %Token{kind: :word} = next, locale) do
    (source =~ @last_number and
       (String.downcase(next.source) in @people or
          match?({:ok, _code}, Currency.resolve_amount_name(next.source, locale)))) or
      (match?(%{year: _year}, moment.value) and source =~ @listed_year)
  end

  defp taken?(_moment, _next, _locale) do
    false
  end
end
