defmodule ReckonTest do
  use ExUnit.Case, async: true

  doctest Reckon

  # Every example in the README is run.
  doctest_file("README.md")

  @moment ~U[2026-06-15 20:00:00Z]

  test "a line is read at the moment and on the clock it is given" do
    assert Reckon.calculate("today", locale: :en, reference_datetime: @moment) ==
             {:ok, "June 15, 2026"}

    assert Reckon.calculate("today",
             locale: :en,
             reference_datetime: @moment,
             zone: "Australia/Sydney"
           ) == {:ok, "June 16, 2026"}
  end

  test "a quantity can be answered in the reader's own units" do
    assert Reckon.calculate("42.195 km", locale: "en-US", prefer_local: true) ==
             {:ok, "26.218757 miles"}
  end

  test "a line that calculates nothing is refused" do
    for source <- ["", "   ", "# A heading", "// a comment", "sum", "breakfast"] do
      assert Reckon.calculate(source, locale: :en) == {:error, :no_expression}, inspect(source)
    end
  end

  test "a line that needs one more fact says which" do
    assert Reckon.calculate("sunrise", locale: :en) == {:error, {:no_location, :sunrise}}
  end

  test "what is not one line is refused, whatever it is" do
    for source <- ["2 + 2\n3 + 3", nil, 7, :sum, ~c"2 + 2", %{}] do
      assert Reckon.calculate(source, locale: :en) == {:error, :not_one_line}
    end
  end

  test "nothing about the options makes it raise" do
    for options <- [
          [locale: nil],
          [zone: "Nowhere/Atlantis"],
          [zone: 7],
          [prefer_local: nil],
          [reference_datetime: nil],
          [reference_datetime: ~D[2026-06-15]],
          [unknown: true],
          [1],
          %{},
          nil
        ] do
      assert Reckon.calculate("2 + 2", options) == {:ok, "4"}, inspect(options)
    end

    for locale <- ["not a locale", 7] do
      assert Reckon.calculate("2 + 2", locale: locale) == {:error, :unknown_locale}
    end

    assert Reckon.calculate(<<"2 + 2 ", 0xFF>>, locale: :en) == {:ok, "4"}
  end
end
