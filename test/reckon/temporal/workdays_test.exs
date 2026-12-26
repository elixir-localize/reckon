defmodule Reckon.Temporal.WorkdaysTest do
  use ExUnit.Case, async: true

  doctest Reckon.Temporal.Workdays

  # A Sunday.
  @now ~U[2026-12-27 12:00:00Z]

  defp counted(source, locale) do
    [line] =
      Reckon.Sheet.new(source, locale: locale, reference_datetime: @now, zone: "Etc/UTC").lines

    case line.value do
      %Tempo{} = date -> Tempo.to_date(date)
      value -> value
    end
  end

  describe "working days counted from today" do
    test "go back or forward, in every locale's own words" do
      back = counted("3 workdays before today", :en)
      forward = counted("3 workdays after today", :en)

      for source <- ["3 workdays ago", "3 working days ago", "3 business days ago"] do
        assert counted(source, :en) == back, source
      end

      for source <- ["in 3 workdays", "in 3 working days", "in three workdays"] do
        assert counted(source, :en) == forward, source
      end

      for {source, plain, locale} <- [
            {"vor 3 Werktagen", :back, :de},
            {"in 3 Arbeitstagen", :forward, :de},
            {"il y a 3 jours ouvrables", :back, :fr},
            {"dans 3 jours ouvrés", :forward, :fr},
            {"hace 3 días laborables", :back, :es},
            {"en 3 días hábiles", :forward, :es},
            {"3営業日前", :back, :ja},
            {"三営業日後", :forward, :ja}
          ] do
        expected = %{back: back, forward: forward}
        assert counted(source, locale) == Map.fetch!(expected, plain), source
      end
    end

    test "are counted up to a date" do
      for {source, locale} <- [
            {"workdays until January 15, 2027", :en},
            {"business days until January 15, 2027", :en},
            {"Werktage bis 15. Januar 2027", :de},
            {"jours ouvrables jusqu'au 15 janvier 2027", :fr}
          ] do
        assert counted(source, locale) == 15, source
      end
    end
  end

  test "working days are counted in a month, a year or a period named from today" do
    for {source, locale, count} <- [
          {"workdays in June 2026", :en, 22},
          {"how many business days in June 2026", :en, 22},
          {"workdays in 2026", :en, 261},
          {"workdays this month", :en, 23},
          {"wie viele Arbeitstage im Juni 2026", :de, 22},
          {"jours ouvrables en juin 2026", :fr, 22},
          {"días laborables en junio de 2026", :es, 22},
          {"2026年6月の営業日", :ja, 22},
          {"2026年6月の営業日数", :ja, 22},
          {"今月の営業日", :ja, 23}
        ] do
      assert counted(source, locale) == count, source
    end

    assert Reckon.calculate("is June 2026 a workday", locale: :en) == {:error, :not_a_day}
    assert Reckon.calculate("5 workdays in June", locale: :en) == {:error, :not_a_day}
  end

  test "a working day may have a position in a month, or beside a date" do
    for source <- ["last working day of June 2026", "last business day of June 2026"] do
      assert Reckon.calculate(source, locale: :en) == {:ok, "Jun 30, 2026"}, source
    end

    assert Reckon.calculate("2026年6月の最初の営業日", locale: :ja) == {:ok, "2026/06/01"}
    assert Reckon.calculate("2026年6月の最終営業日", locale: :ja) == {:ok, "2026/06/30"}

    assert Reckon.calculate("first working day after June 5, 2026", locale: :en) ==
             {:ok, "June 8, 2026"}

    assert Reckon.calculate("last working day before June 7, 2026", locale: :en) ==
             {:ok, "June 5, 2026"}
  end
end
