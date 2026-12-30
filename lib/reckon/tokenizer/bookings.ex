defmodule Reckon.Tokenizer.Bookings do
  @moduledoc false

  # How many a time is for, `table for 5 at 6pm`, `Tisch für 5 am Freitag um 18
  # Uhr`, and the number that is a name, `room 5 at 6pm`. The time is what the line
  # says, and the number is a remark.

  alias Reckon.{Language, Lexicon, Locales, Token}

  # `item #3` and `article n° 3`
  @number_signs ["#", "°", "º", "№" | Language.words(:number_signs)]

  @doc false
  @spec join([Token.t()], Locales.tag()) :: [Token.t()]
  def join(tokens, locale) do
    if Enum.any?(tokens, &(&1.kind in [:money, :percentage, :operator])) do
      tokens
    else
      language = Locales.language(locale)

      booked(tokens, %{
        for: Language.get(:bookings_for, language),
        openings:
          [[] | Lexicon.at(locale)] ++ Enum.map(Language.get(:bookings_on, language, []), &[&1])
      })
    end
  end

  @doc false
  # Once the line has its money.
  @spec beside_prices([Token.t()], Locales.tag()) :: [Token.t()]
  def beside_prices(tokens, locale) do
    priced(tokens, Language.get(:bookings_for, Locales.language(locale)))
  end

  # `dinner for 2 €50` cost fifty, and `room 5 €80` may be a price or a number of
  # them.
  # `item #3 €20` and `article n° 3 20 €` have the number of a thing.
  defp priced([%Token{source: sign} = mark, %Token{kind: :number} = number, next | rest], _for)
       when next.kind == :money and sign in @number_signs do
    [mark, word(number), next | rest]
  end

  defp priced([%Token{kind: :word} = before, %Token{kind: :number} = number, next | rest], for)
       when next.kind == :money do
    cond do
      String.downcase(before.source) == for -> [before, word(number), next | rest]
      before.source =~ ~r/^\p{L}{2}/u -> [before, %{number | kind: :malformed}, next | rest]
      true -> [before, number, next | rest]
    end
  end

  defp priced([token | rest], for) do
    [token | priced(rest, for)]
  end

  defp priced([], _for) do
    []
  end

  # `dinner for 4 tomorrow at 7:30 pm`
  defp booked(
         [%Token{kind: :word} = what, %Token{} = for, %Token{kind: :number} = number | rest],
         words
       ) do
    if String.downcase(for.source) == words.for and moment_next?(rest, words.openings) do
      [what, word(for), word(number) | rest]
    else
      [what | booked([for, number | rest], words)]
    end
  end

  # `room 5 at 6pm`.
  defp booked([%Token{kind: :word} = what, %Token{kind: :number} = number | rest], words) do
    if what.source =~ ~r/^\p{L}/u and moment_next?(rest, tl(words.openings)) do
      [what, word(number) | rest]
    else
      [what, number | booked(rest, words)]
    end
  end

  defp booked([token | rest], words) do
    [token | booked(rest, words)]
  end

  defp booked([], _words) do
    []
  end

  defp moment_next?(tokens, openings) do
    Enum.any?(openings, fn opening ->
      {said, rest} = Enum.split(tokens, length(opening))

      Enum.map(said, &String.downcase(&1.source)) == opening and moment?(rest)
    end)
  end

  defp moment?([%Token{kind: :temporal, value: %{hour: _hour}} | _rest]) do
    true
  end

  # A day with a time after it.
  defp moment?([%Token{kind: :temporal} | rest]) do
    Enum.any?(rest, &match?(%Token{kind: :temporal, value: %{hour: _hour}}, &1))
  end

  defp moment?(_tokens) do
    false
  end

  defp word(%Token{source: source} = token) do
    %{token | kind: :word, value: source, alternatives: []}
  end
end
