defmodule Reckon.Tokenizer.UnreadPeriodsTest do
  use ExUnit.Case, async: true

  @today ~U[2026-12-27 12:00:00Z]

  defp answer(source, locale) do
    Reckon.calculate(source, locale: locale, reference_datetime: @today)
  end

  # Those that are refused are in `Reckon.Grammar.PartsOfDay`.
  test "a month of every year is refused in each way of saying it" do
    for {source, locale} <- [
          {"every June for 3 years", :en},
          {"every Q1", :en},
          {"every year in June", :en},
          {"yearly in June", :en},
          {"jährlich im Juni", :de},
          {"毎年6月", :ja},
          {"毎年6月に", :ja}
        ] do
      assert {:error, _reason} = answer(source, locale), source
    end
  end

  test "a month with a day or with every day is a repeat" do
    for {source, locale} <- [
          {"every June on the 7th", :en},
          {"the last day of every June", :en},
          {"3 days before every June", :en},
          {"every day in June", :en},
          {"daily in June", :en},
          {"every Monday in June", :en},
          {"毎年6月7日", :ja},
          {"毎年6月の月曜日", :ja}
        ] do
      assert {:ok, _dates} = answer(source, locale), source
    end
  end

  test "beside money it is a remark" do
    assert {:ok, "€200.00"} = answer("every June €200", :en)
  end

  test "a time at the weekend is one on each of its days" do
    for {source, locale} <- [
          {"the weekend at 9am", :en},
          {"am Wochenende um 9 Uhr", :de},
          {"祝日の9時", :ja}
        ] do
      assert {^source, {:error, _reason}} = {source, answer(source, locale)}
    end
  end
end
