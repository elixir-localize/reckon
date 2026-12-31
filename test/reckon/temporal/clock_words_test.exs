defmodule Reckon.Temporal.ClockWordsTest do
  use ExUnit.Case, async: true

  import Reckon.Answers, only: [assert_answers: 1]

  # A Sunday.
  @now ~U[2026-12-27 12:00:00Z]

  defp answer(source, locale) do
    Reckon.calculate(source,
      locale: locale,
      reference_datetime: @now,
      reference_date: DateTime.to_date(@now)
    )
  end

  test "minutes after an h are of the clock where something says so" do
    for {locale, source, expected} <- [
          {:fr, "18h00", "18:00"},
          {:fr, "à 9h30", "09:30"},
          {:fr, "09h30", "09:30"},
          {:es, "a las 9h30", "9:30"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end

  test "and at either end of a range" do
    for {locale, source, expected} <- [
          {:fr, "9h30-17h", "7 heures et 30 minutes"},
          {:fr, "9h30 - 17h", "7 heures et 30 minutes"},
          {:fr, "9h-9h30", "30 minutes"},
          {:fr, "de 9h30 à 17h", "7 heures et 30 minutes"},
          {:fr, "demain de 9h à 17h", "8 heures"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end
  end

  test "a length of time is no time of day" do
    for {locale, source, expected} <- [
          {:fr, "2h30", "2,5\u00A0heures"},
          {:fr, "2h30 + 1h", "3,5\u00A0heures"},
          {:fr, "2h30 - 1h", "1,5\u00A0heure"},
          {:fr, "8h30 - 7h", "1,5\u00A0heure"},
          {:fr, "9h - 8h30", "0,5\u00A0heure"},
          {:fr, "0h45", "0,75\u00A0heure"},
          {:fr, "1 h 30 + 2 h", "3,5\u00A0heures"},
          {:fr, "2h30 * 20 €/h", "50,00\u00A0€"},
          {:fr, "travail 2h30 à 20 €/h", "50,00\u00A0€"},
          {:es, "2h30 + 1h", "3,5 horas"},
          {:en, "2h30", "2.5 hours"},
          {:fr, "5h", "5\u00A0heures"}
        ] do
      assert answer(source, locale) == {:ok, expected}, source
    end

    for source <- ["2h75", "2h5", "1 h 30 €"] do
      assert {:error, _reason} = answer(source, :fr), source
    end
  end

  describe "Spanish hours without minutes" do
    test "are the hours with them" do
      for {line, same} <- [
            {"a las 18", "a las 18:00"},
            {"A las 18", "a las 18:00"},
            {"a la 1", "a la 1:00"},
            {"a las 9.30", "a las 9:30"},
            {"cena a las 21 en Sevilla", "cena a las 21:00 en Sevilla"},
            {"de las 9 a las 18", "de las 9:00 a las 18:00"},
            {"desde las 9 hasta las 18", "desde las 9:00 hasta las 18:00"},
            {"hasta las 18", "hasta las 18:00"},
            {"a las 9 + 2 horas", "a las 9:00 + 2 horas"},
            {"a las 9 mañana", "mañana a las 9:00"},
            {"a las 9:00 mañana", "mañana a las 9:00"},
            {"a las 18 cena", "a las 18:00"},
            {"a las 12 en punto", "a las 12:00"},
            {"a las 9 por la noche", "a las 21:00"},
            {"a las 9 de Tokio", "a las 9:00 en Tokio"},
            {"a las 9 hora de Tokio", "a las 9:00 en Tokio"},
            {"de las 9 a las 18 mañana", "mañana de 9:00 a 18:00"},
            {"de las 9 a las 18 el lunes", "de 9:00 a 18:00 el lunes"}
          ] do
        assert {:ok, tree} = Reckon.parse(same, locale: "es-ES")
        assert {line, Reckon.parse(line, locale: "es-ES")} == {line, {:ok, tree}}
      end
    end

    test "are not a power, a count or a number with a decimal" do
      for {line, same} <- [
            {"2 elevado a la 3", "2 ^ 3"},
            {"2 elevado a la 1", "2 ^ 1"},
            {"a las 18 personas", "18"},
            {"a las 9,5", "9,5"},
            {"a las 9 de la mañana", "9:00"},
            {"a las 5 de Mayo", "5 de mayo"},
            {"a las 9 por 3", "9 * 3"}
          ] do
        assert {:ok, tree} = Reckon.parse(same, locale: "es-ES")
        assert {line, Reckon.parse(line, locale: "es-ES")} == {line, {:ok, tree}}
      end
    end
  end

  test "an hour before what is done then is an hour" do
    for {locale, line, same} <- [
          {"it", "alle 18 cena", "alle 18:00"},
          {"it", "ore 18 cena", "alle 18:00"},
          {"it", "alle 18.30 riunione", "alle 18:30"},
          {"it", "alle 18 in punto", "alle 18:00"},
          {"it", "dalle 9 alle 18 domani", "domani dalle 9 alle 18"},
          {"it", "alle 18 persone", "18"},
          {"it", "alle 9 diviso 3", "9 / 3"},
          {"de", "um 18", "um 18 Uhr"},
          {"de", "um 18 Abendessen", "um 18 Uhr"},
          {"de", "um 5 erhöhen", "5"},
          {"fr", "18h dîner", "18:00"},
          {"fr", "18h pile", "18:00"},
          {"fr", "18h de travail", "18 heures"},
          {"fr", "18h, heure de New York demain", "demain 18h à New York"},
          {"fr", "18h heure d'amiens", "18h à Amiens"},
          {"de", "18h Köln", "18:00 Köln"}
        ] do
      assert {:ok, tree} = Reckon.parse(same, locale: locale)
      assert {line, Reckon.parse(line, locale: locale)} == {line, {:ok, tree}}
    end
  end

  test "a meeting is not the island of Réunion" do
    for {locale, meeting, island} <- [
          {"en", "6pm reunion", "6pm Reunion"},
          {"fr", "18:00 réunion", "18:00 Réunion"},
          {"es", "18:00 reunión", "18:00 Reunión"},
          {"it", "18:00 riunione", "18:00 Riunione"}
        ] do
      assert {meeting, {:ok, {:time, 18, 0, 0}}} ==
               {meeting, Reckon.parse(meeting, locale: locale)}

      assert {island, {:ok, {:in_zone, {:time, 18, 0, 0}, "Indian/Reunion"}}} ==
               {island, Reckon.parse(island, locale: locale)}
    end
  end

  test "a Spanish hour of a holiday is no hour in a place, and keeps its minutes" do
    assert {:ok, {:at, {:holiday, :nearest, "Christmas Day"}, {:time, 9, 0, 0}}} =
             Reckon.parse("a las 9:00 de Navidad", locale: :es)

    assert Reckon.parse("a las 9 de Navidad", locale: :es) ==
             Reckon.parse("a las 9:00 de Navidad", locale: :es)

    assert Reckon.parse("entre las 9 y media y las 10", locale: :es) ==
             {:ok, {:span, {:time, 9, 30, 0}, {:time, 10, 0, 0}}}

    assert Reckon.parse("entre las 9 y las 10 menos cuarto", locale: :es) ==
             {:ok, {:span, {:time, 9, 0, 0}, {:time, 9, 45, 0}}}

    for {line, minutes} <- [{"y media", 30}, {"y cuarto", 15}] do
      assert Reckon.parse("entre las 9:00 y las 9 #{line}", locale: :es) ==
               {:ok, {:span, {:time, 9, 0, 0}, {:time, 9, minutes, 0}}}
    end
  end

  test "an hour in words may have its minutes, or a day after it" do
    assert_answers([
      {:fr, "à 2 heures trente", "02:30"},
      {:it, "all'una e trenta", "01:30"},
      {:fr, "à 3h cet après-midi", "27 déc. 2026, 15:00"},
      {:es, "las siete y media esta tarde", "27 dic 2026, 19:30"},
      {:it, "sette e mezza domani", "28 dic 2026, 07:30"}
    ])
  end
end
