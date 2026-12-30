defmodule Reckon.Sky.HomeTest do
  use ExUnit.Case, async: true

  alias Reckon.Sky.Home
  alias Reckon.Tags

  @now ~U[2026-12-27 12:00:00Z]

  test "a time zone and a stated region know the country, and a language guesses it" do
    for {locale, zone, home} <- [
          {"en-GB", nil, {:known, :GB}},
          {"en", nil, {:implied, :US}},
          {"es", nil, {:implied, :ES}},
          {"en-GB", "America/Chicago", {:known, :US}},
          {"en", "Etc/UTC", {:implied, :US}},
          {"en-GB", "Nowhere/Atlantis", {:known, :GB}},
          {"en-GB", 7, {:known, :GB}},
          {"de-u-rg-atzzzz", nil, {:known, :AT}}
        ] do
      assert {locale, zone, Home.of(locale: Tags.tag(locale), zone: zone)} == {locale, zone, home}
    end
  end

  test "a name that cities share is the one in the country that is known" do
    for {line, locale, zone, there} <- [
          {"sunset in Birmingham", "en-GB", nil, "Europe/London"},
          {"sunset in Birmingham", "en-US", nil, "America/Chicago"},
          {"sunset in Birmingham", "en", "Europe/London", "Europe/London"},
          {"puesta de sol en Valencia", "es", "Europe/Madrid", "Europe/Madrid"},
          {"puesta de sol en Córdoba", "es-ES", nil, "Europe/Madrid"},
          {"puesta de sol en Córdoba", "es-AR", nil, "America/Argentina/Cordoba"},
          {"puesta de sol en Córdoba", "es-MX", nil, "America/Mexico_City"},
          {"tramonto a Palermo", "it", "Europe/Rome", "Europe/Rome"}
        ] do
      assert {line, locale, there(line, locale, zone)} == {line, locale, there}
    end
  end

  test "a clock is of the same city" do
    assert clock("time in Birmingham", "en-GB", nil) == "Europe/London"
    assert clock("hora en Córdoba", "es", "Europe/Madrid") == "Europe/Madrid"
    assert clock("time in London", "en-CA", nil) == "Europe/London"
  end

  test "it is asked for where the country is a guess, or has several, or the city is famous" do
    for {line, locale, example} <- [
          {"puesta de sol en Córdoba", "es", "Córdoba, España"},
          {"hora en Córdoba", "es", "Córdoba, España"},
          {"puesta de sol en Valencia", "es", "Valencia, España"},
          {"sunset in Birmingham", "en", "Birmingham, United States"},
          {"sunset in Birmingham", "en-AU", "Birmingham, United Kingdom"},
          {"sunset in Springfield", "en-US", "Springfield, Missouri"},
          {"sunset in London", "en-CA", "London, Canada"},
          {"sunset in Berlin and London", "en-CA", "London, Canada"}
        ] do
      {:error, {:several_places, _name, asked}} =
        Reckon.calculate(line, locale: locale, reference_datetime: @now)

      assert {line, locale, asked} == {line, locale, example}
    end
  end

  test "a famous city stays the one it is to everybody else" do
    assert there("sunset in London", "en", nil) == "Europe/London"
    assert there("sunset in Vancouver", "en", nil) == "America/Vancouver"
    assert there("sunset in Vancouver", "en-CA", nil) == "America/Vancouver"
  end

  test "a city is read with the country that the reader is told to write" do
    for {name, locale, zone} <- [
          {"London, Canada", "en-CA", "America/Toronto"},
          {"London, Canada", "en", "America/Toronto"},
          {"London, England", "en-CA", "Europe/London"},
          {"Athens, Georgia", "en-US", "America/New_York"},
          {"Athens, Greece", "en-US", "Europe/Athens"},
          {"Birmingham, United States", "en-GB", "America/Chicago"},
          {"Birmingham, USA", "en-GB", "America/Chicago"},
          {"Birmingham, UK", "en-US", "Europe/London"}
        ] do
      assert {name, locale, there("sunset in " <> name, locale, nil)} == {name, locale, zone}
    end
  end

  test "the sun, a clock and a time are in the same city" do
    lines = %{
      "en" => {"sunset in ", "time in ", "6pm ", " in Tokyo"},
      "es" => {"puesta de sol en ", "hora en ", "18:00 ", " en Tokio"},
      "it" => {"tramonto a ", "ora a ", "18:00 ", " a Tokyo"}
    }

    for locale <- ["en", "en-GB", "en-US", "en-CA", "es", "es-ES", "es-MX", "it", "it-IT"],
        name <- ["Halifax", "Tripoli", "La Paz", "Córdoba", "Santiago", "Mérida", "Birmingham"] do
      {sun, clock, time, there} = Map.fetch!(lines, binary_part(locale, 0, 2))
      sun = city(sun <> name, locale)

      assert {locale, name, city(clock <> name, locale)} == {locale, name, sun}
      assert {locale, name, city(time <> name <> there, locale)} == {locale, name, sun}
    end
  end

  test "a time is in the city of the reader's country, in small letters too" do
    for {line, locale, zone} <- [
          {"18:00 Córdoba en Chicago", "es-ES", "Europe/Madrid"},
          {"18:00 Córdoba en Chicago", "es-AR", "America/Argentina/Cordoba"},
          {"18:00 San Juan en Madrid", "es-PR", "America/Puerto_Rico"},
          {"6pm Halifax in Tokyo", "en-GB", "Europe/London"},
          {"6pm halifax in Tokyo", "en-CA", "America/Halifax"},
          {"6pm halifax in Tokyo", "en", "America/Halifax"}
        ] do
      assert {line, locale, city(line, locale)} == {line, locale, zone}
    end
  end

  defp city(line, locale) do
    case Reckon.parse(line, locale: locale, reference_datetime: @now) do
      {:ok, {:sky, :sunset, nil, place}} -> Reckon.Sky.Place.zone(place)
      {:ok, {:convert, :now, {:zone, zone}}} -> zone
      {:ok, {:convert, {:in_zone, _time, zone}, _there}} -> zone
      {:error, {:several_places, _name, example}} -> {:asked, example}
    end
  end

  defp there(line, locale, zone) do
    {:ok, {:sky, :sunset, nil, place}} =
      Reckon.parse(line, locale: locale, zone: zone, reference_datetime: @now)

    Reckon.Sky.Place.zone(place)
  end

  defp clock(line, locale, zone) do
    {:ok, {:convert, :now, {:zone, there}}} =
      Reckon.parse(line, locale: locale, zone: zone, reference_datetime: @now)

    there
  end
end
