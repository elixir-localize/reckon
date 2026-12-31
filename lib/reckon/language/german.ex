defmodule Reckon.Language.German do
  @moduledoc false

  use Reckon.Language, code: :de

  traits(
    so: [
      :capital_nouns,
      :ordinal_days,
      :morning_is_tomorrow,
      :side_before_day,
      :ordinals_with_point,
      :on_is_am,
      :point_after_at,
      :times_in_one_word,
      :day_in_a_length,
      :genitive_periods
    ],
    not_so: [
      :weekdays_alike_in_plural,
      :day_before_number,
      :for_is_times,
      :hour_of_a_place,
      :particles,
      :unspaced,
      :kanji,
      :bare_day_numbers,
      :weeks_of_eight_days,
      :article_for_every,
      :opened_plurals,
      :hours_in_words,
      :hours_set_apart,
      :half_day_clock,
      :marked_ordinals,
      :millions_of,
      :metric_horsepower,
      :english_units,
      :from_and_to_with_articles,
      :plural_in_s,
      :one_word_for_to_and_at,
      :decade_after_years,
      :quarter_in_t,
      :month_before_day,
      :a_begins_a_sentence,
      :am_and_pm,
      :hour_in_h,
      :edge_after_period,
      :edge_has_of,
      :day_and_length,
      :day_and_weeks,
      :elided_articles
    ]
  )

  # The words that phrases are held together with.

  table(:link_between, ~w(zwischen))
  table(:link_and, ~w(und))
  table(:link_and_or, ~w(und oder))
  none(:plural_articles_after_every)
  none(:plural_articles)
  none(:day_numbers_articles)
  table(:distance_joining, ~w(und))
  table(:hourly_at, ~w(um))
  table(:link_any, ~w(und oder))
  table(:left_out_articles, ~w(den dem am))
  table(:span_to, ~w(bis))
  table(:compared_around, ~w(in von auf zu bis die der eine einer))
  table(:listed_of, ~w(von aus zwischen des der))
  table(:span_both, ~w(und))
  table(:span_articles, ~w(dem der den))
  table(:clock_words_before_hour, ~w(vor))

  # `um 9 Uhr 3 Mal`, whose 3 is no minutes.
  table(
    :clock_words_before_count,
    ~r/(?<![\p{L}\p{N}.,:])(\d{1,2}) Uhr(?=\s+\d+\s?(?:Mal|x)(?!\p{L}))/iu
  )

  # What follows an hour before a word for tomorrow that is the morning too, and the
  # word that keeps the two apart.
  table(:clock_words_before_tomorrow, {~r/^ morgen(?!\p{L})/iu, " Uhr"})

  table(:countdown_there_are, ~w(sind es))
  table(:nested_weekday_articles, ~w(der die das den dem))
  table(:nested_weekday_contracted, ~w(dem den))
  table(:bounds_links, ~w(und))
  none(:day_numbers_links)
  none(:day_numbers_articles_of_day)
  none(:day_numbers_plurals_and_articles)
  none(:day_numbers_of_the)
  none(:day_numbers_to)
  table(:day_parts_links, ~w(und oder))
  table(:day_parts_between_days, ~w(und oder))
  table(:day_parts_whole_days, ~w(wochenende werktags wochentags))
  none(:day_parts_working_week)
  table(:day_parts_bounding, ~w(in um von ab bis zwischen außer im am))
  none(:days_away_articles)
  table(:days_away_lengths, ~w(für während))
  table(:days_away_the, ~w(der dem den am))
  table(:habits_at, ~w(um))
  table(:habits_articles, ~w(die))
  table(:habits_on, ~w(am ab))
  table(:habits_around, ~w(in um im in von des))
  none(:hourly_half_hours)
  none(:hourly_articles)
  table(:kinds_before_a_day, ~w(am dem den der im))
  table(:kinds_of, ~w(des im))
  table(:left_out_opening, ~w(in am den dem der die das im vom von zum zur zwischen für))
  table(:left_out_links, ~w(und oder))
  none(:left_out_until)
  table(:left_out_from, ~w(vom von))
  table(:left_out_of, ~w(in im des jedes eines))
  none(:left_out_edges)
  table(:left_out_both, ~w(beiden))
  table(:left_out_several, ~w(zwei drei vier))
  table(:left_out_times, ~w(mal))
  table(:shared_month_links, ~w(und oder bis))
  table(:times_of_day_at, ~w(um))
  table(:times_of_day_from, ~w(von zwischen des))
  table(:times_of_day_to, ~w(bis))
  none(:times_of_day_at_or_to)
  table(:times_of_day_one_end, ~w(bis))
  table(:times_of_day_sides, %{before: ~w(vor bis), after: ~w(nach)})
  table(:sky_times_at, ~w(bei beim zum zur am um der die dem den während))
  table(:times_of_day_sides_after, %{before: [], after: []})
  none(:day_hours_until)
  table(:times_of_day_open, [["ab"], ["von"], ["seit"]])
  none(:times_of_day_side_of)
  table(:times_of_day_nearly, ~w(kurz knapp gleich direkt unmittelbar nicht))
  table(:times_of_day_of_place, ~w(Uhr))
  table(:unread_articles, ~w(der die das am))
  table(:year_days_links, ~w(und oder))
  table(:year_days_opening, ~w(am dem den vom von zwischen))
  table(:relative_at, ~w(um))
  table(:relative_not_on_a_day, ~w(zu bis))
  table(:tokenizer_not_inches, ~w(der die das den dem einer einem meiner meinem))

  # The word for the time of a city, and the ending that the city has before it,
  # `Londoner Zeit`.
  table(:tokenizer_time_of_city, {"Zeit", "er"})

  none(:around_amounts_of_things)
  table(:around_amounts_linking, ~w(von))
  table(:bare_days_another_article, ~w(am dem den der jeden jede jedes))
  table(:everyday_units_converting, ~w(nach zu als bis))
  table(:factorials_articles, ~w(die))
  table(:moments_until, ~w(bis))
  table(:moments_only_until, ~w(bis))
  table(:moments_from, ~w(von vom des))
  table(:moments_articles, ~w(der die das dem den))
  table(:operator_words_no_sign, ~w(oder und))
  none(:parts_of_day_until)
  table(:per_thing_signs, ~w(mal))
  table(:places_articles, ~w(den der))
  none(:places_time)
  table(:said_with_heads, ~w(kopf nase))
  table(:said_with_no_thing, ~w(mehr weniger alle))
  table(:said_with_less, ~w(minus weniger abzüglich))
  table(:said_with_with, ~w(mit inklusive))
  none(:said_with_linking)
  table(:several_days_articles, ~w(am dem den der))
  table(:several_places_beside, ~w(am um der die das dem den))
  table(:several_times_for, ~w(für))
  table(:several_times_beside, ~w(am der die das dem den))
  none(:small_change_bare)
  table(:small_change_joining, ~w(und))
  table(:span_years_articles, ~w(dem den der zum am))
  table(:span_years_links, ~w(und oder))
  none(:spoken_sums_until)
  table(:spoken_sums_no_span, ~w(in als vor zu))
  table(:stated_tax_plus, ~w(plus zzgl zzgl. zuzüglich))
  table(:taken_numbers_people, ~w(personen leute gäste kinder erwachsene))
  none(:unknown_targets_working)
  table(:unknown_targets_working_days, ~w(arbeitstagen arbeitstage werktagen werktage))
  table(:times_each_each, ~w(jeweils))
  table(:city_names_differences, ~w(zeitunterschied zeitverschiebung zeitdifferenz))
  none(:scanner_era)
  table(:stated_tax_linking, ~w(von))
  table(:times_there_on, ~w(am))
  table(:told_sums_onto, ~w(zu))
  table(:way_there_counted_from_now, ~w(in vor))

  # Reckon.Compared

  table(:compared_targets, ["in prozent", "in %", "als prozent", "als prozentsatz", "als %"])

  table(:compared_questions, [
    "wie viel prozent sind",
    "wie viel prozent ist",
    "wieviel prozent sind",
    "wie viel % sind"
  ])

  table(:compared_parts, ["/", "von", "aus", "durch", "geteilt durch"])

  table(:compared_rises, ~w(änderung veränderung anstieg zunahme steigerung wachstum erhöhung))

  table(:compared_falls, ~w(rückgang abnahme senkung verringerung reduzierung))

  table(:compared_differences, ["differenz zwischen", "unterschied zwischen", "differenz von"])

  # Reckon.HowMany

  table(:how_many_holding, [
    "in",
    "im",
    "hat",
    "haben",
    "sind",
    "ist",
    "sind in",
    "sind es in",
    "gibt es in"
  ])

  table(:how_many_equal, ~w(ist sind))

  table(:how_many_one, ~w(einem einer ein eine))

  none(:how_many_trailing)

  # Reckon.Inversion

  table(:inversion_proportions, ["wie"])

  # Reckon.Lexicon

  table(:lexicons, %{
    # `1.234,5 Meter in Kilometer`. `nach` is deliberately absent: it is the
    # relative-date "after", and one word cannot be both.
    to: ["in", "zu", "als", "bis"],
    per: ["pro", "je"],
    after: ["nach"],
    before: ["vor"],
    # `20 % von 700`.
    of: ["von"],
    off: ["weniger"],
    on: ["plus"],
    intersect: ["und", "∩"]
  })

  none(:never_ordinals)

  table(:recurrence, %{
    # `jeden Montag`, `alle zwei Wochen`.
    every: ["jeden", "jede", "jedes", "jeder", "jedem", "alle"],
    intervals: %{},
    exceptions: %{
      before: ["außer", "ausser", "ausgenommen", "bis auf", "mit ausnahme von", "aber nicht"],
      maybe: ["ohne", "nicht"]
    },
    links: %{join: ["und", "oder", "sowie", "am", "den"], span: ["bis"]},
    bounds: %{
      from: ["ab"],
      pair: ["von", "vom", "zwischen"],
      after: ["nach"],
      before: ["vor"],
      until: ["bis"],
      through: ["bis ende", "bis zum ende des", "bis einschließlich"],
      to: ["bis"],
      skip: ["zum", "zur", "am", "dem", "den", "der", "in", "im"]
    },
    # `vor 3 Werktagen` as well.
    weekday: [
      "werktag",
      "werktage",
      "werktagen",
      "arbeitstag",
      "arbeitstage",
      "arbeitstagen"
    ],
    day_of_week: [["wochentag"], ["welcher", "tag", "ist"], ["welcher", "tag", "war"]],
    what: ["was", "wieviel"],
    how_many: ["wie", "viele", "wieviele"],
    # Strong and weak endings both, because both are written.
    ordinals: %{
      "letzte" => -1,
      "letzten" => -1,
      "letzter" => -1,
      "vorletzter" => -2,
      "vorletzten" => -2,
      "vorletzte" => -2
    }
  })

  table(:aggregates, %{
    sum: ["summe", "zwischensumme", "gesamt", "gesamtsumme", "total"],
    average: ["durchschnitt", "mittelwert", "mittel"],
    median: ["median", "zentralwert"],
    count: ["anzahl"],
    minimum: ["min", "minimum", "kleinster wert"],
    maximum: ["max", "maximum", "größter wert", "grösster wert"]
  })

  table(:subtotals, ["zwischensumme"])

  table(:sky, %{
    sunrise: ["sonnenaufgang", "morgendämmerung"],
    sunset: ["sonnenuntergang", "abenddämmerung"],
    moonrise: ["mondaufgang"],
    moonset: ["monduntergang"],
    solar_noon: ["sonnenhöchststand", "sonnenmittag"],
    moon_phase: ["mondphase", "mondphasen"],
    golden_hour: [
      "abendliche goldene stunde",
      "goldene stunde am abend",
      "goldenen stunde",
      "goldene stunde"
    ],
    morning_golden_hour: ["morgendliche goldene stunde", "goldene stunde am morgen"],
    daylight: ["tageslänge", "länge des tages", "stunden tageslicht"]
  })

  table(:trip, %{
    opens: ["reise"],
    ends: ["endet", "ende", "endend", "schluss"],
    stays: ["nacht", "nächte", "naechte", "tag", "tage"],
    at: ["in"]
  })

  table(:taxes, ["mwst", "mwst.", "mehrwertsteuer", "ust", "umsatzsteuer", "vat"])

  table(:uncertainty, %{
    within: ["in", "während"],
    approximate: ["circa", "ca", "ca.", "etwa", "ungefähr", "gegen"],
    before_era: ["v.chr.", "vchr", "vuz", "bce", "bc"]
  })

  table(:finance, %{
    repayment: [
      "rate",
      "raten",
      "tilgung",
      "annuität",
      "monatsrate",
      "monatsraten",
      "kreditrate",
      "darlehensrate",
      "tilgen"
    ],
    loans: [
      "kredit",
      "darlehen",
      "hypothek",
      "baukredit",
      "autokredit",
      "ratenkredit",
      "immobilienkredit",
      "leihen"
    ],
    interest: ["zinsen", "zins"],
    rates: ["zinssatz"],
    present_value: ["barwert", "gegenwartswert"],
    joins: ["nach", "bei", "über", "für", "zu", "@"],
    total: ["gesamt", "insgesamt"],
    compounding: ["verzinst", "zinseszins"],
    frequencies: %{
      "täglich" => :daily,
      "wöchentlich" => :weekly,
      "monatlich" => :monthly,
      "monatliche" => :monthly,
      "vierteljährlich" => :quarterly,
      "jährlich" => :annually,
      "jährliche" => :annually
    }
  })

  table(:preferences, [
    "bevorzugt",
    "bevorzugte",
    "bevorzugten",
    "lokal",
    "lokale",
    "lokalen",
    "ortsüblich"
  ])

  table(:at, ["um"])

  table(:operator_words, %{
    "plus" => :plus,
    "minus" => :minus,
    "weniger" => :minus,
    "mal" => :times,
    "multipliziert mit" => :times,
    "geteilt durch" => :divide,
    "dividiert durch" => :divide,
    "durch" => :divide,
    "rabatt auf" => :off,
    "nachlass auf" => :off,
    "ermäßigung auf" => :off,
    "auf" => :on,
    "aufschlag auf" => :on,
    "vom" => :of,
    "von der" => :of,
    "von dem" => :of,
    "der" => :of,
    "trinkgeld auf" => :of,
    "provision auf" => :of,
    "anzahlung auf" => :of,
    "gebühr auf" => :of,
    "skonto auf" => :off,
    "zuschlag auf" => :on,
    "zinsen auf" => :of,
    "abzüglich" => :minus,
    "zuzüglich" => :plus,
    "mehr als" => :on,
    "höher als" => :on,
    "weniger als" => :off,
    "hoch" => :power
  })

  table(:questions, %{
    holes: ["was", "wie viel", "wie viele", "wieviel", "wieviele", "welcher", "welchem"],
    comparisons: %{"von" => :percent_of},
    expressed: ["in % von", "in prozent von", "als prozent von", "als prozentsatz von"],
    compared: :after
  })

  table(:counting, %{
    until: ~w(bis),
    since: ~w(seit),
    before: ["vor"],
    between: ~w(zwischen von vom),
    joining: ~w(und bis),
    article: ~w(zum zur dem der)
  })

  table(:ages, ["wie alt", "alter bei geburt", "alter wenn geboren", "alter geboren"])

  table(:how_long, %{
    until: ["wie lange bis", "wie lange noch bis", "wie lange ist es noch bis", "zeit bis"],
    since: ["wie lange seit", "zeit seit"]
  })

  none(:appointments)

  table(:on_day, ["am"])

  table(:range_openings, ["von"])

  table(:relative_months, %{
    before:
      Map.merge(
        Map.new(~w(letzter letzten letztem letztes), &{&1, :last}),
        Map.merge(
          Map.new(~w(dieser diesen diesem dieses), &{&1, :this}),
          Map.new(~w(nächster nächsten nächstem nächstes), &{&1, :next})
        )
      )
  })

  table(:more_deictics, %{
    {:weekend, -1} => ["letztes wochenende", "letzten wochenende", "am letzten wochenende"],
    {:weekend, 0} => [
      "dieses wochenende",
      "diesem wochenende",
      "das wochenende",
      "dem wochenende"
    ],
    {:weekend, 1} => ["nächstes wochenende", "nächsten wochenende", "am nächsten wochenende"],
    {:week, -2} => ["vorletzte woche", "vorletzter woche", "der vorletzten woche"],
    {:week, 2} => ["übernächste woche", "übernächster woche", "der übernächsten woche"],
    {:month, -2} => ["vorletzter monat", "vorletzten monat", "vorletzten monats"],
    {:month, 2} => ["übernächster monat", "übernächsten monat", "übernächsten monats"],
    {:year, -2} => ["vorletztes jahr", "vorletzten jahr", "vorletzten jahres"],
    {:year, 2} => ["übernächstes jahr", "übernächsten jahr", "übernächsten jahres"],
    {:week, -1} => [
      "letzter woche",
      "der letzten woche",
      "vorige woche",
      "voriger woche",
      "vergangene woche",
      "der vergangenen woche"
    ],
    {:week, 0} => ["dieser woche"],
    {:week, 1} => [
      "nächster woche",
      "der nächsten woche",
      "kommende woche",
      "kommender woche",
      "der kommenden woche"
    ],
    {:month, -1} => [
      "letzter monat",
      "letzten monat",
      "letzten monats",
      "vorigen monat",
      "voriger monat",
      "vergangenen monat",
      "vergangener monat"
    ],
    {:month, 0} => ["dieser monat", "diesen monat", "diesem monat", "dieses monats"],
    {:month, 1} => [
      "nächster monat",
      "nächsten monat",
      "nächsten monats",
      "kommender monat",
      "kommenden monat",
      "kommenden monats"
    ],
    {:quarter, -1} => [
      "letztes quartal",
      "letzten quartal",
      "vorigen quartal",
      "letzten quartals",
      "vorigen quartals"
    ],
    {:quarter, 0} => ["dieses quartal", "diesem quartal", "dieses quartals"],
    {:quarter, 1} => [
      "nächstes quartal",
      "nächsten quartal",
      "kommendes quartal",
      "nächsten quartals",
      "kommenden quartals"
    ],
    {:year, -1} => [
      "letzten jahr",
      "letzten jahres",
      "voriges jahr",
      "vorigen jahr",
      "vorigen jahres",
      "vergangenes jahr",
      "vergangenen jahr",
      "vergangenen jahres"
    ],
    {:year, 0} => ["diesem jahr", "dieses jahres"],
    {:year, 1} => ["nächsten jahr", "nächsten jahres", "kommendes jahr", "kommenden jahr"]
  })

  table(:articles, ~w(ein eine einen einem einer))

  table(:halves, ~w(halb halbe halben halbem halber halbes))

  table(:parts, %{"einhalb" => 0.5, "und eine halbe" => 0.5, "und ein halb" => 0.5})

  table(:number_compounds, %{
    scales: [{~r/^(.*?)tausend(.*)$/, 1000}, {~r/^(.*?)hundert(.*)$/, 100}],
    joining: "und",
    half: "einhalb",
    others: %{"anderthalb" => 1.5}
  })

  table(:more_numbers, %{"eins" => 1})

  table(:alone, ~w(hundert tausend))

  table(:percents, ["v.h."])

  table(:unit_words, %{
    "mon" => "month",
    "mon." => "month",
    "mt." => "month",
    "qm" => "square-meter",
    "qkm" => "square-kilometer",
    "cbm" => "cubic-meter",
    "el" => "tablespoon",
    "tl" => "teaspoon",
    "mbit" => "megabit",
    "gbit" => "gigabit",
    "std" => "hour",
    "std." => "hour",
    "stdn." => "hour",
    "min." => "minute",
    "ps" => "metric-horsepower",
    "zentner" => "zentner",
    "ztr" => "zentner",
    "ztr." => "zentner",
    "sek" => "second",
    "sek." => "second"
  })

  none(:kilos_of)

  none(:speeds)

  table(:never_zones, ~w(ist Ist allen mit sin))

  table(:weekends, ["wochenende", "wochenenden"])

  table(:half_years, ~w(halbjahr halbjahrs))

  table(:before_year, ["um"])

  table(:plural_units, ~w(tage wochen monate jahre stunden minuten sekunden))

  table(:date_articles, ~w(den dem der))

  table(:rate_articles, ~w(der die das))

  table(:at_rate, ["zu", "à", "bei", "@"])

  none(:wages)

  table(:rate_first, ["für"])

  table(:scales, %{
    12 => ~w(dutzend),
    100 => ~w(hundert),
    1_000 => ~w(tausend tsd),
    1_000_000 => ~w(million millionen mio),
    1_000_000_000 => ~w(milliarde milliarden mrd),
    1_000_000_000_000 => ~w(billion billionen)
  })

  table(:shares, %{
    2 => ~w(hälfte),
    3 => ~w(drittel),
    4 => ~w(viertel),
    5 => ~w(fünftel),
    6 => ~w(sechstel),
    7 => ~w(siebtel),
    8 => ~w(achtel),
    9 => ~w(neuntel),
    10 => ~w(zehntel),
    100 => ~w(hundertstel),
    1_000 => ~w(tausendstel)
  })

  table(:counts, %{
    "zwei" => 2,
    "drei" => 3,
    "vier" => 4,
    "fünf" => 5,
    "sechs" => 6,
    "sieben" => 7,
    "acht" => 8,
    "neun" => 9
  })

  table(:genitives, ~w(der des))

  table(:never_units, ~w(aus ins ums teilen))

  table(:unit_prepositions, ~w(um))

  table(:amounts, ~w(
      mehr weniger höher niedriger länger kürzer größer kleiner breiter schwerer leichter teurer
      billiger günstiger schneller langsamer mal pro je
      erhöht erhöhen erhöhte gestiegen steigen steigt stieg angehoben anheben gewachsen
      gesenkt senken senkt sinken sinkt gesunken gefallen fallen fällt fiel reduziert reduzieren
      gekürzt kürzen verringert verringern verlängert verlängern verkürzt verkürzen
      franken kronen rappen cent punkte
    ))

  table(:until, ["bis"])

  table(:calendar_openings, [
    "im",
    "in den",
    "in dem",
    "in einen",
    "zum",
    "nach dem",
    "gemäß dem",
    "laut"
  ])

  table(:currency_nouns, %{
    EUR: ["euro", "euros"],
    CHF: ["franken"],
    USD: ["dollar", "dollars", "us dollar", "us dollars", "us-dollars"],
    GBP: ["pfund", "pfund sterling"],
    JPY: ["yen"],
    INR: ["rupie", "rupien"],
    RUB: ["rubel"],
    KRW: ["won"],
    ILS: ["schekel"],
    TRY: ["lira"],
    VND: ["dong"],
    UAH: ["hrywnja", "hrywen"],
    NGN: ["naira"],
    THB: ["baht"],
    CNY: ["yuan", "renminbi"],
    HUF: ["forint"],
    MYR: ["ringgit"],
    PLN: ["złoty"]
  })

  table(:shared_currency_nouns, %{
    CHF: ["franc", "francs"],
    MXN: ["peso", "pesos"],
    NOK: ["krone", "kronen"],
    KWD: ["dinar", "dinare"],
    AED: ["dirham", "dirhams"],
    SAR: ["riyal", "riyals", "rial", "rials"],
    KES: ["schilling"]
  })

  table(
    :money_forms,
    ~w(bar bargeld summe münzen scheinen raten schecks gutscheinen aktien steuern gebühren
           trinkgeld kleingeld frühstück mittagessen abendessen essen lebensmitteln kleidung
           büchern geschenken spenden miete benzin material reparaturen)
  )

  none(:ambiguous_currency_nouns)

  table(:usages, %{
    "währung" => :currency,
    "körpergröße" => :person_height,
    "größe" => :person_height,
    "gewicht" => :person,
    "flüssigkeit" => :fluid,
    "straße" => :road,
    "land" => :land,
    "wohnfläche" => :floor_space
  })

  # Reckon.Listed

  table(:listed_openings, ~w(der die das was ist wie hoch))

  table(:listed_numbers, ~w(der den aller allen ganzen zahlen von))

  table(:listed_products, "produkt")

  # Reckon.RunningTotal

  table(:running_total_before, "von|vom|von der|der|auf|auf die|plus|minus|mal|teile")

  table(
    :running_total_following,
    "geteilt|aufgeteilt|durch|auf|zwischen|plus|minus|mal|in|pro|mit"
  )

  # Reckon.Sky.Beside

  table(:beside_articles, ~w(dem der den zum zur))

  # Reckon.Sky.Phases

  table(:phases_names, %{
    new_moon: ["neumond"],
    first_quarter: [
      "erstes viertel des mondes",
      "zunehmender halbmond",
      "zunehmende halbmond",
      "zunehmenden halbmond"
    ],
    full_moon: ["vollmond"],
    last_quarter: [
      "letztes viertel des mondes",
      "abnehmender halbmond",
      "abnehmende halbmond",
      "abnehmenden halbmond"
    ],
    solstice: ["sonnenwende"],
    equinox: ["tagundnachtgleiche", "tag-und-nacht-gleiche", "äquinoktium"],
    winter_solstice: ["wintersonnenwende"],
    summer_solstice: ["sommersonnenwende"],
    spring_equinox: [
      "frühlings-tagundnachtgleiche",
      "frühlingstagundnachtgleiche",
      "frühjahrs-tagundnachtgleiche",
      "frühjahrstagundnachtgleiche",
      "frühlingsäquinoktium"
    ],
    autumn_equinox: ["herbst-tagundnachtgleiche", "herbsttagundnachtgleiche", "herbstäquinoktium"],
    waxing_crescent: ["zunehmende mondsichel", "zunehmenden mondsichel", "zunehmende sichel"],
    waxing_gibbous: ["zunehmender dreiviertelmond", "zunehmenden dreiviertelmond"],
    waning_gibbous: ["abnehmender dreiviertelmond", "abnehmenden dreiviertelmond"],
    waning_crescent: ["abnehmende mondsichel", "abnehmenden mondsichel", "abnehmende sichel"]
  })

  table(:phases_plurals, %{
    full_moon: ["vollmonde", "vollmonden"],
    new_moon: ["neumonde", "neumonden"],
    solstice: ["sonnenwenden"],
    equinox: ["tagundnachtgleichen", "äquinoktien"]
  })

  # What says that one comes round.
  table(:phases_every, %{moon: "jeder", sun: "jede"})

  table(:phases_last, ~w(letzter letzte letzten))

  table(
    :phases_around,
    ~w(nächster nächste nächsten erster erste ersten der die den dem des zum zur wann ist war im in am nach ab ?)
  )

  # `full moon after June 5`, and `last full moon before June 5`.
  table(:phases_from, ~w(nach ab seit))
  table(:phases_before, ~w(vor))

  # Reckon.Sky.Side

  table(:side_sides, %{
    next: ~w(nächster nächste nächsten),
    last: ~w(letzter letzte letzten vorheriger vorherigen)
  })

  # Reckon.Sky.Span

  table(:span_words, %{open: ~w(von vom zwischen), join: ~w(bis und zum), close: ~w(liegen)})

  table(:span_asked, ~w(zeit die))

  # Reckon.Temporal.CalendarFact

  table(:calendar_fact_week, [
    {"welche kalenderwoche ist", ""},
    {"welche kalenderwoche war", ""},
    {"welche kw ist", ""},
    {"welche kw war", ""},
    {"welche woche ist", ""},
    {"in welcher kalenderwoche ist", ""},
    {"in welcher kalenderwoche liegt", ""},
    {"in welcher kw ist", ""},
    {"in welcher kw liegt", ""},
    {"kalenderwoche am", ""},
    {"kalenderwoche vom", ""},
    {"kw am", ""},
    {"kw vom", ""}
  ])

  none(:calendar_fact_before_week)

  table(:calendar_fact_week_now, [
    "welche kalenderwoche ist es",
    "welche kalenderwoche haben wir",
    "welche kw ist es",
    "welche kw haben wir",
    "welche woche haben wir",
    "aktuelle kalenderwoche",
    "aktuelle kw"
  ])

  table(:calendar_fact_day, [
    {"welcher tag des jahres ist", ""},
    {"welcher tag des jahres war", ""},
    {"der wievielte tag des jahres ist", ""},
    {"wievielter tag des jahres ist", ""}
  ])

  table(:calendar_fact_day_now, ["welcher tag des jahres ist es"])

  table(:calendar_fact_leap, [
    {"ist", "ein schaltjahr"},
    {"war", "ein schaltjahr"},
    {"wird", "ein schaltjahr"},
    {"ist das jahr", "ein schaltjahr"}
  ])

  table(:calendar_fact_articles, ~w(der dem den))

  # Reckon.Temporal.ClockWords

  table(:clock_words_middles, [
    {~r/(?<![\p{L}\p{N}])Mitternacht(?![\p{L}\p{N}-])/iu, "0:00"},
    {~r/(?<=heute |morgen |gestern )Mittag(?![\p{L}\p{N}-])/iu, "um 12:00"}
  ])

  table(
    :clock_words_parts_of_day,
    ~r/(?<![\p{L}\p{N}.,:])(?<hour>\d{1,2})(?::(?<minute>\d\d))?\s+Uhr\s+(?<part>morgens|früh|vormittags|mittags|nachmittags|abends|nachts)(?!\p{L})/iu
  )

  table(
    :clock_words_near_parts,
    ~r/(?<!\p{L})(?<day>heute|morgen|gestern) (?<part>früh|Morgen|Vormittag|Nachmittag|Abend) um (?<hour>\d{1,2})(?::(?<minute>\d\d))?(?: Uhr)?(?![\d:%\p{L}])/iu
  )

  table(:clock_words_near_days, {"heute", " um "})

  table(:clock_words_spoken, [
    # `um eins` and `um ein Uhr`, and not `5 um eins erhöht`
    {~r/(?<=\bum )(?<hour>ein) Uhr(?! ?\d|\p{L}| (?:dreißig|fünfzehn))/iu, 0},
    {~r/(?<=\bum )(?<!\d um )(?<hour>eins)(?=\s*(?:$|[,;.!?)]))/iu, 0},
    {~r/(?<![\p{L}\p{N}])halb (?<hour>\d{1,2}|\p{L}+)(?![\p{L}\p{N}:.,]|\s*[%\p{Sc}])/iu, -30},
    {~r/(?<![\p{L}\p{N}])Viertel nach (?<hour>\d{1,2}|\p{L}+)(?![\p{L}\p{N}:])/iu, 15},
    {~r/(?<![\p{L}\p{N}])Viertel vor (?<hour>\d{1,2}|\p{L}+)(?![\p{L}\p{N}:])/iu, -15}
  ])

  table(:clock_words_beside_middles, [
    {~r/(?<![\p{L}\p{N}])Viertel (?<way>nach|vor) Mitternacht(?![\p{L}\p{N}-])/iu, 15},
    {~r/(?<![\p{L}\p{N}:.,-])(?<count>\d{1,2}|fünf|zehn|zwanzig|fünfundzwanzig)(?: Min(?:uten|\.)?)? (?<way>nach|vor) Mitternacht(?![\p{L}\p{N}-])/iu,
     0}
  ])

  table(:clock_words_minutes_past, [
    ~r/(?<![\p{L}\p{N}:.,-])(?<count>5|10|20|25|fünf|zehn|zwanzig|fünfundzwanzig)(?: Min(?:uten|\.)?)? (?<way>nach|vor) (?<half>halb )?(?<hour>\d{1,2}|\p{L}+)(?: Uhr)?(?=\s*(?:$|[,;.!?)]))/iu
  ])

  none(:clock_words_late_minutes)

  table(
    :clock_words_before_dash,
    ~r/(?<![\p{L}\p{N}.,:])(\d{1,2}) Uhr ([0-5]\d)(?=\s*[-–—−~]\s*\d)/iu
  )

  none(:clock_words_bare_hours)
  table(:clock_words_mornings, ["früh", "morgen", "vormittag"])
  table(:clock_words_afternoons, ["nachmittags", "abends"])
  table(:clock_words_late, ["abend"])
  table(:clock_words_midday, ["mittags"])
  table(:clock_words_at_night, ["nachts"])

  # Reckon.Temporal.DayQuestion

  table(:day_question_questions, [
    "welcher tag ist es",
    "welcher tag ist",
    "welcher tag war es",
    "welcher tag war",
    "welches datum ist",
    "welches datum war",
    "welches datum haben wir",
    "welches datum hatten wir"
  ])

  table(:day_question_weekdays, [
    "welcher wochentag ist es",
    "welcher wochentag ist",
    "welcher wochentag war es",
    "welcher wochentag war"
  ])

  # Reckon.Temporal.Holidays

  table(:holidays_everywhere, %{
    "New Year’s Day" => ["neujahr", "neujahrstag"],
    "Epiphany" => ["heilige drei könige", "dreikönigstag"],
    "Valentine’s Day" => ["valentinstag"],
    "Ash Wednesday" => ["aschermittwoch"],
    "Good Friday" => ["karfreitag"],
    "Easter Sunday" => ["ostern", "ostersonntag"],
    "Easter Monday" => ["ostermontag"],
    "Ascension Day" => ["christi himmelfahrt", "himmelfahrt"],
    "Pentecost" => ["pfingsten", "pfingstsonntag"],
    "Whit Monday" => ["pfingstmontag"],
    "Halloween" => ["halloween"],
    "All Saints’ Day" => ["allerheiligen"],
    "Christmas Eve" => ["heiligabend", "heiliger abend"],
    "Christmas Day" => ["weihnachten", "erster weihnachtstag", "1. weihnachtstag"],
    "Boxing Day" => ["zweiter weihnachtstag", "2. weihnachtstag"],
    "New Year’s Eve" => ["silvester"]
  })

  table(:holidays_called, %{
    "tag der arbeit" => "Labour Day",
    "martinstag" => "Saint Martin",
    "vatertag" => "Ascension Day",
    "fasching" => "Shrove Tuesday"
  })

  # Reckon.Temporal.Recurrence.Counted

  none(:counted_after_day)

  none(:counted_every)

  none(:counted_articles)

  # Reckon.Temporal.Recurrence.CountedDay

  table(:counted_day_in_words, ~w(in))

  table(:counted_day_one, ~w(ein eine einen einem einer))

  # Reckon.Temporal.Recurrence.DayNumbers

  none(:day_numbers_follows)

  # Reckon.Temporal.Recurrence.DayParts

  table(:day_parts_parts, [
    {:morning, :morning1, ~w(Morgen morgens früh)},
    {:forenoon, :morning2, ~w(Vormittag vormittags)},
    {:midday, :afternoon1, ~w(Mittag mittags)},
    {:afternoon, :afternoon2, ~w(Nachmittag nachmittags)},
    {:evening, :evening1, ~w(Abend abends)},
    {:night, :night1, ~w(Nacht nachts)}
  ])

  table(:day_parts_before, [~w(in der), ~w(am)])

  table(:day_parts_day, "Tag")

  none(:day_parts_every_before_article)
  table(:day_parts_plural, ~w(morgens vormittags mittags nachmittags abends nachts))

  table(:day_parts_every, "jeden")

  # A weekday and a part of it in one word.
  table(:day_parts_day_and_part, ~r/^(\p{L}+tag|\p{L}+woch|\p{L}+abend)(\p{L}+)$/iu)

  # Reckon.Temporal.Recurrence.Distance

  none(:days_away_contracted)
  table(:distance_one, ~w(ein eine einen einer))

  # Reckon.Temporal.Recurrence.Habits

  table(:habits_every, "jeden")

  none(:habits_day_before_number)
  table(:habits_on_day, "am")

  table(:habits_adjectives, %{
    "tägliche" => {1, "day"},
    "täglicher" => {1, "day"},
    "tägliches" => {1, "day"},
    "täglichen" => {1, "day"},
    "täglichem" => {1, "day"},
    "wöchentliche" => {1, "week"},
    "wöchentlicher" => {1, "week"},
    "wöchentliches" => {1, "week"},
    "wöchentlichen" => {1, "week"},
    "wöchentlichem" => {1, "week"},
    "zweiwöchentliche" => {2, "week"},
    "zweiwöchentlicher" => {2, "week"},
    "zweiwöchentliches" => {2, "week"},
    "zweiwöchentlichen" => {2, "week"},
    "zweiwöchentlichem" => {2, "week"},
    "vierzehntägige" => {2, "week"},
    "vierzehntägiger" => {2, "week"},
    "vierzehntägiges" => {2, "week"},
    "vierzehntägigen" => {2, "week"},
    "vierzehntägigem" => {2, "week"},
    "monatliche" => {1, "month"},
    "monatlicher" => {1, "month"},
    "monatliches" => {1, "month"},
    "monatlichen" => {1, "month"},
    "monatlichem" => {1, "month"},
    "vierteljährliche" => {3, "month"},
    "vierteljährlicher" => {3, "month"},
    "vierteljährliches" => {3, "month"},
    "vierteljährlichen" => {3, "month"},
    "vierteljährlichem" => {3, "month"},
    "jährliche" => {1, "year"},
    "jährlicher" => {1, "year"},
    "jährliches" => {1, "year"},
    "jährlichen" => {1, "year"},
    "jährlichem" => {1, "year"}
  })

  table(:habits_closed, ["geschlossen", "geöffnet", "offen", "zu", "frei", "arbeit", "arbeiten"])
  table(:negated_before, ["nicht", "nie", "niemals"])
  table(:negated_after, ["nicht"])

  table(:habits_adverbs, %{
    "täglich" => {1, "day"},
    "wöchentlich" => {1, "week"},
    "zweiwöchentlich" => {2, "week"},
    "vierzehntägig" => {2, "week"},
    "monatlich" => {1, "month"},
    "vierteljährlich" => {3, "month"},
    "jährlich" => {1, "year"}
  })

  none(:habits_counted_workdays)
  table(:habits_workdays, [["werktags"], ["wochentags"], ["an", "werktagen"]])

  none(:habits_days)
  table(:habits_every_workday, ["Werktag"])

  table(:habits_opening, ["an"])

  table(:habits_coming, ["nächsten", "kommenden"])

  table(:habits_over, ["letzten", "vergangenen", "vorigen"])

  table(:habits_times, "mal")

  none(:habits_invariable)
  table(:habits_plural, ~r/(?<=tag|woch|abend)(s|e|en)$/u)

  table(:habits_weekends, ["wochenenden", "wochenends"])

  table(:habits_weekend_days, ["Samstag", "und", "Sonntag"])
  none(:habits_daily)

  # Reckon.Temporal.Recurrence.Hourly

  table(:hourly_in_a_word, %{"stündlich" => {1, "hour"}, "halbstündlich" => {30, "minute"}})

  # Reckon.Temporal.Recurrence.Lasting

  table(:lasting_ahead, [~w(in den nächsten), ~w(die nächsten), ~w(für), ~w(über)])

  table(:lasting_behind, ["lang"])

  table(:lasting_one, ~w(ein eine einen eines))

  table(:lasting_times, ~w(mal x))

  table(:lasting_in_a_word, %{"einmal" => 1})

  # The end of a word that says how often, `viermal`.
  table(:lasting_times_ending, "mal")

  # Reckon.Temporal.Recurrence.PeriodEnds

  none(:positions_in_month)
  table(:period_ends_first_and_last, %{1 => "erster", -1 => "letzter"})

  table(:period_ends_day, "Tag")

  table(:period_ends_edges, %{"anfang" => 1, "beginn" => 1, "ende" => -1})

  table(:period_ends_stretches, ~w(mitte))

  table(:placed_in_period_opens, ~w(im))
  table(:period_ends_contracted, ~w(des))
  table(:period_ends_of, "von")

  table(:period_ends_bridges, ~w(von))

  table(:period_ends_weekend_days, ["Samstag", "und", "Sonntag"])

  # An edge of a period in one word.
  table(:period_ends_one_word, %{
    "monatsanfang" => {"month", "Monat", 1},
    "monatsbeginn" => {"month", "Monat", 1},
    "monatsende" => {"month", "Monat", -1},
    "quartalsanfang" => {"quarter", "Quartal", 1},
    "quartalsbeginn" => {"quarter", "Quartal", 1},
    "quartalsende" => {"quarter", "Quartal", -1},
    "jahresanfang" => {"year", "Jahr", 1},
    "jahresbeginn" => {"year", "Jahr", 1},
    "jahresende" => {"year", "Jahr", -1}
  })

  # Reckon.Temporal.Recurrence.YearDays

  table(:year_days_until, "bis")

  # The word that leads to a day of one year, and that which leads to a day of any.
  table(:year_days_until_a_year, {"bis", "zum"})

  # Reckon.Temporal.Remaining

  table(:remaining_left, ~w(noch übrig bleiben verbleiben verbleibende verbleibenden))

  table(:remaining_around, ~w(gibt es sind hat haben wir in im der des))

  # Reckon.Temporal.Scanner

  table(:scanner_is, "ist")

  # Reckon.Temporal.TimeRange

  none(:time_range_day_article)

  # Reckon.Temporal.Within

  table(:within_around, ~w(gibt es sind hat haben wir in im der des))

  table(:within_number_of, [~w(anzahl der), ~w(anzahl), ~w(zahl der)])

  table(:within_between, ["zwischen"])

  # Reckon.Temporal.ZoneQuestion

  table(:zone_question_differences, [
    "zeitunterschied zwischen",
    "zeitverschiebung zwischen",
    "zeitdifferenz zwischen",
    "unterschied zwischen",
    "stunden zwischen"
  ])

  table(:zone_question_questions, ["wie viel uhr", "wieviel uhr", "wie spät"])

  table(:zone_question_around, ~w(wie viel wieviel uhr spät ist es in um wenn dann , was))

  # Reckon.Tokenizer.AroundAmounts

  table(:around_amounts_between, [
    {["auf", "unter"], :divide, :number,
     [
       "personen",
       "leute",
       "leuten",
       "freunde",
       "aufteilen",
       "verteilen",
       "aufgeteilt",
       "verteilt"
     ]},
    {["für"], :divide, :number, ["personen pro person", "leute pro person", "personen pro kopf"]},
    {["mit", "abzüglich", "bei", ""], :minus, :percentage,
     ["rabatt", "nachlass", "ermäßigung", "skonto"]},
    {["mit", "zuzüglich", "und", ""], :plus, :percentage, ["trinkgeld", "aufschlag", "zuschlag"]},
    {["zzgl.", "zzgl", "zuzüglich"], :plus, :percentage, ["mwst", "mwst.", "umsatzsteuer"]},
    {["erhöht um", "gestiegen um", "steigt um"], :plus, :percentage, []},
    {["reduziert um", "verringert um", "gesenkt um", "gefallen um", "sinkt um"], :minus,
     :percentage, []},
    {["um"], :plus, :percentage, ["erhöht", "erhöhen", "mehr", "teurer"]},
    {["um"], :minus, :percentage,
     ["reduziert", "reduzieren", "gesenkt", "verringert", "gekürzt", "billiger", "günstiger"]},
    {["pro person für", "je person für", "pro kopf für", "jeweils für", "je für"], :times,
     :number, []}
  ])

  table(:around_amounts_shared, [
    "aufgeteilt auf",
    "verteilt auf",
    "geteilt auf",
    "aufgeteilt unter",
    "geteilt unter"
  ])

  table(:around_amounts_before, %{
    "halber preis" => {1, 2},
    "halber preis für" => {1, 2},
    "zum halben preis" => {1, 2}
  })

  table(:around_amounts_after_amount, %{
    "zum halben preis" => {1, 2},
    "halber preis" => {1, 2},
    "halbieren" => {1, 2},
    "halbiert" => {1, 2},
    "verdoppeln" => {2, 1},
    "verdoppelt" => {2, 1},
    "verdreifacht" => {3, 1},
    "vervierfacht" => {4, 1}
  })

  table(:around_amounts_portions, ~w(
      trinkgeld provision gebühr steuer zinsen anzahlung rabatt nachlass skonto aufschlag
      zuschlag
    ))

  table(:around_amounts_unclear, ["spare"])

  # The words around a price for each of some people, `je 240 € für 4 Personen`.
  table(:around_amounts_each_for, {"je", "für"})

  # Reckon.Tokenizer.BareDays

  table(:bare_days_articles, %{
    after: ~w(am zum vom),
    opens: ~w(der den dem),
    leads: ~w(von zwischen bis ab seit vor nach auf ist war und oder)
  })

  none(:bare_days_sides)

  table(:bare_days_joins, ~w(bis und))

  table(:bare_days_hours, ~w(um von zwischen bis ab))

  table(:bare_days_asked, ["ein"])

  table(:bare_days_workdays, ~w(arbeitstag werktag))

  # Reckon.Tokenizer.BesideDays

  table(:beside_days_beside, %{
    "vortag" => {1, :before},
    "folgetag" => {1, :after},
    "vortag des" => {1, :before},
    "vortag vom" => {1, :before},
    "folgetag des" => {1, :after},
    "folgetag vom" => {1, :after}
  })

  table(:beside_days_sides, %{before: ["vor"], after: ["nach"]})

  table(:beside_days_counted_from, ["ab", "ab dem", "ab der", "beginnend am"])

  none(:beside_days_articles)

  # Reckon.Tokenizer.Bookings

  table(:bookings_for, "für")

  table(:bookings_on, ["am"])

  # Reckon.Tokenizer.DayRanges

  none(:day_ranges_month_first)

  none(:day_ranges_between_month_first)

  table(:day_ranges_month_last, [
    ~r/(?<![\p{L}\p{N}.,:\/-])(?<first>\d{1,2})\.(?: ?[-–—] ?| bis (?:zum |einschließlich )?)(?<last>\d{1,2})\. (?<month>\p{L}{3,9})(?!\p{L})/iu,
    ~r/(?<![\p{L}\p{N}])zwischen (?:dem )?(?<first>\d{1,2})\. und (?:dem )?(?<last>\d{1,2})\. (?<month>\p{L}{3,9})(?!\p{L})/iu
  ])

  none(:decade_years)

  # What follows the year of a decade, `die 1990er`.
  table(:decade_ending, ~w(er))
  none(:decade_links)

  table(:day_ranges_to, " bis ")

  # What stands between a day and its month.
  table(:day_ranges_written, ". ")

  # What is written with the first day, `1st`, `1.` and `1er`.
  table(:day_ranges_ending, ~r/^\./)

  # Reckon.Tokenizer.EverydayUnits

  none(:every_other)
  table(:everyday_units_for, ~w(für über während lang))

  table(:everyday_units_asking, [
    ["sind", "wie", "viele"],
    ["sind", "wieviele"],
    ["=", "?"],
    ["ist", "wie", "viel"]
  ])

  table(:everyday_units_unknown, [])
  none(:everyday_units_metric)
  none(:everyday_units_stones)

  # The word between a distance and a speed, `100 km mit 50 km/h`.
  table(:everyday_units_at_speed, ~w(mit))

  # Reckon.Tokenizer.WeekHours

  none(:week_hours_of)

  table(:week_hours, %{
    days:
      ~r/(?<![\p{L}\p{N}])(?:jeden Tag |täglich |jeden )?(?:von |vom )?(\p{L}+)\.?(?: ?[-–—] ?| bis )(\p{L}+)\.?(?!\p{L})/iu,
    hours:
      ~r/^,? (?:von |zwischen |um )?\d{1,2}(?:[:.]\d\d)?(?: ?Uhr| ?(?:[-–—]|bis|und) ?\d)|^,? (?:um|vor|nach) \d|^,? \d{1,2}:\d\d|^,? (?:vor|nach)(?: dem)? Mittag(?!\p{L})|^,? (?:morgens|vormittags|mittags|nachmittags|abends|nachts)(?!\p{L})/iu,
    # `Tuesday and Thursday 6-7pm`
    list:
      ~r/(?<![\p{L}\p{N}\-–])(?:am )?(?:Mo(?:ntag)?|Di(?:enstag)?|Mi(?:ttwoch)?|Do(?:nnerstag)?|Fr(?:eitag)?|Sa(?:mstag)?|Sonnabend|So(?:nntag)?)\.?(?:(?:, ?| und (?:am )?| ?& ?|\/)(?:Mo(?:ntag)?|Di(?:enstag)?|Mi(?:ttwoch)?|Do(?:nnerstag)?|Fr(?:eitag)?|Sa(?:mstag)?|Sonnabend|So(?:nntag)?)(?!\p{L})\.?)+(?=,? (?:(?:von )?\d{1,2}(?: ?[-–—] ?| bis )\d{1,2}(?=\s*(?:$|[.,;!?]))|(?:von )?\d{1,2}(?::\d\d)?(?: Uhr)?(?: ?[-–—] ?| bis )\d{1,2}(?::\d\d)? ?Uhr|(?:von )?\d{1,2}:\d\d(?: ?[-–—] ?| bis )\d{1,2}:\d\d|zwischen \d{1,2}(?::\d\d)?(?: Uhr)? und \d{1,2}(?::\d\d)? Uhr))/iu,
    name: ~r/\p{L}+/u,
    also: " und ",
    names: ~w(Montag Dienstag Mittwoch Donnerstag Freitag Samstag Sonntag),
    every: "jeden ",
    to: " bis ",
    until: " bis "
  })

  # Reckon.Tokenizer.LeadingWords

  # `der Erste jedes Monats`
  table(:genitive_periods, ~w(monats jahres quartals tages))

  table(:leading_subjects, ~w(treffen besprechung sitzung termin meeting geschäft laden))

  # Reckon.Tokenizer.ShortNames

  table(:short_names, [
    # `between nine & half past five`
    {~r/(?<!\p{L})zwischen [\p{L}\d:]+(?: [\p{L}\d:]+){0,3} \K&(?= )/iu, %{"&" => "und"}},
    # A day at the end, after its hour: `16:30 Di`
    {~r/(?:\d:\d\d(?: Uhr)?|\d Uhr) \K(?:Mo|Di|Mi|Do|Fr|Sa|So)(?=\s*(?:$|[,;!?]))/u,
     %{
       "mo" => "Montag",
       "di" => "Dienstag",
       "mi" => "Mittwoch",
       "do" => "Donnerstag",
       "fr" => "Freitag",
       "sa" => "Samstag",
       "so" => "Sonntag"
     }},
    # `zahnarzt di 16:30`, where `so` is another word
    {~r/(?<![\p{L}\p{N}\-–])(?:mo|di|mi|do|fr|sa)(?= \d{1,2}(?::\d\d| Uhr))|(?:\d:\d\d(?: Uhr)?|\d Uhr) \K(?:mo|di|mi|do|fr|sa)(?=\s*(?:$|[,;!?]))/u,
     %{
       "mo" => "Montag",
       "di" => "Dienstag",
       "mi" => "Mittwoch",
       "do" => "Donnerstag",
       "fr" => "Freitag",
       "sa" => "Samstag",
       "so" => "Sonntag"
     }},
    # `Mo 9-17`, `Fr bis So`, `Fr Abend um 7` and `Mo vor Ostern`
    {~r/(?<![\p{L}\p{N}\-–])(?:Mo|Di|Mi|Do|Fr|Sa|So)(?= \d{1,2} ?[-–] ?\d{1,2}(?!\d)| \d{1,2} bis \d| (?:von|zwischen) (?:\d|halb |viertel |dreiviertel |(?:acht|neun|zehn|elf|zwölf|eins|zwei|drei|vier|fünf|sechs|sieben) )| bis (?:Mo|Di|Mi|Do|Fr|Sa|So)(?!\p{L})| (?:früh|Morgen|Vormittag|Mittag|Nachmittag|Abend|Nacht)(?!\p{L}))|(?<![\p{L}\p{N}\-–])(?:Mo|Di|Mi|Do|Fr|Sa)(?= (?:vor|nach) (?:dem |der )?(?:\d|\p{Lu}))/u,
     %{
       "mo" => "Montag",
       "di" => "Dienstag",
       "mi" => "Mittwoch",
       "do" => "Donnerstag",
       "fr" => "Freitag",
       "sa" => "Samstag",
       "so" => "Sonntag"
     }},
    # `Mo.`
    {~r/(?<![\p{L}\p{N}\-–])(?:Mo|Di|Mi|Do|Fr|Sa|So)\.(?=[ ,\/&-]|$)/u,
     %{
       "mo" => "Montag",
       "di" => "Dienstag",
       "mi" => "Mittwoch",
       "do" => "Donnerstag",
       "fr" => "Freitag",
       "sa" => "Samstag",
       "so" => "Sonntag"
     }},
    # `di und do`, in small letters
    {~r/(?<![\p{L}\p{N}\-–])(?:mo|di|mi|do|fr|sa|so)(?=(?:, ?| und | ?& ?|\/)(?:mo|di|mi|do|fr|sa|so)(?!\p{L})| (?:von|zwischen) (?:\d|halb |viertel |dreiviertel |(?:acht|neun|zehn|elf|zwölf|eins|zwei|drei|vier|fünf|sechs|sieben) ))|(?:(?<=(?<!\p{L})(?:mo|di|mi|do|fr|sa|so) und )|(?<=(?<!\p{L})(?:mo|di|mi|do|fr|sa|so), )|(?<=(?<!\p{L})(?:mo|di|mi|do|fr|sa|so)\/))(?:mo|di|mi|do|fr|sa|so)(?!\p{L})/u,
     %{
       "mo" => "Montag",
       "di" => "Dienstag",
       "mi" => "Mittwoch",
       "do" => "Donnerstag",
       "fr" => "Freitag",
       "sa" => "Samstag",
       "so" => "Sonntag"
     }},
    # `jeden Mo`, a word that `So` ends no sentence after
    {~r/(?<=jeden |jeder |jedem |alle |letzten |letzter |nächsten |nächster |nächste |kommenden |ersten |erster |zweiten |zweiter |dritten |dritter |vierten |vierter |fünften |fünfter |diesen |dieser |diesem |am |Am |ab |bis |seit |vom |von |zum |frühen |späten |und |, |\/|& )(?:Mo|Di|Mi|Do|Fr|Sa|So)(?:\.(?=[ ,\/&-]|$)|(?!\p{L}))/u,
     %{
       "mo" => "Montag",
       "di" => "Dienstag",
       "mi" => "Mittwoch",
       "do" => "Donnerstag",
       "fr" => "Freitag",
       "sa" => "Samstag",
       "so" => "Sonntag"
     }},
    # `Mo, Mi und Fr`, `Fr der 13.`, `Mo abends` and `Mi 14 Uhr`. `So um 10 Uhr` may be a sentence.
    {~r/(?<![\p{L}\p{N}\-–])(?:Mo|Di|Mi|Do|Fr|Sa|So)(?=(?:, ?| und | ?& ?|\/)(?:Mo|Di|Mi|Do|Fr|Sa|So)(?!\p{L})|,? \d{1,2}(?::\d\d| ?Uhr| ?[-–] ?\d{1,2}(?::\d\d| ?Uhr))| der \d| (?:morgens|vormittags|mittags|nachmittags|abends|nachts)(?!\p{L}))|(?<![\p{L}\p{N}\-–])(?:Mo|Di|Mi|Do|Fr|Sa)(?= um [\d\p{L}]| in (?:\d|einer?m? |zwei |drei )| [+] |, der \d| Morgen(?!\p{L})| am (?:\p{Ll}+ )?(?:Morgen|Vormittag|Mittag|Nachmittag|Abend)(?!\p{L})| in der Nacht(?!\p{L}))/u,
     %{
       "mo" => "Montag",
       "di" => "Dienstag",
       "mi" => "Mittwoch",
       "do" => "Donnerstag",
       "fr" => "Freitag",
       "sa" => "Samstag",
       "so" => "Sonntag"
     }},
    # `5. Jun.`
    {~r/(?<![\p{L}\p{N}\-–])(?:Jan|Feb|Apr|Jun|Jul|Aug|Sept?|Okt|Nov|Dez)(?:\.|(?!\p{L}))/u,
     %{
       "jan" => "Januar",
       "feb" => "Februar",
       "apr" => "April",
       "jun" => "Juni",
       "jul" => "Juli",
       "aug" => "August",
       "sep" => "September",
       "sept" => "September",
       "okt" => "Oktober",
       "nov" => "November",
       "dez" => "Dezember"
     }}
  ])

  # Reckon.Tokenizer.Rephrased

  table(:rephrased, [
    # `5. & 6. Juni`
    {~r/(?<!\d)\d{1,2}\.(?: \p{Lu}\p{L}+)?\K ?& ?(?=\d{1,2}\.(?!\d))/u, " und "},
    # `weekend 9-17`
    {~r/^\s*(?:(?!(?:dies\p{L}+|nächst\p{L}+|letzt\p{L}+|kommend\p{L}+|jed\p{L}+|am|alle|ein|das|vorig\p{L}+|vergangen\p{L}+)(?!\p{L}))\p{L}+ )?\K(?:am |an )?(?:Wochenende[n]?)(?= (?:von )?\d{1,2}(?::\d\d|h|h\d\d)?(?: ?[-–—] ?| (?:bis) )\d)/iu,
     "jedes Wochenende"},
    {~r/^\s*(?:(?!(?:dies\p{L}+|nächst\p{L}+|letzt\p{L}+|kommend\p{L}+|jed\p{L}+|am|alle|ein|das|vorig\p{L}+|vergangen\p{L}+)(?!\p{L}))\p{L}+ )?\K(?:(?:Werktage|Wochentage))(?= (?:von )?\d{1,2}(?::\d\d|h|h\d\d)?(?: ?[-–—] ?| (?:bis) )\d)/iu,
     "werktags"},
    # `Montag Abend 7` and `morgen früh 9`
    {~r/(?<!\p{L})(?:(?:Mon|Diens|Donners|Frei|Sams|Sonn)tag|Mittwoch|heute|morgen|gestern) (?:Morgen|früh|Vormittag|Mittag|Nachmittag|Abend|Nacht)\K (?=\d{1,2}\s*(?:$|[,;!?]))/iu,
     " um "},
    # `8 Gläser am Tag`
    {~r/^\s*\d{1,4} \p{L}+ \Kam Tag(?=\s*[.!]?\s*$)/iu, "pro Tag"},
    # `lunch 12-1`, which is no difference
    {~r/^\s*(?:Abendessen|Mittagessen|Mittag|Frühstück|Brunch|Feier|Party|Treffen|Besprechung|Meeting|Termin|Schicht|Kurs) (?:von )?((?:[01]?\d|2[0-4]))(?: ?[-–—] ?| bis )((?:[01]?\d|2[0-4]))(?=\s*(?:$|[;!?]|[,.](?!\d))| (?:mit|in|im|und) )/iu,
     "von \\1:00 bis \\+2:00"},
    # `2 pills twice a day` is four of them.
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!und )[\p{L}€$£]+){0,2} (?:\p{L}+mal|\S+ mal|\d+mal) \K(?:am Tag|täglich|jeden Tag)(?!\p{L})/iu,
     "pro Tag"},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!und )[\p{L}€$£]+){0,2} (?:\p{L}+mal|\S+ mal|\d+mal) \K(?:in der Woche|wöchentlich|jede Woche)(?!\p{L})/iu,
     "pro Woche"},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!und )[\p{L}€$£]+){0,2} (?:\p{L}+mal|\S+ mal|\d+mal) \K(?:im Monat|monatlich|jeden Monat)(?!\p{L})/iu,
     "pro Monat"},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!und )[\p{L}€$£]+){0,2} (?:\p{L}+mal|\S+ mal|\d+mal) \K(?:im Jahr|jährlich)(?!\p{L})/iu,
     "pro Jahr"},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!und )[\p{L}€$£]+){0,2}\K zweimal (?=(?:(?:am|pro|im|jeden|jede|in der) (?:Tag|Woche|Monat|Jahr)|jährlich|täglich|wöchentlich|monatlich)(?!\p{L}))/iu,
     " * 2 "},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!und )[\p{L}€$£]+){0,2}\K dreimal (?=(?:(?:am|pro|im|jeden|jede|in der) (?:Tag|Woche|Monat|Jahr)|jährlich|täglich|wöchentlich|monatlich)(?!\p{L}))/iu,
     " * 3 "},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!und )[\p{L}€$£]+){0,2}\K viermal (?=(?:(?:am|pro|im|jeden|jede|in der) (?:Tag|Woche|Monat|Jahr)|jährlich|täglich|wöchentlich|monatlich)(?!\p{L}))/iu,
     " * 4 "},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!und )[\p{L}€$£]+){0,2}\K einmal (?=(?:(?:am|pro|im|jeden|jede|in der) (?:Tag|Woche|Monat|Jahr)|jährlich|täglich|wöchentlich|monatlich)(?!\p{L}))/iu,
     " * 1 "},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!und )[\p{L}€$£]+){0,2}\K (\d{1,2}|zwei|drei|vier|fünf|sechs) ?mal (?=(?:(?:am|pro|im|jeden|jede|in der) (?:Tag|Woche|Monat|Jahr)|jährlich|täglich|wöchentlich|monatlich)(?!\p{L}))/iu,
     " * \\1 "},
    # `acht heute Abend` and `Abendessen 8 morgen Abend`
    {~r/^\s*(?:(?:Abendessen|Mittagessen|Frühstück|Brunch|Feier|Party|Treffen) )?\K(?=(?:\d{1,2}|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf) (?:heute|morgen|gestern|(?:Mon|Diens|Donners|Frei|Sams|Sonn)tag|Mittwoch) (?:früh|Morgen|Vormittag|Nachmittag|Abend|Nacht)(?!\p{L}))/iu,
     "um "},
    # `300 rpm` and `24 fps`
    {~r/(?<=\d) ?(?:bpm|rpm)(?![\p{L}\d])/iu, "/min"},
    {~r/(?<=\d) ?fps(?![\p{L}\d])/iu, "/s"},
    # `Tisch für 4 am Freitag`
    {~r/^\s*(?:\p{L}+ )?(?:Abendessen|Mittagessen|Frühstück|Brunch|Feier|Party|Tisch|Reservierung|Buchung|Zimmer)\K (?:für) (?:\d{1,2}|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf|zwanzig)(?=,? (?:am|um|ab|diesen|nächsten|heute|morgen|übermorgen|Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag|Sonntag)(?!\p{L}))/iu,
     ""},
    # `dienstags & donnerstags`
    {~r/(?<=tags|wochs|abends) ?& ?(?=(?:montags|dienstags|mittwochs|donnerstags|freitags|samstags|sonnabends|sonntags)(?!\p{L}))/iu,
     " und "},
    # `zwischen 9 und 17 Uhr`
    {~r/(?<!\p{L})zwischen (\d{1,2}) und (?=\d{1,2} Uhr(?!\p{L}))/iu, "von \\1 bis "},
    # `jährliche Kosten von 9,99 €/Monat`
    {~r/^\s*(?:\p{L}+ ){0,2}(?:jährliche[nrs]?|Jahreskosten|Jahrespreis) [^\d\n]*\d[\d.,]*\s*(?:Euro|€|[$]|£|[A-Z]{3})?\s*(?:[\/]|pro |im |am |in der )(?:Monat|Woche|Tag|Quartal)\K\s*$/iu,
     " pro Jahr"},
    {~r/^\s*(?:\p{L}+ ){0,2}(?:monatliche[nrs]?|Monatskosten|Monatspreis) [^\d\n]*\d[\d.,]*\s*(?:Euro|€|[$]|£|[A-Z]{3})?\s*(?:[\/]|pro |im |am |in der )(?:Jahr|Woche|Tag|Quartal)\K\s*$/iu,
     " pro Monat"},
    {~r/^\s*(?:\p{L}+ ){0,2}(?:wöchentliche[nrs]?) [^\d\n]*\d[\d.,]*\s*(?:Euro|€|[$]|£|[A-Z]{3})?\s*(?:[\/]|pro |im |am |in der )(?:Jahr|Monat|Tag|Quartal)\K\s*$/iu,
     " pro Woche"},
    # `Monday/Wednesday`, with the names in full by now.
    {~r/(?<=Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag|Sonntag)\/(?=(?:Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag|Sonntag)(?!\p{L}))/iu,
     ", "},
    # `7 Schichten zu je 8 Stunden`
    {~r/(?<!\p{L})zu je(?= \d+(?:,\d+)? (?:Std|Min|Stunden?|Minuten?|Tagen?|Wochen?)(?!\p{L}))/iu,
     "à"},
    # `Nachmittage im Juni` are no month.
    {~r/(?<!\p{L})Vormittage(?= im (?:Januar|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember)(?!\p{L}))/iu,
     "vormittags"},
    {~r/(?<!\p{L})Nachmittage(?= im (?:Januar|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember)(?!\p{L}))/iu,
     "nachmittags"},
    {~r/(?<!\p{L})Abende(?= im (?:Januar|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember)(?!\p{L}))/iu,
     "abends"},
    {~r/(?<!\p{L})(?<!\d )Nächte(?= im (?:Januar|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember)(?!\p{L}))/iu,
     "nachts"},
    # `um 9 Uhr morgen Abend`, whose `morgen` is no morning.
    {~r/(?<!\p{L})(?:um )?(\d{1,2}(?:[:.]\d\d)?(?: Uhr)?) morgen (früh|Vormittag|Mittag|Nachmittag|Abend|Nacht)(?!\p{L})/iu,
     "morgen \\2 um \\1"},
    # `am Montag abends` is one Monday, where `Montag abends` is every one.
    {~r/(?<!\p{L})am (?:Mon|Diens|Donners|Frei|Sams|Sonn)tag\K morgens(?!\p{L})/iu, " Morgen"},
    {~r/(?<!\p{L})am Mittwoch\K morgens(?!\p{L})/iu, " Morgen"},
    {~r/(?<!\p{L})am (?:Mon|Diens|Donners|Frei|Sams|Sonn)tag\K vormittags(?!\p{L})/iu,
     " Vormittag"},
    {~r/(?<!\p{L})am Mittwoch\K vormittags(?!\p{L})/iu, " Vormittag"},
    {~r/(?<!\p{L})am (?:Mon|Diens|Donners|Frei|Sams|Sonn)tag\K mittags(?!\p{L})/iu, " Mittag"},
    {~r/(?<!\p{L})am Mittwoch\K mittags(?!\p{L})/iu, " Mittag"},
    {~r/(?<!\p{L})am (?:Mon|Diens|Donners|Frei|Sams|Sonn)tag\K nachmittags(?!\p{L})/iu,
     " Nachmittag"},
    {~r/(?<!\p{L})am Mittwoch\K nachmittags(?!\p{L})/iu, " Nachmittag"},
    {~r/(?<!\p{L})am (?:Mon|Diens|Donners|Frei|Sams|Sonn)tag\K abends(?!\p{L})/iu, " Abend"},
    {~r/(?<!\p{L})am Mittwoch\K abends(?!\p{L})/iu, " Abend"},
    {~r/(?<!\p{L})am (?:Mon|Diens|Donners|Frei|Sams|Sonn)tag\K nachts(?!\p{L})/iu, " Nacht"},
    {~r/(?<!\p{L})am Mittwoch\K nachts(?!\p{L})/iu, " Nacht"},
    # `Freitag, der 13. abends` is one day.
    {~r/(?<!\p{L})(?:Mon|Diens|Donners|Frei|Sams|Sonn)tag\K,? de[rn](?= \d{1,2}\. ?(?:morgens|früh|vormittags|mittags|nachmittags|abends|nachts|am (?:Morgen|Vormittag|Mittag|Nachmittag|Abend))(?!\p{L}))/iu,
     ","},
    {~r/(?<!\p{L})Mittwoch\K,? de[rn](?= \d{1,2}\. ?(?:morgens|früh|vormittags|mittags|nachmittags|abends|nachts|am (?:Morgen|Vormittag|Mittag|Nachmittag|Abend))(?!\p{L}))/iu,
     ","},
    # The hour of `every Monday at nine 3 times`, apart from what ends the repeat.
    {~r/(?<!\p{L})(?:um|und|bis|vor|nach|ab|von(?! \p{L}+ (?:Uhr )?bis )) (?:eins?|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf|(?:drei|vier|fünf|sech|sieb|acht|neun)zehn|(?:(?:ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun)und)?(?:zwanzig|dreißig|vierzig|fünfzig)|Uhr)(?: (?:eins?|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf|(?:drei|vier|fünf|sech|sieb|acht|neun)zehn|(?:(?:ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun)und)?(?:zwanzig|dreißig|vierzig|fünfzig)|Uhr))*(?<! )\K (?=(?:\d{1,3} (?:Mal|x|Tage|Wochen|Monate|Jahre)|außer|ausgenommen|ab|vom|von|seit|bis(?! \S+(?: \S+)? Uhr| (?:halb|viertel|dreiviertel|\S+ (?:vor|nach)) )|im|während|für \d)(?!\p{L}))/iu,
     ", "},
    # `9 bis 11 bis zum 24. Dezember`
    {~r/(?<!\p{L})(?:von|zwischen) \S+(?: Uhr)? (?:bis|und) \S+(?: Uhr)?\K bis zum (?=\d)/iu,
     " bis "},
    # `20 % Trinkgeld auf 4 Personen` is a share of the bill, and `Trinkgeld auf 85 €` no share.
    {~r/(?:%|Prozent)(?: Trinkgeld)?,? \Kauf (?=(?:\d+|\p{L}+) (?:Personen|Leute|Freunde|Gäste|Köpfe)(?!\p{L}))/iu,
     "aufgeteilt auf "},
    # `um 5 abends`
    {~r/(?<!\p{L})um \d{1,2}\K (?=(?:morgens|früh|vormittags|nachmittags|abends|nachts)(?!\p{L}))/iu,
     " Uhr "},
    # `in den frühen Morgenstunden`
    {~r/(?<!\p{L})in den (?:(?:frühen|späten) )?(?=Morgenstunden(?!\p{L}))/iu, "am "},
    {~r/(?<!\p{L})Morgen\Kstunden(?!\p{L})/iu, ""},
    # `am späten Nachmittag` is a part of the afternoon.
    {~r/(?<!\p{L})(?:spät|früh)e[nrms]? (?=(?:Morgen|Vormittag|Nachmittag|Abend)s?(?!\p{L}))/iu,
     ""},
    # `vor Mittag` is before 12, and `am Mittag` is a part of the day.
    {~r/(?<![\p{L}\p{N}])(?i:vor|nach)(?: dem)? \KMittag(?!\p{L})/u, "12 Uhr"},
    # `um ein Uhr dreißig`
    {~r/(?<!\p{L})um \Kein(?= Uhr (?:\d|\p{L}+(?:zehn|zig|ßig)(?!\p{L})))/iu, "1"},
    # `am Wochenende geschlossen` is every one of them.
    {~r/(?<!\p{L})am Wochenende(?= (?:geschlossen|geöffnet|offen|zu|frei)(?!\p{L}))/iu,
     "an Wochenenden"},
    {~r/(?<!\p{L})(?:geschlossen|geöffnet|offen) \Kam Wochenende(?=\s*$)/iu, "an Wochenenden"},
    {~r/(?<!\p{L})wahrer Mittag(?!\p{L})/iu, "Sonnenhöchststand"},
    {~r/^\s*[Uu]m (?:[01]?\d|2[0-4])\K(?= (?:Frühstück|Mittagessen|Abendessen|Abendbrot|Kaffee|Treffen|Termin|Meeting|Besprechung|Sitzung|Unterricht|Training|Konzert|Kino|Party|Feier|Anruf|Abfahrt|Ankunft)(?!\p{L}))/u,
     " Uhr"},
    # `um 18`, where `um 5 erhöhen` is an amount.
    {~r/^\s*[Uu]m (?:[01]?\d|2[0-4])\K(?=\s*$| in \p{Lu})/u, " Uhr"},
    # So much for each hour, day, week, month or year, said with one word.
    {~r/(?:€|euro|\$) \Kstündlich(?!\p{L})/iu, "pro Stunde"},
    {~r/(?:€|euro|\$) \Ktäglich(?!\p{L})/iu, "pro Tag"},
    {~r/(?:€|euro|\$) \Kwöchentlich(?!\p{L})/iu, "pro Woche"},
    {~r/(?:€|euro|\$) \Kmonatlich(?!\p{L})/iu, "pro Monat"},
    {~r/(?:€|euro|\$) \Kjährlich(?!\p{L})/iu, "pro Jahr"},
    {~r/^\s*\K(?:[Uu]m )?[Mm]ittag(?=\s*$| in (?!(?:der|dem|den|die|das|eine[rmn]?|ein)\s)\p{L}| \p{Lu}[\p{L} ]+ in \p{L})/u,
     "12 Uhr"},
    {~r/(?<!\p{L})(?<!die )nächste(?= (?:\d{1,2}|zwei|drei|vier|fünf|sechs) \p{L}+tage(?!\p{L}))/iu,
     "die nächsten"},
    {~r/(?:erste|zweite)n? \KHälfte(?= (?:des Jahres |von )?\d{4}(?!\d))/iu, "Halbjahr"},
    {~r/^\s*\K(?:wie spät ist es|wie viel uhr ist es|wieviel uhr ist es)(?: jetzt)?(?=\s*\??\s*$)/iu,
     "jetzt"}
  ])

  # Reckon.Tokenizer.HourOrNow

  none(:hour_or_now)

  # Reckon.Tokenizer.Factorials

  table(:factorials_names, "fakultät")

  # Reckon.Tokenizer.FromDay

  none(:from_day_in)
  none(:from_day_in_year)
  table(:from_day_from_now, [["ab"], ["von"]])

  # What may open the line before a weekday that is a week further.
  table(:from_day_openings, ~w(am Am))
  none(:from_day_week_further)

  # How a word begins that places a weekday a week further, `übernächster Montag`.
  table(:from_day_week_prefixes, %{"übernächst" => {:next, :plus}, "vorletzt" => {:last, :minus}})

  none(:from_day_next_to_last)
  none(:from_day_weeks_in)
  none(:from_day_articles)
  none(:from_day_inside)

  # The word between a day and a length before it, `heute vor drei Wochen`.
  table(:from_day_ago, ~w(vor))
  none(:from_day_weeks)

  # Reckon.Tokenizer.HalvedMonths

  table(:halved_months_parts, ~w(hälfte drittel))

  table(:halved_months_positions, ~w(erste ersten zweite zweiten letzte letzten 1. 2.))

  # Reckon.Tokenizer.HolidayNames

  table(:holiday_names_in_year, ["im", "in", "Jahr"])

  table(
    :holiday_names_follows,
    ~w(oder letztes letzten letzter nächstes nächsten nächster dieses diesen dieser im ist war und
      um von zwischen ab fällt auf herum vom für jedes jeden ein
      früh morgens abends morgen vormittag mittag nachmittag abend nacht
      vormittags mittags nachmittags nachts minus plus)
  )

  # Reckon.Tokenizer.Moments

  table(:moments_at, ~w(um))

  none(:moments_hour_articles)
  none(:moments_hour_of_day)
  table(:moments_on, ~w(an am))
  none(:moments_middle_articles)

  # A time with the word for tomorrow, which the date parser takes for the morning.
  table(:moments_tomorrow, ~r/\smorgen$/iu)

  # Reckon.Tokenizer.MoneyPeriods

  table(:money_periods_each, [["im"], ["am"], ["in", "der"], ["in", "dem"]])

  table(:money_periods_times, ~w(mal))

  table(:money_periods_articles, ~w(ein eine einen))

  # Reckon.Tokenizer.MonthDaySpans

  table(
    :month_day_spans_spans,
    ~r/(?<!\p{L})(?:jeden Monat|jeweils)(?<span> (?:vom|von dem) (?<first>\d{1,2})\. bis (?:zum )?(?<last>\d{1,2})\.)(?!\d)/iu
  )

  # Reckon.Tokenizer.OperatorWords

  table(:operator_words_signs, ["negativ"])

  table(
    :operator_words_articles,
    ~w(ein eine einen einem einer der die das den dem etwa rund ungefähr)
  )

  # Reckon.Tokenizer.OutOf

  table(:out_of_words, [["von"]])
  none(:out_of_by)

  # Reckon.Tokenizer.PartsOfDay

  table(:parts_of_day_named, %{})

  table(:parts_of_day_this, ~w(diesen diese))

  table(:parts_of_day_last_night, [~w(letzte nacht)])

  table(:parts_of_day_of, ~w(des vom am von))

  table(:parts_of_day_articles, ~w(dem der))

  table(:parts_of_day_beside, [{~w(nach), :after}, {~w(vor), :before}])

  # A weekday and a part of it in one word, and the parts that have no capital apart from
  # it.
  table(
    :parts_of_day_compound,
    {~r/(?<!\p{L})((?:Mon|Diens|Donners|Frei|Sams|Sonn)tag|Mittwoch|Sonnabend)(früh|morgen|vormittag|mittag|nachmittag|abend|nacht)(s?)(?!\p{L})/iu,
     ~w(früh)}
  )

  # Reckon.Tokenizer.PerThing

  table(:per_thing_joining, ~w(für mal x × * ·))

  # Reckon.Tokenizer.PeriodEdges

  table(:period_edges_edges, %{"anfang" => 1, "beginn" => 1, "ende" => -1})

  table(:period_edges_stretches, %{"mitte" => :middle})

  table(:period_edges_one_word, %{
    "monatsanfang" => {:month, 1},
    "monatsbeginn" => {:month, 1},
    "monatsende" => {:month, -1},
    "quartalsanfang" => {:quarter, 1},
    "quartalsbeginn" => {:quarter, 1},
    "quartalsende" => {:quarter, -1},
    "jahresanfang" => {:year, 1},
    "jahresbeginn" => {:year, 1},
    "jahresende" => {:year, -1}
  })

  table(:period_edges_after_words, "nach")
  none(:period_edges_after_unit)

  # Reckon.Tokenizer.PeriodParts

  table(:period_parts_bridges, ~w(im in des der vom von))

  table(:period_parts_quarters, ["Q"])

  # A week of a month in one word with it, `erste Juniwoche`.
  table(:period_parts_week_of_month, ~r/^(\p{L}+)woche$/iu)

  # The words for a week that is numbered, `KW 10`.
  table(:period_parts_calendar_weeks, ~w(kw kalenderwoche))

  # Reckon.Tokenizer.Places

  table(
    :places_questions,
    {~w(wie viel spät uhr aktuelle uhrzeit zeit ist es jetzt die), ~w(spät uhr uhrzeit zeit)}
  )

  none(:parts_of_day_up_to)

  # Reckon.Tokenizer.Remainders

  table(:remainders_before, "rest")

  # Reckon.Tokenizer.SaidLengths

  none(:said_lengths_plus)
  table(:said_lengths_times, ["mal"])
  table(:said_lengths_divided, ["geteilt durch", "durch"])
  table(:said_lengths_into, ["in"])
  table(:said_lengths_units, ["minuten", "sekunden", "stunden"])
  table(:said_lengths_per, ["pro", "je"])
  table(:said_lengths_distances, ["km", "kilometer"])

  table(:said_lengths_lengths, [
    # `dreiviertel acht` is a quarter to eight.
    {~r/(?<![\p{L}\d] |\p{L})dreiviertel (?=(?:eins|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf|1[0-2]|[1-9])(?![\p{L}\d]|[.,:]\d| (?:Uhr|Stunden?|Liter|Kilo|Tassen?|Prozent|von|mal|plus|minus)(?!\p{L})))/iu,
     "viertel vor "},
    {~r/(?<=\bum |\bab |\bbis |\bgegen |[Mm]orgen |[Hh]eute |tag |tags )dreiviertel (?=(?:eins|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf|1[0-2]|[1-9])(?![\p{L}\d]|[.,:]\d| (?:Uhr|Stunden?|Liter|Kilo|Tassen?|Prozent|von|mal|plus|minus)(?!\p{L})))/iu,
     "viertel vor "},
    {~r/(?<!\p{L})(?:(?:eine[rn]?|1) )?(?:Dreiviertelstunde|drei ?viertel Stunden?|drei Viertelstunden)(?!\p{L})/iu,
     "45 Minuten"},
    {~r/(?<!\p{L})(?<!drei )(?:(?:eine[rn]?|1) )?Viertelstunde(?!\p{L})/iu, "15 Minuten"},
    {~r/(?<=\d)-(?=(?:Stunden|Minuten|Tage|Wochen|Monate|Nächte)-\p{Lu})/u, " "},
    {~r/(?<=\d-Stunden|\d-Minuten|\d-Tage|\d-Wochen|\d-Monate|\d-Nächte)-(?=\p{Lu})/u, " "}
  ])

  # Reckon.Tokenizer.SaidWith

  table(:said_with_each_of, ["à", "a", "von", "zu", "mit"])

  table(:said_with_for, "für")

  table(:said_with_off, ~w(rabatt nachlass skonto))

  table(:said_with_breaks, ~w(pause mittagspause))

  # Reckon.Tokenizer.Sentence

  none(:sentence_numbered)
  none(:sentence_small_a)

  # Reckon.Tokenizer.SeveralPlaces

  table(
    :several_places_asks_time,
    ~r/^(?:wie spät ist es|wie viel uhr ist es|uhrzeit|jetzt) in$/iu
  )

  # Reckon.Tokenizer.SeveralPrices

  table(:several_prices_together, "für")

  table(:several_prices_each, ~w(jeweils je stück))

  table(:several_prices_apart, ~w(
      zwischen unterschied differenz oder je jeweils pro war waren jetzt nun statt vorher nachher
      nicht rückgeld erstattung gutschrift budget limit saldo anzahlung gehalt lohn einkommen
      verdient gespart ausgegeben bezahlt gezahlt schulde übrig reduziert von ab ohne außer
      weniger
    ))

  table(:several_prices_more, ~w(trinkgeld aufschlag zuschlag))

  table(:several_prices_less, ~w(rabatt nachlass skonto ermäßigung))

  table(:several_prices_with, ~w(mit plus zuzüglich))

  # Reckon.Tokenizer.ShortDates

  table(:short_dates_months, %{
    "jan" => "Januar",
    "feb" => "Februar",
    "mrz" => "März",
    "mär" => "März",
    "apr" => "April",
    "jun" => "Juni",
    "jul" => "Juli",
    "aug" => "August",
    "sep" => "September",
    "sept" => "September",
    "okt" => "Oktober",
    "nov" => "November",
    "dez" => "Dezember"
  })

  table(:short_dates_after_day, ~r/(?<=\d\. )(\p{L}{3,4})(?![\p{L}\p{N}])\.?/iu)

  # The months, for a date in figures that has no year.
  table(
    :short_dates_month_names,
    ~w(Januar Februar März April Mai Juni Juli August September Oktober November Dezember)
  )

  # A weekday cut short, and what it needs after it to be read as one.
  table(
    :short_dates_weekdays,
    {~r/(?<![\p{L}\p{N}])((?:Mo|Di|Mi|Do|Fr|Sa|So)),?(?= \d{1,2}\. ?\p{L})/u, ".,"}
  )

  # Reckon.Tokenizer.SmallChange

  table(:small_change_hundredths, %{
    "cent" => [:EUR | ~w(USD EUR AUD CAD NZD SGD HKD)a],
    "cents" => [:EUR | ~w(USD EUR AUD CAD NZD SGD HKD)a],
    "rappen" => [:CHF]
  })

  # Reckon.Tokenizer.Spelled

  table(
    :spelled_shared_by,
    ~r/(?:(?<!\p{L})(?:auf|ver)?(?:ge)?teilt\s+(?:durch|auf|unter|in)|[\d€]\s*durch)\s+$/iu
  )

  none(:small_change_thousands)
  none(:small_change_everyday)

  table(:spelled_ways_next, ~r/^\s+(?:aufteilen|verteilen|aufgeteilt|verteilt)(?!\p{L})/iu)

  table(:spelled_between, ~w(von auf bei zu für in bis nach ab vor ohne seit gegen und oder))
  none(:spelled_clock_before)

  # Half an hour before the one that follows, `halb 10`.
  table(:spelled_half_to, ~w(halb))
  none(:spelled_hundreds)

  # Reckon.Tokenizer.SpokenSums

  table(:spoken_sums_before, %{
    "doppelt" => 2,
    "zweimal" => 2,
    "dreimal" => 3,
    "viermal" => 4,
    "fünfmal" => 5,
    "zehnmal" => 10,
    "das doppelte von" => 2,
    "doppelt so viel wie" => 2,
    "dreimal so viel wie" => 3,
    "verdopple" => 2,
    "das dreifache von" => 3,
    "verdreifache" => 3,
    "quadratwurzel aus" => :root,
    "quadratwurzel von" => :root,
    "wurzel aus" => :root,
    "quadrat von" => {:power, 2},
    "sqrt" => :root,
    "√" => :root
  })

  table(:spoken_sums_after_number, %{
    "zum quadrat" => {:power, 2},
    "im quadrat" => {:power, 2},
    "quadriert" => {:power, 2}
  })

  table(:spoken_sums_verbs, [
    {~w(teile teilen aufteilen verteile), ~w(durch auf unter zwischen), :divide},
    {~w(erhöhe erhöhen), ~w(um), :plus},
    {~w(verringere reduziere senke), ~w(um), :minus}
  ])

  table(:spoken_sums_unanswered, [
    "welcher tag des jahres",
    "kalenderwoche am",
    "kw am",
    "schaltjahr",
    "plus oder minus",
    "sin",
    "cos",
    "tan",
    "sinus",
    "kosinus",
    "tangens",
    "betrag von",
    "ln",
    "kubikwurzel",
    "logarithmus",
    "log",
    "als dezimalzahl",
    "als bruch"
  ])

  table(:spoken_sums_unasked, ["welche kalenderwoche", "welche woche"])

  table(:spoken_sums_holidays, ~w(weihnachten ostern pfingsten silvester ramadan))

  table(:spoken_sums_left_over, ~w(übrig))

  # Reckon.Tokenizer.TimesThere

  table(:times_there_there, ~w(in))

  # Reckon.Tokenizer.ToldSums

  table(:told_sums_told, [
    {~w(addiere addieren), ~w(und zu mit), :plus},
    {~w(subtrahiere subtrahieren ziehe zieh), ~w(von), {:turned, :minus}},
    {~w(multipliziere multiplizieren), ~w(mit und), :times},
    {~w(teile dividiere teilen dividieren), ~w(durch), :divide}
  ])

  table(:spoken_sums_plus_minus, {~w(plus), ~w(minus)})
  none(:spoken_sums_decade_articles)
  none(:spoken_sums_there_is_left)
  table(:told_sums_compared, %{"mehr als" => :plus, "weniger als" => :minus})

  # Reckon.Trip

  none(:trip_counted_from)

  # Reckon.Tokenizer.UnreadSums

  table(:unread_sums_rounding, ~w(runde runden gerundet aufgerundet abgerundet))

  table(:unread_sums_halves, ~w(hälfte))

  table(:unread_sums_over, ~w(über))

  table(:unread_periods_yearly, ~w(jährlich vierteljährlich monatlich wöchentlich))
  table(:unread_sums_added, ~w(plus minus zzgl zuzüglich abzüglich))

  table(:unread_sums_in_price, [])

  table(:unread_sums_growing, ~w(verdoppeln verdoppelt verdreifachen))

  # Reckon.Tokenizer.WayThere

  table(:way_there_to, ["nach"])

  # Reckon.Tokenizer.WrittenOrdinals

  none(:written_ordinals_suffixes)
  none(:written_ordinals_tens)

  table(:written_ordinals_of_a_date, [
    # `Freitag, der dreizehnte`
    {~r/(?:Mon|Diens|Donners|Frei|Sams|Sonn)tag,? de[rnm] (?<day>(?<ordinal>\p{L}+))(?=\s*(?:$|[,;?!)]|(?:um|von|bis|ab|und)(?!\p{L})))/iu,
     "."},
    # `vom ersten bis dritten Juli`
    {~r/(?<!\p{L})vom (?<day>(?<ordinal>\p{L}+))(?= bis (?:zum )?(?:\p{L}+|\d{1,2}\.) (?:Januar|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember)(?!\p{L}))/iu,
     "."},
    {~r/(?<!\p{L})vom (?:\p{L}+|\d{1,2}\.) bis (?:zum )?(?<day>(?<ordinal>\p{L}+))(?= (?:Januar|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember)(?!\p{L}))/iu,
     "."},
    {~r/(?<!\p{L})jede[nmrs] (?<day>(?<ordinal>\p{L}+)) (?:Januar|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember)(?!\p{L})/iu,
     "."},
    # `am Fünfzehnten` and `am fünften jedes Monats`
    {~r/(?<!\p{L})(?:am|jeden|zum|vom) (?<day>(?<ordinal>\p{L}+))(?=\s*(?:$|[,;?!)]|(?:jede[ns]|des|eines jeden) Monats(?!\p{L})|(?:um|von|bis)(?!\p{L})))/iu,
     "."}
  ])

  none(:written_ordinals_of_number)

  # The ending of a weekday in the plural, `Montage` and `Montagen`.
  table(:occasions_plural_ending, ~r/(?<=tag|woch|abend)en?$/u)

  # Days of a month one after another: what opens them, how each ends, by its number or
  # as the rest do, and what joins them.
  table(:month_day_spans_written, {" am ", %{}, ".", " und "})

  none(:weekday_on_day_at)

  # The articles between a weekday and its date, which has a comma whatever it is of.
  table(:weekday_on_day_articles, ~w(der den dem))

  # The units that Reckon has and CLDR has not, as an amount of each is written.
  table(:own_units_written, %{
    "metric-horsepower" => %{one: "{0} PS", other: "{0} PS"},
    "zentner" => %{one: "{0} Zentner", other: "{0} Zentner"}
  })

  none(:said_as)

  none(:compared_of_whole)

  none(:how_many_numbers_of)

  none(:countdown_numbers_of)

  none(:nested_weekday_ends)

  none(:hourly_apart_after)

  none(:hourly_after_apart)

  none(:kinds_every_other_in_one_word)

  none(:kinds_last)

  none(:lasting_apart)

  none(:year_days_until_after)

  none(:times_of_day_until_after)

  none(:unread_ends)

  none(:unread_period_ends)

  none(:beside_days_in_one_word)

  none(:bare_days_links)

  none(:city_names_now)

  none(:every_period_in_one_word)

  none(:everyday_units_spoons)

  none(:halved_months_in_one_word)

  none(:holiday_names_beside_a_day)

  none(:moments_until_after)

  none(:moved_dates_from)

  none(:moved_dates_every)

  none(:operator_words_sources)

  none(:operator_words_objects)

  none(:operator_words_people)

  none(:operator_words_counters)

  none(:period_days_in_one_word)

  none(:period_days_ends)

  none(:period_parts_weeks_counted)

  none(:places_now)

  none(:places_asking)

  none(:several_prices_counters)

  none(:several_times_after)

  none(:stated_tax_added)

  none(:times_each_speeds)

  none(:times_there_joiners)

  none(:times_there_from)

  table(:unread_periods_days, ~w(feiertage feiertags))
  none(:unread_periods_every_day)

  none(:wages_every)

  none(:left_out_until_after)

  none(:told_sums_verbs)

  none(:told_sums_compared_with)

  none(:period_parts_halves_in_one_word)

  none(:period_ends_after)

  none(:period_ends_every)

  none(:remaining_asked)

  none(:day_question_after)

  none(:phases_parted)

  none(:calendar_fact_polite)

  none(:countdown_marks)

  none(:occasions_asked)

  table(:week_last_in_a_word, ["woche"])

  none(:counted_unit_and_every)

  none(:year_days_month_mark)

  none(:remaining_question)

  none(:scanner_day_mark)

  none(:time_range_halves)

  none(:nested_weekday_before_time)

  none(:segments_repaired)

  none(:asked_units_counters)

  none(:asked_units_hours)

  table(
    :holiday_names_traditions,
    ~r/^(?:chinesisch|jüdisch|islamisch|muslimisch|persisch|iranisch|hinduistisch|thailändisch|tibetisch|vietnamesisch|koreanisch|äthiopisch|orthodox|griechisch|russisch|serbisch|ukrainisch|koptisch|armenisch|julianisch|östlich|amerikanisch|kanadisch|britisch|englisch|französisch|schweizer|österreichisch|deutsch|mexikanisch|indisch)(?:e[nmrs]?)?$/iu
  )

  none(:holiday_names_no_noun)

  none(:kilo_word)

  none(:moved_dates_lasting)

  table(:operator_words_no_dash, ["weniger"])

  none(:operator_words_of_joined)

  none(:out_of_in_a_word)

  none(:parts_of_day_short_weekday)

  none(:parts_of_day_beside_days)

  none(:remainders_after)

  none(:said_lengths_asked)

  none(:several_days_another)

  none(:several_days_more)

  none(:several_days_weekdays)

  none(:several_places_asked)

  none(:shares_between)

  table(:time_of_day_clock_hours, ["Uhr", "uhr"])

  none(:time_of_day_no_hour)

  none(:times_each_degrees)

  none(:unread_sums_until)

  none(:weekday_on_day_last)

  none(:clock_marks)

  none(:named_values_beside)

  none(:holidays_unlisted)

  table(:clock_words_times, ~w(mal))

  table(:clock_words_runs_on, ["bis"])

  table(:clock_words_runs_to, ["bis"])

  none(:clock_words_runs_to_after_time)

  none(:clock_words_runs_to_joined)

  none(:clock_words_no_hour_after)

  table(:clock_words_hour_written, [" Uhr"])

  table(:clock_words_joining_hours, ["bis", "und"])

  none(:clock_words_month_before)

  none(:clock_words_far_hour)

  none(:clock_words_today_after)

  none(:clock_words_past_midnight)

  none(:clock_words_part_of)

  none(:clock_words_ends_in_a_word)

  none(:clock_words_begins_a_word)

  none(:clock_words_hours_after)

  none(:clock_words_range_joining)

  none(:clock_words_range_opening)

  none(:clock_words_and_hour)

  none(:scanner_year_mark)

  none(:scanner_month_mark)

  none(:time_range_hour)

  none(:time_range_no_measure)

  table(:several_days_time_before, ["um"])

  table(:several_days_time_marks, ["uhr"])

  none(:scanner_after_month)

  none(:scanner_before_month)

  none(:scanner_after_year)

  none(:scanner_time_in_a_run)

  table(:compared_percent, ~w(prozent))

  table(:span_many, ["wie viele", "wieviele"])

  table(:span_long, ["wie lange"])

  table(:span_time, ~w(zeit))

  none(:span_shared_rise)

  none(:clock_words_hour_articles)

  none(:clock_words_range_articles)

  none(:clock_words_runs_to_short)

  none(:clock_words_minutes_after)

  none(:clock_words_day_articles)

  none(:clock_words_distance_from)

  none(:clock_words_not_alone)

  none(:clock_words_is_time)

  none(:clock_words_counted_from)

  none(:clock_words_at_place)

  none(:clock_words_after_place)

  none(:clock_words_to_place)

  none(:clock_words_to_now)

  none(:clock_words_now)

  none(:clock_words_before_a_length)

  none(:clock_words_hour_of_place)

  none(:clock_words_this_day)

  none(:nested_weekday_date_articles)

  table(:recurrence_next_workday, ~w(nächste nächster nächsten))

  none(:distance_in_a_word)

  table(:kinds_weekday_articles, ~w(der den dem))

  table(:left_out_in, ~w(im))
  none(:ago)

  # Reckon.Tokenizer.ClockDays

  table(:clock_days, %{
    at: " um ",
    amounts: %{"viertel" => 15, "halb" => -30, "dreiviertel" => -15},
    bare?: false,
    turned:
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<range>(?:(?:von|zwischen) )?(?:(?:Viertel|\d{1,2}|fünf|zehn|zwanzig|fünfundzwanzig)(?: Minuten)? (?:nach|vor) (?:\d{1,2}|eins|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf)(?: Uhr)?|(?:halb|dreiviertel) (?:\d{1,2}|eins|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf)(?: Uhr)?|(?:\d{1,2}|eins|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf) Uhr (?:\d\d|zehn|fünfzehn|zwanzig|dreißig|vierzig|fünfundvierzig|fünfzig)|(?:\d{1,2}|eins|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf)(?::\d\d)?(?: ?(?:Uhr|h))?) ?(?:bis|und|[-–—]) ?(?:(?:Viertel|\d{1,2}|fünf|zehn|zwanzig|fünfundzwanzig)(?: Minuten)? (?:nach|vor) (?:\d{1,2}|eins|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf)(?: Uhr)?|(?:halb|dreiviertel) (?:\d{1,2}|eins|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf)(?: Uhr)?|(?:\d{1,2}|eins|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf) Uhr (?:\d\d|zehn|fünfzehn|zwanzig|dreißig|vierzig|fünfundvierzig|fünfzig)|\d{1,2}(?::\d\d)?(?: ?(?:Uhr|h))?)),? (?<day>(?:Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag|Sonnabend|Sonntag)(?:(?:, | und )(?:Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag|Sonnabend|Sonntag))+|(?:am )?(?:(?:nächsten |kommenden |letzten |diesen )?(?:Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag|Sonnabend|Sonntag)(?: ?(?:früh|Morgen|Vormittag|Mittag|Nachmittag|Abend|Nacht))?|\d{1,2}\. (?:Januar|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember)(?: 20\d\d)?)|(?:heute|morgen|übermorgen|gestern)(?: (?:früh|Morgen|Vormittag|Mittag|Nachmittag|Abend|Nacht))?)(?=\s*(?:$|[,;.!?)](?!\s*de[nr] \d))| (?:in|für|mit|bei)(?!\p{L}))/iu,
    ends:
      ~r/(?<!\p{L})(?:bis|und|[-–—])\s+\K(?<hour>\d{1,2}|eins|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf)(?: Uhr)?(?![\p{L}\p{N}:.-]| ?[%$€£¥]| (?:Uhr )?(?:früh|morgens|vormittags|mittags|nachmittags|abends|nachts)(?!\p{L}))/iu,
    starts:
      ~r/(?:^\s*|(?<!\p{L})(?:(?:von|zwischen) |(?:Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag|Sonntag|heute|morgen|gestern),? ))\K(?<hour>\d{1,2}|eins|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf)(?: Uhr)?(?= (?:bis|und) )/iu,
    ranges: [
      ~r/(?<!\p{L})(?:von|zwischen|bis|und|[-–—])\s+\K(?<amount>Viertel|\d{1,2}|fünf|zehn|zwanzig|fünfundzwanzig)(?: Minuten)? (?<way>nach|vor) (?<hour>\d{1,2}|eins|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf)(?: Uhr)?(?![\p{L}\p{N}:.-]| ?%)/iu,
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<amount>Viertel|\d{1,2}|fünf|zehn|zwanzig|fünfundzwanzig)(?: Minuten)? (?<way>nach|vor) (?<hour>\d{1,2}|eins|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf)(?: Uhr)?(?= ?(?:bis|und|[-–—])(?!\p{L}))/iu,
      ~r/(?<!\p{L})(?:von|zwischen|bis|und|[-–—])\s+\K(?<amount>halb|dreiviertel) (?<hour>\d{1,2}|eins|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf)(?: Uhr)?(?![\p{L}\p{N}:.-]| ?%)/iu,
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<amount>halb|dreiviertel) (?<hour>\d{1,2}|eins|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf)(?: Uhr)?(?= ?(?:bis|und|[-–—])(?!\p{L}))/iu,
      ~r/(?<!\p{L})(?:von|zwischen|bis|und|[-–—])\s+\K(?<hour>\d{1,2}|eins|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf) Uhr (?<amount>\d\d|zehn|fünfzehn|zwanzig|dreißig|vierzig|fünfundvierzig|fünfzig)(?![\p{L}\p{N}:.-]| ?%)/iu,
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<hour>\d{1,2}|eins|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf) Uhr (?<amount>\d\d|zehn|fünfzehn|zwanzig|dreißig|vierzig|fünfundvierzig|fünfzig)(?= ?(?:bis|und|[-–—])(?!\p{L}))/iu
    ],
    patterns: [
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<!bis |und |bis um |und um |[-–—] )(?:um )?(?<amount>Viertel|\d{1,2}|fünf|zehn|zwanzig|fünfundzwanzig)(?: Minuten)? (?<way>nach|vor) (?<hour>\d{1,2}|eins|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf)(?: Uhr)?,? (?<day>(?:Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag|Sonnabend|Sonntag)(?:(?:, | und )(?:Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag|Sonnabend|Sonntag))+|(?:am )?(?:(?:nächsten |kommenden |letzten |diesen )?(?:Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag|Sonnabend|Sonntag)(?: ?(?:früh|Morgen|Vormittag|Mittag|Nachmittag|Abend|Nacht))?|\d{1,2}\. (?:Januar|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember)(?: 20\d\d)?)|(?:heute|morgen|übermorgen|gestern)(?: (?:früh|Morgen|Vormittag|Mittag|Nachmittag|Abend|Nacht))?)(?=\s*(?:$|[,;.!?)](?!\s*de[nr] \d))| (?:in|für|mit|bei)(?!\p{L}))/iu,
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<!bis |und |bis um |und um |[-–—] )(?:um )?(?<amount>halb|dreiviertel)(?<way>) (?<hour>\d{1,2}|eins|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf),? (?<day>(?:Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag|Sonnabend|Sonntag)(?:(?:, | und )(?:Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag|Sonnabend|Sonntag))+|(?:am )?(?:(?:nächsten |kommenden |letzten |diesen )?(?:Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag|Sonnabend|Sonntag)(?: ?(?:früh|Morgen|Vormittag|Mittag|Nachmittag|Abend|Nacht))?|\d{1,2}\. (?:Januar|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember)(?: 20\d\d)?)|(?:heute|morgen|übermorgen|gestern)(?: (?:früh|Morgen|Vormittag|Mittag|Nachmittag|Abend|Nacht))?)(?=\s*(?:$|[,;.!?)](?!\s*de[nr] \d))| (?:in|für|mit|bei)(?!\p{L}))/iu,
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<!bis |und |bis um |und um |[-–—] )(?:um )?(?<hour>\d{1,2}|eins|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn|elf|zwölf) Uhr (?<amount>\d\d|zehn|fünfzehn|zwanzig|dreißig|vierzig|fünfundvierzig|fünfzig),? (?<day>(?:Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag|Sonnabend|Sonntag)(?:(?:, | und )(?:Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag|Sonnabend|Sonntag))+|(?:am )?(?:(?:nächsten |kommenden |letzten |diesen )?(?:Montag|Dienstag|Mittwoch|Donnerstag|Freitag|Samstag|Sonnabend|Sonntag)(?: ?(?:früh|Morgen|Vormittag|Mittag|Nachmittag|Abend|Nacht))?|\d{1,2}\. (?:Januar|Februar|März|April|Mai|Juni|Juli|August|September|Oktober|November|Dezember)(?: 20\d\d)?)|(?:heute|morgen|übermorgen|gestern)(?: (?:früh|Morgen|Vormittag|Mittag|Nachmittag|Abend|Nacht))?)(?=\s*(?:$|[,;.!?)](?!\s*de[nr] \d))| (?:in|für|mit|bei)(?!\p{L}))/iu
    ]
  })

  none(:times_of_day_from_hour)

  none(:unread_day_articles)

  none(:time_range_of_month)

  table(:zone_question_openings, ["der", "die", "wie viele"])

  none(:day_before_yesterday)

  table(:about_portion, ~w(auf))

  none(:bare_days_to)

  none(:day_ranges_unlike_to)

  none(:everyday_units_by)

  none(:moments_of_the_day)

  table(:parts_of_day_at, ~w(um))

  none(:period_edges_to_the_end)

  table(:period_edges_articles, ~w(das dem))

  none(:placed_weekdays_year)

  none(:places_into)

  none(:relative_months_coming)

  table(:remainders_between, ~w(modulo))

  table(:scales_before_symbol, %{"Mio" => 1_000_000, "Mrd" => 1_000_000_000})

  table(:sentence_before_time, ~w(um halb nach vor))

  table(:sentence_at_time, ~w(um halb))

  table(:several_days_this, ["diese[nrs]?"])

  table(:spelled_sign, ~w(minus negativ))

  none(:spelled_before_also_words)
  none(:spelled_also_words)

  none(:spelled_into)

  none(:spelled_hundred_alone)

  none(:time_of_day_hours_after_at)

  none(:times_each_every)

  none(:uncounted_one_or_more)

  table(:unread_sums_bases, ~w(hexadezimal binär oktal dezimal römisch worten))

  none(:wages_per)

  none(:wages_of_each)

  table(:written_ordinals_genitives, ~w(des im))

  table(:compared_adjectives, ~w(prozentuale prozentualer))

  none(:compared_elided_article)

  none(:notes_out)

  none(:countdown_nights)

  none(:ordinal_suffixes)

  none(:ordinal_suffixes_of_a_day)

  none(:counted_weekends)

  none(:the)

  none(:scanner_of_a_month)

  none(:scanner_era_next)

  none(:scanner_eras)

  none(:scanner_eras_last)

  none(:sentence_era)

  none(:spans_until)

  none(:split_words)

  none(:split_ways)

  none(:one_and_people)

  none(:number_signs)

  none(:city_names_clock)

  # Cities whose names are words of the language too, with no accents. In small letters
  # they are the word: `6pm essen`.
  table(
    :city_words,
    ~w(baden bam bergen bose center delta essen hagen halle hub kiel klang leiden man mang mobile nice oral orange posen resolute rosetta russe sale siegen singen split troll ulm van worms)
  )

  none(:moments_now)

  none(:money_periods_adverbs)

  none(:out_of_plainly)

  none(:period_parts_middle)

  none(:short_dates_before_day)

  none(:spelled_qualifiers)

  none(:spelled_to_hour)

  none(:spoken_sums_weekdays)

  none(:scanner_at)

  none(:sky_day_ago)

  table(:telling_words, ~w(
    der die das den dem des ein eine einen einem einer ist sind war wie viel viele was welche mein meine mit für von aus bei zum zur ins im amerikanische amerikanischen britische britischen kanadische kanadischen schweizer frühling sommer herbst winter
  ))
end
