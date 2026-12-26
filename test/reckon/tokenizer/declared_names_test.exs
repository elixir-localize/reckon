defmodule Reckon.Tokenizer.DeclaredNamesTest do
  use ExUnit.Case, async: true

  # A Sunday.
  @now ~U[2026-12-27 12:00:00Z]

  defp answer(source, locale \\ :en) do
    Reckon.calculate(source,
      locale: locale,
      reference_datetime: @now,
      reference_date: DateTime.to_date(@now)
    )
  end

  # The answer to the last line of a sheet.
  defp last(source, locale \\ :en) do
    line =
      source
      |> Reckon.Sheet.new(locale: locale)
      |> Map.fetch!(:lines)
      |> List.last()

    line.formatted || line.error
  end

  test "a name with a word of the language in it is that name" do
    for {source, expected} <- [
          {"room square feet = 120\nroom square feet * 2", "240"},
          {"total km = 100\ntotal km + 5", "105"},
          {"price per hour = 20\nprice per hour * 3", "60"},
          {"day rate = 100\nday rate * 2", "200"},
          {"cost of day = 3\ncost of day + 1", "4"},
          {"daily miles = 10 miles\ndaily miles * 3", "30 miles"},
          {"week total = 7\nweek total + 1", "8"},
          {"June rent = $900\nJune rent * 2", "$1,800.00"}
        ] do
      assert last(source) == expected, source
    end
  end

  test "and so is an article or a preposition where a value can be" do
    for {source, expected} <- [
          {"a = 5\na + 1", "6"},
          {"a = 5\n2 * a", "10"},
          {"a = 5\na", "5"},
          {"a = 5\n(a + 1) * 2", "12"},
          {"a = 5\nb = 2\na * b", "10"},
          {"a = 5\n3 a + 1", "16"},
          {"an = 4\nan + 1", "5"},
          {"in = 3\nin + 1", "4"},
          {"may = 5\nmay * 2", "10"}
        ] do
      assert last(source) == expected, source
    end
  end

  test "which leaves the word itself alone" do
    for {source, expected} <- [
          {"a = 5\n$10 a day * 5 days", "$50.00"},
          {"a = 5\n$5 a day", "$5.00/day"},
          {"in = 3\n5 in to cm", "12.7 centimeters"},
          {"in = 3\n5 in + 2 in", "7 inches"},
          {"may = 5\nMay 5, 2027", "May 5, 2027"},
          {"June rent = 9\nJune 5, 2027", "June 5, 2027"}
        ] do
      assert last(source) == expected, source
    end
  end

  test "the highlighter marks the whole name" do
    segments =
      Reckon.Highlight.line("price per hour * 3", variables: ["price per hour"], locale: :en)

    assert {:variable, "price per hour"} in segments
  end
end
