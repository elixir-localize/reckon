defmodule Reckon.Locales do
  @moduledoc """
  Which locales a sheet can be read in, and what they are called.

  ## Why a language tag and not a language

  "English" is not a locale. `42.195 km` is a distance an Australian leaves in
  kilometres and an American converts to miles; `1,234.5` and `1.234,5` are the
  same number written for different readers. Both answers come from the
  *territory* subtag, so the sheet keeps the whole tag — `en-AU`, not `en`.

  This is also why `resolve/1` takes any tag and `suggestions/0` only suggests.
  The useful set of tags is not enumerable: somebody will want `en-IE` or
  `es-CO`, and a menu of six languages cannot express either.

  ## Why not simply accept anything valid

  `Localize.validate_locale/1` accepts `nl` and `pt-BR` whether or not their
  CLDR data was ever downloaded, and without that data they fall back to the
  default locale — so `1.234,5` in Dutch would be read with English rules and
  answered confidently and wrongly.

  So a tag is accepted here only when its *language* has data, and is one that
  Reckon has the words of. A host may well support more languages than that. Territory
  variants inherit it, which is what makes `en-AU` and `de-AT` work while
  `nl` is refused rather than silently answered in English.

  """

  @typedoc """
  A resolved locale, as a sheet carries one.

  Always the full language tag. Strings and atoms are accepted wherever a
  locale goes *in* — `locale: :en` reads better in a test than the struct
  would — but they are resolved at the boundary and never stored, because a
  bare `:de` cannot say which German and a bare `"en"` cannot say which
  English.
  """
  @type tag :: Localize.LanguageTag.t()

  @typedoc """
  Anything acceptable *as* a locale on the way in.

  Distinct from `t:tag/0`, which is what a resolved locale is. The functions of
  the public API accept all three, and resolve one with `from/1` before anything
  else. Every other function takes a `t:tag/0`, and matches nothing else.
  """
  @type locale :: tag() | String.t() | atom()

  alias Reckon.Lexicon

  # Validated once, while compiling.
  @english Localize.LanguageTag.new!("en")

  @doc """
  The locale tags offered as suggestions, each with its display name.

  These are those of the configured `:supported_locales` whose language Reckon
  reads, because those are the ones whose conventions have been checked. Anything else the reader types
  still resolves — through CLDR's own inheritance, which is usually right:
  `en-IE` inherits `en-GB` rather than `en`, so its dates come back in the
  order Ireland writes them.

  ### Returns

  * A list of `{name, tag}` tuples, the name written in that locale's own
    language.

  ### Example

      iex> {name, tag} = hd(Reckon.Locales.suggestions())
      iex> is_binary(name) and is_binary(tag)
      true

  """
  @spec suggestions() :: [{String.t(), String.t()}]
  def suggestions do
    for locale <- Localize.supported_locales(),
        tag = to_string(locale),
        {:ok, _language_tag} <- [resolve(tag)],
        {:ok, name} <- [display_name(tag)] do
      {name, tag}
    end
  end

  @doc """
  Resolves a locale to the language tag the sheet should carry.

  The whole `t:Localize.LanguageTag.t/0` rather than a string, because it is
  the only form that answers every question downstream asks without asking
  CLDR again: the language keys the operator lexicon, the territory decides
  date order and unit preference, and `cldr_locale_id` names the data file.
  Reduce it to a string and each call site has to re-derive the rest, which is
  where `en-AU` quietly became `en`.

  ### Arguments

  * `locale` is a BCP 47 language tag as typed, an atom, or an already-resolved
    `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, language_tag}` when the locale is valid, its language has data and Reckon
    reads it.

  * `{:error, :unknown}` when it is not a language tag at all.

  * `{:error, {:unsupported, language}}` when it parses but its language has
    no data or is not one that Reckon reads, and reading a sheet in it would
    silently fall back to another language's rules.

  ### Examples

      iex> {:ok, tag} = Reckon.Locales.resolve("en-AU")
      iex> {to_string(tag), tag.territory}
      {"en-AU", :AU}

      iex> Reckon.Locales.resolve("nl")
      {:error, {:unsupported, "nl"}}

      iex> Reckon.Locales.resolve("not a locale")
      {:error, :unknown}

  """
  @spec resolve(tag() | String.t() | atom()) ::
          {:ok, tag()} | {:error, :unknown | {:unsupported, String.t()}}
  def resolve(locale) when is_binary(locale) or is_atom(locale) or is_struct(locale) do
    locale =
      if is_binary(locale) do
        String.trim(locale)
      else
        locale
      end

    case validate(locale) do
      {:ok, language_tag} ->
        # The *language* subtag, not `cldr_locale_id`. The latter is the data
        # file CLDR resolved to, and for a language never downloaded it is the
        # default — `nl` resolves to `:en`, so testing it would accept Dutch
        # and then read the sheet in English.
        if reads?(language_tag) and language_tag.language in Localize.supported_locales() do
          {:ok, language_tag}
        else
          {:error, {:unsupported, to_string(language_tag.language)}}
        end

      {:error, _reason} ->
        {:error, :unknown}
    end
  end

  def resolve(_locale) do
    {:error, :unknown}
  end

  @doc """
  The tag of English, whose abbreviations of units are read on every sheet.

  ### Returns

  * A `t:Localize.LanguageTag.t/0`.

  ### Example

      iex> Reckon.Locales.english().language
      :en

  """
  @spec english() :: tag()
  def english do
    @english
  end

  @doc """
  The locale of a caller's options, resolved.

  This is where a public function resolves its locale, and the only place. What
  it calls takes the tag.

  ### Arguments

  * `options` is a keyword list of options.

  ### Options

  * `:locale` is what `resolve/1` takes. The default is `Localize.get_locale/0`,
    which stands in as well for a locale that cannot be resolved, since a sheet
    is read while a page is drawn. Where Reckon does not read that one either, the
    sheet is read in English.

  ### Returns

  * A `t:Localize.LanguageTag.t/0`.

  ### Examples

      iex> to_string(Reckon.Locales.from(locale: "de-AT"))
      "de-AT"

      iex> Reckon.Locales.from(locale: "not a locale") == Localize.get_locale()
      true

  """
  @spec from(Keyword.t()) :: tag()
  def from(options) do
    options
    |> Keyword.get(:locale)
    |> resolve()
    |> or_current()
  end

  @doc false
  # The options with their locale resolved, where the caller named one, and an error for
  # one that is not read. It is what a function that can return an error asks. `from/1` is
  # for the ones that always return a sheet. A locale that is `nil` or blank is not named.
  @spec stated(Keyword.t()) ::
          {:ok, Keyword.t()} | {:error, :unknown_locale | {:unsupported, String.t()}}
  def stated(options) do
    locale = Keyword.get(options, :locale)

    if blank?(locale) do
      {:ok, Keyword.delete(options, :locale)}
    else
      named(resolve(locale), options)
    end
  end

  defp blank?(locale) when is_binary(locale) do
    String.trim(locale) == ""
  end

  defp blank?(locale) do
    locale in [nil, :""]
  end

  defp named({:ok, tag}, options) do
    {:ok, Keyword.put(options, :locale, tag)}
  end

  defp named({:error, :unknown}, _options) do
    {:error, :unknown_locale}
  end

  defp named({:error, _unsupported} = error, _options) do
    error
  end

  @doc """
  The language a locale is written in, which names the words it is read with.

  The vocabulary in `Reckon.Lexicon` and the messages in an answer belong to a
  language rather than to a territory: `de-AT` says `von` exactly as `de` does.

  ### Arguments

  * `locale` is a `t:Localize.LanguageTag.t/0`, which has been resolved already.

  ### Returns

  * The language, an atom.

  ### Example

      iex> {:ok, tag} = Reckon.Locales.resolve("de-AT")
      iex> Reckon.Locales.language(tag)
      :de

  """
  @spec language(tag()) :: atom()
  def language(%Localize.LanguageTag{language: language}) do
    language
  end

  @doc false
  # The subtags that a locale was written with, up to its first extension: `["en", "GB"]`.
  @spec stated_subtags(tag()) :: [String.t()]
  def stated_subtags(%Localize.LanguageTag{canonical_locale_id: id}) when is_binary(id) do
    id
    |> String.split("-")
    |> Enum.take_while(&(String.length(&1) > 1))
  end

  def stated_subtags(%Localize.LanguageTag{}) do
    []
  end

  @doc false
  # The place a locale is of, with no language of its own: `und-CH` for `fr-CH` and
  # `de-CH` alike, with what the locale says of its week, its currency and its units.
  # A tree is run in one, so no answer depends on the language that it was read in.
  @spec region(tag()) :: tag()
  def region(%Localize.LanguageTag{canonical_locale_id: "und-" <> _territory} = region) do
    region
  end

  def region(%Localize.LanguageTag{} = tag) do
    case of_its_territory(Localize.Territory.territory_from_locale(tag)) do
      {:ok, region} -> %{region | locale: tag.locale}
      {:error, _no_territory} -> tag
    end
  end

  defp of_its_territory({:ok, territory}) do
    Localize.validate_locale("und-#{territory}")
  end

  defp of_its_territory({:error, _reason} = error) do
    error
  end

  defp or_current({:ok, tag}) do
    tag
  end

  defp or_current({:error, _reason}) do
    current = Localize.get_locale()

    if reads?(current) do
      current
    else
      @english
    end
  end

  # The host decides which languages Localize has data for, and may have more than
  # there are words for here.
  defp reads?(%Localize.LanguageTag{language: language}) do
    language in Lexicon.known_locales()
  end

  # An empty locale is told apart from an unknown one. The combobox produces
  # it on every clearing keystroke.
  defp validate("") do
    {:error, :blank}
  end

  defp validate(nil) do
    {:error, :blank}
  end

  defp validate(:"") do
    {:error, :blank}
  end

  defp validate(locale) do
    Localize.validate_locale(locale)
  end

  defp display_name(tag) do
    case Localize.Language.display_name(tag, locale: tag) do
      {:ok, name} -> {:ok, capitalize(name)}
      {:error, _reason} -> :error
    end
  end

  # Several languages name themselves in lower case — "français", "español" —
  # and CLDR is right to. In a list of proper nouns beside "Deutsch" they read
  # as a mistake, so the first letter is raised and the rest left alone.
  defp capitalize(<<first::utf8, rest::binary>>) do
    String.upcase(<<first::utf8>>) <> rest
  end

  defp capitalize(name) do
    name
  end
end
