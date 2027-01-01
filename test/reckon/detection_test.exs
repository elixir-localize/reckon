defmodule Reckon.DetectionTest do
  # One test takes a language out of those that Localize is configured for.
  use ExUnit.Case, async: false

  alias Reckon.{Detection, Language, Locales, Parallel}

  doctest Reckon.Detection

  @moment [reference_datetime: ~U[2026-12-27 12:00:00Z]]

  # What is another calculation in another language, with no word to say which is meant.
  @ambiguous [
    {:en, "3 billion euros"},
    {:en, "triple 50"},
    {:en, "9:30 to 5"},
    {:en, "€20 per kilo"},
    {:en, "Mon 9:00"},
    {:de, "Mo 9:00"},
    {:it, "sab e dom 10:00"},
    {:fr, "à 8h30"},
    {:it, "le 18"},
    {:it, "90 € in due"},
    {:it, "4 per 5"},
    {:it, "12 per 4"},
    {:it, "alle 18"},
    {:es, "9 a 5"},
    {:es, "500 kb en mb"},
    {:fr, "lun-ven 9h-17h"}
  ]

  # Every line is read from five locales, which takes a while where cores are few.
  for language <- Language.codes() do
    @tag timeout: 600_000
    @tag language: language
    test "each line of the corpus in #{language} is read in it, whatever the reader's is" do
      lines = corpus(unquote(language))
      assert length(lines) > 100

      wrong =
        lines
        |> Task.async_stream(&misread/1, timeout: :infinity)
        |> Enum.flat_map(fn {:ok, misread} -> misread end)
        |> Enum.uniq()

      assert wrong -- @ambiguous == []
    end
  end

  test "a reader's own line stays in the reader's language" do
    for {reader, line} <- [
          {"en-AU", "café con leche $3"},
          {"en-AU", "die Hard ticket $20"},
          {"en-AU", "3/4/2026"},
          {"de", "Pizza con tutto 12 €"},
          {"fr", "parking 20 € * 3"},
          {"it", "weekend 200 €"},
          {"ja", "2 + 3"},
          {"en", ""},
          {"en", "a note to myself"}
        ] do
      assert {line, detected(line, reader)} == {line, {:ok, reader}}
    end
  end

  test "a name of several words, and words that calculate nothing, say the language" do
    for {language, line} <- [
          {:it, "2 dollari americani"},
          {:it, "2 dollari statunitensi"},
          {:it, "3 metri cubi in litri"},
          {:it, "negli anni 1990"},
          {:it, "negli anni '90"},
          {:es, "2 dólares americanos"},
          {:fr, "2 dollars canadiens"},
          {:en, "2 Canadian dollars"},
          {:de, "2 kanadische Dollar"}
        ],
        reader <- Language.codes() do
      assert {reader, misread({language, line, reader})} == {reader, []}
    end
  end

  test "a few foreign words in a reader's own line change nothing" do
    for line <- ["a la carte $30 * 2", "del taco $12", "das auto $20000 + 10%", "die 20"] do
      assert {line, detected(line, "en")} == {line, {:ok, "en"}}
    end
  end

  test "a line with no locale is read in its own, and one with a locale in that" do
    assert Reckon.parse("3 Stunden") == {:ok, {:quantity, 3, "hour"}}
    assert Reckon.parse("明日", @moment) == Reckon.parse("tomorrow", @moment)
    assert Reckon.calculate("domani", [locale: :en] ++ @moment) == {:error, :no_expression}
  end

  test "a line in a language that is not configured is refused with it" do
    configured = Localize.supported_locales()
    on_exit(fn -> Localize.put_supported_locales(configured) end)
    Localize.put_supported_locales(configured -- [:it])

    assert Reckon.calculate("tra tre giorni") == {:error, {:unsupported, "it"}}
    assert Reckon.calculate("2 + 3") == {:ok, "5"}
    assert Reckon.calculate("2 + 3", locale: :it) == {:error, {:unsupported, "it"}}
  end

  # The lines of a language, each with every other language a reader may have.
  defp corpus(language) do
    for row <- Parallel.rows(),
        {^language, ways} <- Map.put(row.said, :en, [row.english]),
        is_list(ways),
        way <- ways,
        reader <- Language.codes(),
        reader != language do
      {language, way, reader}
    end
  end

  defp misread({language, way, reader}) do
    own = Reckon.parse(way, [locale: language] ++ @moment)

    read =
      Localize.with_locale(reader, fn -> Reckon.parse(way, @moment) end)

    if read == own or match?({:error, _reason}, own) do
      []
    else
      [{language, way}]
    end
  end

  defp detected(line, reader) do
    {:ok, reader} = Locales.resolve(reader)

    with {:ok, tag} <- Detection.locale(line, [locale: reader] ++ @moment) do
      {:ok, to_string(tag)}
    end
  end
end
