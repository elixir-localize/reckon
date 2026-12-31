defmodule Reckon.Tokenizer.ShortNames do
  @moduledoc false

  # The short name of a day or a month as the whole one, `jeden Mo` as `jeden Montag` and
  # `5 giu` as `5 giugno`, before any pattern sees the line. So whatever is read with the
  # name in full is read with the short one as well.
  #
  # A language says in its table `:short_names` where a short name is one, since `So` begins
  # a sentence in German and `mar` is a month and a day in Spanish.

  alias Reckon.{Language, Locales, Plain}
  alias Reckon.Tokenizer.Spelled

  @doc false
  @spec digits(String.t(), Locales.tag()) :: {String.t(), [Plain.replacement()]}
  def digits(text, locale) do
    replacements =
      for {pattern, names} <- Language.get(:short_names, Locales.language(locale), []),
          [{start, length} | _groups] <- Regex.scan(pattern, text, return: :index),
          short = text |> binary_part(start, length) |> plain(),
          {:ok, name} <- [Map.fetch(names, short)] do
        {start, length, name}
      end

    replacements
    |> Enum.uniq()
    |> Enum.sort()
    |> Spelled.written(text)
  end

  defp plain(short) do
    short
    |> String.trim_trailing(".")
    |> String.downcase()
  end
end
