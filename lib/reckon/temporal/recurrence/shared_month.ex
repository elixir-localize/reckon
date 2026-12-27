defmodule Reckon.Temporal.Recurrence.SharedMonth do
  @moduledoc false

  # Days that say their month once: `January 4 and 11`, `am 4. und 11. Januar`,
  # `1月4日と11日`. Each is made a date of its own.

  alias Reckon.{Locales, Token}
  alias Reckon.Temporal.Recurrence.Lasting

  @articles ~w(les el le den dem am the)
  @links ~w(and or und oder et ou y o e , と や 、 to through thru bis au al a - – — から ~ 〜 ～)

  # `January 4, 11`, which the scanner has as a day of 2011.
  @two_days ~r/^(.*\d),\s(\d{1,2})$/u

  @doc false
  @spec dates([Token.t()], Locales.tag()) :: [Token.t()]
  def dates(tokens, locale) do
    tokens
    |> Enum.flat_map(&apart/1)
    |> counts(locale)
    |> forwards(nil)
    |> Enum.reverse()
    |> backwards(nil)
    |> Enum.reverse()
    |> Enum.map(&given_back/1)
  end

  defp apart(%Token{kind: :temporal, value: %{month: _month, day: _day, year: _year}} = token) do
    case Regex.run(@two_days, token.source) do
      [_all, first, second] ->
        fields = Map.delete(token.value, :year)

        [
          %{token | value: fields, source: first},
          %{token | kind: :operator, value: :comma, source: ","},
          %{token | value: %{fields | day: String.to_integer(second)}, source: second}
        ]

      nil ->
        [token]
    end
  end

  defp apart(token) do
    [token]
  end

  # The 3 of `June 7 and 3 times` and of `June 7 and 3 weeks` counts them. It is
  # given back at the end.
  defp counts([%Token{kind: :number} = number, %Token{} = next | rest], locale) do
    if Lasting.counting?(next.source, locale) or (next.kind == :unit and next.source != "日") do
      [%{number | kind: :word, alternatives: [counts: true]}, next | counts(rest, locale)]
    else
      [number | counts([next | rest], locale)]
    end
  end

  defp counts([token | rest], locale) do
    [token | counts(rest, locale)]
  end

  defp counts([], _locale) do
    []
  end

  defp given_back(%Token{alternatives: [counts: true]} = token) do
    %{token | kind: :number, alternatives: []}
  end

  defp given_back(token) do
    token
  end

  # The month of the date before.
  defp forwards([%Token{} = link, %Token{kind: :number} = number | rest], %{} = fields) do
    if link?(link) and day?(number) do
      date = date(number, fields)

      [link, date | rest |> without_mark() |> forwards(fields)]
    else
      [link | forwards([number | rest], nil)]
    end
  end

  defp forwards([%Token{} = token | rest], fields) do
    [token | forwards(rest, month(token) || kept(token, fields))]
  end

  defp forwards([], _fields) do
    []
  end

  # The month of the date after, and the tokens are last first.
  defp backwards([%Token{kind: :number} = number | rest], %{} = fields) do
    if day?(number) do
      [date(number, fields) | backwards(rest, fields)]
    else
      [number | backwards(rest, nil)]
    end
  end

  # The full stop of `4. und 11. Januar`.
  defp backwards([%Token{source: "."}, %Token{kind: :number} = number | rest], %{} = fields) do
    backwards([number | rest], fields)
  end

  defp backwards([%Token{} = token | rest], fields) do
    [token | backwards(rest, month(token) || kept(token, fields))]
  end

  defp backwards([], _fields) do
    []
  end

  defp month(%Token{kind: :temporal, value: %{month: _month, day: _day} = fields})
       when not is_map_key(fields, :holiday) do
    Map.drop(fields, [:hour, :minute, :second, :time_zone])
  end

  defp month(_token) do
    nil
  end

  defp kept(%Token{kind: :temporal}, _fields) do
    nil
  end

  defp kept(token, fields) do
    if link?(token) or String.downcase(token.source) in @articles do
      fields
    end
  end

  # `11日`
  defp without_mark([%Token{source: "日"} | rest]) do
    rest
  end

  defp without_mark(tokens) do
    tokens
  end

  defp link?(%Token{source: source}) do
    String.downcase(source) in @links
  end

  defp day?(%Token{value: value}) do
    is_integer(value) and value in 1..31
  end

  defp date(number, fields) do
    %{number | kind: :temporal, value: %{fields | day: number.value}}
  end
end
