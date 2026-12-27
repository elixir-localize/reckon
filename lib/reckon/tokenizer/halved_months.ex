defmodule Reckon.Tokenizer.HalvedMonths do
  @moduledoc false

  # `the first half of June`, `première quinzaine de juin` and `6月前半` are part
  # of a month, and no value here is that. Read as prose the part would leave the
  # whole of June as the answer, so its word is one that refuses the line.

  alias Reckon.{Locales, Token}
  alias Reckon.Tokenizer.PeriodParts

  @parts %{
    en: ~w(half third fortnight),
    de: ~w(hälfte drittel),
    fr: ~w(moitié tiers quinzaine),
    es: ~w(mitad tercio quincena)
  }

  # What says which part it is. Spanish `a mitad de junio` is the middle of it.
  @positions %{
    en: ~w(first second last latter middle other),
    de: ~w(erste ersten zweite zweiten letzte letzten 1. 2.),
    fr: ~w(première premier deuxième seconde second dernière dernier 1ère 2e),
    es: ~w(primera primer segunda segundo última último)
  }

  @japanese ~w(前半 後半)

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
  defp amount?([%Token{kind: :number}, %Token{source: "月"} | rest]) do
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

  defp marked([%Token{} = month, %Token{source: part} = word | rest], :ja, locale)
       when part in @japanese do
    if month?(month) or month.source in ["月", "今月", "来月", "先月"] do
      [month, refused(word) | marked(rest, :ja, locale)]
    else
      [month | marked([word | rest], :ja, locale)]
    end
  end

  defp marked([%Token{} = position, %Token{} = part | rest], language, locale)
       when language != :ja do
    if spoken(part) in @parts[language] and positioned?(position, language) and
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
    spoken(position) in @positions[language]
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
