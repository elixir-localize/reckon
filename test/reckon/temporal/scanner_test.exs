defmodule Reckon.Temporal.ScannerTest do
  use ExUnit.Case, async: true

  alias Reckon.Temporal.Scanner

  defp dates(source, locale) do
    for {:temporal, fields, _source} <- Scanner.scan(source, locale: locale) do
      {fields[:year], fields[:month], fields[:day]}
    end
  end

  describe "three numbers taken apart" do
    test "are a date when one of them is a year people write" do
      assert dates("2026-12-26", :en) == [{2026, 12, 26}]
      assert dates("12/25/26", :en) == [{2026, 12, 25}]
      assert dates("26.12.2026", :de) == [{2026, 12, 26}]
      assert dates("0800-12-25", :en) == [{800, 12, 25}]
    end

    test "are a sum when none is" do
      for source <- ["10-2-3", "10/2/3", "1-1-1", "8/2/2"], locale <- [:en, :"en-GB", :de] do
        assert dates(source, locale) == [], "#{source} in #{locale}"
      end

      assert Reckon.calculate("10-2-3", locale: :en) == {:ok, "5"}
    end
  end
end
