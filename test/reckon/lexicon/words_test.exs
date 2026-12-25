defmodule Reckon.Lexicon.WordsTest do
  use ExUnit.Case, async: true

  alias Reckon.Lexicon
  alias Reckon.Lexicon.Words

  doctest Reckon.Lexicon.Words

  defp file do
    Application.app_dir(:reckon, "priv/words.exs")
  end

  defp committed do
    {words, _binding} = Code.eval_file(file())

    words
  end

  # When this fails, a language was added to the lexicon or Localize has a new
  # CLDR. Run `mix reckon.generate_words` and read what changed.
  test "the file holds what CLDR has, for every language of the lexicon" do
    current =
      Map.new(Lexicon.known_locales(), fn language ->
        {:ok, words} = Words.read(language)

        {language, words}
      end)

    assert committed() == current
    assert File.read!(file()) == Words.render(current)
  end

  # What a library compiled without the language's data would hold.
  test "no language has another's words" do
    words = committed()

    today = for {_language, words} <- words, do: words.deictics.today

    assert today == Enum.uniq(today)
  end

  test "a language without data is refused rather than read as English" do
    assert Words.read(:xx) == {:error, {:no_locale_data, :xx}}
  end
end
