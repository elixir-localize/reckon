defmodule Reckon.Temporal.ScannerTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  import Reckon.Tags

  alias Reckon.Temporal.Scanner

  defp dates(source, locale) do
    for {:temporal, fields, _source} <- Scanner.scan(source, locale: tag(locale)) do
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

  describe "an hour" do
    test "is not found where there is a month or a year and no day" do
      assert [{:temporal, fields, "June 15"}, {:text, " at"}] =
               Scanner.scan("June 15 at", locale: tag(:en))

      assert {fields[:month], fields[:day]} == {6, 15}

      assert [{:text, "9.00, "}, {:temporal, %{hour: 17} = time, "17:00 Uhr"}] =
               Scanner.scan("9.00, 17:00 Uhr", locale: tag(:de))

      refute is_map_key(time, :year)
    end

    test "is found with the word for one joined to it" do
      assert [{:temporal, %{hour: 14, minute: 30}, "14:30Uhr"}] =
               Scanner.scan("14:30Uhr", locale: tag(:de))

      assert Scanner.scan("14:30Uhren", locale: tag(:de)) == [{:text, "14:30Uhren"}]
    end
  end

  describe "a mark written against a date or a time" do
    test "is an operator" do
      for {source, expected} <- [
            {"5pm+1 hour", "6:00 PM"},
            {"5pm-1 hour", "4:00 PM"},
            {"18:00-5 hours", "1:00 PM"},
            {"2026-12-26+3 days", "December 29, 2026"},
            {"2026-12-26-3 days", "December 23, 2026"},
            {"June 15, 2027+3 days", "June 18, 2027"}
          ] do
        assert Reckon.calculate(source, locale: :en) == {:ok, expected}, source
      end

      assert {:error, {:unsupported_operation, :mul, :temporal, :number}} =
               Reckon.calculate("5pm*2", locale: :en)
    end

    test "joins two dates in full" do
      for dash <- ["-", "–", "—", " – "] do
        source = "2026-06-15" <> dash <> "2026-06-17"

        assert Reckon.calculate(source, locale: :en) == {:ok, "2 days"}, source
      end
    end

    test "is of the time zone where it is an offset" do
      # Chicago is six hours behind in winter.
      options = [locale: :en, reference_datetime: ~U[2027-01-15 12:00:00Z]]

      for source <- ["6pm +02:00 in Chicago", "6pm +0200 in Chicago"] do
        assert Reckon.calculate(source, options) == {:ok, "10:00 AM"}, source
      end
    end
  end

  test "hours after a day are what was worked on it" do
    assert_answers([
      {:en, "Monday 6.5 hours", "6.5 hours"},
      {:en, "June 5 7 hours", "7 hours"}
    ])
  end

  test "a ratio is no time of day" do
    assert_answers([
      {:en, "3:1", :refused},
      {:en, "16:9", :refused},
      {:en, "10:30 + 45 min", "11:15 AM"}
    ])
  end

  describe "an era" do
    test "is read before the year and after it" do
      for {locale, source, year} <- [
            {:en, "June 5 AD 325", 325},
            {:en, "June 5, CE 325", 325},
            {:"en-GB", "June 5, AD 325", 325},
            {:"en-GB", "June 5, 44 BC", -43},
            {:"en-AU", "June 5th, 44 BCE", -43},
            {:es, "5 de junio de 325 d. C.", 325},
            {:es, "5 de junio de 44 a.C.", -43}
          ] do
        assert [{:temporal, %{year: ^year, month: 6, day: 5}, ^source}] =
                 Scanner.scan(source, locale: Reckon.Tags.tag(locale))
      end
    end

    test "is written with a year before the common one" do
      Reckon.Answers.assert_answers([
        {:en, "March 15, 44 BC", "March 15, 44 BC"},
        {:en, "March 15, 44 BC + 1 month", "April 15, 44 BC"},
        {:en, "6 PM June 5, 44 BC", "Jun 5, 44 BC, 6:00 PM"},
        {:ja, "紀元前44年3月15日", "紀元前44年3月15日"}
      ])
    end
  end

  test "a word in small letters is no time zone" do
    assert_answers([
      {:en, "9am met Tom", "9:00 AM"},
      {:en, "9am MET", "9:00 AM"},
      {:en, "9am wake up", "9:00 AM"},
      {:it, "alle 9 mia sorella", "09:00"}
    ])
  end
end
