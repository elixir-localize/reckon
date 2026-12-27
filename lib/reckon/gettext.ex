defmodule Reckon.Gettext do
  @moduledoc """
  The engine's own translation backend, for the words it puts in answers.

  ## Why the engine has one at all

  Almost everything in an answer is already localized, because CLDR supplies
  it: the numbers, the dates, the unit names, the currency symbols. What is
  left is the handful of words this program writes itself — `yes`, `no`, and
  the `N dates` that heads a truncated set, with the reasons a line is refused.

  The messages are in the domain `answers` and the languages those the lexicon
  covers. Any other language is answered with the English words.

  ## MF2, not Gettext plurals

  The interpolation module is `Localize.Gettext.Interpolation`, so messages are
  MessageFormat 2: placeholders are `{$name}` and plurals are a `.match` on a
  `:number` selector inside the translation. That matters here because plural
  categories are not the same shape in every language — a translator writing
  Russian needs `one`/`few`/`many`/`other` where English needs two — and MF2
  lets each locale's `.po` carry its own selector rather than forcing the
  source language's plural structure on all of them.

  """

  use Gettext.Backend,
    otp_app: :reckon,
    interpolation: Localize.Gettext.Interpolation

  alias Reckon.Locales

  @doc """
  Runs a function with its messages in the language of a locale.

  Gettext does no parent-locale fallback of its own: a sheet in `de-AT` would
  find no `de-AT` messages and answer in English. So the language alone is
  asked for.

  ### Arguments

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  * `function` is a function of no arguments that writes the message.

  ### Returns

  * What `function` returns.

  ### Example

      iex> {:ok, austrian} = Reckon.Locales.resolve("de-AT")
      iex> Reckon.Gettext.in_language(austrian, fn ->
      ...>   Gettext.dgettext(Reckon.Gettext, "answers", "yes")
      ...> end)
      "ja"

  """
  @spec in_language(Locales.tag(), (-> result)) :: result when result: term()
  def in_language(locale, function) when is_function(function, 0) do
    language = to_string(Locales.language(locale))

    Gettext.with_locale(__MODULE__, language, function)
  end
end
