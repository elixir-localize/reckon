defmodule Reckon.Tokenizer.CityNamesTest do
  use ExUnit.Case, async: true

  @noon ~U[2026-12-27 12:00:00Z]

  defp answer(line, locale \\ "en") do
    case Reckon.calculate(line, locale: locale, reference_datetime: @noon) do
      {:ok, answer} -> answer
      {:error, reason} -> reason
    end
  end

  test "a time is converted to the city that is named, and from it" do
    assert answer("6pm Berlin in Sapporo") == "2:00\u202FAM"
    assert answer("6pm Malmo in Tokyo") == "2:00\u202FAM"
    assert answer("18 Uhr Berlin in Sapporo", "de") == "02:00"
    assert answer("18h Nice à New York", "fr") == "12:00"
    assert answer("ベルリンの18時を札幌で", "ja") == "2:00"
  end

  test "a state or a country says which city it is" do
    assert answer("time in San Jose, California") == "4:00\u202FAM"
    assert answer("time in San Jose, Costa Rica") == "6:00\u202FAM"
    assert answer("time in Portland, OR") == "4:00\u202FAM"
    assert answer("time in Cambridge (Canada)") == "7:00\u202FAM"
    assert answer("time in Paris, France") == "1:00\u202FPM"
  end

  test "a time in a city is on its clock, however small the city" do
    assert answer("6pm in Berlin") == "6:00\u202FPM"
    assert answer("6pm in Nice in Tokyo") == "2:00\u202FAM"
    assert answer("6pm to Nice") == :zone_without_source
  end

  test "one of several cities is not chosen" do
    assert answer("time in Springfield") ==
             {:several_places, "Springfield", "Springfield, Missouri"}

    assert {:several_places, "Granada", "Granada, España"} = answer("hora en Granada", "es")
  end

  test "a city that the state does not have is not known" do
    assert answer("time in Portland, Maine") == {:unknown_place, "Portland, Maine"}
  end

  test "the example that a refusal gives is answered" do
    for {line, name, locale} <- [
          {"time in ", "Springfield", "en"},
          {"time in ", "San Jose", "en"},
          {"Uhrzeit in ", "Cambridge", "de"},
          {"heure à ", "Saint-Denis", "fr"},
          {"hora en ", "San Luis", "es"}
        ] do
      assert {:several_places, ^name, example} = answer(line <> name, locale)
      assert is_binary(answer(line <> example, locale))
    end
  end

  test "a country with two names is not the city of the first" do
    assert answer("time in Trinidad and Tobago") == answer("time in Port of Spain")
    assert {:unknown_place, "Trinidad and Tobago"} = answer("sunset in Trinidad and Tobago")
  end

  test "a word that is a city as well is no place where nothing says so" do
    assert answer("6pm in Nice restaurant") == "6:00\u202FPM"
    assert answer("Mesa para 5 a las 18:00", "es") == "18:00"
    assert answer("dinner in Nice €50") == "€50.00"
  end
end
