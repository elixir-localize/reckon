defmodule Reckon.Tokenizer.MovedDates do
  @moduledoc false

  # `6月1日の3日後` and `6月1日から3日後`, three days after June 1. Japanese puts
  # the date first and joins the two with `の`, which is `of` anywhere else, or
  # with a word for `from`, so the line is put in the order that `3 days after
  # June 1` is read in.

  alias Reckon.{Language, Token}

  @directions [:after, :before]
  @from Language.words(:moved_dates_from)
  @lasting Language.words(:moved_dates_lasting)
  @lengths ~w(day week month year)
  @every Language.words(:moved_dates_every)

  @doc false
  @spec arrange([Token.t()]) :: [Token.t()]
  # `毎年6月5日から3日間`, `毎月5日から3日間` are how long each lasts.
  def arrange([%Token{source: every} = first, %Token{} = day | rest]) when every in @every do
    {mark, after_day} = Enum.split_while(rest, &(day.kind == :number and &1.said == :day))

    case after_day do
      [%Token{said: :from}, number, %Token{kind: :unit} = unit | more] ->
        if String.ends_with?(unit.source, @lasting) do
          [first, day | mark] ++ [number, unit | arrange(more)]
        else
          [first | arrange([day | rest])]
        end

      _another ->
        [first | arrange([day | rest])]
    end
  end

  def arrange([%Token{kind: :temporal} = date, %Token{} = joining | rest]) do
    if joins?(joining) do
      moved(date, joining, rest)
    else
      [date | arrange([joining | rest])]
    end
  end

  def arrange([token | rest]) do
    [token | arrange(rest)]
  end

  def arrange([]) do
    []
  end

  defp joins?(%Token{kind: kind, value: value, source: source}) do
    (kind == :keyword and value == :of_reversed) or (kind == :word and source in @from)
  end

  defp moved(date, _joining, [
         %Token{kind: :number} = number,
         %Token{kind: :unit} = unit,
         %Token{kind: :keyword, value: direction} = side | rest
       ])
       when direction in @directions do
    [number, unit, side, date | arrange(rest)]
  end

  defp moved(date, _joining, [
         %Token{kind: :duration} = duration,
         %Token{kind: :keyword, value: direction} = side | rest
       ])
       when direction in @directions do
    [duration, side, date | arrange(rest)]
  end

  # `6月1日から90日`
  defp moved(date, %Token{source: from}, [
         %Token{kind: :number} = number,
         %Token{kind: :unit, value: length} = unit
       ])
       when from in @from and length in @lengths do
    [number, unit, Token.new(:keyword, :after, ""), date]
  end

  defp moved(date, joining, tokens) do
    [date | arrange([joining | tokens])]
  end
end
