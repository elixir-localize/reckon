defmodule Reckon.Tokenizer.TimesThereTest do
  use ExUnit.Case, async: true

  @noon ~U[2026-12-27 12:00:00Z]

  defp answer(line, locale \\ "en") do
    case Reckon.calculate(line, locale: locale, reference_datetime: @noon) do
      {:ok, answer} -> answer
      {:error, reason} -> reason
    end
  end

  test "a time in a place reads as the time beside its name does" do
    for {line, named} <- [
          {"6pm in Berlin", "6pm Berlin"},
          {"6pm in Berlin tomorrow", "tomorrow at 6pm Berlin"},
          {"6pm in Berlin on June 5", "June 5 at 6pm Berlin"},
          {"dinner in Berlin at 6pm", "6pm Berlin"},
          {"6pm in Berlin in Tokyo", "6pm Berlin in Tokyo"},
          {"how long until 6pm in Berlin tomorrow", "how long until tomorrow at 6pm Berlin"},
          {"9am to 5pm in Berlin and 9am to 5pm in New York",
           "9am to 5pm Berlin and 9am to 5pm New York"}
        ] do
      assert is_binary(answer(named)), named
      assert answer(line) == answer(named), line
    end
  end

  test "an abbreviation that is a unit as well is a place after a time" do
    assert answer("6pm in PT in New York") == "9:00\u202FPM"
  end

  test "a city that is several is refused, and not left out" do
    assert {:several_places, "Springfield", _example} = answer("6pm in Springfield")
  end

  test "a time that is converted has to have a place" do
    assert answer("6pm to Berlin") == :zone_without_source
    assert answer("18時をベルリンで", "ja") == :zone_without_source
  end

  test "a day in a place is no time there" do
    assert answer("tomorrow in Berlin") == :zone_without_source
  end

  test "a name for a time is read as the time is" do
    sheet = Reckon.Sheet.new("start = 6pm\nstart in Berlin", locale: :en)

    assert List.last(sheet.lines).formatted == "6:00\u202FPM"
  end

  test "French has the hour with a letter in each of these" do
    for line <- ["18h Berlin", "18h à Berlin", "à Berlin à 18h"] do
      assert answer(line, "fr") == "18:00", line
    end

    assert answer("18h à Berlin demain", "fr") == answer("demain à 18h Berlin", "fr")
    assert answer("17:00 + 1 heure à Tokyo", "fr") == "18:00"
  end
end
