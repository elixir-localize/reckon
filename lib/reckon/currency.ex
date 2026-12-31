defmodule Reckon.Currency do
  @moduledoc """
  Recognises currency symbols and codes in a line.

  ## Why not `Money.parse/2`

  Money will happily parse a bare number: `Money.parse("19")` returns
  19 US dollars. That is right for a field labelled "price" and catastrophic
  here, where it would turn every number in every sheet into money.

  So currency is only recognised when it is *written* — a symbol like `$` or
  `€`, or an ISO code like `USD`. A number on its own stays a number.

  ## `$` follows the reader

  `$` means Australian dollars to someone writing in `en-AU` and US dollars in
  `en-US`, which is the behaviour Soulver ties to your Mac's region settings.
  `Localize.Currency.currency_from_locale/1` supplies it from CLDR, so it
  costs nothing and works for every locale rather than a handful.

  ## Every other symbol is the one CLDR writes

  A French answer in US dollars is `22,00 $US` and a British one in yen is
  `JP¥330`, so those are what a French and a British line read. See
  `Reckon.Currency.Symbols`.

  ## `dollars` follows the reader too

  CLDR names no currency plain `dollar`, so a bare noun means what its symbol
  does: `pounds` is `£` and `yen` is `¥`. The reader's own currency comes first
  where CLDR's name for it holds the word, which is what makes `dollars`
  Australian in `en-AU`, `rupees` Pakistani in `en-PK` and `pounds` Egyptian in
  `en-EG`.

  A name is read after its amount, `2 euros`, and after a conversion word.
  `pounds` after an amount is the weight, unless the line is a sum of money or
  is converted to a currency: `2 pounds + £3`, `2 pounds in euros`.

  ## Most codes must be written in capitals

  Several ISO codes are also ordinary English words — `ALL` (Albanian lek),
  `TRY` (Turkish lira), `CUP` (Cuban peso, and also a unit of volume). Requiring
  the code to appear in capitals is what keeps `2 cup of flour` from becoming
  Cuban pesos. It is a heuristic, but the failure mode is a missed currency
  rather than an invented one.

  The codes most often written that are a word in no language Reckon reads,
  such as `usd`, `eur` and `gbp`, are read in small letters too.

  `KGS`, the Kyrgyz som, is the exception. Freight writes kilograms that way, so
  `25 KGS` is a weight, and the som is read before its amount, `KGS 25`, or
  where the line converts it to or from money.

  ## What is written is what is read

  `write/2` writes an amount the way a line in the same locale reads it. That is
  CLDR's way but for two cases: a second dollar written `$`, and the som, whose
  code is always put first.

  """

  alias Almanac.Name
  alias Reckon.Currency.Symbols
  alias Reckon.{Lexicon, Locales}

  # An ISO 4217 code is three letters.
  @code_length 3

  # The codes that are read as a unit after an amount.
  @also_units [:KGS]

  # Codes that are read in small letters too, since none of them is a word or a unit in any
  # language that is read. `sek` is a second in German, and `ils` is `they` in French.
  @in_small_letters ~w(usd eur gbp jpy chf cad aud nzd cny inr krw sgd hkd nok dkk czk pln huf
                       brl mxn zar thb twd idr myr vnd aed)

  # Codes that nothing is priced in: the metals, whose names are ordinary words
  # (`gold`, `or`, `plata`), and the one kept for testing.
  @not_spent [:XAU, :XAG, :XPT, :XPD, :XTS]

  # CLDR's pattern for a currency before its amount. The digits and separators
  # are still those of the currency and the locale.
  @code_first "¤ #,##0.00"

  # What people write and CLDR does not have. `¥` is here because CLDR gives it
  # to the yen and the yuan alike, so a locale has to claim it first. `$` is
  # deliberately absent: it depends on the locale and is resolved separately.
  @symbols %{
    "¥" => :JPY,
    "₽" => :RUB,
    "₺" => :TRY,
    "₴" => :UAH,
    "₦" => :NGN,
    "฿" => :THB,
    "AU$" => :AUD,
    "C$" => :CAD,
    "S$" => :SGD
  }

  @doc """
  Resolves a written currency marker to an ISO code.

  ### Arguments

  * `marker` is a symbol such as `€`, one with letters such as `A$` or `$US`,
    or an ISO code such as `USD`.

  * `locale` is the locale whose symbols apply, and which decides what a bare
    `$` means.

  ### Returns

  * `{:ok, code}` where code is a currency atom.

  * `:error` when the marker names no currency.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Currency.resolve("€", english)
      {:ok, :EUR}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Currency.resolve("$", english)
      {:ok, :USD}

      iex> {:ok, australian} = Reckon.Locales.resolve("en-AU")
      iex> Reckon.Currency.resolve("$", australian)
      {:ok, :AUD}

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Currency.resolve("$US", french)
      {:ok, :USD}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Currency.resolve("cup", english)
      :error

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Currency.resolve("usd", english)
      {:ok, :USD}

  """
  @spec resolve(String.t(), Locales.tag()) :: {:ok, atom()} | :error
  def resolve(marker, locale) when is_binary(marker) do
    case Symbols.normalize(marker) do
      "$" -> dollar(locale)
      symbol -> symbol_or_code(symbol, marker, locale)
    end
  end

  @doc """
  Resolves a currency marker that has no amount beside it.

  A symbol written in letters alone is a word until there is an amount to say
  otherwise, so `元` and `FCFA` are not read here.

  ### Arguments

  * `marker` is a symbol or an ISO code, as `resolve/2` takes.

  * `locale` is the locale whose symbols apply.

  ### Returns

  * `{:ok, code}` or `:error`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Currency.resolve_alone("US$", english)
      {:ok, :USD}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Currency.resolve_alone("FCFA", english)
      :error

  """
  @spec resolve_alone(String.t(), Locales.tag()) :: {:ok, atom()} | :error
  def resolve_alone(marker, locale) when is_binary(marker) do
    if Symbols.letters?(marker) do
      code(marker)
    else
      resolve(marker, locale)
    end
  end

  @doc """
  Resolves an ISO code that is also the name of a unit, such as `CUP`.

  ### Arguments

  * `marker` is the word as written.

  * `position` is `:before` when the word comes before its amount and `:after`
    when it comes after it.

  ### Returns

  * `{:ok, code}` when the word is money there, or

  * `:error` when it is the unit.

  ### Examples

      iex> Reckon.Currency.resolve_unit("CUP", :after)
      {:ok, :CUP}

      iex> Reckon.Currency.resolve_unit("KGS", :after)
      :error

      iex> Reckon.Currency.resolve_unit("KGS", :before)
      {:ok, :KGS}

      iex> Reckon.Currency.resolve_unit("cup", :before)
      :error

  """
  @spec resolve_unit(String.t(), :before | :after) :: {:ok, atom()} | :error
  def resolve_unit(marker, position) when is_binary(marker) do
    case code(marker) do
      {:ok, code} when position == :after and code in @also_units -> :error
      resolved -> resolved
    end
  end

  @doc """
  Writes an amount of money so that the same locale reads it back.

  ### Arguments

  * `money` is a `t:Money.t/0`.

  * `locale` is the locale to write it in.

  ### Returns

  * `{:ok, string}` or `{:error, reason}`.

  ### Examples

      iex> {:ok, american} = Reckon.Locales.resolve("en-US")
      iex> Reckon.Currency.write(Money.new(:USD, 10), american)
      {:ok, "$10.00"}

      iex> Reckon.Currency.write(Money.new(:USD, 10), "en-CA")
      {:ok, "US$10.00"}

  """
  @spec write(Money.t(), Locales.tag()) :: {:ok, String.t()} | {:error, term()}
  def write(%Money{currency: code} = money, locale) do
    Money.to_string(money, [locale: locale] ++ writing(code, locale))
  end

  @doc """
  Whether a marker names a currency.

  ### Arguments

  * `marker` is the text to test.

  * `locale` is the locale that decides what a bare `$` means.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Currency.currency?("USD", english)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Currency.currency?("breakfast", english)
      false

  """
  @spec currency?(String.t(), Locales.tag()) :: boolean()
  def currency?(marker, locale) do
    match?({:ok, _code}, resolve(marker, locale))
  end

  @doc """
  Resolves a currency written by name in the reader's language.

  The full name is tried first, and then the bare noun.

  ### Arguments

  * `name` is the name as written, such as `Australian dollar` or
    `Australischer Dollar`.

  * `locale` is the locale whose currency names apply.

  ### Returns

  * `{:ok, code}` or `:error`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Currency.resolve_name("australian dollar", english)
      {:ok, :AUD}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Currency.resolve_name("australischer dollar", german)
      {:ok, :AUD}

      iex> {:ok, australian} = Reckon.Locales.resolve("en-AU")
      iex> Reckon.Currency.resolve_name("dollars", australian)
      {:ok, :AUD}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Currency.resolve_name("breakfast", english)
      :error

  """
  @spec resolve_name(String.t(), Locales.tag()) :: {:ok, atom()} | :error
  def resolve_name(name, locale) when is_binary(name) do
    with :error <- Almanac.Currencies.resolve(name, locale) do
      by_noun(name, locale)
    end
  end

  @doc """
  Resolves a currency written by name after an amount.

  Fewer names are read there than after a conversion word, where a currency is
  what is asked for. `5 gold rings` and `3 won games` are not money.

  ### Arguments

  * `name` is the name as written.

  * `locale` is the locale whose currency names apply.

  ### Returns

  * `{:ok, code}` or `:error`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Currency.resolve_amount_name("euros", english)
      {:ok, :EUR}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Currency.resolve_amount_name("gold", english)
      :error

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Currency.resolve_amount_name("won", english)
      :error

  """
  @spec resolve_amount_name(String.t(), Locales.tag()) :: {:ok, atom()} | :error
  def resolve_amount_name(name, locale) when is_binary(name) do
    case resolve_name(name, locale) do
      {:ok, code} when code not in @not_spent ->
        if Lexicon.ambiguous_currency_noun?(name, locale) do
          :error
        else
          {:ok, code}
        end

      _not_money ->
        :error
    end
  end

  @doc """
  An amount as a decimal, which is what money is kept in.

  ### Arguments

  * `amount` is an integer or a float.

  ### Returns

  * A `t:Decimal.t/0`. A float gives the digits it is written with, so `19.99`
    is not `19.989999999999998`.

  ### Example

      iex> Reckon.Currency.to_decimal(19.99)
      Decimal.new("19.99")

  """
  @spec to_decimal(number()) :: Decimal.t()
  def to_decimal(amount) when is_integer(amount) do
    Decimal.new(amount)
  end

  def to_decimal(amount) when is_float(amount) do
    Decimal.from_float(amount)
  end

  @doc """
  The length of the longest currency name a locale has, in characters.

  ### Arguments

  * `locale` is the locale whose currency names apply.

  ### Returns

  * An integer.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Currency.maximum_name_length(english) >= String.length("New Zealand dollars")
      true

  """
  @spec maximum_name_length(Locales.tag()) :: non_neg_integer()
  def maximum_name_length(locale) do
    Almanac.Currencies.maximum_length(locale)
  end

  @doc """
  The length of the longest symbol or code a locale has, in characters.

  ### Arguments

  * `locale` is the locale whose symbols apply.

  ### Returns

  * An integer.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Currency.maximum_marker_length(english) >= String.length("F CFA")
      true

  """
  @spec maximum_marker_length(Locales.tag()) :: pos_integer()
  def maximum_marker_length(locale) do
    max(@code_length, Symbols.maximum_length(locale))
  end

  defp symbol_or_code(symbol, marker, locale) do
    with :error <- Symbols.resolve(symbol, locale),
         :error <- Map.fetch(@symbols, symbol) do
      code(marker)
    end
  end

  defp by_noun(noun, locale) do
    with :error <- customary(noun, locale) do
      shared(Lexicon.shared_currency_noun(noun, locale), noun, locale)
    end
  end

  defp customary(noun, locale) do
    with {:ok, code} <- Lexicon.currency_noun(noun, locale) do
      {:ok, own_or(code, noun, locale)}
    end
  end

  # `francs` are Swiss to a reader in Switzerland, and to one in France there
  # is no telling.
  defp shared(nil, _noun, _locale) do
    :error
  end

  defp shared(_example, noun, locale) do
    case own_or(nil, noun, locale) do
      nil -> :error
      own -> {:ok, own}
    end
  end

  # The reader's own currency when CLDR's name for it holds the noun, and the
  # customary one otherwise. Whole words, because `Kenyan shilling` holds `yen`.
  defp own_or(customary, noun, locale) do
    own = own(locale)

    if not is_nil(own) and Name.fold(noun) in words_naming(own, locale) do
      own
    else
      customary
    end
  end

  @doc false
  # The currency of the reader's own territory, if the locale has one.
  @spec own(Locales.tag()) :: atom() | nil
  def own(locale) do
    case Localize.Currency.currency_from_locale(locale) do
      {:ok, currency} -> currency
      _no_currency -> nil
    end
  end

  defp words_naming(currency, locale) do
    currency
    |> Almanac.Currencies.names(locale)
    |> Enum.flat_map(&String.split(Name.fold(&1), ~r/[^\p{L}\p{M}]+/u, trim: true))
  end

  # `$` means the reader's own dollar — but only where the reader's currency is
  # actually written `$`. That holds for the US, Australia, Canada, Singapore
  # and a dozen others, and it does not hold for Britain, Germany or Japan: a
  # reader there who types `$300` means dollars, and answering `£300` or
  # `€300` is a wrong number rather than a localized one.
  #
  # CLDR's *narrow* symbol is what decides it, because the standard symbol
  # disambiguates between currencies that share one — `A$` for Australia — and
  # would reject the very locales this is meant to serve.
  # A locale whose money is not a dollar still has to mean something by `$`,
  # and the US dollar is the least surprising reading.
  defp dollar(locale) do
    case Localize.Currency.currency_from_locale(locale) do
      {:ok, currency} -> dollar_of(currency)
      _no_currency -> {:ok, :USD}
    end
  end

  defp dollar_of(currency) do
    case Localize.Currency.symbol(currency, :narrow) do
      {:ok, "$"} -> {:ok, currency}
      _not_a_dollar -> {:ok, :USD}
    end
  end

  defp writing(code, _locale) when code in @also_units do
    [format: @code_first]
  end

  # A Canadian sheet that has only the data for English writes US dollars `$`,
  # which it reads as its own.
  defp writing(code, locale) do
    if Symbols.written(code, locale) == "$" and dollar(locale) != {:ok, code} do
      [currency_symbol: Symbols.of_no_language(code)]
    else
      []
    end
  end

  # Capitals, but for a few — see the moduledoc on why `cup` must not become `CUP`.
  defp code(marker) do
    capitals = String.upcase(marker)

    cond do
      String.length(marker) != @code_length -> :error
      marker == capitals -> validate(marker)
      marker in @in_small_letters -> validate(capitals)
      true -> :error
    end
  end

  defp validate(marker) do
    case Money.validate_currency(marker) do
      {:ok, currency} -> {:ok, currency}
      {:error, _reason} -> :error
    end
  rescue
    # `validate_currency/1` converts to an atom internally; an unknown code
    # must not take a sheet down.
    _exception -> :error
  end
end
