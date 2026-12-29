defmodule Reckon.Tokenizer.HalvedMonths do
  @moduledoc false

  # `the first half of June`, `première quinzaine de juin` and `6月前半` are part
  # of a month, and no value here is that. Read as prose the part would leave the
  # whole of June as the answer, so its word is one that refuses the line.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Locales, Token}
  alias Reckon.Tokenizer.PeriodParts

  @by_particles Language.words(:halved_months_in_one_word)

  @doc false
  @spec mark([Token.t()], Locales.tag()) :: [Token.t()]
  def mark(tokens, locale) do
    if remark?(tokens) do
      tokens
    else
      marked(tokens, Locales.language(locale), locale)
    end
  end

  # `€450 for the first half of June` is the money, where `€900 a month for the
  # first half of June` asks for some of it. An amount is a number that is in no
  # unit, since its currency has not been read yet.
  defp remark?(tokens) do
    amount?(tokens) and not Enum.any?(tokens, &(&1.kind in [:unit, :operator]))
  end

  # The scanner leaves `6月` in two.
  defp amount?([%Token{kind: :number}, %Token{said: :month} | rest]) do
    amount?(rest)
  end

  defp amount?([%Token{kind: :number} | _rest]) do
    true
  end

  defp amount?([_token | rest]) do
    amount?(rest)
  end

  defp amount?([]) do
    false
  end

  defp marked([%Token{} = month, %Token{source: part} = word | rest], language, locale)
       when part in @by_particles and trait?(language, :particles) do
    if month?(month) or month.said in [:month, :this_month, :next_month, :last_month] do
      [month, refused(word) | marked(rest, language, locale)]
    else
      [month | marked([word | rest], language, locale)]
    end
  end

  defp marked([%Token{} = position, %Token{} = part | rest], language, locale)
       when not trait?(language, :particles) do
    if spoken(part) in Language.get(:halved_months_parts, language) and
         positioned?(position, language) and
         of_a_month?(rest, locale) do
      [position, refused(part) | marked(rest, language, locale)]
    else
      [position | marked([part | rest], language, locale)]
    end
  end

  defp marked([token | rest], language, locale) do
    [token | marked(rest, language, locale)]
  end

  defp marked([], _language, _locale) do
    []
  end

  defp positioned?(%Token{kind: :ordinal}, _language) do
    true
  end

  defp positioned?(position, language) do
    spoken(position) in Language.get(:halved_months_positions, language)
  end

  defp of_a_month?(rest, locale) do
    rest
    |> Enum.drop_while(&PeriodParts.bridge?(&1.source, locale))
    |> List.first()
    |> month?()
  end

  defp month?(%Token{kind: :temporal, value: {:deictic, {:month, _offset}}}) do
    true
  end

  defp month?(%Token{kind: :temporal, value: %{month: _month} = fields}) do
    not is_map_key(fields, :day) and not is_map_key(fields, :hour)
  end

  defp month?(_token) do
    false
  end

  defp refused(token) do
    %{token | kind: :malformed, alternatives: []}
  end

  defp spoken(%Token{source: source}) do
    String.downcase(source)
  end
end
