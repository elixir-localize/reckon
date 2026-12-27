defmodule Reckon.Sky.SpanTest do
  use ExUnit.Case, async: true

  @noon ~U[2026-12-27 12:00:00Z]

  defp answer(line, locale \\ "en") do
    case Reckon.calculate(line, locale: locale, reference_datetime: @noon) do
      {:ok, answer} -> answer
      {:error, reason} -> reason
    end
  end

  test "from one time of the sun to another is how long is between them" do
    for line <- [
          "from sunrise to sunset in Berlin",
          "sunrise to sunset in Berlin",
          "time between sunrise and sunset in Berlin",
          "how long between sunrise and sunset in Berlin",
          "sunset in Berlin - sunrise in Berlin",
          "sunset - sunrise in Berlin"
        ] do
      assert answer(line) == answer("day length in Berlin"), line
    end
  end

  test "a sunrise after a sunset is the next day's" do
    assert answer("from sunset to sunrise in Berlin") == "16 hours, 19 minutes"
  end

  test "French names the sun once" do
    assert answer("du lever au coucher du soleil à Paris", "fr") ==
             answer("durée du jour à Paris", "fr")
  end

  test "the length is in the unit that is asked for" do
    assert answer("how many minutes from sunrise to sunset in Berlin") == "461 minutes"
    assert answer("day length in Berlin in minutes") == "461 minutes"
    assert answer("東京の昼の長さを分で", "ja") =~ ~r/^\d+ 分$/
  end

  test "two places are apart by a length, whichever is first" do
    assert answer("sunset in Berlin - sunset in Paris") == "1 hour, 2 minutes"
    assert answer("sunset in Paris - sunset in Berlin") == "1 hour, 2 minutes"
    assert answer("day length in Berlin - day length in Oslo") == "1 hour, 44 minutes"
  end

  test "both times are two answers" do
    assert answer("sunrise and sunset in Berlin") == {:unexpected, "sunset"}
    assert {:unexpected, _event} = answer("東京の日の出と日の入り", "ja")
  end

  test "a time of the sun is shown on the clock that is asked for" do
    assert answer("sunset in Berlin in Tokyo time") == "11:58\u202FPM"
    assert answer("1 hour before sunset in Berlin in Tokyo time") == "10:58\u202FPM"
    assert answer("sunset in Berlin in UTC") == "2:58\u202FPM"
  end

  test "the day or the place may come before the length" do
    before = answer("1 hour before sunset in Berlin")

    assert answer("in Berlin 1 hour before sunset") == before

    assert answer("tomorrow 1 hour before sunset in Berlin") ==
             answer("1 hour before sunset tomorrow in Berlin")
  end
end
