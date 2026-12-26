defmodule Reckon.Tokenizer.PeriodDaysTest do
  use ExUnit.Case, async: true

  # A Sunday.
  @now ~U[2026-12-27 12:00:00Z]

  defp answer(source) do
    Reckon.calculate(source,
      locale: :ja,
      reference_datetime: @now,
      reference_date: DateTime.to_date(@now)
    )
  end

  test "a Japanese day is read inside the period before it" do
    for {source, expected} <- [
          {"2026年6月の最終日", "2026年6月30日"},
          {"2026年6月最終日", "2026年6月30日"},
          {"2026年6月末", "2026年6月30日"},
          {"2026年6月の15日", "2026年6月15日"},
          {"2026年6月の最初の日", "2026年6月1日"},
          {"2028年2月末", "2028年2月29日"},
          {"2026年の最終日", "2026年12月31日"},
          {"今月の最終日", "2026年12月31日"},
          {"今月末", "2026年12月31日"},
          {"月末", "2026年12月31日"},
          {"年末", "2026年12月31日"},
          {"今月の初日", "2026年12月1日"},
          {"来月の最終日", "2027年1月31日"},
          {"来年の最終日", "2027年12月31日"},
          {"今四半期の最終日", "2026年12月31日"}
        ] do
      assert answer(source) == {:ok, expected}, source
    end
  end

  test "a weekday, a length and a remark are what they were" do
    assert answer("2026年6月の最終日曜日") == {:ok, "2026/06/28"}
    assert answer("2026年6月1日の3日後") == {:ok, "2026年6月4日"}
    assert answer("月末の売上 50000円") == {:ok, "￥50,000"}
    assert answer("5年の10%") == {:ok, "0.5 年"}
  end
end
