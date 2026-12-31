defmodule Reckon.Tokenizer.WeekHoursTest do
  use ExUnit.Case, async: true

  import Reckon.Answers, only: [assert_answers: 1]

  @week [weekdays: [nil: 1, nil: 2, nil: 3, nil: 4, nil: 5]]
  @hours [during: {{:time, 9, 0, 0}, {:time, 17, 0, 0}}]

  test "days with their hours come round every week" do
    for {locale, line} <- [
          en: "Mon-Fri 9-5",
          en: "Mondays to Fridays 9 to 5",
          en: "gym Monday through Friday 9am to 5pm",
          en: "every day from Monday to Friday 9 to 5",
          de: "Mo-Fr 9-17 Uhr geöffnet",
          fr: "ouvert du lundi au vendredi de 9h à 17h",
          ja: "月〜金 9:00〜17:00"
        ] do
      assert {line, Reckon.parse(line, locale: locale)} ==
               {line, {:ok, {:repeat, {1, "week"}, @week, @hours}}}
    end
  end

  test "days with no hours, or with one at each end, are one span" do
    assert Reckon.parse("Monday to Friday", locale: :en) ==
             {:ok, {:span, {:weekday, :coming, 1}, {:weekday, :coming, 5}}}

    assert {:ok, {:span, {:at, _monday, _nine}, {:at, _friday, _five}}} =
             Reckon.parse("Monday 9am to Friday 5pm", locale: :en)
  end

  # `9-17` was nine o'clock where the clocks are 17 hours behind.
  test "a dash after a weekday is between two hours" do
    assert Reckon.parse("ogni lunedì 9-17", locale: :it) ==
             {:ok, {:repeat, {1, "week"}, [weekdays: [nil: 1]], @hours}}

    assert {:ok, {:span, {:named_day, 1, _nine}, _seventeen}} =
             Reckon.parse("Monday 9-17 June",
               locale: :en,
               reference_datetime: ~U[2025-06-02 12:00:00Z]
             )
  end

  test "what is asked of them is not left out" do
    for line <- ["hours from Monday to Friday 9 to 5", "Monday to Friday 5 to 9 people"] do
      assert {^line, {:error, _reason}} = {line, Reckon.parse(line, locale: :en)}
    end
  end

  test "the hour may come before the days" do
    for {line, locale} <- [
          {"9am Monday to Friday", :en},
          {"yoga at 9am Monday to Friday", :en},
          {"9h du lundi au vendredi", :fr},
          {"a las 9 de lunes a viernes", :es}
        ] do
      assert {^line, {:ok, {:repeat, {1, "week"}, _days, [at: {:time, 9, 0, 0}]}}} =
               {line, Reckon.parse(line, locale: locale)}
    end
  end

  test "a list of days has its hours every week" do
    assert_answers([
      {:en, "Tue and Thu 9-5",
       "5 dates · Dec 29, 2026, 9:00 AM – 5:00 PM; Dec 31, 2026, 9:00 AM – 5:00 PM; Jan 5, 2027, 9:00 AM – 5:00 PM; Jan 7, 2027, 9:00 AM – 5:00 PM …"},
      {:en, "Mon, Wed, Fri 9-5",
       "5 dates · Dec 28, 2026, 9:00 AM – 5:00 PM; Dec 30, 2026, 9:00 AM – 5:00 PM; Jan 1, 2027, 9:00 AM – 5:00 PM; Jan 4, 2027, 9:00 AM – 5:00 PM …"},
      {:de, "Mo, Mi, Fr 9-17 Uhr",
       "5 Termine · 28.12.2026, 09:00 – 17:00; 30.12.2026, 09:00 – 17:00; 01.01.2027, 09:00 – 17:00; 04.01.2027, 09:00 – 17:00 …"},
      {:en, "office hours 9 to 5", "8 hours"}
    ])
  end

  test "the 13 of a Friday is no hour, and that of a Tuesday is" do
    assert_answers([
      {:fr, "lundi et vendredi 13 à 9h", "28 déc. 2026, 09:00 et 13 août 2027, 09:00"},
      {:fr, "lundi et mardi 9 à 17h",
       "5 dates · 28 déc. 2026, 09:00 – 17:00; 29 déc. 2026, 09:00 – 17:00; 4 janv. 2027, 09:00 – 17:00; 5 janv. 2027, 09:00 – 17:00 …"}
    ])
  end
end
