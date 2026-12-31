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

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.Name
  alias Reckon.{Currency, Language, Lexicon, Locales, Plain, Units}
  alias Reckon.Language.KanjiNumerals
  alias Reckon.Temporal.Recurrence.Lasting
  alias Reckon.Tokenizer.SpokenSums

  @to_hour Language.words(:spelled_to_hour)

  @word ~r/\d+(?:[.,]\d+)?|[\p{L}\p{M}\x{00AD}]+/u

  # What may be between two words of one number.
  @gap ~r/^(?:\s+|-)$/u

  # What a number that is the whole of an operand has before it and after it.
  @before_operand ~r/(?:^|[-+*\/×÷−–(=^])\s*$/u
  @sign_before ~r/(?:^|[-+*\/×÷−–(=^])\s*(?:#{Language.pattern(:spelled_sign)})\s+$/iu
  @after_operand ~r/^\s*(?:$|[+*\/×÷−–)^]|-(?!\p{L}))/u

  # A number in digits, a percentage or an amount.
  @figure ~r/^\p{Sc}?\d[\d.,]*(?:%|\p{Sc})?$|^[%\p{Sc}]$/u

  # What a word that a number begins with may not be joined to.
  @joined_before ~r/[\p{L}\p{N}'’@#_.-]$/u
  @word_before ~r/([\p{L}\p{M}]+)(?:\s+|-)$/u
  @digit_next ~r/^ \d/

  @after_digits ~r/\d\s*$/u

  # `fifty €`, and not the `two $50` of `table for two $50`.
  @symbol_next ~r/^\s*[%\p{Sc}](?!\s?\d)/u

  # The most words in a CLDR number, `quatre vingt dix neuf`, and in the name of
  # a unit or a currency.
  @longest_number 4
  @longest_name 3

  @priced_things ~r/^\s+\p{Sc}\d[\d.,]*(?:\s+\p{L}|\s*$)/u

  @thing_and_price ~r/^\s+\p{L}+\s+\p{Sc}\d[\d.,]*\s*$/u

  # What is counted, up to the word before its price.
  @counted ~r/^((?:\s+[\p{L}'’-]+){1,4})\s+(?:\p{Sc}|\d)/u

  # `twenty to 7pm` is a time.
  @half_day ~r/\d\s?[ap]\.?m/iu

  @partitive_scale 1_000_000

  # What is as often no number: `un vélo neuf`.
  @also_words Language.words(:spelled_also_words)

  @into Language.words(:spelled_into)

  # A hundred that takes a scale after it and nothing smaller.
  @hundred_alone for {_language, word} <- Language.table(:spelled_hundred_alone), do: word

  # What is a working day only with a word for a day after it.
  @qualifiers Language.words(:spelled_qualifiers)

  @typep word :: %{text: String.t(), name: String.t(), start: integer(), finish: integer()}

  @doc false
  @spec digits(String.t(), Locales.tag(), MapSet.t(String.t()), :in_place | :everywhere) ::
          {String.t(), [Plain.replacement()]}
  def digits(text, locale, names, where \\ :in_place) do
    if trait?(Locales.language(locale), :kanji) do
      KanjiNumerals.digits(text, names)
    else
      words = words(text)

      context = %{text: text, locale: locale, names: named_words(names), where: where}

      cond do
        not repeats?(words, context) -> written(replace(words, context), text)
        where == :in_place -> {text, []}
        true -> written(in_repeat(words, context), text)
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

  # The hours and lengths of a repeat, `every Monday at nine`. The count that comes after
  # its `every`, and a half, are read with the repeat.
  defp in_repeat([], _context) do
    []
  end

  defp in_repeat([word | rest] = words, context) do
    if Lexicon.every?(word.name, context.locale) do
      in_repeat(Enum.drop(rest, 1), context)
    else
      case whole_number(words, context) do
        {:ok, replacements, after_number} -> replacements ++ in_repeat(after_number, context)
        :error -> in_repeat(rest, context)
      end
    end
  end

  defp whole_number([first | rest] = words, context) do
    if joined?(first, context) or ordinal?(first, rest, context) do
      :error
    else
      spelled(words, context)
    end
  end

  # `twenty first` is one word more often than it is a number and another.
  defp ordinal?(first, [next | _rest], context) do
    adjacent?([first, next], context) and
      match?({:ok, _position}, Lexicon.ordinal(first.name <> "-" <> next.name, context.locale))
  end

  defp ordinal?(_first, [], _context) do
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
    with :ok <- check(not on_the_clock?(hd(before), context)),
         :ok <- check(Units.named?(unit.text, context.locale)),
         :ok <- check(adjacent?([List.last(before), unit], context)),
         {:ok, part, count} <- part(after_unit, context),
         {half, rest} = Enum.split(after_unit, count),
         :ok <- check(adjacent?([unit | half], context)) do
      finish = List.last(half).finish

      {:ok, [replacement(before, value + part), {unit.finish, finish - unit.finish, ""}], rest}
    end
  end

  # `à trois heures et demie` is half past three, which
  # `Reckon.Temporal.ClockWords` reads.
  defp on_the_clock?(%{start: start}, %{text: text, locale: locale}) do
    case Language.fetch(:spelled_clock_before, Locales.language(locale)) do
      {:ok, before} -> Regex.match?(before, binary_part(text, 0, start))
      :error -> false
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
         :ok <- check(not hour_next?(half, rest, context)),
         {second_article, rest} = article_after(rest, context),
         taken = article ++ [half | second_article],
         :ok <- own(taken, context),
         :ok <- check(quantity_next?(rest, taken, context)) do
      {:ok, [replacement(taken, 0.5, " ", rest)], rest}
    end
  end

  # `halb 10` is half past nine, and never half of ten.
  defp hour_next?(%{name: name}, [%{text: text} | _rest], %{locale: locale}) do
    Language.word?(:spelled_half_to, name, locale) and match?({_hour, ""}, Integer.parse(text))
  end

  defp hour_next?(_half, _rest, _context) do
    false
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
         :ok <- check(not genitive_next?(rest, context)),
         :ok <- own(taken, context) do
      whole_operand(value / parts, taken, rest, context)
    end
  end

  # `ein Drittel der 90`
  defp genitive_next?([%{text: text} | _rest], %{locale: locale}) do
    Lexicon.genitive?(text, locale)
  end

  defp genitive_next?([], _context) do
    false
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
         :ok <- check(not after_digits?(first, taken, context)),
         :ok <- check(not article_in_prose?(taken, rest, context)),
         :ok <- check(not percent?(first, context)) do
      with :error <- number_in_place(value, taken, rest, context) do
        number_anywhere(value, taken, rest, context)
      end
    end
  end

  # The `two` of `split €90 between two people`, for a caller that asks whether
  # the line has an answer with it. One that a digit follows would run into it.
  defp number_anywhere(value, taken, rest, %{where: :everywhere} = context)
       when is_integer(value) and value > 0 do
    if (value == 1 and not ends_hours?(taken, context)) or also_word?(taken, context) or
         Regex.match?(~r/^\s*\d/u, text_after(taken, context)) or
         number_after?(rest, context) or
         every_other?(lowercased(text_before(taken, context)), context) do
      :error
    else
      {:ok, [replacement(taken, value)], rest}
    end
  end

  defp number_anywhere(_value, _taken, _rest, _context) do
    :error
  end

  # The `one` of `Sunday brunch eleven to one`
  defp ends_hours?(taken, %{locale: locale} = context) do
    {before, last} =
      taken
      |> text_before(context)
      |> lowercased()
      |> Enum.split(-1)

    Enum.any?(last, &Language.word?(:times_of_day_to, &1, locale)) and
      value?(List.last(before), locale)
  end

  # The `neuf` of `un vélo neuf`, and not that of `de neuf à dix-sept`.
  defp also_word?([%{name: name} | _more] = taken, context) do
    before =
      taken
      |> text_before(context)
      |> lowercased()
      |> List.last()

    name in @also_words and
      not Language.word?(:spelled_before_also_words, before || "", context.locale)
  end

  # `nineteen eighty` is a year, and `at nine three times` has two numbers.
  defp number_after?(rest, context) do
    case cardinal(rest, context) do
      {:ok, _value, count} ->
        rest
        |> Enum.slice(count, 1)
        |> Enum.any?(&Lasting.counting?(&1.text, context.locale))
        |> Kernel.not()

      :error ->
        false
    end
  end

  # The `deux` of `un lundi sur deux` is read with its day.
  defp every_other?([], _context) do
    false
  end

  defp every_other?([_ | _] = before, context) do
    Language.word?(:counted_after_day, List.last(before), context.locale)
  end

  # `split €90 four ways` has an amount and then how many share it.
  defp after_digits?(first, taken, context) do
    Regex.match?(@after_digits, binary_part(context.text, 0, first.start)) and
      not ways?(taken, context)
  end

  # `un` and `eine` are articles more often than numbers: `est-il un jour
  # ouvrable`. One that does not begin its part of the sum is an article, unless
  # a scale comes after it.
  defp article_in_prose?([%{name: name} = article], rest, context) do
    Lexicon.article?(name, context.locale) and
      (before_digit?(article, context) or
         (not begins?([article], context) and
            not Enum.any?(Enum.take(rest, 1), &scale?(&1, context))))
  end

  defp article_in_prose?(_taken, _rest, _context) do
    false
  end

  # `más un 20 %`
  defp before_digit?(%{start: start, name: name}, %{text: text}) do
    following = start + byte_size(name)

    String.match?(binary_part(text, following, byte_size(text) - following), @digit_next)
  end

  # The `ciento` of `20 por ciento` is no hundred.
  defp percent?(%{name: name, start: start}, %{text: text, locale: locale}) do
    case Regex.run(@word_before, binary_part(text, 0, start)) do
      [_whole, before] -> percent_name?("#{before} #{name}", locale)
      nil -> false
    end
  end

  # `pour cent` is a name of CLDR's, and `por ciento` is not.
  defp percent_name?(words, locale) do
    Lexicon.percent?(words, locale) or Units.named?(words, locale)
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

  # How many of its scale a number is, 1.5 of `eineinhalb Millionen`.
  defp scales(value, scale) when is_integer(value) do
    div(value, scale)
  end

  defp scales(value, scale) do
    value / scale
  end

  # What ends in a scale keeps it, `two million`, since `Scales` knows what may
  # come after one: `deux millions d'euros`.
  defp number_in_place(value, taken, rest, context) do
    {last, counted} = List.pop_at(taken, -1)

    case scale(last, context) do
      {:ok, scale} when scale >= @partitive_scale and counted != [] ->
        {:ok, [replacement(counted, scales(value, scale))], rest}

      _no_scale ->
        if quantity_next?(rest, taken, context) or scaled?(taken, context) or
             priced?(taken, context) or shared_by?(taken, context) do
          {:ok, [replacement(taken, value)], rest}
        else
          whole_operand(value, taken, rest, context)
        end
    end
  end

  # `two hundred` and `a dozen` are numbers wherever they are, but for the `a
  # dozen eggs $5` that says what the dozen cost.
  defp scaled?([%{name: name}, _scale | _rest] = taken, context) do
    Enum.any?(taken, &match?({:ok, _scale}, scale(&1, context))) and
      not (Lexicon.article?(name, context.locale) and
             Regex.match?(@thing_and_price, text_after(taken, context)))
  end

  defp scaled?(_taken, _context) do
    false
  end

  defp shared_by?(taken, %{locale: locale} = context) do
    pattern = Language.fetch!(:spelled_shared_by, Locales.language(locale))

    Regex.match?(pattern, text_before(taken, context)) or ways?(taken, context)
  end

  defp ways?(taken, %{locale: locale} = context) do
    ways = Language.get(:spelled_ways_next, Locales.language(locale))

    not is_nil(ways) and Regex.match?(ways, text_after(taken, context))
  end

  # `five apples at $2`, `two €20 notes`.
  defp priced?(taken, context) do
    after_number = text_after(taken, context)

    begins?(taken, context) and
      (Regex.match?(@priced_things, after_number) or at_a_price?(after_number, context.locale))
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
    after_number = text_after(taken, context)

    if opposite?(value, taken, after_number, context) or
         (begins?(taken, context) and
            (Regex.match?(@after_operand, after_number) or
               operator_after?(after_number, context.locale) or
               SpokenSums.ends?(
                 lowercased(text_before(taken, context)),
                 lowercased(after_number),
                 context.locale
               ))) do
      {:ok, [replacement(taken, value)], rest}
    else
      :error
    end
  end

  # One value, one word and another are all the line has. `one` is an article as
  # often as a number.
  defp opposite?(value, _taken, _after_number, _context)
       when value == 1 or not is_integer(value) do
    false
  end

  defp opposite?(_value, taken, after_number, context) do
    not percent?(hd(taken), context) and stands_opposite?(taken, after_number, context)
  end

  defp stands_opposite?(taken, after_number, context) do
    before = lowercased(text_before(taken, context))
    next = lowercased(after_number)

    case {before, next} do
      {[], [to, hour | _rest]} when to in @to_hour ->
        figures?([hour]) and not Regex.match?(@half_day, after_number)

      {[], [word | [_ | _] = value]} ->
        between?(word, context) and figures?(value)

      {[_, _ | _], []} ->
        after?(List.last(before), context) and figures?(Enum.drop(before, -1))

      _more ->
        false
    end
  end

  defp between?(word, %{locale: locale}) do
    word in Language.get(:spelled_between, Locales.language(locale), [])
  end

  # `45 € en deux` is half of it.
  defp after?(word, context) do
    word not in @into and between?(word, context)
  end

  defp figures?([first | _rest] = value) do
    length(value) <= 5 and Regex.match?(~r/^\p{Sc}?\d/u, first)
  end

  defp begins?([%{start: start} | _rest], %{text: text, locale: locale}) do
    before = binary_part(text, 0, start)

    Regex.match?(@before_operand, before) or Regex.match?(@sign_before, before) or
      operator_before?(before, locale) or
      SpokenSums.begins?(lowercased(before), locale)
  end

  defp lowercased(text) do
    text
    |> String.downcase()
    |> String.split()
  end

  defp text_before([%{start: start} | _rest], %{text: text}) do
    binary_part(text, 0, start)
  end

  # `twelve plus five`, `10 % von tausend`. The word for the sum has a number on
  # its other side too, in digits or in words.
  defp operator_before?(before, locale) do
    words = String.split(String.downcase(before))

    Enum.any?(sums(locale) ++ of(locale), fn operator ->
      {value, last} = Enum.split(words, -length(operator))

      last == operator and value?(List.last(value), locale)
    end)
  end

  defp operator_after?(rest, locale) do
    words = String.split(String.downcase(rest))

    Enum.any?(sums(locale), fn operator ->
      {first, value} = Enum.split(words, length(operator))

      first == operator and value?(List.first(value), locale)
    end)
  end

  defp sums(locale) do
    words =
      locale
      |> Lexicon.operator_words()
      |> Map.keys()

    Enum.map(["x" | words], &String.split/1)
  end

  defp of(locale) do
    Enum.map(Lexicon.surfaces(:of, locale), &[&1])
  end

  defp value?(nil, _locale) do
    false
  end

  defp value?(word, locale) do
    Regex.match?(@figure, word) or
      word
      |> String.split("-")
      |> Enum.any?(&match?({:ok, _number}, Lexicon.number(Name.fold(&1), locale)))
  end

  defp text_after(taken, %{text: text}) do
    %{finish: finish} = List.last(taken)

    binary_part(text, finish, byte_size(text) - finish)
  end

  # A unit, a currency, a scale or a sign for one comes next.
  defp quantity_next?(rest, taken, context) do
    after_number = text_after(taken, context)

    Regex.match?(@symbol_next, after_number) or
      (match?([_ | _], rest) and not Regex.match?(~r/^-/u, unhalved(after_number, taken, context)) and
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
      {:ok, terms, taken} -> more(Enum.split(words, taken), terms, count + taken, context)
      :error -> total(terms, count)
    end
  end

  # The Spanish `cien` takes a scale after it and nothing smaller, which is said
  # with `ciento`: `aumentar cien un 20 %`.
  # The four of `two million / four` is a number of its own.
  defp more({taken, [next | _more] = rest}, terms, count, context) do
    last = List.last(taken)

    if (last.name in @hundred_alone and not scale?(next, context)) or
         not (adjacent?([last, next], context) or grouped?(last, rest, context)) do
      total(terms, count)
    else
      cardinal(rest, terms, count, context)
    end
  end

  defp more({_taken, []}, terms, count, _context) do
    total(terms, count)
  end

  # `one thousand, two hundred`, and not the four of `sum of two million, four`.
  defp grouped?(last, [next | _more] = rest, %{text: text} = context) do
    between = binary_part(text, last.finish, next.start - last.finish)

    between =~ ~r/^,\s+$/ and scale?(last, context) and
      rest
      |> Enum.take(3)
      |> Enum.any?(&scale?(&1, context))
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
    if Language.word?(:spelled_hundreds, name, locale) do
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

  defp replacement(words, value, _space, []) do
    replacement(words, value)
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
    replacements = apart(replacements, 0)

    {parts, position} =
      Enum.map_reduce(replacements, 0, fn {start, length, digits}, position ->
        {[binary_part(text, position, start - position), digits], start + length}
      end)

    rest = binary_part(text, position, byte_size(text) - position)

    {IO.iodata_to_binary([parts, rest]),
     Enum.map(replacements, fn {start, length, digits} -> {start, length, byte_size(digits)} end)}
  end

  # What two patterns have both found is written once: `fino a partire dalle 9` has a
  # `fino a` and an `a partire dalle`.
  defp apart([{start, _length, _digits} | rest], position) when start < position do
    apart(rest, position)
  end

  defp apart([{start, length, _digits} = replacement | rest], _position) do
    [replacement | apart(rest, start + length)]
  end

  defp apart([], _position) do
    []
  end
end
