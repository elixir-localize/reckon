defmodule Reckon.Currency.Symbols do
  @moduledoc """
  The symbols a currency is written with in a locale, such as `$US` in French
  and `US$` in Spanish.

  An answer is written with these symbols, so an answer pasted back into a line
  is read as the same money.

  ## Where the symbols come from

  All of them are CLDR's: the symbol a locale gives each current currency, and
  behind those the symbol CLDR gives it in no language at all, so `CN¥` is read
  on a French sheet although French writes that currency as `CNY`. An ISO code
  is not a symbol, and neither is `$` on its own: `Reckon.Currency` reads both.

  ## A symbol of letters that several currencies share

  Four countries write their rupee `Rs`, and CLDR gives `en-AU` that symbol for
  the Seychellois one. Such a symbol is read only where it is the locale's own
  money, as `kr` is in Swedish.

  The symbols are kept in `Almanac.Table`, built for a locale the first time it
  is asked for.

  """

  @behaviour Almanac.Table

  alias Almanac.{Table, Text}
  alias Reckon.Locales

  # `¤` is CLDR's symbol for no currency in particular.
  @no_currency :XXX

  @letters ~r/^[\p{L}\p{M}. ]+$/u

  @doc """
  Resolves a symbol to the code of the currency it is written for.

  ### Arguments

  * `symbol` is the symbol as written. A full-width form is the same symbol.

  * `locale` is the locale the symbol is written in.

  ### Returns

  * `{:ok, code}` where `code` is an ISO 4217 code as an atom, or

  * `:error` when the locale writes no currency that way.

  ### Examples

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Currency.Symbols.resolve("$US", french)
      {:ok, :USD}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Currency.Symbols.resolve("$US", english)
      :error

  """
  @spec resolve(String.t(), Locales.tag()) :: {:ok, atom()} | :error
  def resolve(symbol, locale) when is_binary(symbol) do
    Table.fetch(__MODULE__, locale, {:symbol, normalize(symbol)})
  end

  @doc """
  The symbol a locale writes a currency with.

  ### Arguments

  * `code` is an ISO 4217 code as an atom.

  * `locale` is the locale to write it in.

  ### Returns

  * The symbol, which is the code where the locale has no symbol for it.

  ### Example

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Currency.Symbols.written(:USD, french)
      "$US"

  """
  @spec written(atom(), Locales.tag()) :: String.t()
  def written(code, locale) when is_atom(code) do
    locale
    |> Almanac.Locales.id()
    |> symbol(code)
  end

  @doc """
  The symbol of a currency that belongs to no language.

  ### Arguments

  * `code` is an ISO 4217 code as an atom.

  ### Returns

  * The symbol, which is the code where the currency has none.

  ### Example

      iex> Reckon.Currency.Symbols.of_no_language(:USD)
      "US$"

  """
  @spec of_no_language(atom()) :: String.t()
  def of_no_language(code) when is_atom(code) do
    symbol(:und, code)
  end

  defp symbol(locale_id, code) do
    case Localize.Locale.get(locale_id, [:currencies, code]) do
      {:ok, %{symbol: symbol}} when is_binary(symbol) -> symbol
      _no_symbol -> Atom.to_string(code)
    end
  end

  @doc """
  The length of the longest symbol a locale has, in characters.

  ### Arguments

  * `locale` is the locale the symbols are written in.

  ### Returns

  * An integer.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Currency.Symbols.maximum_length(english)
      5

  """
  @spec maximum_length(Locales.tag()) :: non_neg_integer()
  def maximum_length(locale) do
    case Table.fetch(__MODULE__, locale, :maximum_length) do
      {:ok, length} -> length
      :error -> 0
    end
  end

  @doc """
  Whether a symbol is written in letters alone, as `FCFA` and `Kč` are.

  ### Arguments

  * `symbol` is the symbol as written.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> Reckon.Currency.Symbols.letters?("FCFA")
      true

      iex> Reckon.Currency.Symbols.letters?("US$")
      false

  """
  @spec letters?(String.t()) :: boolean()
  def letters?(symbol) when is_binary(symbol) do
    String.match?(symbol, @letters)
  end

  @doc """
  One form for every way a symbol may be typed, so that `￥` is `¥`.

  ### Arguments

  * `symbol` is the symbol as written.

  ### Returns

  * The symbol in compatibility form, which also makes every space a plain one.

  ### Example

      iex> Reckon.Currency.Symbols.normalize("￥")
      "¥"

  """
  @spec normalize(String.t()) :: String.t()
  def normalize(symbol) when is_binary(symbol) do
    symbol
    |> Text.scrub()
    |> String.normalize(:nfkc)
  end

  @doc false
  @impl Table
  def rows(locale_id) do
    symbols = Map.merge(symbols(:und), symbols(locale_id))

    longest =
      symbols
      |> Map.keys()
      |> Enum.map(&String.length/1)
      |> Enum.max(fn -> 0 end)

    [
      {:maximum_length, longest}
      | Enum.map(symbols, fn {symbol, code} -> {{:symbol, symbol}, code} end)
    ]
  end

  defp symbols(locale_id) do
    case Localize.Currency.currencies_for_locale(locale_id, only: :current) do
      {:ok, currencies} -> by_symbol(currencies, own_currency(locale_id))
      {:error, _reason} -> %{}
    end
  end

  defp by_symbol(currencies, own) do
    for {code, %{symbol: symbol}} <- currencies,
        code != @no_currency,
        is_binary(symbol),
        symbol != Atom.to_string(code),
        code == own or not letters?(symbol) or not shared?(symbol, code, currencies),
        into: %{} do
      {normalize(symbol), code}
    end
  end

  defp shared?(symbol, code, currencies) do
    Enum.any?(currencies, fn {other, currency} ->
      other != code and symbol in [currency.symbol, currency.narrow_symbol]
    end)
  end

  defp own_currency(locale_id) do
    case Localize.Currency.currency_from_locale(locale_id) do
      {:ok, currency} -> currency
      _no_currency -> nil
    end
  end
end
