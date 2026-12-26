defmodule Reckon.Tokenizer.Spelled do
  @moduledoc false

  # Numbers written in words, put into digits before a line is scanned: `two
  # hours`, `half a million`, `2 and a half hours`, `eineinhalb Stunden`,
  # `deux heures et demie` and `二万五千円`. Everything after that reads digits,
  # so that dates, units and money need nothing of their own for them.
  #
  # Most words for a number are in a line as prose, `one apple $5` and `Dinner
  # for two $50`. One is a number only before a unit, a currency or a scale, or
  # where it is all there is between one operator and the next, or before the
  # price of what it counts. A name the sheet has declared is that name.
  #
  # A line that says `every` keeps its words, which `every two weeks` reads
  # itself.

  alias Almanac.Name
  alias Reckon.{Currency, Lexicon, Locales, Plain, Units}
  alias Reckon.Tokenizer.KanjiNumerals

  @word ~r/\d+(?:[.,]\d+)?|[\p{L}\p{M}\x{00AD}]+/u

  # What may be between two words of one number.
  @gap ~r/^(?:\s+|-)$/u

  # What a number that is the whole of an operand has before it and after it.
  @before_operand ~r/(?:^|[-+*\/×÷−–(=^])\s*$/u
  @after_operand ~r/^\s*(?:$|[+*\/×÷−–)^]|-(?!\p{L}))/u

  # What a word that a number begins with may not be joined to.
  @joined_before ~r/[\p{L}\p{N}'’@#_.-]$/u
  @word_before ~r/([\p{L}\p{M}]+)(?:\s+|-)$/u
  @after_digits ~r/\d\s*$/u

  @symbol_next ~r/^\s*[%\p{Sc}]/u

  # The most words in a CLDR number, `quatre vingt dix neuf`, and in the name of
  # a unit or a currency.
  @longest_number 4
  @longest_name 3

  # What is counted, up to the word before its price.
  @counted ~r/^((?:\s+[\p{L}'’-]+){1,4})\s+(?:\p{Sc}|\d)/u

  @partitive_scale 1_000_000

  # What is a working day only with a word for a day after it.
  @qualifiers ["business", "working"]

  @typep word :: %{text: String.t(), name: String.t(), start: integer(), finish: integer()}

  @doc false
  @spec digits(String.t(), Locales.locale(), MapSet.t(String.t())) ::
          {String.t(), [Plain.replacement()]}
  def digits(text, locale, names) do
    if Locales.language(locale) == :ja do
      KanjiNumerals.digits(text, names)
    else
      words = words(text)

      context = %{text: text, locale: locale, names: named_words(names)}

      if repeats?(words, context) do
        {text, []}
      else
        words
        |> replace(context)
        |> written(text)
      end
    end
  end

  @spec words(String.t()) :: [word()]
  defp words(text) do
    @word
    |> Regex.scan(text, return: :index)
    |> Enum.map(fn [{start, length}] ->
      word = binary_part(text, start, length)

      %{text: word, name: Name.fold(word), start: start, finish: start + length}
    end)
  end

  # `every two weeks`, and not the `each` of `five apples at $2 each`.
  defp repeats?([word, next | rest], context) do
    (Lexicon.every?(word.name, context.locale) and adjacent?([word, next], context)) or
      repeats?([next | rest], context)
  end

  defp repeats?(_words, _context) do
    false
  end

  defp named_words(names) do
    names
    |> Enum.flat_map(&String.split/1)
    |> MapSet.new()
  end

  # Each replacement is where it starts, how long what it replaces is, and what
  # to write there.
  defp replace([], _context) do
    []
  end

  defp replace([_word | rest] = words, context) do
    case number(words, context) do
      {:ok, replacements, after_number} -> replacements ++ replace(after_number, context)
      :error -> replace(rest, context)
    end
  end

  defp number([first | _rest] = words, context) do
    if joined?(first, context) do
      :error
    else
      with :error <- mixed(words, context),
           :error <- halved(words, context),
           :error <- share(words, context) do
        spelled(words, context)
      end
    end
  end

  defp joined?(%{start: start}, %{text: text, locale: locale}) do
    before = binary_part(text, 0, start)

    (Regex.match?(@joined_before, before) and not Regex.match?(~r/(?:^|[\s(])-$/u, before)) or
      within?(Regex.run(@word_before, before), locale)
  end

  # The end of a number that could not be read whole is no number: the `eighty
  # four dollars` of `nineteen eighty four dollars`.
  defp within?([_whole, word], locale) do
    not Lexicon.article?(String.downcase(word), locale) and
      match?({:ok, _number}, Lexicon.number(word, locale))
  end

  defp within?(nil, _locale) do
    false
  end

  # `2 and a half hours`, `two and a half`, `2 hours and a half`.
  defp mixed(words, context) do
    with {:ok, value, count} <- whole(words, context),
         :ok <- check(is_integer(value)),
         {before, after_number} = Enum.split(words, count),
         :ok <- own(before, context) do
      case part(after_number, context) do
        {:ok, part, count} ->
          joined = before ++ Enum.take(after_number, count)

          mixed_number(value + part, joined, Enum.drop(after_number, count), context)

        :error ->
          mixed_quantity(value, before, after_number, context)
      end
    end
  end

  defp mixed_number(value, joined, rest, context) do
    if begins?(joined, context) and quantity_next?(rest, joined, context) do
      {:ok, [replacement(joined, value)], rest}
    else
      whole_operand(value, joined, rest, context)
    end
  end

  defp mixed_quantity(_value, _before, [], _context) do
    :error
  end

  # The unit stays between the two, and what comes after it goes.
  defp mixed_quantity(value, before, [unit | after_unit], context) do
    with :ok <- check(Units.named?(unit.text, context.locale)),
         :ok <- check(adjacent?([List.last(before), unit], context)),
         {:ok, part, count} <- part(after_unit, context),
         {half, rest} = Enum.split(after_unit, count),
         :ok <- check(adjacent?([unit | half], context)) do
      finish = List.last(half).finish

      {:ok, [replacement(before, value + part), {unit.finish, finish - unit.finish, ""}], rest}
    end
  end

  defp check(true) do
    :ok
  end

  defp check(false) do
    :error
  end

  defp whole([%{text: text} | _rest] = words, context) do
    case Integer.parse(text) do
      {value, ""} -> {:ok, value, 1}
      {_value, _more} -> :error
      :error -> article_or_number(words, context)
    end
  end

  # `an hour and a half`.
  defp article_or_number([%{name: name} | _rest] = words, context) do
    if Lexicon.article?(name, context.locale) do
      {:ok, 1, 1}
    else
      cardinal(words, context)
    end
  end

  # `and a half`, `et demie`, `y media`.
  defp part(words, context) do
    Enum.find_value(Lexicon.parts(context.locale), :error, fn {phrase, part} ->
      taken = Enum.take(words, length(phrase))

      if Enum.map(taken, & &1.name) == phrase and adjacent?(taken, context) do
        {:ok, part, length(phrase)}
      end
    end)
  end

  # `half an hour`, `eine halbe Stunde`, `demi-heure`, `medio millón`.
  defp halved(words, context) do
    {article, rest} = article_after(words, context)

    with {:ok, half, rest} <- half(rest, context),
         {second_article, rest} = article_after(rest, context),
         taken = article ++ [half | second_article],
         :ok <- own(taken, context),
         :ok <- check(quantity_next?(rest, taken, context)) do
      {:ok, [replacement(taken, 0.5, " ", rest)], rest}
    end
  end

  defp half([%{name: name} = half | rest], context) do
    if Lexicon.half?(name, context.locale) do
      {:ok, half, rest}
    else
      :error
    end
  end

  defp half([], _context) do
    :error
  end

  defp article_after([%{name: name} = article | rest] = words, context) do
    if Lexicon.article?(name, context.locale) do
      {[article], rest}
    else
      {[], words}
    end
  end

  defp article_after([], _context) do
    {[], []}
  end

  # `one third + 1`. With `of` after it, a share is read by `Shares`.
  defp share(words, context) do
    with {:ok, value, count} <- whole(words, context),
         {:ok, parts, taken, rest} <- share_noun(Enum.split(words, count), context),
         :ok <- own(taken, context) do
      whole_operand(value / parts, taken, rest, context)
    end
  end

  # `3 quarters` are of a year.
  defp share_noun({counted, [noun | rest]}, context) do
    with :ok <- check(not Units.named?(noun.text, context.locale)),
         {:ok, parts} <- Lexicon.share(noun.text, context.locale) do
      {:ok, parts, counted ++ [noun], rest}
    end
  end

  defp share_noun({_counted, []}, _context) do
    :error
  end

  defp spelled([first | _rest] = words, context) do
    with {:ok, value, count} <- scaled_or_cardinal(words, context),
         {taken, rest} = Enum.split(words, count),
         :ok <- own(taken, context),
         :ok <- check(not Regex.match?(@after_digits, binary_part(context.text, 0, first.start))),
         :ok <- check(not article_in_prose?(taken, rest, context)) do
      number_in_place(value, taken, rest, context)
    end
  end

  # `un` and `eine` are articles more often than numbers: `est-il un jour
  # ouvrable`. One that does not begin its part of the sum is an article, unless
  # a scale comes after it.
  defp article_in_prose?([%{name: name} = article], rest, context) do
    Lexicon.article?(name, context.locale) and not begins?([article], context) and
      not Enum.any?(Enum.take(rest, 1), &scale?(&1, context))
  end

  defp article_in_prose?(_taken, _rest, _context) do
    false
  end

  defp scale?(word, context) do
    match?({:ok, _scale}, scale(word, context))
  end

  # `a million`, where the article is the one there is.
  defp scaled_or_cardinal([%{name: name}, next | _rest] = words, context) do
    if Lexicon.article?(name, context.locale) and match?({:ok, _scale}, scale(next, context)) do
      cardinal(tl(words), [{1, 1}], 1, context)
    else
      cardinal(words, context)
    end
  end

  defp scaled_or_cardinal(words, context) do
    cardinal(words, context)
  end

  # What ends in a scale keeps it, `two million`, since `Scales` knows what may
  # come after one: `deux millions d'euros`.
  defp number_in_place(value, taken, rest, context) do
    {last, counted} = List.pop_at(taken, -1)

    case scale(last, context) do
      {:ok, scale} when scale >= @partitive_scale and counted != [] ->
        {:ok, [replacement(counted, div(value, scale))], rest}

      _no_scale ->
        if quantity_next?(rest, taken, context) or scaled?(taken, context) or
             priced?(taken, context) do
          {:ok, [replacement(taken, value)], rest}
        else
          whole_operand(value, taken, rest, context)
        end
    end
  end

  # `two hundred` and `a dozen` are numbers wherever they are.
  defp scaled?(taken, context) do
    length(taken) > 1 and Enum.any?(taken, &match?({:ok, _scale}, scale(&1, context)))
  end

  # `five apples at $2`.
  defp priced?(taken, context) do
    begins?(taken, context) and at_a_price?(text_after(taken, context), context.locale)
  end

  defp at_a_price?(text, locale) do
    case Regex.run(@counted, text) do
      [_whole, nouns] ->
        last =
          nouns
          |> String.split()
          |> List.last()

        String.downcase(last) in Lexicon.at_rate(locale)

      nil ->
        false
    end
  end

  defp whole_operand(value, taken, rest, context) do
    if begins?(taken, context) and Regex.match?(@after_operand, text_after(taken, context)) do
      {:ok, [replacement(taken, value)], rest}
    else
      :error
    end
  end

  defp begins?([%{start: start} | _rest], %{text: text}) do
    Regex.match?(@before_operand, binary_part(text, 0, start))
  end

  defp text_after(taken, %{text: text}) do
    %{finish: finish} = List.last(taken)

    binary_part(text, finish, byte_size(text) - finish)
  end

  # A unit, a currency, a scale or a sign for one comes next.
  defp quantity_next?(rest, taken, context) do
    after_number = text_after(taken, context)

    Regex.match?(@symbol_next, after_number) or
      (rest != [] and not Regex.match?(~r/^-/u, unhalved(after_number, taken, context)) and
         named_next?(rest, taken, context))
  end

  # `demi-heure` is written with a hyphen, and `two-hour` describes something.
  defp unhalved(after_number, taken, context) do
    if Enum.any?(taken, &Lexicon.half?(&1.name, context.locale)) do
      ""
    else
      after_number
    end
  end

  defp named_next?([next | _more] = rest, taken, context) do
    adjacent?([List.last(taken), next], context) and
      (match?({:ok, _scale}, scale(next, context)) or
         Enum.any?(1..min(@longest_name, length(rest))//1, &names?(Enum.take(rest, &1), context)))
  end

  defp names?([%{start: start} | _rest] = words, %{text: text, locale: locale}) do
    name = binary_part(text, start, List.last(words).finish - start)

    Units.named?(name, locale) or Units.measure?(name) or working_days?(words, locale) or
      match?({:ok, _code}, Currency.resolve_amount_name(name, locale))
  end

  # `three workdays` and `three working days`, and not `two working ovens`.
  defp working_days?([%{text: text}], locale) do
    text = String.downcase(text)

    Lexicon.weekday?(text, locale) and text not in @qualifiers
  end

  defp working_days?([%{text: qualifier}, %{text: day}], locale) do
    String.downcase(qualifier) in @qualifiers and Units.named?(day, locale)
  end

  defp working_days?(_words, _locale) do
    false
  end

  # A word that the sheet has given a value to is not a number.
  defp own(words, %{names: names}) do
    if Enum.any?(words, &MapSet.member?(names, &1.text)) do
      :error
    else
      :ok
    end
  end

  # The value of the longest number the words begin with, and how many it takes.
  # The parts are held last first, each with the scale it has reached.
  defp cardinal(words, context) do
    cardinal(words, [], 0, context)
  end

  defp cardinal(words, terms, count, context) do
    case next_term(words, terms, context) do
      {:ok, terms, taken} -> cardinal(Enum.drop(words, taken), terms, count + taken, context)
      :error -> total(terms, count)
    end
  end

  defp total([], _count) do
    :error
  end

  defp total(terms, count) do
    {:ok,
     terms
     |> Enum.map(fn {value, _reached} -> value end)
     |> Enum.sum(), count}
  end

  defp next_term([], _terms, _context) do
    :error
  end

  defp next_term([word | rest] = words, terms, context) do
    case scale(word, context) do
      {:ok, scale} ->
        scaled(terms, scale, word, context)

      :error ->
        with :error <- atom(words, terms, context) do
          after_and(word, rest, terms, context)
        end
    end
  end

  # `mille euros`: a thousand needs no one before it in these languages.
  defp scaled([], scale, word, context) do
    if Lexicon.scale_alone?(word.name, context.locale) do
      {:ok, [{scale, scale}], 1}
    else
      :error
    end
  end

  defp scaled(terms, scale, _word, _context) do
    case Enum.split_while(terms, fn {_value, reached} -> reached < scale end) do
      {[], [{value, reached} | larger]} -> {:ok, [{value * scale, reached * scale} | larger], 1}
      {smaller, larger} -> {:ok, [{sum(smaller) * scale, scale} | larger], 1}
    end
  end

  defp sum(terms) do
    terms
    |> Enum.map(fn {value, _reached} -> value end)
    |> Enum.sum()
  end

  # `one hundred and five`.
  defp after_and(%{name: name}, rest, [{_value, reached} | _terms] = terms, context)
       when reached >= 100 do
    if Lexicon.role(name, context.locale) == {:ok, :intersect} do
      after_and(atom(rest, terms, context))
    else
      :error
    end
  end

  defp after_and(_word, _rest, _terms, _context) do
    :error
  end

  defp after_and({:ok, terms, taken}) do
    {:ok, terms, taken + 1}
  end

  defp after_and(:error) do
    :error
  end

  defp atom(words, terms, context) do
    Enum.find_value(@longest_number..1//-1, :error, fn length ->
      words
      |> Enum.take(length)
      |> atom_of(length, terms, context)
    end)
  end

  defp atom_of(taken, length, terms, context) do
    if length(taken) == length and adjacent?(taken, context) do
      taken
      |> Enum.map_join(" ", & &1.name)
      |> Lexicon.number(context.locale)
      |> fitting(terms, length)
    end
  end

  defp fitting({:ok, value}, terms, length) do
    if fits?(value, terms) do
      {:ok, [{value, reached(value)} | terms], length}
    end
  end

  defp fitting(:error, _terms, _length) do
    nil
  end

  defp fits?(_value, []) do
    true
  end

  defp fits?(value, [{_value, reached} | _terms]) do
    value > 0 and value < reached
  end

  defp reached(value) do
    cond do
      value >= 1000 and rem(value, 1000) == 0 -> 1000
      value >= 100 and rem(value, 100) == 0 -> 100
      true -> 1
    end
  end

  # `deux cent cinquante`. `Scales` does not have `cent`, since `5 cents` are
  # coins.
  defp scale(%{name: name}, %{locale: locale}) do
    if name in ["cent", "cents"] and Locales.language(locale) == :fr do
      {:ok, 100}
    else
      Lexicon.scale(name, locale)
    end
  end

  defp adjacent?(words, %{text: text}) do
    words
    |> Enum.zip(Enum.drop(words, 1))
    |> Enum.all?(fn {%{finish: finish}, %{start: start}} ->
      Regex.match?(@gap, binary_part(text, finish, start - finish))
    end)
  end

  defp replacement([%{start: start} | _rest] = words, value) do
    {start, List.last(words).finish - start, digits(value)}
  end

  # `half an hour` loses the hyphen or the space after it with the rest.
  defp replacement([%{start: start} | _rest], value, space, [%{start: finish} | _more]) do
    {start, finish - start, digits(value) <> space}
  end

  # Three decimals would be thousands where the point groups them.
  defp digits(value) when is_float(value) do
    if value == trunc(value) do
      digits(trunc(value))
    else
      pad(:erlang.float_to_binary(value, [:short]))
    end
  end

  defp digits(value) do
    Integer.to_string(value)
  end

  defp pad(written) do
    case String.split(written, ".") do
      [_whole, decimals] when byte_size(decimals) == 3 -> written <> "0"
      _parts -> written
    end
  end

  @doc false
  @spec written([{non_neg_integer(), non_neg_integer(), String.t()}], String.t()) ::
          {String.t(), [Plain.replacement()]}
  def written([], text) do
    {text, []}
  end

  def written(replacements, text) do
    {parts, position} =
      Enum.map_reduce(replacements, 0, fn {start, length, digits}, position ->
        {[binary_part(text, position, start - position), digits], start + length}
      end)

    rest = binary_part(text, position, byte_size(text) - position)

    {IO.iodata_to_binary([parts, rest]),
     Enum.map(replacements, fn {start, length, digits} -> {start, length, byte_size(digits)} end)}
  end
end
