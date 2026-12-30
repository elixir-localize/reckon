defmodule Reckon.Tokenizer.WeekHoursTest do
  use ExUnit.Case, async: true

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
             Reckon.parse("Monday 9-17 June", locale: :en)
  end

  test "what is asked of them is not left out" do
    for line <- ["hours from Monday to Friday 9 to 5", "Monday to Friday 5 to 9 people"] do
      assert {^line, {:error, _reason}} = {line, Reckon.parse(line, locale: :en)}
    end
  end
end
