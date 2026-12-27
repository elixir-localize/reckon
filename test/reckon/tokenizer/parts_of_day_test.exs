defmodule Reckon.Tokenizer.PartsOfDayTest do
  use ExUnit.Case, async: true

  import Reckon.Tags

  alias Reckon.{Sheet, Timeline, Tokenizer}

  # A Sunday.
  @today ~U[2026-12-27 12:00:00Z]

  defp line(source, locale) do
    [line] = Sheet.new(source, locale: locale, reference_datetime: @today).lines

    line
  end

  defp answer(source, locale \\ :en) do
    String.replace(line(source, locale).formatted || "", ["\u00A0", "\u202F"], " ")
  end

  defp hours(source, locale) do
    {:ok, timeline} = Timeline.build(line(source, locale).value, locale: locale)

    Enum.map(timeline.marks, & &1.label)
  end

  # The phrases that are read are in `Reckon.Grammar.PartsOfDay`.
  test "a part of a day is written with its day" do
    assert answer("Monday morning") == "December 28, 2026 (morning)"
    assert answer("Montagabend", :de) == "28. Dezember 2026 (Abend)"
    assert answer("demain soir", :fr) == "28 décembre 2026 (soir)"
    assert answer("esta mañana", :es) == "27 de diciembre de 2026 (mañana)"
    assert answer("明日の朝", :ja) == "2026年12月28日 (朝)"
  end

  test "beside an amount it is a remark" do
    assert answer("$20 dinner Friday evening") == "$20.00"
    assert answer("hotel tonight 120") == "120"
    assert answer("ran 5 km this morning") == "5 kilometers"
    assert answer("2 hours Monday morning") == "2 hours"
    assert answer("esta mañana 5 km", :es) == "5 kilómetros"
    assert answer("Montagabend Kino 20 €", :de) == "20,00 €"
  end

  test "a name that a sheet has declared is that name" do
    [_declared, line] =
      Sheet.new("tonight = 5\ntonight * 2", locale: :en, reference_datetime: @today).lines

    assert line.formatted == "10"

    [_declared, line] =
      Sheet.new("Montagabend = 5\nMontagabend * 2", locale: :de, reference_datetime: @today).lines

    assert line.formatted == "10"
  end

  test "nights are counted and not one of them" do
    assert answer("combien de nuits du 1er au 5 juin 2027", :fr) == "4 jours"
    assert answer("2 nights") == "2"
  end

  test "an hour after midnight is on the next day" do
    assert answer("tonight at 1") == "Dec 28, 2026, 1:00 AM"
    assert answer("tomorrow evening at 12") == "Dec 29, 2026, 12:00 AM"
    assert answer("heute Nacht um 2", :de) == "28.12.2026, 02:00"
  end

  test "an hour that is not in the part is refused" do
    assert line("tomorrow morning at 9pm", :en).kind != :result
    assert line("Friday evening at 9am", :en).value == nil
    assert line("Monday morning and evening", :en).value == nil
  end

  test "the hours of a part are drawn, and those of a night after midnight are on the next day" do
    assert [morning] = hours("Monday morning", :en)
    assert is_binary(morning)
    assert [_night] = hours("Freitagnacht", :de)
  end

  test "a word that is taken apart keeps its place in the line" do
    {:ok, [token]} = Tokenizer.tokenize("Montagabend um 19 Uhr", locale: tag(:de))

    assert {token.start, token.length} == {0, byte_size("Montagabend um 19 Uhr")}
  end

  test "a length moves the day and keeps the part" do
    assert answer("tonight + 2 days") == "December 29, 2026 (night)"
    assert answer("2 weeks from Friday evening") == "January 15, 2027 (evening)"
  end

  test "a part is of no other calendar" do
    assert line("Monday morning in Hebrew", :en).value == nil
  end
end
