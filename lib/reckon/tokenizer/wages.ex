defmodule Reckon.Tokenizer.Wages do
  @moduledoc false

  # Rates that come first, as Japanese writes them: `時給2500円で8時間`, where
  # `時給` makes the amount one an hour and `で` multiplies it by how long.
  #
  # The unit of a wage was never written, so its two tokens have no place in the
  # text.

  alias Reckon.{Lexicon, Locales, Token}

  @dividing [:divide, :per]

  @doc false
  @spec join([Token.t()], Locales.locale()) :: [Token.t()]
  def join([%Token{kind: :word} = word, %Token{kind: :money} = money | rest], locale) do
    case Lexicon.wage(word.source, locale) do
      {:ok, unit} -> [word, money | paid(unit, rest, locale)]
      :error -> [word | join([money | rest], locale)]
    end
  end

  # `時速80キロで2時間`.
  def join(
        [
          %Token{kind: :word} = word,
          %Token{kind: :number} = number,
          %Token{kind: :unit} = distance | rest
        ],
        locale
      ) do
    case Lexicon.speed(word.source, locale) do
      {:ok, unit} -> [word, number, distance | paid(unit, rest, locale)]
      :error -> [word | join([number, distance | rest], locale)]
    end
  end

  def join(
        [
          %Token{kind: :money} = money,
          %Token{value: role} = per,
          %Token{kind: :unit} = unit | rest
        ],
        locale
      )
      when role in @dividing do
    [money, per, unit | after_rate(rest, locale)]
  end

  def join([token | rest], locale) do
    [token | join(rest, locale)]
  end

  def join([], _locale) do
    []
  end

  defp paid(_unit, [%Token{value: role} | _rest] = rest, locale) when role in @dividing do
    join(rest, locale)
  end

  defp paid(unit, rest, locale) do
    [Token.new(:keyword, :per, ""), Token.new(:unit, unit, "") | after_rate(rest, locale)]
  end

  defp after_rate(
         [%Token{} = particle, %Token{kind: :number} = number, %Token{kind: :unit} = unit | rest],
         locale
       ) do
    if Lexicon.after_rate?(particle.source, locale) do
      times = %{particle | kind: :operator, value: :times, alternatives: []}

      [times, number, unit | join(rest, locale)]
    else
      [particle | join([number, unit | rest], locale)]
    end
  end

  defp after_rate(rest, locale) do
    join(rest, locale)
  end
end
