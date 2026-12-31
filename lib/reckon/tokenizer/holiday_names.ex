defmodule Reckon.Tokenizer.HolidayNames do
  @moduledoc false

  # `Christmas`, `Ostern 2027` and `クリスマス` as the day they are, before anything
  # reads the `Day` of `Mother's Day` as a unit or the `Friday` of `Good Friday` as
  # a weekday.
  #
  # The token is a date with the holiday in its fields, whose month and day are the
  # nearest one's. `Reckon.Temporal` works out the day again in the year that is
  # asked for.
  #
  # `Chinese New Year` and `Pascua ortodoxa` are other days than the ones known here, and
  # a line about them is refused.
  #
  # A holiday before another word is what that word is of, as in `Christmas dinner`,
  # and stays a word.

  alias Reckon.{Language, Lexicon, Locales, Said, Sky, Token}
  alias Reckon.Temporal.Holidays
  alias Reckon.Temporal.Recurrence.{DayParts, Lasting}

  @years 1000..9999

  # The longest name that is looked for, in characters.
  @longest 40

  @punctuation ~r/^\p{P}+$/u

  # The mark before a name or after it is no part of it: `Christmas - today`.
  @whole ~r/^[\p{L}\p{N}](?:.*[\p{L}\p{N}])?$/u

  @with_year ~r/^(.*\D) ([1-9]\d{3})$/u

  # What a day is moved by after its name: `母の日の翌朝`, `クリスマスの前の晩`.
  @beside_a_day Language.words(:holiday_names_beside_a_day)

  @doc false
  @spec join([Token.t()], Locales.tag(), keyword()) :: [Token.t()]
  def join(tokens, locale, options) do
    if Enum.any?(tokens, &named_kind?/1) do
      context = %{
        locale: locale,
        variables: Enum.map(Keyword.get(options, :variables, []), &spaced/1),
        follows:
          Language.fetch!(:holiday_names_follows, Locales.language(locale)) ++ excepting(locale),
        in_year: Language.fetch!(:holiday_names_in_year, Locales.language(locale)),
        traditions: Language.fetch!(:holiday_names_traditions, Locales.language(locale)),
        today: Keyword.get_lazy(options, :reference_date, &Date.utc_today/0)
      }

      joined(tokens, context)
    else
      tokens
    end
  end

  defp no_noun?(source, context) do
    Regex.match?(@punctuation, source) or
      case Language.fetch(:holiday_names_no_noun, Locales.language(context.locale)) do
        {:ok, pattern} -> Regex.match?(pattern, source)
        :error -> false
      end
  end

  # `every Christmas except 2028`
  defp excepting(locale) do
    language = Locales.language(locale)

    for {[word | _more], _kind} <- Lexicon.exceptions(locale),
        Said.role(word, language) != :object do
      word
    end
  end

  # Every name has a word in it, though it may be read as something else by now.
  defp named_kind?(%Token{kind: kind}) do
    kind in [:word, :temporal, :unit]
  end

  # `Christmas budget = €500`: the name of a sheet is not taken apart.
  defp declared?(name, context) do
    Enum.any?(context.variables, &String.contains?(&1, spaced(name)))
  end

  defp spaced(name) do
    " " <> Holidays.folded(name) <> " "
  end

  defp joined([], _context) do
    []
  end

  defp joined([token | rest] = tokens, context) do
    case named(tokens, context) do
      {covered, holiday, year, rest} ->
        cond do
          day_meant?(rest, context) -> day(covered, holiday, year, rest, context)
          others_after?(rest, context) -> [unknown(token) | tl(covered) ++ rest]
          true -> Enum.map(covered, &word/1) ++ joined(rest, context)
        end

      nil ->
        if others_before?(tokens, context) do
          [unknown(token) | rest]
        else
          [token | joined(rest, context)]
        end
    end
  end

  # `Pascua ortodoxa 2027`
  defp others_after?([tradition | rest], context) do
    tradition?(tradition, context) and day_meant?(rest, context)
  end

  # `Chinese New Year`, and `正教会のクリスマス`
  defp others_before?([tradition, %Token{said: :of} | rest], context) do
    others_before?([tradition | rest], context)
  end

  defp others_before?([tradition | [_ | _] = rest], context) do
    tradition?(tradition, context) and
      case named(rest, context) do
        {_covered, _holiday, _year, after_it} -> day_meant?(after_it, context)
        nil -> false
      end
  end

  defp others_before?(_tokens, _context) do
    false
  end

  defp tradition?(%Token{source: source}, context) do
    Regex.match?(context.traditions, source)
  end

  defp unknown(token) do
    %{token | kind: :malformed}
  end

  defp day(covered, holiday, nil, rest, context) do
    {taken, year, rest} = year(rest, context)

    [dated(covered ++ taken, holiday, year, context) | joined(rest, context)]
  end

  defp day(covered, holiday, year, rest, context) do
    [dated(covered, holiday, year, context) | joined(rest, context)]
  end

  # The `Friday` of `Black Friday deal` and the `Day` of `Labor Day sale` are no day
  # and no length of time.
  defp word(token) do
    %{token | kind: :word, value: token.source, alternatives: []}
  end

  # The longest name that begins with the first token.
  defp named(tokens, context) do
    tokens
    |> Token.runs(@longest)
    |> Enum.filter(fn {text, _count} -> Regex.match?(@whole, text) end)
    |> Enum.find_value(fn {text, count} ->
      {name, year} = apart(text)

      case called(name, context) do
        {:ok, holiday} ->
          {covered, rest} = Enum.split(tokens, count)

          {covered, holiday, year, rest}

        :error ->
          nil
      end
    end)
  end

  defp called(name, context) do
    with {:ok, holiday} <- Holidays.called(name, context.locale) do
      if declared?(name, context) do
        :error
      else
        {:ok, holiday}
      end
    end
  end

  # The scanner has the `Friday 2027` of `Good Friday 2027` as one token.
  defp apart(text) do
    case Regex.run(@with_year, text, capture: :all_but_first) do
      [name, year] -> {name, String.to_integer(year)}
      nil -> {text, nil}
    end
  end

  # `Easter 2027`, `every Easter 3 times`, and the count of one that is refused.
  defp day_meant?([%Token{kind: :number, value: year} | rest], context) when year in @years do
    day_meant?(rest, context)
  end

  defp day_meant?([%Token{kind: :number}, %Token{} = next | _rest], context) do
    Lasting.counting?(next.source, context.locale)
  end

  defp day_meant?([%Token{kind: :number} | _rest], _context) do
    false
  end

  # `母の日の花`, where `母の日の3日前` and `母の日の朝` are days.
  # and so is the Christmas of `クリスマスのローマの日の入り`.
  defp day_meant?(
         [%Token{said: :of}, %Token{kind: :word, source: source} = word | _rest] = [_of | named],
         context
       ) do
    source in @beside_a_day or before_the_sky?(named, context) or
      not is_nil(DayParts.named_by(word, context.locale))
  end

  defp day_meant?([%Token{said: :of} | [%Token{kind: :zone} | _rest] = named], context) do
    before_the_sky?(named, context)
  end

  # `Noël le soir`
  defp day_meant?([%Token{kind: :word}, %Token{} | _rest] = tokens, context) do
    match?({_part, 2}, DayParts.beside_day(tokens, context.locale)) or follows?(tokens, context)
  end

  defp day_meant?(tokens, context) do
    follows?(tokens, context)
  end

  # The `um` of `Heiligabend um 18 Uhr` is a unit as well.
  defp follows?([%Token{kind: kind, source: source} | _rest], context)
       when kind in [:word, :unit] do
    String.downcase(source) in context.follows or
      (kind == :word and no_noun?(source, context))
  end

  defp follows?([%Token{kind: kind} | _rest], _context) do
    kind not in [:money, :percentage]
  end

  defp follows?([], _context) do
    true
  end

  # `日の入り`, or a place and then that.
  defp before_the_sky?([_token | rest] = named, context) do
    Sky.event_length(named, context.locale) > 0 or before_the_sky?(rest, context)
  end

  defp before_the_sky?([], _context) do
    false
  end

  defp year([%Token{kind: :number, value: year} = number | rest], _context) when year in @years do
    {[number], year, rest}
  end

  defp year(tokens, context) do
    {between, rest} = Enum.split_while(tokens, &(&1.source in context.in_year))

    case rest do
      [%Token{kind: :number, value: year} = number | rest]
      when year in @years and between != [] ->
        {between ++ [number], year, rest}

      _no_year ->
        {[], nil, tokens}
    end
  end

  defp dated(covered, holiday, year, context) do
    # In one word, or the `Friday` of `last Good Friday` is one of a month.
    source =
      covered
      |> Enum.map_join(" ", & &1.source)
      |> String.replace(" ", "_")

    :temporal
    |> Token.new(Holidays.fields(holiday, year, context.today), source)
    |> Token.covering(covered)
  end
end
