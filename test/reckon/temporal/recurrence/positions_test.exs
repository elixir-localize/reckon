defmodule Reckon.Temporal.Recurrence.PositionsTest do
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

  test "every position in a list is read, in every locale's own words" do
    for {source, locale} <- [
          {"first and third Monday of the month", :en},
          {"1st and 3rd Monday of the month", :en},
          {"every first and third Monday", :en},
          {"erster und dritter Montag im Monat", :de},
          {"jeden ersten und dritten Montag", :de},
          {"premier et troisième lundi du mois", :fr},
          {"primer y tercer lunes del mes", :es},
          {"毎月第1・第3月曜日", :ja},
          {"毎月第1第3月曜日", :ja},
          {"第1と第3月曜日", :ja}
        ] do
      assert rule(source, locale) == "FREQ=MONTHLY;BYDAY=1MO,3MO;COUNT=5", source
    end

    assert rule("1st, 2nd and 3rd Monday of the month", :en) ==
             "FREQ=MONTHLY;BYDAY=1MO,2MO,3MO;COUNT=5"

    assert rule("first and last Friday of June", :en) ==
             "FREQ=YEARLY;BYMONTH=6;BYDAY=1FR,-1FR;COUNT=5"

    assert rule("first and third workday of the month", :en) ==
             "FREQ=MONTHLY;BYDAY=MO,TU,WE,TH,FR;BYSETPOS=1,3;COUNT=5"

    assert rule("every Friday the 13th and 14th", :en) ==
             "FREQ=MONTHLY;BYMONTHDAY=13,14;BYDAY=FR;COUNT=5"
  end

  test "every month in a list is read, and those a span runs through" do
    for {source, locale} <- [
          {"every Monday in June and July", :en},
          {"every Monday in June or July", :en},
          {"jeden Montag im Juni und Juli", :de},
          {"chaque lundi en juin et juillet", :fr},
          {"cada lunes en junio y julio", :es},
          {"6月と7月の毎週月曜日", :ja}
        ] do
      assert rule(source, locale) == "FREQ=YEARLY;BYMONTH=6,7;BYDAY=MO;COUNT=5", source
    end

    for {source, locale} <- [
          {"every Monday in June, July and August 2027", :en},
          {"every Monday in June to August 2027", :en},
          {"jeden Montag im Juni bis August 2027", :de}
        ] do
      assert rule(source, locale) ==
               "FREQ=YEARLY;BYMONTH=6,7,8;BYDAY=MO;UNTIL=2027-12-31",
             source
    end

    assert rule("every day in June and July", :en) == "FREQ=DAILY;BYMONTH=6,7;COUNT=5"
  end

  test "what takes two rules to say is refused" do
    for source <- [
          "first Monday and third Friday of the month",
          "every Monday in June and every Friday in July",
          "first and last Monday of every quarter",
          "first Monday of the second quarter"
        ] do
      assert rule(source, :en) == :error, source
    end
  end
end
