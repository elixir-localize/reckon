defmodule Reckon.Said do
  @moduledoc false

  # What a word does in its sentence, as the `:said` of its token: the `から` of
  # `月曜日から金曜日まで` is `:from` and its `まで` is `:until`. A clause that reads a phrase
  # asks for what the words do and not for the words, so it reads the same phrase in
  # any language that has them.
  #
  # The words are in the table `:said_as` of a language, by what they do. The first of
  # several is the one that is written where a token is made.

  alias Reckon.{Language, Locales, Token}

  # The same words, by what is written, for each language.
  @roles Map.new(Language.table(:said_as), fn {language, words} ->
           {language, for({role, written} <- words, word <- written, into: %{}, do: {word, role})}
         end)

  @doc false
  # Gives each token what its word does. It may be asked again, after a token was made
  # of others.
  @spec mark([Token.t()], Locales.tag()) :: [Token.t()]
  def mark(tokens, locale) do
    language = Locales.language(locale)

    if is_map_key(@roles, language) do
      Enum.map(tokens, &%{&1 | said: role(&1.source, language)})
    else
      tokens
    end
  end

  @doc false
  # What a word does, or `nil`.
  @spec role(String.t(), atom()) :: atom()
  def role(word, language) do
    case @roles do
      %{^language => roles} -> Map.get(roles, word)
      _no_words -> nil
    end
  end

  @doc false
  # The word that does something, in the language. It has to have one.
  @spec word(atom(), atom()) :: String.t()
  def word(role, language) do
    :said_as
    |> Language.fetch!(language)
    |> Map.fetch!(role)
    |> hd()
  end

  @doc false
  # What a word has after the one that does something: the `朝` of `毎朝`. It is `nil` for a
  # word that does not begin with it, or has nothing after it.
  @spec after_word(String.t(), atom(), atom()) :: String.t() | nil
  def after_word(source, role, language) do
    first = word(role, language)

    if source != first and String.starts_with?(source, first) do
      String.replace_prefix(source, first, "")
    end
  end

  @doc false
  # The text without the word at its end, which a name may have been joined to.
  @spec without_last(String.t(), atom(), atom()) :: String.t()
  def without_last(text, role, language) do
    String.trim_trailing(text, word(role, language))
  end

  @doc false
  # Whether a text ends with the word that does something. No other language has it.
  @spec ends_with?(String.t(), atom(), atom()) :: boolean()
  def ends_with?(text, role, language) do
    case Language.fetch(:said_as, language) do
      {:ok, %{^role => words}} -> String.ends_with?(text, words)
      _no_word -> false
    end
  end

  @doc false
  # A token that is made and not read, `毎週` before the day of a repeat.
  @spec token(atom(), atom()) :: Token.t()
  def token(role, language) do
    word = word(role, language)

    %{Token.new(:word, word, word) | said: role}
  end
end
