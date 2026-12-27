defmodule Reckon.Tags do
  @moduledoc false

  # A test of an internal function resolves its locale as the public API does,
  # since nothing below that takes anything but a language tag.

  alias Reckon.Locales

  @spec tag(Locales.locale()) :: Locales.tag()
  def tag(locale) do
    {:ok, tag} = Locales.resolve(locale)
    tag
  end

  # The language of a locale, which the rules of the grammar are written for.
  @spec language(Locales.locale()) :: atom()
  def language(locale) do
    locale
    |> tag()
    |> Locales.language()
  end
end
