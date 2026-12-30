defmodule Reckon.Sky.AdjacentTest do
  use ExUnit.Case, async: true

  @birmingham {:point, {-1.9025, 52.48}, "Europe/London"}

  test "a city beside the sunset is where it is" do
    for line <- ["Birmingham sunset", "sunset Birmingham", "birmingham sunset"] do
      assert {line, parse(line)} == {line, {:ok, {:sky, :sunset, nil, @birmingham}}}
    end

    assert {:ok, {:sky, :sunset, {:relative, :day, 1}, @birmingham}} =
             parse("Birmingham sunset tomorrow")
  end

  test "a state beside the city says which it is" do
    assert {:ok, tree} = parse("sunset in San Jose, California")

    for line <- ["sunset San Jose, California", "San Jose, California sunset"] do
      assert {line, parse(line)} == {line, {:ok, tree}}
    end
  end

  test "a word that is a city as well is no place before the sunset" do
    for line <- ["Nice sunset", "reading sunset", "beautiful sunset", "sunset dinner"] do
      assert {line, parse(line)} == {line, {:error, {:no_location, :sunset}}}
    end

    assert {:ok, {:sky, :sunset, nil, {:point, _nice, "Europe/Paris"}}} = parse("sunset Nice")
  end

  test "a phase of the moon is on the clock of the place" do
    for line <- ["full moon in Munich", "Munich full moon"] do
      assert {line, parse(line)} ==
               {line,
                {:ok, {:convert, {:sky, :next_full_moon, nil, nil}, {:zone, "Europe/Berlin"}}}}
    end

    assert parse("days until full moon in Berlin") ==
             {:ok, {:until, "day", {:sky, :next_full_moon, nil, nil}}}
  end

  defp parse(line) do
    Reckon.parse(line, locale: "en-GB")
  end
end
