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
    assert answer("sunrise and sunset in Berlin") == "8:17\u202FAM and 3:58\u202FPM"
    assert answer("sunset in Berlin and Paris") == "3:58\u202FPM and 4:59\u202FPM"
    assert answer("東京の日の出と日の入り", "ja") == "6:49、16:34"
  end

  test "a second city that is not known, or is several, is no remark" do
    assert answer("sunset in Berlin and Atlantis") == {:unknown_place, "Atlantis"}
    assert {:several_places, "Springfield", _example} = answer("sunset in Berlin and Springfield")
    assert {:unexpected, "Paris"} = answer("difference between sunset in Berlin and Paris")
  end

  test "the place of one end is that of both, wherever the reader is" do
    for line <- ["from sunrise to sunset in Berlin", "sunset - sunrise in Berlin"] do
      assert {:ok, "7 hours, 41 minutes"} =
               Reckon.calculate(line,
                 locale: :en,
                 zone: "Australia/Sydney",
                 reference_datetime: @noon
               )
    end
  end

  test "a day may be said for each end" do
    for day <- ["tomorrow", "in 3 days", "on June 1"] do
      assert answer("sunset in Berlin #{day} - sunrise in Berlin #{day}") ==
               answer("from sunrise to sunset in Berlin #{day}"),
             day
    end
  end

  test "a time or a week beside a sunset is refused, and not left out" do
    assert {:unexpected, _day} = answer("sunset in Berlin tomorrow at 5pm")
    assert answer("sunset in Berlin next week") == :not_a_day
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
