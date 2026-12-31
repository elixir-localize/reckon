defmodule Reckon.Lexicon do
  @moduledoc """
  The operator vocabulary of the calculation language, per locale.

  A lexicon maps *roles* — what a word does — to the surface forms that express
  it. `:to` is the conversion role; `to`, `in` and `as` all express it in
  English.

  ## Why this is hand-authored and not derived

  Almost everything else a line needs is CLDR data reached through Localize:
  month and weekday names, era markers, unit display names and their plurals,
  currency names and symbols, timezone city names, and the decimal and grouping
  separators that decide how a number reads. None of that appears here.

  What CLDR does not supply is the vocabulary of *operators* a person types
  when writing a calculation in prose — `of`, `off`, `per`, `each`, `after`,
  `ago`. Those are written by hand, in the module of each language, and are
  looked up here. `Reckon.Language` says what such a module has.

  ## Why not Gettext

  These are input alternatives, not output messages: many surface forms map to
  one role, which is the opposite of a msgid mapping to one rendering. A plain
  data table is the right vehicle. Translatable *output* still goes through
  `Reckon.Gettext` and MF2.

  ## Scope

  English, German, French, Spanish, Italian and Japanese. Month names, weekday names, unit
  names, currency symbols, number separators and the order of a date come from CLDR.

  The words here are not all that a language needs. Phrases differ in their order and
  their shape as well as in their words, and the module of each language has tables
  for that too, which the modules that read each phrase look in.

  """

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.{HourMarkers, Name}
  alias Reckon.{Language, Locales}
  alias Reckon.Lexicon.{Tables, Words}

  @type role ::
          :to
          | :per
          | :after
          | :before
          | :of
          | :off
          | :on
          | :intersect
          | :of_reversed
          | :per_reversed

  @type aggregate :: :sum | :average | :median | :count | :minimum | :maximum

  @type deictic ::
          :now
          | :today
          | :tomorrow
          | :yesterday
          | :day_after_tomorrow
          | :day_before_yesterday
          | {period(), -1..1}

  @type period :: :week | :month | :year | :quarter

  # Recurrence vocabulary. Weekday and month names are *not* here — CLDR
  # supplies those, so `every Monday` and `jeden Montag` find their day the
  # same way. What is left is the three things CLDR has no table for: the word
  # that marks a phrase as recurring, the spelled ordinals that position an
  # occurrence within its period, and the word for a working day.
  #
  # Inflection is the reason these lists are longer than the operator ones. A
  # German ordinal agrees with its noun and a French one with its gender, and
  # a lexicon that matches surface forms has to carry every form a person might
  # type. Listing them is dull and it is also the whole job — there is no
  # morphological analyser here, and adding one to save thirty words would be a
  # far larger thing to get wrong.
  # How many periods apart a spelled interval puts its occurrences, from two:
  # `every first week` is not a phrase, and one is what a period already
  # means, so a position of 1 is no interval. `last` is -1 and is a position
  # rather than a count, which the same floor keeps out. See
  # `intervals/1`.
  @intervals 2..12

  @apostrophes ["'", "’"]

  @part_words (for {language, parts} <- Language.table(:parts), into: %{} do
                 {language, for({phrase, part} <- parts, do: {String.split(phrase), part})}
               end)

  # Abbreviations that are written alike in every language.
  @unit_symbols %{
    "mpg" => "mile-per-gallon",
    "kbps" => "kilobit-per-second",
    "mbps" => "megabit-per-second",
    "gbps" => "gigabit-per-second",
    "tbps" => "terabit-per-second",
    "kib" => "kibibyte",
    "mib" => "mebibyte",
    "gib" => "gibibyte",
    "tib" => "tebibyte"
  }

  # `MB` is eight times `Mb`, so only the capital says which is meant. In small letters a
  # size is in bytes, as that of a file is, and a speed is in bits.
  @bytes %{
    "kb" => "kilobyte",
    "mb" => "megabyte",
    "gb" => "gigabyte",
    "tb" => "terabyte",
    "pb" => "petabyte",
    "kBps" => "kilobyte-per-second",
    "KBps" => "kilobyte-per-second",
    "MBps" => "megabyte-per-second",
    "GBps" => "gigabyte-per-second",
    "TBps" => "terabyte-per-second"
  }

  # Units written without their capitals, `120 kwh`. A `mw` is left out: it is a thousandth of
  # a watt as well as a million.
  @without_capitals %{
    "hz" => "hertz",
    "khz" => "kilohertz",
    "mhz" => "megahertz",
    "ghz" => "gigahertz",
    "hpa" => "hectopascal",
    "kpa" => "kilopascal",
    "kj" => "kilojoule",
    "kv" => "kilovolt",
    "kw" => "kilowatt",
    "wh" => "watt-hour",
    "kwh" => "kilowatt-hour",
    "mwh" => "megawatt-hour"
  }

  # What everyone calls a kilogram, in each language written in Latin letters.
  # Japanese `キロ` is a kilometre as often.
  @kilograms ~w(kilo kilos)

  @scale_words (for {language, scales} <- Language.table(:scales), into: %{} do
                  words = for {scale, forms} <- scales, form <- forms, do: {form, scale}

                  {language, Name.folded_index(Map.new(words))}
                end)

  @share_words (for {language, shares} <- Language.table(:shares), into: %{} do
                  words = for {share, forms} <- shares, form <- forms, do: {form, share}

                  {language, Name.folded_index(Map.new(words))}
                end)

  # Looked up with accents folded away, as every other name a reader types is.
  @currency_codes (for {language, nouns} <- Language.table(:currency_nouns), into: %{} do
                     codes = for {code, forms} <- nouns, form <- forms, do: {form, code}

                     {language, Name.folded_index(Map.new(codes))}
                   end)

  @shared_currency_codes (for {language, nouns} <- Language.table(:shared_currency_nouns),
                              into: %{} do
                            codes = for {code, forms} <- nouns, form <- forms, do: {form, code}

                            {language, Name.folded_index(Map.new(codes))}
                          end)

  @doc """
  The function a word names, when that word is alone on a line.

  ### Arguments

  * `word` is the line's whole text, trimmed.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, function}` where function is `:sum`, `:average`, `:median`,
    `:count`, `:minimum` or `:maximum`.

  * `:error` when the word names no function in this locale, which is what
    makes `somme` a calculation on a French sheet and prose on an English one.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.aggregate("sum", english)
      {:ok, :sum}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.aggregate("Mean", english)
      {:ok, :average}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.aggregate("Durchschnitt", german)
      {:ok, :average}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.aggregate("breakfast", english)
      :error

  """
  @spec aggregate(String.t(), Locales.tag()) :: {:ok, aggregate()} | :error
  def aggregate(word, locale) when is_binary(word) do
    word = String.downcase(word)

    :aggregates
    |> Language.fetch!(language(locale))
    |> Enum.find_value(:error, fn {function, words} ->
      if word in words do
        {:ok, function}
      end
    end)
  end

  @doc false
  # Whether a word is a subtotal, which a total below it has in it.
  @spec subtotal?(String.t(), Locales.tag()) :: boolean()
  def subtotal?(word, locale) do
    String.downcase(word) in Language.fetch!(:subtotals, language(locale))
  end

  @doc false
  # The words for a total, longest first.
  @spec totals(Locales.tag()) :: [String.t()]
  def totals(locale) do
    :aggregates
    |> Language.fetch!(language(locale))
    |> Map.fetch!(:sum)
    |> Enum.sort_by(&String.length/1, :desc)
  end

  @doc """
  The sun or moon events that a line of words names.

  ### Arguments

  * `words` are the line's words, in order.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A list of `{event, form}` with no event twice, where `event` is `:sunrise`,
    `:sunset`, `:moonrise`, `:moonset`, `:moon_phase` or `:daylight` and `form` is
    how it is written. It is empty for nearly every line.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.sky_events(["sunrise", "tomorrow"], english)
      [sunrise: "sunrise"]

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.sky_events(["lever", "du", "soleil"], french)
      [sunrise: "lever du soleil"]

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.sky_events(["月", "の", "出"], japanese)
      [moonrise: "月の出"]

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.sky_events(["breakfast"], english)
      []

  """
  @spec sky_events([String.t()], Locales.tag()) :: [{atom(), String.t()}]
  def sky_events(words, locale) when is_list(words) do
    spaced = Enum.map_join(words, " ", &String.downcase/1)

    :sky
    |> Language.fetch!(language(locale))
    |> sky_forms()
    |> Enum.reduce({[], spaced}, &event_named/2)
    |> elem(0)
    |> Enum.reverse()
    |> Enum.uniq_by(fn {event, _form} -> event end)
  end

  # The form is taken out, so the `日の出` of a longer one is not named again.
  defp event_named({form, event}, {events, line}) do
    # The `aube` of `l'aube` is a word of its own.
    words = String.split(line, ~r/\s+|(?<=['’])/u, trim: true)
    tight = line |> String.split() |> Enum.join()

    cond do
      not names_event?(form, words, line, tight) -> {events, line}
      latin_script?(form) -> {[{event, form} | events], String.replace(line, form, "·")}
      true -> {[{event, form} | events], String.replace(tight, form, "·")}
    end
  end

  # Longest first, so `phase of the moon` is read as the phase rather than
  # `moon` alone being caught by a shorter form.
  defp sky_forms(table) do
    for({event, forms} <- table, form <- forms, do: {form, event})
    |> Enum.sort_by(fn {form, _event} -> -String.length(form) end)
  end

  defp names_event?(form, words, spaced, tight) do
    cond do
      String.contains?(form, " ") -> String.contains?(spaced, form)
      form in words -> true
      latin_script?(form) -> false
      true -> String.contains?(tight, form)
    end
  end

  defp latin_script?(form) do
    String.match?(form, ~r/[a-z]/u)
  end

  @doc """
  The currency a bare noun such as `dollars` names by custom.

  ### Arguments

  * `noun` is the noun as written, in any case, with or without its accents.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, code}` where `code` is an ISO 4217 code as an atom. Whether a reader
    means their own country's instead is for `Reckon.Currency` to say.

  * `:error` when the noun names no currency, or could name several.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.currency_noun("pounds", english)
      {:ok, :GBP}

      iex> {:ok, spanish} = Reckon.Locales.resolve("es")
      iex> Reckon.Lexicon.currency_noun("Dolares", spanish)
      {:ok, :USD}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.currency_noun("francs", english)
      :error

  """
  @spec currency_noun(String.t(), Locales.tag()) :: {:ok, atom()} | :error
  def currency_noun(noun, locale) when is_binary(noun) do
    @currency_codes
    |> Map.get(language(locale), @currency_codes.en)
    |> Map.fetch(Name.fold(noun))
  end

  @doc """
  An example of the currencies a noun such as `francs` could be, where several
  countries have one.

  ### Arguments

  * `noun` is the noun as written, in any case, with or without its accents.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * An ISO 4217 code as an atom, or

  * `nil` when the noun names no currency, or one alone.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.shared_currency_noun("francs", english)
      :CHF

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.shared_currency_noun("yen", english)
      nil

  """
  @spec shared_currency_noun(String.t(), Locales.tag()) :: atom() | nil
  def shared_currency_noun(noun, locale) when is_binary(noun) do
    @shared_currency_codes
    |> Map.get(language(locale), @shared_currency_codes.en)
    |> Map.get(Name.fold(noun))
  end

  @doc """
  Whether a word says what form money is in or what it is spent on, and not
  what to convert it to: the `cash` of `100 EUR in cash`.

  ### Arguments

  * `word` is the word as written, in any case.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.money_form?("cash", english)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.money_form?("bananas", english)
      false

  """
  @spec money_form?(String.t(), Locales.tag()) :: boolean()
  def money_form?(word, locale) when is_binary(word) do
    String.downcase(word) in Language.get(:money_forms, language(locale), [])
  end

  @doc """
  Whether a currency's noun is another word as often, after a number.

  ### Arguments

  * `noun` is the noun as written.

  * `locale` is the locale whose vocabulary to read. English alone has such
    nouns.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.ambiguous_currency_noun?("won", english)
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.ambiguous_currency_noun?("won", german)
      false

  """
  @spec ambiguous_currency_noun?(String.t(), Locales.tag()) :: boolean()
  def ambiguous_currency_noun?(noun, locale) when is_binary(noun) do
    String.downcase(noun) in Language.get(:ambiguous_currency_nouns, language(locale), [])
  end

  @doc """
  The bare nouns for each currency that has one.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A map from an ISO 4217 code to its forms, the noun itself first.

  ### Example

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.currency_nouns(german)[:GBP]
      ["pfund", "pfund sterling"]

  """
  @spec currency_nouns(Locales.tag()) :: %{atom() => [String.t()]}
  def currency_nouns(locale) do
    Language.fetch!(:currency_nouns, language(locale))
  end

  @doc """
  The trip vocabulary for a locale.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A map with `:opens`, `:ends`, `:stays` and `:at`, each a list of lowercased
    forms.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.trip(german).opens
      ["reise"]

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> "nuits" in Reckon.Lexicon.trip(french).stays
      true

  """
  @spec trip(Locales.tag()) :: %{
          opens: [String.t()],
          ends: [String.t()],
          stays: [String.t()],
          at: [String.t()]
        }
  def trip(locale) do
    Language.fetch!(:trip, language(locale))
  end

  @doc """
  Whether a word names a sales tax.

  ### Arguments

  * `word` is the word to test.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.tax?("VAT", english)
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.tax?("MwSt", german)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.tax?("breakfast", english)
      false

  """
  @spec tax?(String.t(), Locales.tag()) :: boolean()
  def tax?(word, locale) when is_binary(word) do
    String.downcase(word) in Language.fetch!(:taxes, language(locale))
  end

  @doc """
  The words that qualify a year as uncertain.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A map with `:approximate` and `:before_era`, each a list of lowercased
    forms.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> "ungefähr" in Reckon.Lexicon.uncertainty(german).approximate
      true

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> "紀元前" in Reckon.Lexicon.uncertainty(japanese).before_era
      true

  """
  @spec uncertainty(Locales.tag()) :: %{approximate: [String.t()], before_era: [String.t()]}
  def uncertainty(locale) do
    Language.fetch!(:uncertainty, language(locale))
  end

  @doc """
  The financial vocabulary for a locale.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A map with `:repayment`, `:interest`, `:present_value`, `:joins`,
    `:total` and `:compounding` — each a list of lowercased forms — and
    `:frequencies`, a map from form to `:daily`, `:weekly`, `:monthly`,
    `:quarterly` or `:annually`.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> "zinsen" in Reckon.Lexicon.finance(german).interest
      true

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.finance(french).frequencies["mensuelle"]
      :monthly

  """
  @spec finance(Locales.tag()) :: map()
  def finance(locale) do
    Language.fetch!(:finance, language(locale))
  end

  @doc """
  Returns the moment a word or phrase names relative to the present, if any.

  A day is named: `now`, `today`, `tomorrow`, `yesterday` and, where the
  locale has words for them, the day either side of those. A period is
  described, as `{period, offset}` — `{:month, 1}` for `next month` — for a
  month, a year and a quarter, at an offset of -1, 0 or 1.

  ### Arguments

  * `word` is the surface form to look up. A phrase is written with one space
    between its words, as the tokenizer rejoins it.

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, deictic}` where deictic names a day, such as `:today`, or
    describes a period, such as `{:month, -1}`, or

  * `:error` otherwise.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.deictic("today", english)
      {:ok, :today}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.deictic("next month", english)
      {:ok, {:month, 1}}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.deictic("letztes Jahr", german)
      {:ok, {:year, -1}}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.deictic("Tuesday", english)
      :error

  """
  @spec deictic(String.t(), Locales.tag()) :: {:ok, deictic()} | :error
  def deictic(word, locale) when is_binary(word) do
    downcased = String.downcase(word)

    locale
    |> deictics()
    |> Enum.find_value(:error, fn {moment, forms} ->
      if downcased in forms do
        {:ok, moment}
      end
    end)
  end

  @doc """
  Returns the role a word plays in the given locale, if any.

  Lookup is case-insensitive.

  ### Arguments

  * `word` is the surface form to look up.

  * `locale` is a locale identifier. Only locales with an authored lexicon
    resolve.

  ### Returns

  * `{:ok, role}` when the word is in the locale's lexicon.

  * `:error` otherwise.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.role("to", english)
      {:ok, :to}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.role("PER", english)
      {:ok, :per}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.role("meters", english)
      :error

  """
  @spec role(String.t(), Locales.tag()) :: {:ok, role()} | :error
  def role(word, locale) when is_binary(word) do
    downcased = String.downcase(word)

    locale
    |> lexicon()
    |> Enum.find_value(:error, fn {role, forms} ->
      if downcased in forms do
        {:ok, role}
      end
    end)
  end

  @doc """
  Parts a word from the "of" elided onto the front of it.

  French writes `de` as `d'` before a vowel and joins it to the word after, so
  `d'août` is two words with no space between them.

  ### Arguments

  * `word` is the word to part, in any case.

  * `locale` is a locale identifier. Only a locale whose lexicon has an elided
    form parts anything.

  ### Returns

  * `{elided, rest}`, which put together are the word. `elided` is empty when
    there is nothing to part.

  ### Examples

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.split_elision("d'août", french)
      {"d'", "août"}

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.split_elision("mars", french)
      {"", "mars"}

  """
  @spec split_elision(String.t(), Locales.tag()) :: {String.t(), String.t()}
  def split_elision(word, locale) when is_binary(word) do
    if String.contains?(word, @apostrophes) do
      part_elision(word, locale)
    else
      {"", word}
    end
  end

  defp part_elision(word, locale) do
    {opening, rest} = String.split_at(word, 2)

    if rest != "" and String.ends_with?(opening, @apostrophes) and
         match?({:ok, :of}, role(opening, locale)) do
      {opening, rest}
    else
      {"", word}
    end
  end

  @doc """
  Returns the whole lexicon table for a locale.

  ### Arguments

  * `locale` is a locale identifier.

  ### Returns

  * A map of role to surface forms. Locales without an authored lexicon return
    the `:en` table, so a sheet degrades to English operator words rather than
    losing the ability to calculate.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Map.fetch!(Reckon.Lexicon.lexicon(english), :to)
      ["to", "in", "as", "->"]

  """
  @spec lexicon(Locales.tag()) :: %{role() => [String.t()]}
  def lexicon(locale) do
    Language.fetch!(:lexicons, language(locale))
  end

  @doc """
  Every surface form this locale had to be told, rather than read from CLDR.

  The five authored tables and nothing else: the operator lexicon, the
  recurrence words a rule set cannot spell, preference targets, usages and the
  totalling words. It deliberately excludes everything CLDR supplies through
  `Reckon.Lexicon.Words`, so `heute` and `zweiter` do not appear while
  `jeden` and `letzte` do — which is the distinction being shown.

  ### Arguments

  * `locale` is the locale whose authored vocabulary is wanted.

  ### Returns

  * A `MapSet` of lowercased forms.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> authored = Reckon.Lexicon.authored(english)
      iex> MapSet.member?(authored, "every")
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> authored = Reckon.Lexicon.authored(english)
      iex> MapSet.member?(authored, "friday")
      false

  """
  @spec authored(Locales.tag()) :: MapSet.t(String.t())
  def authored(locale) do
    language = language(locale)
    recurrence = Language.fetch!(:recurrence, language)

    [
      :lexicons
      |> Language.fetch!(language)
      |> Map.values()
      |> List.flatten(),
      recurrence.every,
      recurrence.weekday,
      recurrence.what,
      List.flatten(recurrence.day_of_week),
      Map.keys(recurrence.ordinals),
      recurrence.links
      |> Map.values()
      |> List.flatten(),
      recurrence.exceptions
      |> Map.values()
      |> List.flatten()
      |> Enum.flat_map(&String.split/1),
      :aggregates
      |> Language.fetch!(language)
      |> Map.values()
      |> List.flatten(),
      Language.fetch!(:preferences, language),
      :usages
      |> Language.fetch!(language)
      |> Map.keys(),
      # Split, because a form may be several words — `lever du soleil` is three
      # — and what the underline marks is words.
      :sky
      |> Language.fetch!(language)
      |> Map.values()
      |> List.flatten()
      |> Enum.flat_map(&String.split/1),
      :trip
      |> Language.fetch!(language)
      |> Map.values()
      |> List.flatten(),
      Language.fetch!(:taxes, language),
      Language.fetch!(:at_rate, language),
      Language.get(:rate_first, language, []),
      Language.get(:halves, language, []),
      :wages
      |> Language.get(language, %{})
      |> Map.keys(),
      for table <- [Language.table(:scales), Language.table(:shares)] do
        table
        |> Map.get(language, table.en)
        |> Map.values()
      end,
      :counts
      |> Language.get(language, %{})
      |> Map.keys(),
      :currency_nouns
      |> Language.fetch!(language)
      |> Map.values()
      |> List.flatten()
      |> Enum.flat_map(&String.split/1),
      :finance
      |> Language.fetch!(language)
      |> Map.drop([:frequencies])
      |> Map.values()
      |> List.flatten()
      |> Enum.flat_map(&String.split/1),
      :finance
      |> Language.fetch!(language)
      |> Map.fetch!(:frequencies)
      |> Map.keys(),
      :uncertainty
      |> Language.fetch!(language)
      |> Map.values()
      |> List.flatten()
      # CLDR supplies the rest: month and weekday names, unit names, currency
      # symbols and the words for a calendar unit, so a duration and an amount
      # are read in every locale without a word of them being written here.
    ]
    |> List.flatten()
    |> Enum.map(&String.downcase/1)
    |> MapSet.new()
  end

  @doc false
  # The words from CLDR with the forms it leaves out, and each apostrophe as it
  # is typed.
  @spec build_deictics(atom(), %{deictic() => [String.t()]}) :: %{deictic() => [String.t()]}
  def build_deictics(language, words) do
    words
    |> Map.merge(Language.get(:more_deictics, language, %{}), fn _moment, forms, more ->
      forms ++ more
    end)
    |> Map.new(fn {moment, forms} ->
      {moment, Enum.uniq(forms ++ Enum.map(forms, &String.replace(&1, "’", "'")))}
    end)
  end

  @doc """
  Returns the deictic table for a locale.

  Used by the tokenizer to build a segmentation vocabulary for scripts written
  without word spaces.

  ### Arguments

  * `locale` is a locale identifier.

  ### Returns

  * A map of moment to surface forms.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Map.fetch!(Reckon.Lexicon.deictics(english), :today)
      ["today"]

  """
  @spec deictics(Locales.tag()) :: %{deictic() => [String.t()]}
  def deictics(locale) do
    locale
    |> language()
    |> Tables.deictics()
  end

  @doc """
  Returns whether a word or a phrase marks a line as recurring.

  Most locales mark it with one word — `every`, `jeden`, `chaque`, `cada` —
  and French and Spanish also mark it with two, because `tous` and `todos`
  mean "every" only with the definite article behind them: `tous les mois`,
  `todos los meses`. Both are entries here, so a caller tests whichever it
  has in hand.

  ### Arguments

  * `word` is the surface form to test, already downcased. A two-word marker
    is written with one space between its words.

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.every?("every", english)
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.every?("jeden", german)
      true

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.every?("tous les", french)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.every?("jeden", english)
      false

  """
  @spec every?(String.t(), Locales.tag()) :: boolean()
  def every?(word, locale) when is_binary(word) do
    word in recurrence(locale).every
  end

  @doc """
  Returns the period a recurrence marker carries in its own word.

  Most locales write the marker and the period apart — `every month`, `every
  other week` — and the period is the unit standing beside the marker, which
  CLDR already names, while the interval is a word `interval/2` reads.
  Japanese joins all of it, so `毎月` is "every month" in one word and `隔月`
  is "every other month", with no unit in the line to read. Those pairings
  are authored per locale, beside the markers themselves, and answer with the
  same CLDR unit identifier the separated forms resolve to.

  ### Arguments

  * `word` is the surface form to test, already downcased.

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, {unit, interval}}` where `unit` is a CLDR unit identifier such as
    `"month"` and `interval` is how many of them apart the occurrences fall,
    or

  * `:error` when the word carries no period.

  ### Examples

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.period("毎月", japanese)
      {:ok, {"month", 1}}

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.period("隔月", japanese)
      {:ok, {"month", 2}}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.period("every", english)
      :error

  """
  @spec period(String.t(), Locales.tag()) :: {:ok, {String.t(), pos_integer()}} | :error
  def period(word, locale) when is_binary(word) do
    periods = Map.get(recurrence(locale), :periods, %{})

    Map.fetch(periods, word)
  end

  @doc """
  Returns how many periods apart a word spaces a recurrence.

  `every other week` is every second week, and the word saying so may be an
  idiom with no number in it (`other`), the locale's spelling of the number
  (`two`, `zwei`, `deux`, `dos`) or of the position (`second`, `zweiten`,
  `segundo`). Both spellings come from the locale's own CLDR rule sets; only
  the idiom is authored.

  ### Arguments

  * `word` is the surface form to test, already downcased.

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, count}` where `count` is two or more, or

  * `:error` when the word spaces nothing out.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.interval("other", english)
      {:ok, 2}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.interval("zwei", german)
      {:ok, 2}

      iex> {:ok, spanish} = Reckon.Locales.resolve("es")
      iex> Reckon.Lexicon.interval("segundo", spanish)
      {:ok, 2}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.interval("week", english)
      :error

  """
  @spec interval(String.t(), Locales.tag()) :: {:ok, pos_integer()} | :error
  def interval(word, locale) when is_binary(word) do
    intervals = Map.get(recurrence(locale), :intervals, %{})

    Map.fetch(intervals, word)
  end

  @doc """
  Returns whether a word names a working day.

  ### Arguments

  * `word` is the surface form to test, already downcased.

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.weekday?("weekdays", english)
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.weekday?("werktage", german)
      true

  """
  @spec weekday?(String.t(), Locales.tag()) :: boolean()
  def weekday?(word, locale) when is_binary(word) do
    word in recurrence(locale).weekday
  end

  @doc """
  Returns how a word joins two weekdays, if it does.

  ### Arguments

  * `word` is the surface form to look up, already downcased.

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, :join}` for a word that adds another day, `{:ok, :span}` for one
    that runs from the first to the second, and `:error` otherwise.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.link("and", english)
      {:ok, :join}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.link("bis", german)
      {:ok, :span}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.link("except", english)
      :error

  """
  @spec link(String.t(), Locales.tag()) :: {:ok, :join | :span} | :error
  def link(word, locale) when is_binary(word) do
    links = recurrence(locale).links

    cond do
      word in links.join -> {:ok, :join}
      word in links.span -> {:ok, :span}
      true -> :error
    end
  end

  @doc """
  Returns the words that say when a recurrence begins or ends.

  ### Arguments

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * A map with `:words`, a list of `{phrase, kind}` with the longest phrase
    first; `:skip`, the words that may stand between the phrase and the date;
    and `:side`, which is `:after` where the phrase is written behind the date
    and `:before` otherwise.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {["until"], :until} in Reckon.Lexicon.bounds(english).words
      true

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.bounds(japanese).side
      :after

  """
  @spec bounds(Locales.tag()) :: %{
          words: [{[String.t()], atom()}],
          skip: [String.t()],
          side: :before | :after
        }
  def bounds(locale) do
    {skip, phrases} = Map.pop!(recurrence(locale).bounds, :skip)

    words =
      for {kind, phrases} <- phrases, phrase <- phrases do
        {String.split(phrase), kind}
      end

    side =
      if trait?(Locales.language(locale), :particles) do
        :after
      else
        :before
      end

    # `bis` is both `until` and `to`, and is `to` where there is a beginning.
    %{
      words: Enum.sort_by(words, fn {words, kind} -> {-length(words), kind != :to} end),
      skip: skip,
      side: side
    }
  end

  @doc """
  Returns the phrases that leave days out of a recurrence.

  ### Arguments

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * A list of `{words, kind}`, the longest phrase first. `kind` is `:before`
    for a phrase written in front of the days it leaves out, `:after` for one
    written behind them, and `:maybe` for one that leaves days out only when a
    weekday follows it.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {["except"], :before} in Reckon.Lexicon.exceptions(english)
      true

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> List.last(Reckon.Lexicon.exceptions(japanese))
      {["以外"], :after}

  """
  @spec exceptions(Locales.tag()) :: [{[String.t()], :before | :after | :maybe}]
  def exceptions(locale) do
    phrases =
      for {kind, phrases} <- recurrence(locale).exceptions, phrase <- phrases do
        {String.split(phrase), kind}
      end

    Enum.sort_by(phrases, fn {words, _kind} -> length(words) end, :desc)
  end

  @doc """
  Returns the position a spelled ordinal names, if any.

  Written ordinals — `4th`, `4.`, `4e` — are not here. Those reach the parser
  as `:ordinal` tokens, having been assembled from a number and its suffix by
  the tokenizer.

  ### Arguments

  * `word` is the surface form to look up, already downcased.

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, position}`, where `-1` means the last. `:error` otherwise.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.ordinal("fourth", english)
      {:ok, 4}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.ordinal("letzten", german)
      {:ok, -1}

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.ordinal("dernière", french)
      {:ok, -1}

      iex> {:ok, british} = Reckon.Locales.resolve("en-GB")
      iex> Reckon.Lexicon.ordinal("fourth", british)
      {:ok, 4}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.ordinal("Tuesday", english)
      :error

  """
  @spec ordinal(String.t(), Locales.tag()) :: {:ok, integer()} | :error
  def ordinal(word, locale) when is_binary(word) do
    if word in Language.get(:never_ordinals, language(locale), []) do
      :error
    else
      Map.fetch(recurrence(locale).ordinals, word)
    end
  end

  @doc """
  Returns whether a word is one that `how many` is asked with.

  ### Arguments

  * `word` is the surface form to test, already downcased.

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.how_many?("many", english)
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.how_many?("viele", german)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.how_many?("few", english)
      false

  """
  @spec how_many?(String.t(), Locales.tag()) :: boolean()
  def how_many?(word, locale) when is_binary(word) do
    word in Map.get(recurrence(locale), :how_many, [])
  end

  @doc """
  Returns whether the words name a "which day of the week" question.

  Matched as word *sets* rather than single markers, because the question is a
  compound in most languages — `day` and `week` in English, `jour` and
  `semaine` in French — and claiming either word alone would swallow far too
  many ordinary lines.

  German is why this is separate from `weekday?/2` at all: `Werktag` is a
  working day and `Wochentag` a day of the week, and a table that flattened
  them would answer the wrong one of the two questions.

  ### Arguments

  * `words` are the line's words, already downcased.

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.day_of_week?(~w(what day of the week is it), english)
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.day_of_week?(~w(welcher wochentag), german)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.day_of_week?(~w(is it a workday), english)
      false

  """
  @spec day_of_week?([String.t()], Locales.tag()) :: boolean()
  def day_of_week?(words, locale) when is_list(words) do
    locale
    |> recurrence()
    |> Map.get(:day_of_week, [])
    |> Enum.any?(fn required -> Enum.all?(required, &(&1 in words)) end)
  end

  @doc """
  Returns the recurrence table for a locale.

  Used by the tokenizer to build a segmentation vocabulary for scripts written
  without word spaces.

  ### Arguments

  * `locale` is a locale identifier.

  ### Returns

  * A map with `:every`, `:weekday`, `:links` and `:ordinals` keys, among
    others.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.recurrence(english).every
      ["every", "each"]

  """
  @spec recurrence(Locales.tag()) :: map()
  def recurrence(locale) do
    locale
    |> language()
    |> Tables.recurrence()
  end

  # Joins the words written here with the ones CLDR supplies, which are spelled
  # numbers, spelled positions and the words for a day of the week. Called by
  # `Lexicon.Tables` when it compiles.
  #
  # What stays written is `every`, the working-day words, and `last`. `last`
  # is not an ordinal number but a position, and no rule set spells it; the
  # working-day words are not in CLDR at all — `Werktag` appears nowhere in
  # the whole common tree, because CLDR models which days are the weekend and
  # not what the concept is called.
  #
  # A recurrence is spaced out with a number (`alle zwei Wochen`) or with a
  # position (`every second week`), so the intervals are drawn from both. Only
  # an idiom with no number in it is written here, which in these five
  # languages is English's `other` alone. The ordinals include the ones written
  # here, so that `chaque second mois` is read as `chaque deuxième mois` is.
  @doc false
  @spec build_recurrence(atom(), Words.t()) :: map()
  def build_recurrence(language, words) do
    authored = Language.fetch!(:recurrence, language)
    ordinals = Map.merge(words.ordinals, authored.ordinals)

    intervals =
      words.cardinals
      |> Map.merge(intervals(ordinals))
      |> Map.merge(authored.intervals)

    %{
      authored
      | ordinals: ordinals,
        intervals: intervals,
        day_of_week: Enum.uniq(authored.day_of_week ++ words.day_of_week)
    }
  end

  defp intervals(ordinals) do
    Map.filter(ordinals, fn {_spelled, position} -> position in @intervals end)
  end

  @doc """
  Returns the locales that have an authored lexicon.

  ### Returns

  * A list of locale identifiers.

  ### Example

      iex> Reckon.Lexicon.known_locales()
      [:de, :en, :es, :fr, :it, :ja]

  """
  @spec known_locales() :: [atom()]
  def known_locales do
    Language.table(:lexicons)
    |> Map.keys()
    |> Enum.sort()
  end

  @doc """
  Whether a word asks for the answer in the reader's own units.

  Lookup is case-insensitive.

  ### Arguments

  * `word` is the surface form to look up.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.preference?("local", english)
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.preference?("lokal", german)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.preference?("kilometer", english)
      false

  """
  @spec preference?(String.t(), Locales.tag()) :: boolean()
  def preference?(word, locale) when is_binary(word) do
    String.downcase(word) in Language.fetch!(:preferences, language(locale))
  end

  @doc """
  The words that stand between a day and the time on it.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A list of phrases, each a list of words.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.at(german)
      [["um"]]

      iex> {:ok, spanish} = Reckon.Locales.resolve("es")
      iex> Reckon.Lexicon.at(spanish)
      [["a", "las"], ["a", "la"]]

  """
  @spec at(Locales.tag()) :: [[String.t()]]
  def at(locale) do
    :at
    |> Language.fetch!(language(locale))
    |> Enum.map(&String.split/1)
  end

  @doc false
  # The surface forms of one role.
  @spec surfaces(atom(), Locales.tag()) :: [String.t()]
  def surfaces(role, locale) do
    :lexicons
    |> Language.fetch!(language(locale))
    |> Map.get(role, [])
  end

  @doc false
  @spec rate_articles(Locales.tag()) :: [String.t()]
  def rate_articles(locale) do
    Language.get(:rate_articles, language(locale), [])
  end

  @doc false
  # Words that an abbreviation of a time zone spells: `ist` is no Israel Time.
  @spec never_zone?([String.t()], Locales.tag()) :: boolean()
  def never_zone?(words, locale) do
    match?([_word], words) and hd(words) in Language.get(:never_zones, language(locale), [])
  end

  @doc false
  # The questions of how long it is `:until` a day or `:since` one.
  @spec how_long(:until | :since, Locales.tag()) :: [String.t()]
  def how_long(side, locale) do
    :how_long
    |> Language.fetch!(language(locale))
    |> Map.fetch!(side)
  end

  @doc false
  # What begins a question about an age, which is one of `how_long/2`.
  @spec ages(Locales.tag()) :: [String.t()]
  def ages(locale) do
    Language.get(:ages, language(locale), [])
  end

  @doc false
  # How many of the words begin with a weekend, one of them or several.
  @spec weekend([String.t()], Locales.tag()) :: 1..3 | nil
  def weekend(words, locale) do
    names = Language.fetch!(:weekends, language(locale))

    Enum.find(1..3, fn count ->
      words
      |> Enum.take(count)
      |> Enum.join(" ")
      |> named_in?(names)
    end)
  end

  defp named_in?(phrase, names) do
    phrase in names
  end

  @doc false
  # Six months by their own name: the French `semestre`.
  @spec half_year?(String.t(), Locales.tag()) :: boolean()
  def half_year?(word, locale) do
    word in Language.get(:half_years, language(locale), [])
  end

  @doc false
  # The words that are about a year only straight before one.
  @spec before_year(Locales.tag()) :: [String.t()]
  def before_year(locale) do
    Language.get(:before_year, language(locale), [])
  end

  @doc false
  # Whether a unit is written as more than one of it: `days before June 1` counts
  # them, and `day before June 1` is one day.
  @spec plural_unit?(String.t(), Locales.tag()) :: boolean()
  def plural_unit?(word, locale) do
    word in Language.get(:plural_units, language(locale), [])
  end

  @doc false
  # What stands between a weekday and its date: `Samstag, den 5. Juni`.
  @spec date_articles(Locales.tag()) :: [String.t()]
  def date_articles(locale) do
    Language.fetch!(:date_articles, language(locale))
  end

  @doc false
  # The words of a question with a hole in it, each phrase a list of words.
  @spec question(Locales.tag()) :: %{
          holes: [[String.t()]],
          comparisons: %{String.t() => atom()},
          expressed: [[String.t()]],
          compared: :after | :before
        }
  def question(locale) do
    question = Language.fetch!(:questions, language(locale))

    %{
      question
      | holes: Enum.map(question.holes, &String.split/1),
        expressed: Enum.map(question.expressed, &String.split/1)
    }
  end

  @doc false
  # The words of a sum, downcased, and what each does.
  @spec operator_words(Locales.tag()) :: %{String.t() => atom()}
  def operator_words(locale) do
    Language.fetch!(:operator_words, language(locale))
  end

  @doc """
  The words that stand between a quantity and its rate, as in `8 hours at
  $20/hour`.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A list of lowercased words.

  ### Examples

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.at_rate(french)
      ["à", "@"]

  """
  @spec at_rate(Locales.tag()) :: [String.t()]
  def at_rate(locale) do
    Language.fetch!(:at_rate, language(locale))
  end

  @doc """
  The number that a word or a few of them spell, up to a thousand.

  A German number is one word however long it is, so it is read from its parts:
  `zweitausendfünfhundert`.

  ### Arguments

  * `name` is the number, downcased, with a space where it has a hyphen.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, number}` where `number` has a fraction in `eineinhalb`, or

  * `:error`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.number("twenty five", english)
      {:ok, 25}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.number("zweitausendfünfhundert", german)
      {:ok, 2500}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.number("apple", english)
      :error

  """
  @spec number(String.t(), Locales.tag()) :: {:ok, number()} | :error
  def number(name, locale) when is_binary(name) do
    name
    |> Name.fold()
    |> number_in(language(locale))
  end

  defp number_in(name, language) do
    with :error <- Map.fetch(Tables.numbers(language), name),
         :error <- Map.fetch(Language.get(:more_numbers, language, %{}), name) do
      compound(name, Language.get(:number_compounds, language), language)
    end
  end

  defp compound(_name, nil, _language) do
    :error
  end

  defp compound(name, %{others: others}, _language) when is_map_key(others, name) do
    Map.fetch(others, name)
  end

  # The largest scale is looked for first, or `hunderttausend` is 1,100.
  defp compound(name, %{scales: scales, half: half} = words, language) do
    whole = String.replace_suffix(name, half, "")

    if whole in ["", name] do
      Enum.find_value(scales, :error, &scaled(Regex.run(elem(&1, 0), name), &1, words, language))
    else
      with {:ok, number} <- number_in(whole, language) do
        {:ok, number + 0.5}
      end
    end
  end

  defp scaled(nil, _scale, _words, _language) do
    nil
  end

  defp scaled([_whole, before, rest], {_pattern, scale}, words, language) do
    with {:ok, times} <- compound_part(before, 1, language),
         {:ok, more} <- compound_part(String.replace_prefix(rest, words.joining, ""), 0, language) do
      {:ok, times * scale + more}
    end
  end

  defp compound_part("", absent, _language) do
    {:ok, absent}
  end

  defp compound_part(name, _absent, language) do
    number_in(name, language)
  end

  @doc """
  Whether a word is an article that may count one.

  ### Arguments

  * `word` is the word to test, already downcased.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.article?("an", english)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.article?("the", english)
      false

  """
  @spec article?(String.t(), Locales.tag()) :: boolean()
  def article?(word, locale) when is_binary(word) do
    word in Language.get(:articles, language(locale), [])
  end

  @doc """
  Whether a word halves what comes after it.

  ### Arguments

  * `word` is the word to test, already downcased.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.half?("halbe", german)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.half?("whole", english)
      false

  """
  @spec half?(String.t(), Locales.tag()) :: boolean()
  def half?(word, locale) when is_binary(word) do
    word in Language.get(:halves, language(locale), [])
  end

  @doc """
  The phrases that add a part to a whole number, such as `and a half`.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A list of `{words, part}` tuples.

  ### Examples

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.parts(french)
      [{["et", "demi"], 0.5}, {["et", "demie"], 0.5}]

  """
  @spec parts(Locales.tag()) :: [{[String.t()], float()}]
  def parts(locale) do
    Map.get(@part_words, language(locale), [])
  end

  @doc """
  Whether a scale is a number with nothing before it, as `mille` is.

  ### Arguments

  * `word` is the word to test, already downcased.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, spanish} = Reckon.Locales.resolve("es")
      iex> Reckon.Lexicon.scale_alone?("mil", spanish)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.scale_alone?("thousand", english)
      false

  """
  @spec scale_alone?(String.t(), Locales.tag()) :: boolean()
  def scale_alone?(word, locale) when is_binary(word) do
    word in Language.get(:alone, language(locale), [])
  end

  @doc """
  Whether a word or two say that the number before them is a percentage.

  ### Arguments

  * `phrase` is the word, or the two words with a space between them, in any
    case.

  * `locale` is the locale whose vocabulary to read. The English words are read
    in every one.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, spanish} = Reckon.Locales.resolve("es")
      iex> Reckon.Lexicon.percent?("por ciento", spanish)
      true

      iex> {:ok, spanish} = Reckon.Locales.resolve("es")
      iex> Reckon.Lexicon.percent?("por hora", spanish)
      false

  """
  @spec percent?(String.t(), Locales.tag()) :: boolean()
  def percent?(phrase, locale) when is_binary(phrase) do
    phrase = String.downcase(phrase)

    phrase in Language.get(:percents, language(locale), []) or
      phrase in Language.fetch!(:percents, language(Locales.english()))
  end

  @doc """
  The unit that an everyday name or an abbreviation stands for, where CLDR has
  neither: `kilo`, `Std.`.

  ### Arguments

  * `word` is the word as written.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, unit}` where `unit` is a CLDR unit name, or

  * `:error`.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.unit_word("Kilo", german)
      {:ok, "kilogram"}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.unit_word("Std.", german)
      {:ok, "hour"}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.unit_word("Std.", english)
      :error

  """
  @spec unit_word(String.t(), Locales.tag()) :: {:ok, String.t()} | :error
  def unit_word(word, locale) when is_binary(word) do
    with :error <- Map.fetch(@bytes, word),
         :error <- Map.fetch(@without_capitals, word) do
      word
      |> String.downcase()
      |> lowercase_unit(locale)
    end
  end

  defp lowercase_unit(word, _locale) when word in @kilograms do
    {:ok, "kilogram"}
  end

  defp lowercase_unit(word, locale) do
    words = Language.get(:unit_words, language(locale), %{})

    with :error <- Map.fetch(words, word) do
      Map.fetch(@unit_symbols, word)
    end
  end

  @doc """
  The unit of time a word says an amount is paid for.

  ### Arguments

  * `word` is the word as written.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, unit}` where `unit` is a CLDR unit name, or

  * `:error`.

  ### Examples

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.wage("時給", japanese)
      {:ok, "hour"}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.wage("wage", english)
      :error

  """
  @spec wage(String.t(), Locales.tag()) :: {:ok, String.t()} | :error
  def wage(word, locale) when is_binary(word) do
    :wages
    |> Language.get(language(locale), %{})
    |> Map.fetch(word)
  end

  @doc """
  The unit of time that a word makes the distance after it a speed of.

  ### Arguments

  * `word` is the word as written.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, unit}` where `unit` is a CLDR unit name, or

  * `:error`.

  ### Examples

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.speed("時速", japanese)
      {:ok, "hour"}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.speed("時速", english)
      :error

  """
  @spec speed(String.t(), Locales.tag()) :: {:ok, String.t()} | :error
  def speed(word, locale) when is_binary(word) do
    :speeds
    |> Language.get(language(locale), %{})
    |> Map.fetch(word)
  end

  @doc """
  The units that a word in the line says a Japanese `キロ` is one of.

  ### Arguments

  * `word` is the word as written.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A list of CLDR unit names, which is empty for most words.

  ### Examples

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.kilo_of("体重", japanese)
      ["kilogram"]

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.kilo_of("予算", japanese)
      []

  """
  @spec kilo_of(String.t(), Locales.tag()) :: [String.t()]
  def kilo_of(word, locale) when is_binary(word) do
    for {unit, words} <- Language.get(:kilos_of, language(locale), %{}),
        Enum.any?(words, &String.contains?(word, &1)) do
      unit
    end
  end

  @doc """
  Whether a word joins a rate to a quantity that comes after it.

  ### Arguments

  * `word` is the word as written.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.after_rate?("で", japanese)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.after_rate?("with", english)
      false

  """
  @spec after_rate?(String.t(), Locales.tag()) :: boolean()
  def after_rate?(word, locale) when is_binary(word) do
    word in Language.get(:rate_first, language(locale), [])
  end

  @doc """
  How much larger a word makes the number before it.

  ### Arguments

  * `word` is the word as written, in any case, with or without its accents or
    the point of an abbreviation.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, scale}` where `scale` is an integer, or

  * `:error`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.scale("million", english)
      {:ok, 1_000_000}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.scale("Mio.", german)
      {:ok, 1_000_000}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.scale("people", english)
      :error

  """
  @spec scale(String.t(), Locales.tag()) :: {:ok, pos_integer()} | :error
  def scale(word, locale) when is_binary(word) do
    @scale_words
    |> Map.get(language(locale), %{})
    |> Map.fetch(Name.fold(String.trim_trailing(word, ".")))
  end

  @doc """
  How many equal parts a share is one of: `third` is one of three.

  ### Arguments

  * `noun` is the noun as written, in any case, with or without its accents.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, parts}` where `parts` is an integer, or

  * `:error`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.share("thirds", english)
      {:ok, 3}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.share("Hälfte", german)
      {:ok, 2}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.share("price", english)
      :error

  """
  @spec share(String.t(), Locales.tag()) :: {:ok, pos_integer()} | :error
  def share(noun, locale) when is_binary(noun) do
    @share_words
    |> Map.get(language(locale), %{})
    |> Map.fetch(Name.fold(noun))
  end

  @doc """
  The number a word before a share counts: the `two` of `two thirds`.

  ### Arguments

  * `word` is the word to look up, already downcased.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, count}` or `:error`.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.count("zwei", german)
      {:ok, 2}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.count("the", english)
      :error

  """
  @spec count(String.t(), Locales.tag()) :: {:ok, pos_integer()} | :error
  def count(word, locale) when is_binary(word) do
    :counts
    |> Language.get(language(locale), %{})
    |> Map.fetch(word)
  end

  @doc """
  Whether a word says what a share is of: `of`, or an article that holds it.

  ### Arguments

  * `word` is the word to test.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.genitive?("of", english)
      true

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.genitive?("du", french)
      true

  """
  @spec genitive?(String.t(), Locales.tag()) :: boolean()
  def genitive?(word, locale) when is_binary(word) do
    role(word, locale) == {:ok, :of} or
      String.downcase(word) in Language.get(:genitives, language(locale), [])
  end

  @doc """
  Whether a word only looks like a unit: `aus` is not the plural of `au`.

  ### Arguments

  * `word` is the word to test.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.never_unit?("aus", german)
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.never_unit?("km", german)
      false

  """
  @spec never_unit?(String.t(), Locales.tag()) :: boolean()
  def never_unit?(word, locale) when is_binary(word) do
    String.downcase(word) in Language.get(:never_units, language(locale), [])
  end

  @doc """
  Whether a word is a preposition and the abbreviation of a unit as well.

  ### Arguments

  * `word` is the word to test.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.unit_preposition?("um", german)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.unit_preposition?("um", english)
      false

  """
  @spec unit_preposition?(String.t(), Locales.tag()) :: boolean()
  def unit_preposition?(word, locale) when is_binary(word) do
    String.downcase(word) in Language.get(:unit_prepositions, language(locale), [])
  end

  @doc """
  Whether a word makes the number before it an amount, and is not a unit.

  ### Arguments

  * `word` is the word to test.

  * `locale` is the locale whose vocabulary to read. German alone has such
    words.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.amount?("teurer", german)
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.amount?("Zahnarzt", german)
      false

  """
  @spec amount?(String.t(), Locales.tag()) :: boolean()
  def amount?(word, locale) when is_binary(word) do
    String.downcase(word) in Language.get(:amounts, language(locale), [])
  end

  @doc false
  # Only in a line that is nothing but the question: `to` and `de` have other
  # work everywhere else.
  @spec counting(:before | :until | :since | :between | :joining | :article, Locales.tag()) ::
          [String.t()]
  def counting(kind, locale) do
    :counting
    |> Language.fetch!(language(locale))
    |> Map.fetch!(kind)
  end

  @doc false
  # `18 Uhr`, and `18 uhr` as it is typed.
  @spec hour_word?(String.t(), Locales.tag()) :: boolean()
  def hour_word?(word, locale) do
    String.downcase(word) in hour_words(locale)
  end

  @doc false
  @spec hour_words(Locales.tag()) :: [String.t()]
  def hour_words(locale) do
    locale
    |> HourMarkers.words()
    |> Enum.map(&String.downcase/1)
  end

  @doc """
  Whether a word names something that is at a time of day.

  ### Arguments

  * `word` is the word to look up, in any case.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.appointment?("Départ", french)
      true

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.appointment?("durée", french)
      false

  """
  @spec appointment?(String.t(), Locales.tag()) :: boolean()
  def appointment?(word, locale) when is_binary(word) do
    String.downcase(word) in Language.get(:appointments, language(locale), [])
  end

  @doc """
  The words that stand between a time and the day it is on.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A list of words.

  ### Example

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.on_day(german)
      ["am"]

  """
  @spec on_day(Locales.tag()) :: [String.t()]
  def on_day(locale) do
    Language.fetch!(:on_day, language(locale))
  end

  @doc """
  The words that a range of time begins with, after the day it is on.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A list of words.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.range_openings(english)
      ["from"]

  """
  @spec range_openings(Locales.tag()) :: [String.t()]
  def range_openings(locale) do
    Language.fetch!(:range_openings, language(locale))
  end

  @doc """
  Resolves the word that says which June is meant.

  ### Arguments

  * `word` is the surface form to look up, already downcased.

  * `position` is `:before` or `:after`, by where the word stands from the
    month.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, side}` where side is `:last`, `:this` or `:next`, or

  * `:error`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.relative_month("last", :before, english)
      {:ok, :last}

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.relative_month("prochain", :after, french)
      {:ok, :next}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.relative_month("of", :before, english)
      :error

  """
  @spec relative_month(String.t(), :before | :after, Locales.tag()) ::
          {:ok, :last | :this | :next} | :error
  def relative_month(word, position, locale) when is_binary(word) do
    :relative_months
    |> Language.fetch!(language(locale))
    |> Map.get(position, %{})
    |> Map.fetch(word)
  end

  @doc """
  The words that stand between the two ends of a range of time.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A list of words, which is empty for a language that writes one after the
    first time instead.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.until(german)
      ["bis"]

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.until(japanese)
      []

  """
  @spec until(Locales.tag()) :: [String.t()]
  def until(locale) do
    Language.fetch!(:until, language(locale))
  end

  @doc """
  The words that may stand between a date and the calendar it is asked for in.

  Only meaningful directly before a calendar's name. The conversion words are
  not here: see `lexicon/1`.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A list of phrases, each a list of words, the longest first.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> ["im"] in Reckon.Lexicon.calendar_openings(german)
      true

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.calendar_openings(japanese)
      []

  """
  @spec calendar_openings(Locales.tag()) :: [[String.t()]]
  def calendar_openings(locale) do
    :calendar_openings
    |> Language.fetch!(language(locale))
    |> Enum.map(&String.split/1)
    |> Enum.sort_by(&length/1, :desc)
  end

  @doc """
  What a word says the quantity is used for, if anything.

  Only meaningful directly after a preference word — see `preference?/2`.
  Lookup is case-insensitive.

  ### Arguments

  * `word` is the surface form to look up.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, usage}` where usage is a CLDR unit-preference usage.

  * `:error` when the word names no usage.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.usage("height", english)
      {:ok, :person_height}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.usage("Gewicht", german)
      {:ok, :person}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.usage("units", english)
      :error

  """
  @spec usage(String.t(), Locales.tag()) :: {:ok, atom()} | :error
  def usage(word, locale) when is_binary(word) do
    :usages
    |> Language.fetch!(language(locale))
    |> Map.fetch(String.downcase(word))
  end

  # The tables above are keyed by language, and a sheet carries a whole
  # language tag. The language subtag rather than `cldr_locale_id`, because
  # vocabulary is a property of the language: `de-AT` says `von` exactly as
  # `de` does, and keying on the resolved data file would send `en-AU` to
  # English by luck and a future `de-AT` table to English by mistake.
  defp language(locale) do
    Locales.language(locale)
  end
end
