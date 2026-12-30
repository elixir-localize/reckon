defmodule Reckon.Sky.PlaceTest do
  use ExUnit.Case, async: true

  import Reckon.Tags

  alias Reckon.Sky.Place

  # A city that a zone is named for is known by its zone, in the reader's language too.
  test "a zone's own city is the zone" do
    assert Place.in_zone("Berlin", "Europe/Berlin", tag(:en), nil) == "Europe/Berlin"
    assert Place.in_zone("Tokio", "Asia/Tokyo", tag(:de), nil) == "Asia/Tokyo"
  end

  test "another city of the zone has coordinates of its own" do
    for {name, locale} <- [{"Munich", :en}, {"München", :de}, {"Múnich", :es}, {"ミュンヘン", :ja}] do
      assert {:point, {longitude, latitude}, "Europe/Berlin"} =
               Place.in_zone(name, "Europe/Berlin", tag(locale), nil)

      assert_in_delta longitude, 11.6, 0.1
      assert_in_delta latitude, 48.1, 0.1
    end
  end

  test "a country, a state and a name of several cities are no one place" do
    assert Place.in_zone("France", "Europe/Paris", tag(:en), nil) == {:unknown, "France"}

    assert Place.named("Mexico", tag(:en), nil) == {:unknown, "Mexico"}

    assert Place.in_zone("California", "America/Los_Angeles", tag(:en), nil) ==
             {:unknown, "California"}

    assert Place.named("Springfield", tag(:en), nil) ==
             {:several, "Springfield", "Springfield, Missouri"}
  end

  test "a city that is no zone's is found where one city alone has the name" do
    assert {:point, _coordinates, "Europe/Paris"} = Place.named("Nice", tag(:en), nil)
  end

  test "an airport is where it is, and not in the middle of its city" do
    for code <- ["MUC", "muc"] do
      assert {:point, {longitude, latitude}, "Europe/Berlin"} =
               Place.in_zone(code, "Europe/Berlin", tag(:en), nil)

      assert_in_delta longitude, 11.79, 0.01
      assert_in_delta latitude, 48.35, 0.01
    end
  end

  test "Hanoi is found in the time zone that it has on a clock" do
    assert {:point, _coordinates, "Asia/Ho_Chi_Minh"} =
             Place.in_zone("Hanoi", "Asia/Ho_Chi_Minh", tag(:en), nil)
  end

  test "a line with a state after the city is of that state" do
    assert {:error, _reason} = Reckon.calculate("sunset in Paris, Texas", locale: :en)
    assert {:ok, _sunset} = Reckon.calculate("sunset in Paris, France", locale: :en)
    assert {:ok, _sunset} = Reckon.calculate("sunset in Grenoble, France", locale: :en)
  end
end
