defmodule Reckon.NamedValuesTest do
  use ExUnit.Case, async: true

  import Reckon.Answers

  @noon ~U[2026-12-28 12:00:00Z]

  defp said(text, options \\ []) do
    line =
      text
      |> Reckon.Sheet.new([locale: :en, reference_datetime: @noon] ++ options)
      |> Map.fetch!(:lines)
      |> List.last()

    line.formatted || line.error
  end

  defp tree(text) do
    text
    |> Reckon.Sheet.new(locale: :en, reference_datetime: @noon)
    |> Map.fetch!(:lines)
    |> List.last()
    |> Map.fetch!(:tree)
  end

  test "a name for an amount is read by the phrases that take an amount" do
    assert_answers([
      {:en, "rent = €1,200\nrent split 3 ways", "€400.00"},
      {:en, "rent = €1,200\n10% off rent", "€1,080.00"},
      {:de, "Miete = 1.200 €\nMiete durch 3 Personen", "400,00 €"},
      {:fr, "loyer = 1200 €\npartager loyer entre 3 personnes", "400,00 €"},
      {:es, "renta = 1200 €\ndividir renta entre 3 personas", "400,00 €"}
    ])
  end

  test "a name for a date is read by the phrases that take a date" do
    assert_answers([
      {:en, "launch = June 5, 2027\ndays until launch", "160 days"},
      {:en, "launch = June 5, 2027\n2 weeks before launch", "May 22, 2027"}
    ])
  end

  test "a name for a time in a place is the time there" do
    for {name, line} <- [
          {"start = 6pm", "6pm in Berlin"},
          {"start = tomorrow at 6pm", "tomorrow at 6pm in Berlin"},
          {"start = 5pm + 1 hour", "6pm in Berlin"}
        ],
        zone <- [nil, "Australia/Sydney"] do
      assert said("#{name}\nstart in Berlin", zone: zone) == said(line, zone: zone), name
    end

    assert tree("start = 6pm\nstart in Berlin") ==
             {:in_zone, {:variable, "start"}, "Europe/Berlin"}
  end

  test "a name for a moment counted from now is taken from the reader's clock" do
    for zone <- [nil, "Australia/Sydney"] do
      assert said("start = now\nstart in Berlin", zone: zone) =~ "Dec 28, 2026, 1:00"
      assert said("start = now + 2 hours\nstart in Berlin", zone: zone) =~ "3:00"
      assert said("start = now\nstart Berlin", zone: zone) =~ "1:00"
      assert said("start = now\nstart to 6pm Berlin", zone: zone) == "5 hours"
      assert said("now to 6pm Berlin", zone: zone) == "5 hours"
    end

    assert tree("start = now\nstart in Berlin") ==
             {:convert, {:variable, "start"}, {:zone, "Europe/Berlin"}}
  end

  test "a line by its number is read as a name is" do
    assert said("6pm\n@1 in Berlin") == "6:00\u202FPM"
    assert said("now\n@1 in Berlin") =~ "1:00"
    assert said("6pm Sydney\n@1 in Berlin") == "8:00\u202FAM"
  end

  test "a name for hours in a place has them there" do
    assert said("hours = 9am to 5pm\nhours in Berlin") == "8 hours"

    assert said("hours = 9am to 5pm\nhours in Berlin in New York") ==
             said("9am to 5pm in Berlin in New York")
  end

  test "a name for a time that is converted has to have a place" do
    assert said("start = 6pm\nstart to Berlin") == :zone_without_source
    assert said("start = tomorrow at 6pm\nstart to Berlin") == :zone_without_source
    assert said("start = tomorrow\nstart in Berlin") == :zone_without_source
  end

  test "a time by name is read with the words around it" do
    for {line, written} <- [
          {"every Monday at start", "every Monday at 6pm"},
          {"tomorrow at start", "tomorrow at 6pm"},
          {"how long until start in Berlin", "how long until 6pm in Berlin"},
          {"start * 2", "6pm * 2"}
        ] do
      assert said("start = 6pm\n#{line}") == said(written), line
    end

    assert said("bedtime = 24:00\nFriday at bedtime") == said("Friday at 24:00")
  end

  test "an hour that French has as a length is a time after its preposition" do
    assert said("budget = 18h\nchaque lundi à budget", locale: :fr) ==
             said("chaque lundi à 18h", locale: :fr)
  end

  test "a length by name is read with the words around it" do
    for {line, written} <- [
          {"every Monday at 9am for shift", "every Monday at 9am for 8 hours"},
          {"in shift", "in 8 hours"},
          {"every shift", "every 8 hours"},
          {"shift * 3", "24 hours"}
        ] do
      assert said("shift = 8 hours\n#{line}") == said(written), line
    end

    assert {:unexpected, _word} = said("shift = 8 hours\nevery Monday at shift")
  end

  test "a length that is written shorter than it is keeps its value" do
    assert said("part = 1 hour / 3\npart * 3") == said("1 hour")
  end

  test "a line read by the value of a name depends on it" do
    for text <- ["start = 6pm\nevery Monday at start", "shift = 8 hours\nin shift"] do
      sheet = Reckon.Sheet.new(text, locale: :en, reference_datetime: @noon)

      assert List.last(sheet.lines).depends_on == MapSet.new([0]), text
    end
  end

  test "the difference of two names for times is the later less the earlier" do
    assert said("start = 6pm\nfinish = 8pm\nfinish - start") == "2 hours"
    clock = "start = 9am\nfinish = 5:30pm\nlunch = 30 minutes\n"

    assert said(clock <> "finish - start - lunch") == "8 hours"
    assert said(clock <> "(finish - start) - lunch in minutes") == "480 minutes"
    assert said(clock <> "finish - 9am") == "8 hours, 30 minutes"
    assert said(clock <> "5:30pm - start - lunch") == "8 hours"
    assert said("a = June 5, 2027\nb = June 12, 2027\nb - a") == "7 days"
    assert said("a = June 5, 2027\nb = June 12, 2027\nrest = 2 days\nb - a - rest") == "5 days"
    assert said("start = 9am\nfinish = 5pm\nfinish - start + 1 hour") == "9 hours"
    assert said("start = 6pm\n9pm - start") == "3 hours"
    assert said("start = 10pm\nfinish = 6am\nstart to finish") == "8 hours"
  end

  test "a time less now is the time between them today" do
    assert said("6pm - now") == "6 hours"
    assert said("9am - now") == "3 hours"
    assert said("now - 9am") == "3 hours"
    assert said("6pm Berlin - now") == "5 hours"
    assert said("6pm to now") == "18 hours"
  end
end
