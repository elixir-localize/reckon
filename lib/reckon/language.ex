defmodule Reckon.Language do
  @moduledoc """
  The languages that Reckon reads, and what each of them has to say.

  Everything that the engine knows of a language is in the module of that language,
  the one of German for instance, as tables of words. The engine asks for a table
  by its name and the language of the reader.

  ## Adding a language

  * Write its module, with `use Reckon.Language, code: :it`, and add it to the list of
    this one.

  * Give it every table that `lib/reckon/language/tables.ex` names. A table it has no use for
    is written as `none`, so that nothing is left out unsaid. The module does not
    compile until each is there.

  * Say of every trait that it names whether it is `:so` or `:not_so`, such as whether
    words are written with no space between them. A general feature of a language is a
    trait, and the engine asks for that and not for the language.

  * Where a short word after its noun says what the noun does, as `から` and `まで` do in
    Japanese, say what each of them does in the table `:said_as`: `from: ["から"]`. The
    engine asks a token for what it does, `:from`, and never for the word.

  * Write a pattern in pieces where a table asks for one. No other module has a word of
    a language in it or names one, which the tests hold.

  * Give the rules of `Reckon.Grammar` their phrases in it. The tests hold every law
    for each language in the list.

  """

  alias Reckon.Language.Tables

  @typedoc "The code of a language that is read."
  @type code :: :en | :de | :fr | :es | :it | :ja

  @modules %{
    en: Reckon.Language.English,
    de: Reckon.Language.German,
    fr: Reckon.Language.French,
    es: Reckon.Language.Spanish,
    it: Reckon.Language.Italian,
    ja: Reckon.Language.Japanese
  }

  # The order in which they are shown.
  @codes [:en, :de, :fr, :es, :it, :ja]

  @doc false
  defmacro __using__(options) do
    code = Keyword.fetch!(options, :code)

    quote do
      import Reckon.Language, only: [table: 2, none: 1, traits: 1]

      Module.register_attribute(__MODULE__, :stated, accumulate: true)

      @before_compile Reckon.Language

      @doc false
      @spec code() :: unquote(code)
      def code do
        unquote(code)
      end
    end
  end

  @doc false
  # What is so of the language and what is not, of the traits in `Reckon.Language.Tables`.
  defmacro traits(so: names, not_so: others) do
    stated = names ++ others

    complain(__CALLER__, "does not say whether it is so, in its", Tables.traits() -- stated)
    complain(__CALLER__, "has an unknown trait in its", Enum.uniq(stated) -- Tables.traits())
    complain(__CALLER__, "says both of a trait in its", stated -- Enum.uniq(stated))

    quote do
      @doc false
      def traits do
        unquote(names)
      end
    end
  end

  @doc false
  # Whether something is so of a language. It may be asked in a guard, and a trait that
  # nobody has named does not compile.
  defmacro trait?(language, trait) do
    if trait not in Tables.traits() do
      refuse(__CALLER__, "asks for an unknown trait and no", [trait])
    end

    codes = for code <- @codes, trait in Map.fetch!(@modules, code).traits(), do: code

    quote do
      unquote(language) in unquote(codes)
    end
  end

  @doc false
  # Whether a word is in a table of the line's own language, for a guard. The table has
  # to be a list, and only the languages that have it are asked.
  defmacro said?(language, word, name) do
    if name not in Tables.names() do
      refuse(__CALLER__, "asks for an unknown", [name])
    end

    tables =
      for code <- @codes, {:ok, words} <- [Map.fetch!(@modules, code).table(name)] do
        {code, words}
      end

    tables
    |> Enum.map(fn {code, words} ->
      quote do
        unquote(language) == unquote(code) and unquote(word) in unquote(words)
      end
    end)
    |> Enum.reduce(fn asked, others ->
      quote do
        unquote(others) or unquote(asked)
      end
    end)
  end

  @doc false
  # A table of the language, by its name in `Reckon.Language.Tables`.
  defmacro table(name, value) do
    quote do
      @stated unquote(name)
      @doc false
      def table(unquote(name)) do
        {:ok, unquote(value)}
      end
    end
  end

  @doc false
  # A table that the language has no use for.
  defmacro none(name) do
    quote do
      @stated unquote(name)
      def table(unquote(name)) do
        :error
      end
    end
  end

  @doc false
  defmacro __before_compile__(environment) do
    stated = Module.get_attribute(environment.module, :stated)
    names = Tables.names()

    complain(environment, "has no", names -- stated)
    complain(environment, "has more than one", stated -- Enum.uniq(stated))
    complain(environment, "has an unknown", Enum.uniq(stated) -- names)
  end

  defp complain(_environment, _what, []) do
    nil
  end

  defp complain(environment, what, names) do
    refuse(environment, what, names)
  end

  @spec refuse(Macro.Env.t(), String.t(), [atom(), ...]) :: no_return()
  defp refuse(environment, what, names) do
    raise CompileError,
      file: environment.file,
      line: environment.line,
      description: "#{inspect(environment.module)} #{what} table for #{inspect(names)}"
  end

  @doc """
  The languages that are read.

  ### Returns

  * A list of language codes.

  ### Example

      iex> Reckon.Language.codes()
      [:en, :de, :fr, :es, :it, :ja]

  """
  @spec codes() :: [code(), ...]
  def codes do
    @codes
  end

  @doc false
  # The table of a language that has to have it.
  @spec fetch!(atom(), atom()) :: term()
  def fetch!(name, language) do
    case fetch(name, language) do
      {:ok, table} -> table
      :error -> raise KeyError, key: language, term: name
    end
  end

  @doc false
  @spec fetch(atom(), atom()) :: {:ok, term()} | :error
  def fetch(name, language) do
    case @modules do
      %{^language => module} -> module.table(name)
      _not_read -> :error
    end
  end

  @doc false
  @spec get(atom(), atom(), term()) :: term()
  def get(name, language, default \\ nil) do
    case fetch(name, language) do
      {:ok, table} -> table
      :error -> default
    end
  end

  @doc false
  # Whether a language has a use for a table.
  @spec has?(atom(), atom()) :: boolean()
  def has?(name, language) do
    match?({:ok, _table}, fetch(name, language))
  end

  @doc false
  # Whether a word is in a table of the line's own language. For a short word that
  # another language has as well: the Italian article of `alle 9` is the French one of a
  # day, `le 15`.
  @spec word?(atom(), String.t(), Reckon.Locales.tag()) :: boolean()
  def word?(name, word, locale) do
    word in get(name, Reckon.Locales.language(locale), [])
  end

  @doc false
  # The words of a table in every language, for what a phrase is held together with. A
  # line may be of two languages, `5 km in miles` on a French sheet, so these are looked
  # for in any.
  @spec words(atom()) :: [String.t()]
  def words(name) do
    for language <- @codes, {:ok, words} <- [fetch(name, language)], word <- words, uniq: true do
      word
    end
  end

  @doc false
  # The words of a table in every language, as the alternatives of a pattern.
  @spec pattern(atom()) :: String.t()
  def pattern(name) do
    name
    |> words()
    |> Enum.join("|")
  end

  @doc false
  # The entries of a table of names in every language, as one.
  @spec entries(atom()) :: map()
  def entries(name) do
    for language <- @codes, {:ok, table} <- [fetch(name, language)], entry <- table, into: %{} do
      entry
    end
  end

  @doc false
  # The table of every language that has it.
  @spec table(atom()) :: %{optional(atom()) => term()}
  def table(name) do
    for language <- @codes, {:ok, table} <- [fetch(name, language)], into: %{} do
      {language, table}
    end
  end
end
