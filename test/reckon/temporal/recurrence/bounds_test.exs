defmodule Reckon.Temporal.Recurrence.BoundsTest do
  use ExUnit.Case, async: true

  alias Reckon.{Refusal, Tokenizer}
  alias Reckon.Temporal.Recurrence

  # A Sunday.
  @today ~D[2026-12-27]

  defp match(source, locale) do
    {:ok, tokens} = Tokenizer.tokenize(source, locale: locale)

    Recurrence.match(tokens, locale: locale, reference_date: @today)
  end

  defp assert_mondays(source, locale, from, bound) do
    assert match(source, locale) ==
             {:ok, {:recurrence, "FREQ=WEEKLY;BYDAY=MO;#{bound}", from}},
           source
  end

  describe "an end" do
    test "stops short of a month or a year, in every locale's own words" do
      for {source, locale} <- [
            {"every Monday until June", :en},
            {"every Monday until June 2027", :en},
            {"every Monday till June", :en},
            {"every Monday before June", :en},
            {"jeden Montag bis Juni", :de},
            {"chaque lundi jusqu'en juin", :fr},
            {"chaque lundi jusqu’en juin", :fr},
            {"cada lunes hasta junio", :es}
          ] do
        assert_mondays(source, locale, @today, "UNTIL=2027-05-31")
      end

      assert_mondays("every Monday until 2028", :en, @today, "UNTIL=2027-12-31")
      assert_mondays("every Monday until next month", :en, @today, "UNTIL=2026-12-31")
    end

    test "has all of a month in it where the words say so" do
      for {source, locale} <- [
            {"every Monday through June", :en},
            {"every Monday until the end of June", :en},
            {"jeden Montag bis Ende Juni", :de},
            {"chaque lundi jusqu'à la fin de juin", :fr},
            {"cada lunes hasta finales de junio", :es},
            {"毎週月曜日 6月まで", :ja},
            {"6月まで毎週月曜日", :ja}
          ] do
        assert_mondays(source, locale, @today, "UNTIL=2027-06-30")
      end
    end

    test "has a day in it, except after `before`" do
      for {source, locale} <- [
            {"every Monday until June 15", :en},
            {"every Monday until June 15, 2027", :en},
            {"jeden Montag bis zum 15. Juni 2027", :de},
            {"chaque lundi jusqu'au 15 juin 2027", :fr},
            {"cada lunes hasta el 15 de junio de 2027", :es},
            {"毎週月曜日2027年6月15日まで", :ja}
          ] do
        assert_mondays(source, locale, @today, "UNTIL=2027-06-15")
      end

      assert_mondays("every Monday before June 15, 2027", :en, @today, "UNTIL=2027-06-14")
    end

    test "may be a weekday, but not one of a span of them" do
      assert match("every day until Friday", :en) ==
               {:ok, {:recurrence, "FREQ=DAILY;UNTIL=2027-01-01", @today}}

      for source <- ["every Monday until Friday", "every day from Monday to Friday"] do
        assert match(source, :en) ==
                 {:ok, {:recurrence, "FREQ=WEEKLY;BYDAY=MO,TU,WE,TH,FR;COUNT=5", @today}},
               source
      end
    end

    test "that is over, or comes before the beginning, is refused" do
      assert match("every Monday until yesterday", :en) == {:error, {:interval, :past}}
      assert match("every Monday until June 1, 2020", :en) == {:error, {:interval, :past}}

      assert match("every Monday from July 1, 2027 until June 1, 2027", :en) ==
               {:error, {:interval, :order}}
    end

    test "with no date before it, or too many, is refused" do
      assert Reckon.calculate("every Monday until today",
               locale: :en,
               reference_date: @today,
               reference_datetime: ~U[2026-12-27 12:00:00Z]
             ) == {:error, :no_dates}

      assert Reckon.calculate("every day until 2100", locale: :en) == {:error, :too_many_days}
    end

    test "that names no date is a remark" do
      assert_mondays("every Monday until further notice", :en, @today, "COUNT=5")
    end
  end

  describe "a beginning" do
    test "starts the dates, and they run on" do
      for {source, locale} <- [
            {"every Monday from June", :en},
            {"every Monday starting June 1, 2027", :en},
            {"jeden Montag ab Juni 2027", :de},
            {"chaque lundi à partir de juin 2027", :fr},
            {"cada lunes desde junio de 2027", :es},
            {"2027年6月1日から毎週月曜日", :ja}
          ] do
        assert_mondays(source, locale, ~D[2027-06-01], "COUNT=5")
      end

      assert_mondays("every Monday after June 1, 2027", :en, ~D[2027-06-02], "COUNT=5")
    end

    test "with an end after it has all of that month" do
      for {source, locale} <- [
            {"every Monday from March to June", :en},
            {"jeden Montag von März bis Juni", :de},
            {"chaque lundi de mars à juin", :fr},
            {"cada lunes de marzo a junio", :es},
            {"3月から6月まで毎週月曜日", :ja}
          ] do
        assert_mondays(source, locale, ~D[2027-03-01], "UNTIL=2027-06-30")
      end

      for source <- [
            "every Monday from June 1 - July 1",
            "every Monday from June until July 1, 2027"
          ] do
        assert_mondays(source, :en, ~D[2027-06-01], "UNTIL=2027-07-01")
      end
    end

    test "is not the `de` of a month the days are in" do
      assert {:ok, {:recurrence, "FREQ=YEARLY;BYMONTH=6;BYDAY=MO" <> _bound, _from}} =
               match("chaque lundi de juin 2027", :fr)

      assert {:ok, {:recurrence, "FREQ=YEARLY;BYMONTH=6;BYDAY=MO" <> _bound, _from}} =
               match("cada lunes de junio de 2027", :es)
    end
  end

  test "the refusals are said in each language" do
    for reason <- [:no_dates, {:interval, :past}] do
      messages =
        for locale <- [:en, :de, :fr, :es, :ja], do: Refusal.message(reason, locale: locale)

      assert length(Enum.uniq(messages)) == 5
    end
  end
end
