defmodule Reckon.Tokenizer.Elisions do
  @moduledoc false

  # A word that runs into the next one is put apart from it, so that `dell'anno` is an
  # article and a year, and what is said with one of several forms of a word is said with
  # one of them. A language says which in its `:elisions`.

  alias Reckon.{Language, Locales, Plain}
  alias Reckon.Tokenizer.Spelled

  @doc false
  @spec digits(String.t(), Locales.tag()) :: {String.t(), [Plain.replacement()]}
  def digits(text, locale) do
    elisions = Language.get(:elisions, Locales.language(locale), [])

    replacements =
      for {pattern, apart} <- elisions,
          [{start, length}] <- Regex.scan(pattern, text, return: :index) do
        {start, length, apart}
      end

    replacements
    |> Enum.sort()
    |> Spelled.written(text)
  end
end
