defmodule Reckon.Tokenizer.MovedDates do
  @moduledoc false

  # `6月1日の3日後`, three days after June 1. Japanese puts the date first and
  # joins the two with `の`, which is `of` anywhere else, so the line is put in
  # the order that `3 days after June 1` is read in.

  alias Reckon.Token

  @directions [:after, :before]

  @doc false
  @spec arrange([Token.t()]) :: [Token.t()]
  def arrange([
        %Token{kind: :temporal} = date,
        %Token{kind: :keyword, value: :of_reversed},
        %Token{kind: :number} = number,
        %Token{kind: :unit} = unit,
        %Token{kind: :keyword, value: direction} = side | rest
      ])
      when direction in @directions do
    [number, unit, side, date | arrange(rest)]
  end

  def arrange([
        %Token{kind: :temporal} = date,
        %Token{kind: :keyword, value: :of_reversed},
        %Token{kind: :duration} = duration,
        %Token{kind: :keyword, value: direction} = side | rest
      ])
      when direction in @directions do
    [duration, side, date | arrange(rest)]
  end

  def arrange([token | rest]) do
    [token | arrange(rest)]
  end

  def arrange([]) do
    []
  end
end
