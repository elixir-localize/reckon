defmodule Reckon.Tokenizer.BareHoursTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  @nine_to_five [during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}]

  test "two numbers after a day that is repeated are hours" do
    for line <- ["every Monday 9 to 17", "Mondays from 9 to 5", "every Monday between 9 and 5"] do
      assert {line, parse(line)} ==
               {line, {:ok, {:repeat, {1, "week"}, [weekdays: [nil: 1]], @nine_to_five}}}
    end

    assert parse("daily 9 to 5") == {:ok, {:repeat, {1, "day"}, [], @nine_to_five}}
  end

  test "and so are those after one day" do
    assert parse("Friday 9 to 5") ==
             {:ok, {:span, {:at, {:weekday, :coming, 5}, {:time, 9, 0, 0}}, {:time, 17, 0, 0}}}
  end

  test "a night ends in the morning" do
    assert {:ok, {:repeat, _, _, [during: {{:time, 22, 0, 0}, {:time, 6, 0, 0}}]}} =
             parse("every Monday 22 to 6")
  end

  test "9 to 5 is the hours of a day with no day said" do
    hours = {:ok, {:span, {:time, 9, 0, 0}, {:time, 17, 0, 0}}}

    for line <- ["9 to 5", "from 9 to 5", "open 9 to 5", "hours between 9 and 5", "from 9 to 17"] do
      assert {line, parse(line)} == {line, hours}
    end

    for {locale, line} <- [es: "de las 9 a las 5", it: "dalle 9 alle 5", de: "9 bis 5"] do
      assert {line, Reckon.parse(line, locale: locale)} == {line, hours}
    end

    assert Reckon.parse("dalle 9:00 alle 5:00", locale: :it) ==
             {:ok, {:span, {:time, 9, 0, 0}, {:time, 5, 0, 0}}}
  end

  test "a day may come after its hours" do
    for line <- ["9 to 17 on Monday", "9 to 5 on Monday", "Monday 9 to 5"] do
      assert {line, parse(line)} ==
               {line,
                {:ok, {:span, {:at, {:weekday, :coming, 1}, {:time, 9, 0, 0}}, {:time, 17, 0, 0}}}}
    end

    assert {:ok, {:repeat, {1, "week"}, _weekdays, @nine_to_five}} = parse("9 to 5 on weekdays")
  end

  test "days of a month, and other numbers, are no hours" do
    # The 9th of June was a Monday in 2025.
    assert {:ok, {:span, {:named_day, 1, _}, {:date, :nearest, 6, 17}}} =
             Reckon.parse("Monday 9 to 17 June",
               locale: :en,
               reference_datetime: ~U[2025-06-02 12:00:00Z]
             )

    for {locale, line} <- [en: "every month from 5 to 10", es: "cada mes de 5 a 10"] do
      assert {:ok, {:repeat, {1, "month"}, [days: [5, 6, 7, 8, 9, 10]], []}} =
               Reckon.parse(line, locale: locale)
    end

    for line <- ["5 to 10", "10 to 5", "9 to 17", "Monday 9 to 17 people", "won 9 to 5"] do
      assert {^line, {:error, _reason}} = {line, parse(line)}
    end
  end

  defp parse(line) do
    Reckon.parse(line, locale: :en)
  end

  test "the later of two hours is after noon where neither says which half it is in" do
    for {locale, line, hours} <- [
          {:en, "9:30 to 5:30", {{9, 30}, {17, 30}}},
          {:en, "nine to five thirty", {{9, 0}, {17, 30}}},
          {:en, "9am to 5", {{9, 0}, {17, 0}}},
          {:en, "09:00 to 05:00", {{9, 0}, {5, 0}}},
          {:en, "22:00 to 5", {{22, 0}, {5, 0}}},
          {:en, "11 to 5 in the morning", {{11, 0}, {5, 0}}},
          {:de, "9:30 bis 5", {{9, 30}, {17, 0}}},
          {:de, "9:30 bis 5:30", {{9, 30}, {5, 30}}}
        ] do
      {{from, half}, {to, minute}} = hours

      assert {line, Reckon.parse(line, locale: locale)} ==
               {line, {:ok, {:span, {:time, from, half, 0}, {:time, to, minute, 0}}}}
    end
  end

  test "the hours of every kind of day may have a dash between them" do
    for {source, locale} <- [
          {"every weekday 9-5", :en},
          {"every working day 9-5", :en},
          {"every weekend 9-5", :en},
          {"every day 9-5", :en},
          {"every first Monday of the month 9-5", :en},
          {"weekdays 9-5", :en},
          {"Mondays 9-5", :en},
          {"daily 9-5", :en},
          {"daily 9am-5pm", :en},
          {"jedes Wochenende 9-17", :de},
          {"chaque week-end 9-17", :fr},
          {"cada fin de semana 9-17", :es},
          {"ogni weekend 9-17", :it}
        ] do
      assert {^source, {:ok, {:repeat, _step, _days, bounds}}} =
               {source, Reckon.parse(source, locale: locale)}

      assert {source, bounds} ==
               {source, [during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}]}
    end
  end

  # The 9 of `Monday 9` was the ninth of a month, and other days lost their hours.
  test "what bounds a repeat may follow its hours" do
    for day <- ["Monday", "day", "weekday", "weekend"],
        hours <- ["9 to 5", "9-5", "from 9 to 5"],
        {bound, name} <- [
          {"until June", :until},
          {"starting June 1", :from},
          {"for 3 weeks", :for},
          {"3 times", :times},
          {"except in August", :except}
        ],
        source = "every #{day} #{hours} #{bound}",
        {day, bound} not in [{"day", "3 times"}] do
      assert {^source, {:ok, {:repeat, {1, _unit}, _days, bounds}}} =
               {source,
                Reckon.parse(source, locale: :en, reference_datetime: ~U[2027-01-15 12:00:00Z])}

      assert {source, bounds[:during], bounds[:at]} ==
               {source, {{:time, 9, 0, 0}, {:time, 17, 0, 0}}, nil}

      assert {source, Keyword.has_key?(bounds, name)} == {source, true}
    end
  end

  test "what bounds a repeat follows its hours in every language" do
    assert_answers([
      {:de, "jeden Montag von 9 bis 17 für 1 Woche", "28.12.2026, 09:00 – 17:00"},
      {:fr, "chaque lundi de 9 à 17 pendant 1 semaine", "28 déc. 2026, 09:00 – 17:00"},
      {:es, "cada lunes de 9 a 17 1 vez", "28 dic 2026, 9:00 – 17:00"},
      {:it, "ogni lunedì 9-17 per 1 settimana", "28 dic 2026, 09:00 – 17:00"}
    ])
  end
end
