defmodule Reckon.Temporal.Recurrence.DistanceTest do
  use ExUnit.Case, async: true

  alias Reckon.Tags
  alias Reckon.Temporal.Recurrence.Distance
  alias Reckon.Tokenizer

  test "what a line opens with is a distance" do
    for {locale, source, expected} <- [
          {:en, "3 days", {:day, 3}},
          {:en, "a week", {:day, 7}},
          {:en, "third day", {:day, 3}},
          {:en, "2 months", {:month, 2}},
          {:en, "2 workdays", {:workday, 2}},
          {:fr, "2 jours ouvrés", {:workday, 2}},
          {:ja, "2営業日", {:workday, 2}},
          {:en, "three hours", {:minute, 180}},
          {:en, "1.5 hours", {:minute, 90}},
          {:en, "half an hour", {:minute, 30}},
          {:en, "an hour and a half", {:minute, 90}},
          {:en, "two and a half hours", {:minute, 150}},
          {:en, "1 hour 30 minutes", {:minute, 90}},
          {:de, "eine halbe Stunde", {:minute, 30}},
          {:fr, "une demi-heure", {:minute, 30}},
          {:fr, "une heure et demie", {:minute, 90}},
          {:es, "media hora", {:minute, 30}},
          {:es, "una hora y media", {:minute, 90}},
          {:de, "anderthalb Stunden", {:minute, 90}},
          {:en, "half a day", {:minute, 720}},
          {:en, "2.5 days", {:minute, 3600}},
          {:fr, "une demi-journée", {:minute, 720}},
          {:ja, "半日", {:minute, 720}}
        ] do
      assert {source, read(source, locale)} == {source, {:ok, expected, []}}
    end
  end

  test "a count that no day has is refused, and anything else is no distance" do
    assert read("30 seconds", :en) == {:error, :not_a_day}
    assert read("1000 workdays", :en) == {:error, :not_a_day}
    assert read("June 5", :en) == :error
    assert Distance.read([], Tags.tag(:en)) == :error
  end

  defp read(source, locale) do
    tag = Tags.tag(locale)
    {:ok, tokens} = Tokenizer.tokenize(source, locale: tag)

    Distance.read(tokens, tag)
  end
end
