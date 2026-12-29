defmodule Reckon.Temporal.Recurrence.SharedMonth do
  @moduledoc false

  # Days that say their month once: `January 4 and 11`, `am 4. und 11. Januar`,
  # `1月4日と11日`. Each is made a date of its own.

  alias Reckon.{Language, Locales, Token}
  alias Reckon.Temporal.Recurrence.Lasting

  @articles Language.words(:left_out_articles)
  @links Language.words(:shared_month_links) ++ ~w(, 、 - – — ~ 〜 ～)

  # `January 4, 11`, which the scanner has as a day of 2011, and `June 5th, 10th`.
  @two_days ~r/^(.*\d(?:#{Language.pattern(:ordinal_suffixes)})?),\s(\d{1,2})(?:#{Language.pattern(:ordinal_suffixes)})?$/u

  # `11. Januar`, and neither `January 11` nor `2027-01-11`.
  @day_first ~r/^\d{1,2}[^\d\p{L}]{0,2}(?:\p{L}+[^\d\p{L}]+){0,2}(?!#{Language.pattern(:scanner_month_mark)})\p{L}{3}/u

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
    if Lasting.counting?(next.source, locale) or (next.kind == :unit and next.said != :day) do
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
  defp forwards([%Token{} = link, %Token{kind: :ordinal} = number | rest], %{} = fields) do
    if link?(link) and day?(number) and not of_another?(rest) do
      forwards([link, %{number | kind: :number} | rest], fields)
    else
      [link | forwards([number | rest], nil)]
    end
  end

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

  # The first Monday of `every June 5th and 1st Monday of the month`
  defp of_another?([next | _rest]) do
    next.kind in [:temporal, :unit]
  end

  defp of_another?([]) do
    false
  end

  # The month of the date after, and the tokens are last first. The 15th of `every 15th
  # and June 5` is of any month, and that of `15th and 20th of June` is not.
  defp backwards([%Token{kind: :ordinal} = number | rest], %{day_first?: true} = fields) do
    backwards([%{number | kind: :number} | rest], fields)
  end

  defp backwards([%Token{kind: :number} = number | rest], %{day_first?: true} = fields) do
    if day?(number) do
      [date(number, fields) | backwards(rest, fields)]
    else
      [number | backwards(rest, nil)]
    end
  end

  # `the 4th and 11 June`, whose 4th is a day by its article.
  defp backwards(
         [%Token{kind: :temporal, value: %{day: day} = bare} = token | rest],
         %{day_first?: true} = fields
       )
       when not is_map_key(bare, :month) and not is_map_key(bare, :day_of_week) and
              not is_map_key(bare, :relative) and not is_map_key(bare, :hour) do
    value = Map.delete(%{fields | day: day}, :day_first?)

    [%{token | value: value} | backwards(rest, fields)]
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

  defp month(%Token{kind: :temporal, value: %{month: _month, day: _day} = fields} = date)
       when not is_map_key(fields, :holiday) do
    fields
    |> Map.drop([:hour, :minute, :second, :time_zone])
    |> Map.put(:day_first?, date.source =~ @day_first)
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
  defp without_mark([%Token{said: :day} | rest]) do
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
    %{
      number
      | kind: :temporal,
        source: Integer.to_string(number.value),
        value: Map.delete(%{fields | day: number.value}, :day_first?)
    }
  end
end
