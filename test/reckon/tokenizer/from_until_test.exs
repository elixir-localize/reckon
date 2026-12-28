defmodule Reckon.Tokenizer.FromUntilTest do
  use ExUnit.Case, async: true

  defp answer(line) do
    options = [locale: :ja, reference_datetime: ~U[2026-12-28 12:00:00Z]]
    [line] = Reckon.Sheet.new(line, options).lines

    line.formatted || line.error
  end

  test "from one moment to another in Japanese" do
    assert answer("9時から今まで") == "3 時間"
    assert answer("今から18時まで") == "6 時間"
    assert answer("今から東京の18時まで") == "21 時間"
    assert answer("昨日から今まで") == "1 日"
  end

  test "a line with more in it is not a span" do
    refute answer("9時から今まで3") == "3 時間"
  end
end
