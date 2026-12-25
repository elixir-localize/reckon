defmodule Reckon.OptionsTest do
  use ExUnit.Case, async: true

  alias Reckon.Options

  doctest Reckon.Options

  test "what is not a keyword list has no options in it" do
    for options <- [nil, 7, "locale", %{locale: :de}, [1], [{"locale", :de}], {:locale, :de}] do
      assert Options.take(options, [:locale]) == []
    end
  end
end
