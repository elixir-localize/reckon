defmodule Reckon.Temporal.WeekTest do
  use ExUnit.Case, async: true

  doctest Reckon.Temporal.Week

  # A Sunday.
  @now ~U[2026-12-27 12:00:00Z]

  defp answer(source, locale \\ :en) do
    Reckon.calculate(source,
      locale: locale,
      reference_datetime: @now,
      reference_date: DateTime.to_date(@now)
    )
  end

  test "a week begins on the day its locale begins one" do
    for {locale, source, dates} <- [
          {:en, "this week", "Dec 27, 2026"},
          {:en, "last week", "Dec 20"},
          {:de, "diese Woche", "21.–27.12.2026"},
          {:de, "nächste Woche", "28.12.2026"},
          {:fr, "cette semaine", "21–27 déc. 2026"},
          {:es, "esta semana", "21–27 dic 2026"},
          {:ja, "今週", "2026/12/27"}
        ] do
      assert {:ok, text} = answer(source, locale)
      assert text =~ dates, source
    end
  end

  test "and moves by whole weeks" do
    for {locale, source, dates} <- [
          {:de, "nächste Woche + 1 Woche", "04.–10.01.2027"},
          {:de, "diese Woche - 1 Woche", "14.–20.12.2026"}
        ] do
      assert {:ok, text} = answer(source, locale)
      assert text =~ dates, source
    end
  end

  test "its days are counted from where it begins" do
    for {locale, source, expected} <- [
          {:en, "first day of next week", "January 3, 2027"},
          {:en, "last day of this week", "January 2, 2027"},
          {:en, "workdays next week", "5"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end

  test "beside money it is a remark" do
    for {locale, source, expected} <- [
          {:en, "dinner next week $50", "$50.00"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end

  test "anything else asked of it is refused" do
    assert {:error, {:unsupported_operation, :add, :week, "day"}} = answer("next week + 3 days")
    assert {:error, {:unsupported_operation, :mul, :week, :number}} = answer("this week * 2")
  end

  test "it is a temporal value" do
    week = Reckon.Temporal.Week.new(~D[2026-12-27], 0, 1)

    assert Reckon.Value.kind(week) == :temporal
  end
end
