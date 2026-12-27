defmodule Reckon.Temporal.Recurrence.SharedMonthTest do
  use ExUnit.Case, async: true

  import Reckon.Tags

  alias Reckon.Temporal.Recurrence.SharedMonth
  alias Reckon.Tokenizer

  test "a month said once is the month of every day beside it" do
    for {locale, source, expected} <- [
          {:en, "January 4 and 11", [{1, 4}, {1, 11}]},
          {:en, "January 4, 11 and 18", [{1, 4}, {1, 11}, {1, 18}]},
          {:de, "am 4. und 11. Januar", [{1, 4}, {1, 11}]},
          {:es, "el 4 y el 11 de enero", [{1, 4}, {1, 11}]},
          {:ja, "1月4日と11日", [{1, 4}, {1, 11}]},
          {:en, "January 4 and June 11", [{1, 4}, {6, 11}]}
        ] do
      assert {source, dates(source, locale)} == {source, expected}
    end
  end

  test "a number that no word joins to the date is a number" do
    assert dates("January 4 for 11", :en) == [{1, 4}]
  end

  defp dates(source, locale) do
    tag = tag(locale)

    for %{kind: :temporal, value: %{month: month, day: day}} <-
          source |> Tokenizer.tokenize(locale: tag) |> elem(1) |> SharedMonth.dates(tag) do
      {month, day}
    end
  end
end
