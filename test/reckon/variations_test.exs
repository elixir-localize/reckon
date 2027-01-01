defmodule Reckon.VariationsTest do
  @moduledoc false

  # A line of `test/answers` written in another way says the same: with small letters, with a
  # capital, with the short names of days and months, with two spaces for one, with a mark at
  # its end, or with words before or after it that say what it is about. Such a line has the tree
  # of the line it was made of, or is refused. A different tree is a wrong answer.

  use ExUnit.Case, async: true

  alias Reckon.Answers

  @now ~U[2026-12-30 12:00:00Z]
  @today ~D[2026-12-30]

  # Each says why it may differ.
  @different [
    # In words it is a time, ten minutes before two.
    {:in_words, "ten to two on Friday night"},
    # A size of data in small letters is in bytes.
    {:lower, "10 kb in bytes"},
    {:lower, "5 mb in mb"},
    {:lower, "1013 mb in hpa"},
    # A `t` in small letters is not the one of an ISO 8601 date and time.
    {:lower, "2027-06-05t15:00-03"},
    # A name in small letters that no place has is a remark, as in `5pm in class`.
    {:lower, "5pm in gotham"},
    {:lower, "now in gotham"},
    # `la` is an article or no word at all outside English.
    {:lower, "jetzt in la"},
    {:lower, "今のlaの時刻"},
    # The mark is that of the sentence once there is a word.
    {:subject, "Zumba (2 + 3)!"},
    {:subject, "Zumba (5)!"},
    {:known_subject, "meeting (2 + 3)!"},
    {:known_subject, "meeting (5)!"},
    # The hour and its minutes, where digits are two hours.
    {:in_words, "cada día a las catorce y 20 3 veces"},
    {:in_words, "ogni giorno alle quattordici e 20 3 volte"},
    {:in_words, "ogni giorno alle quattordici e venti fino al ventiquattro dicembre"},
    # `trente trois` is a number.
    {:in_words, "chaque jour à vingt et une heures trente trois fois"},
    {:in_words, "tous les jours à neuf heures trente trois fois"},
    # A number in words beside an amount is a remark.
    {:in_words, "1.299 € in zwölf Raten"},
    {:in_words, "$1,299 in twelve installments"},
    # A name of a night, which digits make an hour of.
    {:in_words, "twelve tomorrow night"},
    {:in_words, "monatliches Treffen am fünf im Juni"},
    {:in_words, "call mum three times on Friday"},
    {:in_words, "take pills three times tomorrow"},
    {:in_words, "room five from June five at 9am to 5pm"},
    {:in_words, "three days in la"},
    {:ampersand, "Mon & Wed 5-3%"},
    {:in_words, "eighteen holes in four hours"},
    {:in_words, "every month on the five & ten at 9am"},
    {:in_words, "von neun Uhr an für zwei Stunden"},
    {:in_words, "turn forty on March 3 2030"},
    {:in_words, "17 % five"},
    # No language writes these so.
    {:in_words, "ein von fünf"},
    {:in_words, "un de cinco"},
    {:in_words, "veinticinco de diciembre - un de enero"},
    {:in_words, "venticinque dicembre - un gennaio"},
    {:in_words, "alquiler 850 € el día un"},
    # A name with numbers, whose words are a remark.
    {:in_words, "capítulos tres y cuatro el viernes"},
    # A time in words, where digits are two hours, and five people who are none.
    {:in_words, "five to nine tomorrow"},
    {:ampersand, "half past nine & 5 people"},
    {:ampersand, "le vingt & un juin"},
    {:ampersand, "mezzogiorno & cinque"},
    # A time in words, where digits are two hours.
    {:in_words, "ten to five"},
    {:known_subject, "meeting ten to five"},
    # A difference by itself, and the hours of a meeting.
    {:known_subject, "meeting 10-4"},
    {:known_subject, "Treffen 9-17"},
    # A capital that makes a day of a word, or takes a function for none.
    {:capital, "Mon budget"},
    {:capital, "Sin 30 degrees"},
    # A unit that has its capital, or is a word.
    {:lower, "100 kwh in mj"},
    {:lower, "1 kwh in j"},
    {:lower, "98.6 f"},
    {:lower, "9am met"}
  ]

  # A word that no table has, one that some do, and who else is there.
  @subjects %{
    en: {"Zumba", "meeting", "with Tom"},
    de: {"Zumba", "Treffen", "mit Tom"},
    fr: {"Zumba", "réunion", "avec Tom"},
    es: {"Zumba", "reunión", "con Tom"},
    it: {"Zumba", "riunione", "con Tom"},
    ja: {"ヨガ", "会議", "トム"}
  }

  # A number of one or two digits that is no part of a time, an amount or another number.
  @number ~r/(?<![\d.,:\p{L}\p{Sc}\/+*x'-])(?<![\d.,:] )(?:[1-5]?\d|60)(?=$| |,(?!\d)|[年月日時分回週人])(?! ?[\p{Sc}%:\/°]| \d)/u

  @spelled_as %{
    fr: :spellout_cardinal_masculine,
    es: :spellout_cardinal_masculine,
    it: :spellout_cardinal_masculine
  }

  @part 250

  @kinds_with_words [:subject, :known_subject, :after_it, :after_comma, :in_brackets] ++
                      [:after_dash, :with_somebody]

  @short_names %{
    en: ~w(Monday/Mon Tuesday/Tue Wednesday/Wed Thursday/Thu Friday/Fri Saturday/Sat Sunday/Sun
      January/Jan February/Feb June/Jun July/Jul October/Oct December/Dec),
    de: ~w(Montag/Mo Dienstag/Di Mittwoch/Mi Donnerstag/Do Freitag/Fr Samstag/Sa Sonntag/So
      Januar/Jan. Juni/Jun. Juli/Jul. Dezember/Dez.),
    fr: ~w(lundi/lun. mardi/mar. mercredi/mer. jeudi/jeu. vendredi/ven. samedi/sam.
      dimanche/dim. janvier/janv. juillet/juil. décembre/déc.),
    es: ~w(lunes/lun martes/mar miércoles/mié jueves/jue viernes/vie sábado/sáb domingo/dom
      enero/ene junio/jun julio/jul diciembre/dic),
    it: ~w(lunedì/lun martedì/mar mercoledì/mer giovedì/gio venerdì/ven sabato/sab domenica/dom
      gennaio/gen giugno/giu luglio/lug dicembre/dic),
    ja: []
  }

  # Each test has a part of a language's lines, so that none runs near the time limit on
  # a slow machine.
  for locale <- [:en, :de, :fr, :es, :it, :ja],
      {lines, number} <- Answers.parts(locale, @part) do
    @tag timeout: 900_000
    @tag language: locale
    test "the lines of #{locale} in another writing, part #{number}" do
      locale = unquote(locale)

      differences =
        unquote(Macro.escape(lines))
        |> Task.async_stream(fn {_locale, source, _answer} -> differences(source, locale) end,
          timeout: 600_000
        )
        |> Enum.flat_map(fn {:ok, differences} -> differences end)

      assert differences == [], inspect(differences, limit: :infinity, pretty: true)
    end
  end

  defp differences(source, locale) do
    tree = tree(source, locale)

    for {kind, written} <- variations(source, locale),
        written != source,
        {kind, written} not in @different,
        other = tree(written, locale),
        other != tree,
        different?(kind, tree, other) do
      {kind, written, tree, other}
    end
  end

  # What is refused by itself may be read with a word before it, which takes a part of the
  # line out of the way.
  defp different?(kind, :refused, _other) when kind in @kinds_with_words do
    false
  end

  defp different?(_kind, tree, other) do
    other != :refused and without_places(other) != without_places(tree)
  end

  # `NYC` is a time zone and `nyc` the city, at the same place.
  defp without_places({:point, _coordinates, zone}) do
    zone
  end

  defp without_places(tree) when is_tuple(tree) do
    tree
    |> Tuple.to_list()
    |> Enum.map(&without_places/1)
    |> List.to_tuple()
  end

  defp without_places(tree) do
    tree
  end

  defp variations(source, locale) do
    {subject, known_subject, somebody} = Map.fetch!(@subjects, locale)

    [
      short: short(source, locale),
      lower: String.downcase(source),
      capital: String.upcase(String.first(source)) <> String.slice(source, 1..-1//1),
      spaces: String.replace(source, " ", "  "),
      fixed_spaces: String.replace(source, " ", "\u00A0"),
      in_words: in_words(source, locale),
      half_apart: Regex.replace(~r/(?<=\d)([ap]m)(?!\p{L})/u, source, " \\1"),
      half_with_points: Regex.replace(~r/(?<=\d)([ap])m(?!\p{L})/u, source, " \\1.m."),
      half_in_capitals: Regex.replace(~r/(?<=\d)([ap]m)(?!\p{L})/u, source, &String.upcase/1),
      en_dash: Regex.replace(~r/(?<=\S)-(?=\S)/u, source, "–"),
      ampersand:
        Regex.replace(
          ~r/ (?:and|und|et|y|e) (?!medi|mezz|demi|otro|uno |un quart|quart|cuarto|a )/u,
          source,
          " & "
        ),
      point: source <> ".",
      question: source <> "?",
      comma: source <> ",",
      subject: subject <> " " <> source,
      known_subject: known_subject <> " " <> source,
      after_it: source <> " " <> subject,
      after_comma: source <> ", " <> subject,
      in_brackets: source <> " (" <> subject <> ")",
      after_dash: source <> " - " <> subject,
      with_somebody: source <> " " <> somebody
    ]
  end

  # The whole numbers up to 60 that stand alone, as CLDR spells them.
  defp in_words(source, locale) do
    Regex.replace(@number, source, fn number ->
      {:ok, words} =
        Localize.Number.to_string(String.to_integer(number),
          locale: locale,
          format: Map.get(@spelled_as, locale, :spellout_cardinal)
        )

      String.replace(words, "\u00AD", "")
    end)
  end

  defp short(source, locale) do
    @short_names
    |> Map.fetch!(locale)
    |> Enum.map(&String.split(&1, "/"))
    |> Enum.reduce(source, fn [name, short], text ->
      Regex.replace(~r/(?<!\p{L})#{name}(?!\p{L})/iu, text, short)
    end)
  end

  defp tree(source, locale) do
    case Reckon.parse(source,
           locale: locale,
           reference_datetime: @now,
           reference_date: @today
         ) do
      {:ok, tree} -> tree
      {:error, _reason} -> :refused
    end
  end
end
