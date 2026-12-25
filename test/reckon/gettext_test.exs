defmodule Reckon.GettextTest do
  use ExUnit.Case, async: true

  doctest Reckon.Gettext

  defp yes(locale) do
    Reckon.Gettext.in_language(locale, fn ->
      Gettext.dgettext(Reckon.Gettext, "answers", "yes")
    end)
  end

  test "a message is in the language of the locale, whatever its territory" do
    {:ok, tag} = Reckon.Locales.resolve("fr-CA")

    assert yes(tag) == "oui"
    assert yes(:de) == "ja"
    assert yes("es-MX") == "sí"
  end

  test "a language with no messages, and what is not a locale, are in English" do
    for locale <- ["it", "not a locale", nil, 7] do
      assert yes(locale) == "yes", inspect(locale)
    end
  end
end
