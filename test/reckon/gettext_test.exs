defmodule Reckon.GettextTest do
  use ExUnit.Case, async: true

  import Reckon.Tags

  doctest Reckon.Gettext

  defp yes(locale) do
    Reckon.Gettext.in_language(locale, fn ->
      Gettext.dgettext(Reckon.Gettext, "answers", "yes")
    end)
  end

  test "a message is in the language of the locale, whatever its territory" do
    assert yes(tag("fr-CA")) == "oui"
    assert yes(tag(:de)) == "ja"
    assert yes(tag("es-MX")) == "sí"
  end

  test "a language with no messages is in English" do
    {:ok, italian} = Localize.validate_locale("it")

    assert yes(italian) == "yes"
  end
end
