defmodule Reckon.Temporal.Recurrence.MonthDaysTest do
  use ExUnit.Case, async: true

  import Reckon.Tags

  alias Reckon.Temporal.Recurrence
  alias Reckon.Tokenizer

  defp rule(source, locale) do
    {:ok, tokens} = Tokenizer.tokenize(source, locale: tag(locale))

    case Recurrence.match(tokens, locale: tag(locale), reference_date: ~D[2026-12-27]) do
      {:ok, {:recurrence, rule, _from, _begins}} -> Reckon.RuleText.text(rule)
      other -> other
    end
  end

  test "the last day of every month" do
    for {source, locale} <- [
          {"last day of every month", :en},
          {"every last day of the month", :en},
          {"letzter Tag jedes Monats", :de},
          {"dernier jour de chaque mois", :fr},
          {"el último día de cada mes", :es},
          {"毎月最終日", :ja},
          {"毎月末", :ja}
        ] do
      assert rule(source, locale) == "FREQ=MONTHLY;BYMONTHDAY=-1;COUNT=5", source
    end
  end

  test "days of the month in digits" do
    for {source, locale} <- [
          {"15th of every month", :en},
          {"every month on the 15th", :en},
          {"毎月15日", :ja}
        ] do
      assert rule(source, locale) == "FREQ=MONTHLY;BYMONTHDAY=15;COUNT=5", source
    end

    for {source, locale} <- [
          {"1st and 15th of every month", :en},
          {"every 1st and 15th of the month", :en},
          {"毎月1日と15日", :ja}
        ] do
      assert rule(source, locale) == "FREQ=MONTHLY;BYMONTHDAY=1,15;COUNT=5", source
    end

    assert rule("every 2 months on the 15th", :en) ==
             "FREQ=MONTHLY;INTERVAL=2;BYMONTHDAY=15;COUNT=5"
  end

  test "a day of a quarter, a year or a named month" do
    assert rule("first day of every quarter", :en) ==
             "FREQ=MONTHLY;BYMONTH=1,4,7,10;BYMONTHDAY=1;COUNT=5"

    assert rule("last day of every year", :en) ==
             "FREQ=YEARLY;BYMONTH=12;BYMONTHDAY=31;COUNT=5"

    assert rule("every last day of June", :en) ==
             "FREQ=YEARLY;BYMONTH=6;BYMONTHDAY=-1;COUNT=5"
  end

  test "a date every year" do
    for {source, locale} <- [
          {"every December 25", :en},
          {"every year on December 25", :en},
          {"jedes Jahr am 25. Dezember", :de},
          {"chaque 25 décembre", :fr},
          {"cada 25 de diciembre", :es},
          {"毎年12月25日", :ja}
        ] do
      assert rule(source, locale) == "FREQ=YEARLY;BYMONTH=12;BYMONTHDAY=25;COUNT=5", source
    end
  end

  test "without `every`, a day is one day" do
    for source <- ["1st June", "June 1", "3rd of March", "last day of June"] do
      assert rule(source, :en) == :error, source
    end
  end

  test "`日` is Sunday where it is no day of the month" do
    assert rule("毎週日", :ja) == "FREQ=WEEKLY;BYDAY=SU;COUNT=5"
    assert rule("毎週土日", :ja) == "FREQ=WEEKLY;BYDAY=SA,SU;COUNT=5"
  end

  test "a position that is no day is refused" do
    assert rule("the last payment every month", :en) == :error
    assert rule("最終日", :ja) == :error
  end

  test "a day with no month named is in every month" do
    assert rule("every 15th", :en) == "FREQ=MONTHLY;BYMONTHDAY=15;COUNT=5"
    assert rule("every 1st and 15th", :en) == "FREQ=MONTHLY;BYMONTHDAY=1,15;COUNT=5"

    assert {:error, _reason} = Reckon.calculate("every 3rd customer $5", locale: :en)
  end

  test "a bare number after the word for a day" do
    for {source, locale} <- [{"le 15 de chaque mois", :fr}, {"el 15 de cada mes", :es}] do
      assert rule(source, locale) == "FREQ=MONTHLY;BYMONTHDAY=15;COUNT=5", source
    end

    assert rule("el 1 y el 15 de cada mes", :es) == "FREQ=MONTHLY;BYMONTHDAY=1,15;COUNT=5"
  end
end
