defmodule Reckon.Sky.SeasonsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  test "a solstice and an equinox are the next ones, or the last" do
    assert_answers([
      {:en, "winter solstice", "Dec 22, 2027, 2:42 AM"},
      {:en, "next solstice", "Jun 21, 2027, 2:10 PM"},
      {:en, "last solstice", "Dec 21, 2026, 8:50 PM"},
      {:en, "spring equinox", "Mar 20, 2027, 8:24 PM"},
      {:en, "days until the winter solstice", "360 days"}
    ])
  end

  test "a year is the one it is in" do
    assert_answers([
      {:en, "summer solstice 2030", "Jun 21, 2030, 7:31 AM"},
      {:en, "March equinox 2027", "Mar 20, 2027, 8:24 PM"}
    ])
  end

  # The months are those of the place asked about, or else of where the reader is.
  test "a season begins half a year apart in the south" do
    assert event("winter solstice", locale: :en) == :next_december_solstice
    assert event("winter solstice", locale: :"en-AU") == :next_june_solstice
    assert event("winter solstice", locale: :en, zone: "Australia/Sydney") == :next_june_solstice

    assert event("winter solstice", locale: :"en-AU", zone: "Europe/Paris") ==
             :next_december_solstice

    for locale <- [:en, :"en-AU"] do
      assert {:ok, {:convert, {:sky, :next_june_solstice, nil, nil}, {:zone, "Australia/Sydney"}}} =
               Reckon.parse("winter solstice in Sydney", locale: locale)
    end
  end

  test "what is not about the moment is refused" do
    assert_answers([
      {:en, "sunset on the summer solstice", :refused},
      {:en, "summer solstice at 9am", :refused},
      {:en, "solstice party $50", "$50.00"}
    ])
  end

  defp event(line, options) do
    {:ok, {:sky, event, nil, nil}} = Reckon.parse(line, options)

    event
  end
end
