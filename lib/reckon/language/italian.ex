defmodule Reckon.Language.Italian do
  @moduledoc false

  use Reckon.Language, code: :it

  traits(
    so: [
      :weekdays_alike_in_plural,
      :for_is_times,
      :hour_of_a_place,
      :bare_day_numbers,
      :weeks_of_eight_days,
      :article_for_every,
      :opened_plurals,
      :marked_ordinals,
      :millions_of,
      :from_and_to_with_articles,
      :one_word_for_to_and_at,
      :decade_after_years,
      :quarter_in_t,
      :a_begins_a_sentence
    ],
    not_so: [
      :day_before_number,
      :hours_in_words,
      :particles,
      :unspaced,
      :kanji,
      :capital_nouns,
      :ordinal_days,
      :morning_is_tomorrow,
      :hours_set_apart,
      :half_day_clock,
      :metric_horsepower,
      :english_units,
      :plural_in_s,
      :month_before_day,
      :side_before_day,
      :am_and_pm,
      :hour_in_h,
      :ordinals_with_point,
      :on_is_am,
      :point_after_at,
      :times_in_one_word,
      :edge_after_period,
      :edge_has_of,
      :day_and_length,
      :day_and_weeks,
      :day_in_a_length,
      :genitive_periods,
      :elided_articles
    ]
  )

  # The words that phrases are held together with.

  table(:link_between, ~w(tra fra))
  table(:link_and, ~w(e ed))
  table(:link_and_or, ~w(e ed o))
  table(:plural_articles_after_every, ~w(i gli le))
  table(:plural_articles, ~w(i gli le))
  table(:day_numbers_articles, ~w(la le l'))
  table(:distance_joining, ~w(e ed))
  table(:hourly_at, ~w(alle all' le))
  table(:link_any, ~w(e ed o))
  table(:left_out_articles, ~w(il l' lo))
  table(:span_to, ~w(a al all' alla ad))
  table(:compared_around, ~w(da di del della dell' la il l' un una in a su come per))
  table(:listed_of, ~w(di del dei tra fra da))
  table(:span_both, ~w(e ed))
  table(:span_articles, ~w(il la l' l’ lo))
  table(:clock_words_before_hour, ~w(meno))
  table(:countdown_there_are, ~w(ci sono che))
  table(:nested_weekday_articles, ~w(il lo la l' di del dell'))
  table(:nested_weekday_contracted, ~w(di del dell'))
  table(:bounds_links, ~w(e ed))
  table(:day_numbers_links, ~w(e ed o))
  table(:day_numbers_articles_of_day, ~w(il l'))
  table(:day_numbers_plurals_and_articles, ~w(i gli il l'))
  table(:day_numbers_of_the, ~w(del dell' di))
  table(:day_numbers_to, ~w(a al all'))
  table(:day_parts_links, ~w(e ed o))
  none(:day_parts_between_days)
  table(:day_parts_whole_days, ~w(weekend))
  table(:day_parts_working_week, ~w(settimana))
  none(:day_parts_bounding)
  table(:days_away_articles, ~w(i gli le))
  table(:days_away_lengths, ~w(per durante))
  table(:days_away_the, ~w(il la l' lo))
  table(:habits_at, ~w(alle all' le))
  table(:habits_articles, ~w(i gli le))
  table(:habits_on, ~w(il l' la))

  table(
    :habits_around,
    ~w(alle all' di del della dell' le la il in a al nel nella dal dalle durante)
  )

  none(:hourly_half_hours)
  none(:hourly_articles)
  table(:kinds_before_a_day, ~w(il la l' i le gli))
  table(:kinds_of, ~w(di del della dell'))

  table(
    :left_out_opening,
    ~w(il lo la l' i gli le in a al nel nei del di dal dall' da tra fra per durante)
  )

  table(:left_out_links, ~w(e ed o))
  table(:left_out_until, ~w(fino))
  table(:left_out_from, ~w(da dal dall' del))
  table(:left_out_of, ~w(di del dell' ogni il mese))
  table(:left_out_edges, %{"primi" => 1, "prime" => 1, "ultimi" => -1, "ultime" => -1})
  none(:left_out_both)
  table(:left_out_several, ~w(due tre quattro))
  table(:left_out_times, ~w(volte volta))
  table(:shared_month_links, ~w(e ed o a al all' ad))
  table(:times_of_day_at, ~w(alle all' a ore))
  table(:times_of_day_from, ~w(da dal dalle dall' dalla tra fra))
  table(:times_of_day_to, ~w(a al alle all' alla fino))
  table(:times_of_day_at_or_to, ~w(a al alle all' alla))
  table(:times_of_day_one_end, ~w(fino entro))
  table(:times_of_day_sides, %{before: ~w(prima fino entro), after: ~w(dopo)})
  table(:sky_times_at, ~w(a al all' alla il la l' durante))
  table(:times_of_day_sides_after, %{before: [], after: []})

  table(:day_hours_until, ~w(fino))

  table(:times_of_day_open, [
    ["a", "partire", "da"],
    ["a", "partire", "dalle"],
    ["a", "partire", "dall'"],
    ["a", "partire", "dalla"],
    ["da"],
    ["dal"],
    ["dalle"],
    ["dall'"],
    ["dalla"]
  ])

  table(:times_of_day_side_of, ~w(di delle dell' della le l' la))
  table(:times_of_day_nearly, ~w(poco subito appena non))
  table(:times_of_day_of_place, ~w(ora di))
  table(:unread_articles, ~w(il l' la lo))
  table(:year_days_links, ~w(e ed o))
  table(:year_days_opening, ~w(il l' la del dell' dal dall' di da tra fra))
  table(:relative_at, ~w(alle all' le))
  table(:relative_not_on_a_day, ~w(a al fino prima dopo da dal))
  none(:tokenizer_not_inches)
  none(:tokenizer_time_of_city)
  table(:around_amounts_of_things, ~w(di))
  table(:around_amounts_linking, ~w(di del))
  table(:bare_days_another_article, ~w(il la l' ogni ciascun))
  table(:everyday_units_converting, ~w(a come fino))
  table(:factorials_articles, ~w(il la))
  table(:moments_until, ~w(fino entro a al alle all'))
  table(:moments_only_until, ~w(fino entro))
  table(:moments_from, ~w(da dal dalla dall' dalle del))
  table(:moments_articles, ~w(il lo la l' i gli le))
  table(:operator_words_no_sign, ~w(al all' il lo la di o e ed))
  table(:parts_of_day_until, ~w(fino))
  table(:per_thing_signs, ~w(per))
  table(:places_articles, ~w(il lo la l' i gli le))
  table(:said_with_heads, ~w(testa))
  table(:said_with_no_thing, ~w(più meno))
  table(:said_with_less, ~w(meno))
  table(:said_with_with, ~w(con))
  table(:said_with_linking, ~w(di del))
  table(:several_days_articles, ~w(il l' lo la i gli le))
  table(:several_places_beside, ~w(a ad in il la l' lo di del dell' al alle))
  table(:several_times_for, ~w(per durante))
  table(:several_times_beside, ~w(il l' lo la di del dell' in a al alle all' le))
  table(:small_change_bare, ~w(e))
  table(:small_change_joining, ~w(e ed con))
  table(:span_years_articles, ~w(il l'))
  table(:span_years_links, ~w(e ed o))
  table(:spoken_sums_until, ~w(fino))
  table(:spoken_sums_no_span, ~w(in come prima))
  table(:stated_tax_plus, ~w(più))
  table(:taken_numbers_people, ~w(persone invitati ospiti bambini adulti))
  table(:unknown_targets_working, ~w(lavorativi lavorativo feriali feriale))
  none(:unknown_targets_working_days)
  table(:times_each_each, ~w(ciascuno ciascuna cadauno cadauna))
  table(:city_names_differences, ~w(fuso orario oraria))
  table(:scanner_era, {~r/(?<=\d\s)([ad]\.)\s+C\.$/u, "\\1C."})
  table(:stated_tax_linking, ~w(di del al))
  table(:times_there_on, ~w(il l'))
  table(:told_sums_onto, ~w(a al))
  table(:way_there_counted_from_now, ~w(tra fra in))

  # Reckon.Compared

  table(:compared_targets, [
    "in percentuale",
    "come percentuale",
    "in per cento",
    "in %",
    "come %"
  ])

  table(:compared_questions, [
    "che percentuale è",
    "che percentuale sono",
    "quale percentuale è",
    "quale percentuale sono",
    "che percentuale rappresenta"
  ])

  table(:compared_parts, ["/", "di", "su", "diviso", "diviso per"])
  table(:compared_rises, ~w(variazione aumento incremento crescita))
  table(:compared_falls, ~w(diminuzione riduzione calo))
  table(:compared_differences, ["differenza tra", "differenza fra"])

  # Reckon.HowMany

  table(:how_many_holding, [
    "in",
    "a",
    "ad",
    "nel",
    "nell'",
    "ha",
    "sono in",
    "ci sono in",
    "ci sono a",
    "ci sono nel"
  ])

  table(:how_many_equal, ~w(sono è))
  table(:how_many_one, ~w(un una uno))
  none(:how_many_trailing)

  # Reckon.Inversion

  table(:inversion_proportions, ["come"])

  # Reckon.Lexicon

  table(:lexicons, %{
    to: ["in", "a"],
    per: ["per"],
    after: ["dopo", "tra", "fra"],
    before: ["prima", "fa"],
    of: ["di"],
    intersect: ["e", "∩"]
  })

  table(:never_ordinals, ~w(prima))

  table(:recurrence, %{
    # `ogni lunedì`, `tutti i lunedì`, `tutte le domeniche`.
    every: ["ogni", "tutti", "tutte", "tutti i", "tutti gli", "tutte le", "ciascun"],
    intervals: %{},
    exceptions: %{
      before: [
        "tranne",
        "eccetto",
        "salvo",
        "escluso",
        "esclusa",
        "a eccezione di",
        "a eccezione del",
        "a eccezione della",
        "a eccezione dell'",
        "a eccezione dei",
        "a eccezione delle",
        "ad eccezione di",
        "ad eccezione del",
        "ad eccezione della",
        "ad eccezione dell'",
        "ad eccezione dei",
        "ad eccezione delle",
        "fatta eccezione per",
        "a parte",
        "esclusi",
        "escluse",
        "ma non"
      ],
      maybe: ["meno"]
    },
    links: %{
      join: ["e", "ed", "o", "il", "la", "l'", "i", "gli"],
      span: ["a", "al", "all'", "alla", "fino"]
    },
    bounds: %{
      from: ["da", "dal", "dall'", "dalla", "dalle", "da quando"],
      pair: ["tra", "fra"],
      after: ["dopo"],
      before: ["prima di", "prima del", "prima dell'", "prima della", "prima delle", "entro"],
      until: ["fino"],
      through: ["fino la fine di", "fino la fine del", "fino la fine dell'", "fino fine"],
      to: ["a", "al", "all'", "alle", "ad", "fino"],
      skip: ["il", "la", "le", "l'", "lo"]
    },
    weekday: ["lavorativo", "lavorativi", "feriale", "feriali"],
    day_of_week: [["giorno", "settimana"], ["che", "giorno", "è"], ["che", "giorno", "era"]],
    what: ["che", "quale", "quanto"],
    how_many: ["quanti", "quante"],
    ordinals: %{
      "ultima" => -1,
      "ultimo" => -1,
      "penultima" => -2,
      "penultimo" => -2
    }
  })

  table(:aggregates, %{
    sum: ["somma", "subtotale", "totale"],
    average: ["media"],
    median: ["mediana"],
    count: ["conteggio", "numero"],
    minimum: ["min", "minimo"],
    maximum: ["max", "massimo"]
  })

  table(:subtotals, ["subtotale"])

  table(:sky, %{
    sunrise: ["alba", "sorgere del sole", "levata del sole", "sorge il sole"],
    sunset: ["tramonto", "tramonto del sole", "calar del sole", "tramonta il sole"],
    moonrise: ["sorgere della luna", "levata della luna"],
    moonset: ["tramonto della luna"],
    solar_noon: ["culminazione del sole"],
    moon_phase: ["fase lunare", "fase della luna"],
    golden_hour: ["ora dorata della sera", "ora dorata"],
    morning_golden_hour: ["ora dorata del mattino", "ora dorata della mattina"],
    daylight: [
      "durata del giorno",
      "lunghezza del giorno",
      "durata della giornata",
      "ore di luce"
    ]
  })

  table(:trip, %{
    opens: ["viaggio"],
    ends: ["fine", "termina", "finisce"],
    stays: ["notte", "notti", "giorno", "giorni"],
    at: ["a"]
  })

  table(:taxes, ["iva", "vat"])

  table(:uncertainty, %{
    within: ["nel", "durante"],
    approximate: ["circa", "verso", "verso il", "intorno al", "attorno al"],
    before_era: ["a.c.", "ac", "a.e.v.", "bc"]
  })

  table(:finance, %{
    repayment: ["rata", "rate", "mensilità", "pagamento", "ammortamento"],
    loans: ["prestito", "mutuo", "credito"],
    interest: ["interesse", "interessi"],
    rates: ["tasso di interesse", "tasso d'interesse"],
    present_value: ["valore attuale"],
    joins: ["dopo", "a", "al", "in", "per", "@"],
    total: ["totale"],
    compounding: ["composto", "capitalizzato"],
    frequencies: %{
      "giornaliero" => :daily,
      "giornaliera" => :daily,
      "settimanale" => :weekly,
      "mensile" => :monthly,
      "trimestrale" => :quarterly,
      "annuale" => :annually,
      "annuo" => :annually
    }
  })

  table(:preferences, ["preferito", "preferita", "preferiti", "preferite", "locale", "locali"])

  table(:at, ["alle", "all'"])

  table(:operator_words, %{
    "più" => :plus,
    "meno" => :minus,
    "per" => :times_number,
    "volte" => :times,
    "moltiplicato per" => :times,
    "moltiplicata per" => :times,
    "diviso per" => :divide,
    "divisa per" => :divide,
    "diviso" => :divide_apart,
    "divisa" => :divide_apart,
    "di sconto su" => :off,
    "di ribasso su" => :off,
    "del" => :of,
    "della" => :of,
    "dell'" => :of,
    "di mancia su" => :of,
    "di commissione su" => :of,
    "di sovrapprezzo su" => :on,
    "di acconto su" => :of,
    "di interessi su" => :of,
    "su" => :on,
    "in più di" => :on,
    "più di" => :on,
    "in più rispetto a" => :on,
    "più che" => :on,
    "in meno di" => :off,
    "meno di" => :off,
    "in meno rispetto a" => :off,
    "meno che" => :off,
    "elevato a" => :power,
    "elevato alla" => :power
  })

  table(:questions, %{
    holes: ["che", "che cosa", "cosa", "quale", "quanto"],
    comparisons: %{"di" => :percent_of, "su" => :percent_of},
    expressed: [
      "in % di",
      "in percentuale di",
      "come percentuale di",
      "come % di",
      "in per cento di"
    ],
    compared: :after
  })

  table(:counting, %{
    until: ["fino", "mancano", "manca", "a", "al", "all'"],
    since: ["dal", "dall'", "da"],
    before: ["prima"],
    between: ["tra", "fra", "dal", "da", "dall'"],
    joining: ["e", "a", "al", "all'", "fino"],
    article: ["il", "la", "l'", "le", "lo", "i", "gli", "a", "al", "alla", "alle", "all'", "ad"]
  })

  table(:ages, [
    "quanti anni ha",
    "quanti anni ha chi è nato",
    "età di chi è nato",
    "età se nato",
    "età se nata",
    "età"
  ])

  table(:how_long, %{
    until: [
      "quanto manca a",
      "quanto manca al",
      "quanto manca all'",
      "quanto manca alla",
      "quanto manca alle",
      "quanto tempo manca a",
      "quanto tempo manca al",
      "quanto tempo manca all'",
      "quanto tempo manca alla",
      "quanto tempo manca alle",
      "quanto tempo fino",
      "tempo fino"
    ],
    since: [
      "quanto tempo da",
      "quanto tempo dal",
      "quanto tempo dall'",
      "quanto tempo dalle",
      "quanto tempo è passato da",
      "quanto tempo è passato dal",
      "tempo da",
      "tempo dal",
      "tempo dalle"
    ]
  })

  table(:appointments, ~w(appuntamento partenza arrivo))
  table(:on_day, ["il", "del", "l'", "dell'"])
  table(:range_openings, ["da", "dal", "dall'", "dalle"])

  table(:relative_months, %{
    before: %{
      "scorso" => :last,
      "scorsa" => :last,
      "questo" => :this,
      "questa" => :this,
      "prossimo" => :next,
      "prossima" => :next
    },
    after: %{
      "scorso" => :last,
      "scorsa" => :last,
      "prossimo" => :next,
      "prossima" => :next
    }
  })

  table(:more_deictics, %{
    :now => ["adesso", "ora"],
    :day_before_yesterday => [
      "l'altro ieri",
      "l’altro ieri",
      "altro ieri",
      "avantieri",
      "l'altroieri",
      "l’altroieri",
      "altroieri"
    ],
    :day_after_tomorrow => ["dopodomani"],
    {:weekend, -1} => [
      "fine settimana scorso",
      "scorso fine settimana",
      "lo scorso fine settimana",
      "weekend scorso",
      "scorso weekend",
      "lo scorso weekend",
      "il weekend scorso"
    ],
    {:weekend, 0} => [
      "questo fine settimana",
      "questo weekend",
      "il fine settimana",
      "fine settimana",
      "il weekend",
      "weekend"
    ],
    {:weekend, 1} => [
      "prossimo fine settimana",
      "il prossimo fine settimana",
      "fine settimana prossimo",
      "prossimo weekend",
      "il prossimo weekend",
      "weekend prossimo",
      "il weekend prossimo"
    ],
    {:week, -1} => ["settimana scorsa", "scorsa settimana", "la scorsa settimana"],
    {:week, 1} => [
      "prossima settimana",
      "la prossima settimana",
      "settimana prossima",
      "la settimana prossima"
    ],
    {:month, -1} => ["mese scorso", "scorso mese", "lo scorso mese"],
    {:month, 1} => ["prossimo mese", "il prossimo mese", "mese prossimo", "il mese prossimo"],
    {:quarter, -1} => ["trimestre scorso", "scorso trimestre", "lo scorso trimestre"],
    {:quarter, 1} => ["prossimo trimestre", "il prossimo trimestre", "trimestre prossimo"],
    {:year, -1} => ["anno scorso", "scorso anno", "lo scorso anno", "l’anno scorso"],
    {:year, 0} => ["quest'anno", "quest’anno", "questo anno"],
    {:year, 1} => [
      "prossimo anno",
      "il prossimo anno",
      "anno prossimo",
      "l'anno prossimo",
      "l’anno prossimo"
    ]
  })

  table(:articles, ~w(un una uno un'))
  table(:halves, ~w(mezzo mezza mezz'))
  table(:parts, %{"e mezzo" => 0.5, "e mezza" => 0.5, "e un quarto" => 0.25})

  table(:number_compounds, %{
    scales: [{~r/^(.*?)mil(?:a|le)(.*)$/, 1000}, {~r/^(.*?)cent(?:o(?!tt)|(?=ott))(.*)$/, 100}],
    joining: "",
    half: "emezzo",
    others: %{}
  })

  table(:more_numbers, %{"uno" => 1, "ventuno" => 21, "ventotto" => 28, "mila" => 1000})
  table(:alone, ~w(mille))
  table(:percents, ["per cento", "percento", "percentuale"])

  table(:unit_words, %{
    "min." => "minute",
    "mbit" => "megabit",
    "decennio" => "decade",
    "decenni" => "decade",
    "cucchiaio" => "tablespoon",
    "cucchiai" => "tablespoon",
    "cucchiaino" => "teaspoon",
    "cucchiaini" => "teaspoon",
    "tonnellata" => "tonne",
    "tonnellate" => "tonne",
    "cv" => "metric-horsepower",
    "cavalli" => "metric-horsepower",
    "chilo" => "kilogram",
    "chili" => "kilogram",
    "etto" => "hectogram",
    "etti" => "hectogram",
    "mq" => "square-meter",
    "mc" => "cubic-meter",
    "kmq" => "square-kilometer"
  })

  none(:kilos_of)
  none(:speeds)
  table(:never_zones, ~w(est mia Mia sesto))
  table(:weekends, ["fine settimana", "weekend"])
  table(:half_years, ~w(semestre))
  none(:before_year)
  table(:plural_units, ~w(giorni settimane mesi anni ore minuti secondi))
  table(:date_articles, ["il", "giorno", "l'", "l’"])
  table(:rate_articles, ["il", "la", "l'", "l’"])
  table(:at_rate, ["a", "@"])
  none(:wages)
  table(:rate_first, ["per"])

  table(:scales, %{
    10 => ~w(decina decine),
    12 => ~w(dozzina dozzine),
    20 => ~w(ventina),
    100 => ~w(centinaio centinaia),
    1_000 => ~w(mille mila migliaio migliaia),
    1_000_000 => ~w(milione milioni mln),
    1_000_000_000 => ~w(miliardo miliardi mld),
    1_000_000_000_000 => ~w(bilione bilioni)
  })

  table(:shares, %{
    2 => ~w(metà),
    3 => ~w(terzo terzi),
    4 => ~w(quarto quarti),
    5 => ~w(quinto quinti),
    6 => ~w(sesto sesti),
    7 => ~w(settimo settimi),
    8 => ~w(ottavo ottavi),
    9 => ~w(nono noni),
    10 => ~w(decimo decimi),
    100 => ~w(centesimo),
    1_000 => ~w(millesimo millesimi)
  })

  table(:counts, %{
    "due" => 2,
    "tre" => 3,
    "quattro" => 4,
    "cinque" => 5,
    "sei" => 6,
    "sette" => 7,
    "otto" => 8,
    "nove" => 9
  })

  table(:genitives, ~w(del dell' della))
  table(:never_units, ~w(luce sei))
  none(:unit_prepositions)
  none(:amounts)
  table(:until, ["a"])
  table(:calendar_openings, ["nel", "al", "secondo il"])

  table(:currency_nouns, %{
    USD: ["dollaro", "dollari"],
    GBP: ["sterlina", "sterline"],
    JPY: ["yen"],
    INR: ["rupia", "rupie"],
    RUB: ["rublo", "rubli"],
    KRW: ["won"],
    ILS: ["siclo", "sicli"],
    TRY: ["lira", "lire"],
    VND: ["dong"],
    UAH: ["grivnia", "grivnie"],
    NGN: ["naira"],
    THB: ["baht"],
    CNY: ["yuan", "renminbi"],
    HUF: ["fiorino", "fiorini"],
    MYR: ["ringgit"],
    PLN: ["zloty"]
  })

  table(:shared_currency_nouns, %{
    CHF: ["franco", "franchi"],
    MXN: ["peso", "pesos"],
    NOK: ["corona", "corone"],
    KWD: ["dinaro", "dinari"],
    AED: ["dirham"],
    SAR: ["riyal", "rial"],
    KES: ["scellino", "scellini"]
  })

  table(:money_forms, ~w(contanti totale monete banconote assegni azioni mance spese))
  none(:ambiguous_currency_nouns)

  table(:usages, %{
    "valuta" => :currency,
    "altezza" => :person_height,
    "peso" => :person,
    "liquido" => :fluid,
    "strada" => :road,
    "terreno" => :land,
    "superficie" => :floor_space
  })

  # Reckon.Listed

  table(:listed_openings, ~w(il la l' qual è quanto calcolare))
  table(:listed_numbers, ~w(tutti i numeri interi da dal di dei))
  table(:listed_products, "prodotto")

  # Reckon.RunningTotal

  table(:running_total_before, "di|del|della|su|sul|più|meno|per|dividere")
  table(:running_total_following, "diviso|divisa|più|meno|per|in|con")

  # Reckon.Sky.Beside

  table(:beside_articles, ~w(il la l' l’ lo del della dell' al alla all'))

  # Reckon.Sky.Phases

  table(:phases_names, %{
    new_moon: ["luna nuova", "novilunio"],
    first_quarter: ["primo quarto"],
    full_moon: ["luna piena", "plenilunio"],
    last_quarter: ["ultimo quarto"],
    solstice: ["solstizio"],
    equinox: ["equinozio"],
    winter_solstice: ["solstizio di inverno", "solstizio d'inverno", "solstizio invernale"],
    summer_solstice: ["solstizio di estate", "solstizio d'estate", "solstizio estivo"],
    spring_equinox: ["equinozio di primavera", "equinozio primaverile"],
    autumn_equinox: ["equinozio di autunno", "equinozio d'autunno", "equinozio autunnale"],
    waxing_crescent: ["luna crescente"],
    waxing_gibbous: ["luna gibbosa crescente", "gibbosa crescente"],
    waning_gibbous: ["luna gibbosa calante", "gibbosa calante"],
    waning_crescent: ["luna calante"]
  })

  table(:phases_plurals, %{
    full_moon: ["lune piene"],
    new_moon: ["lune nuove"],
    solstice: ["solstizi"],
    equinox: ["equinozi"]
  })

  # What says that one comes round.
  table(:phases_every, %{moon: "ogni", sun: "ogni"})

  table(:phases_last, ~w(ultima ultimo scorsa))

  table(
    :phases_around,
    ~w(prossima prossimo prima primo la il l' quando è era in nel a di del dell' della dopo alla ?)
  )

  # `full moon after June 5`, and `last full moon before June 5`.
  table(:phases_from, ~w(dopo dal dallo dalla partire))
  table(:phases_before, ~w(prima))

  # Reckon.Sky.Side

  table(:side_sides, %{
    next: ~w(prossimo prossima),
    last: ~w(ultimo ultima scorso scorsa)
  })

  # Reckon.Sky.Span

  table(:span_words, %{
    open: ~w(da dal dall' dall’ dalla tra fra),
    join: ~w(a al alla all' e fino),
    close: []
  })

  table(:span_asked, ~w(tempo il l' l’ la))

  # Reckon.Temporal.CalendarFact

  table(:calendar_fact_week, [
    {"numero della settimana del", ""},
    {"numero della settimana dell'", ""},
    {"numero di settimana del", ""},
    {"che settimana è", ""},
    {"che numero di settimana è", ""},
    {"in che settimana cade", ""}
  ])

  table(:calendar_fact_before_week, [{"numero di", ""}, {"numero della", ""}])

  table(:calendar_fact_week_now, [
    "in che settimana siamo",
    "che settimana è",
    "che numero di settimana è"
  ])

  table(:calendar_fact_day, [
    {"che giorno dell'anno è", ""},
    {"che giorno dell’anno è", ""},
    {"che giorno dell'anno era", ""},
    {"numero del giorno del", ""}
  ])

  table(:calendar_fact_day_now, [])

  table(:calendar_fact_leap, [
    {"è", "bisestile"},
    {"è", "un anno bisestile"},
    {"il", "è bisestile"},
    {"il", "è un anno bisestile"},
    {"il", "sarà bisestile"},
    {"il", "era bisestile"},
    {"", "è bisestile"},
    {"è bisestile il", ""}
  ])

  table(:calendar_fact_articles, ["il", "l'", "l’", "del"])

  # Reckon.Temporal.ClockWords

  table(:clock_words_middles, [
    {~r/(?<![\p{L}\p{N}])(?<!\d\s)a mezzogiorno(?! e (?:mezz|un quarto))(?![\p{L}\p{N}-])/iu,
     "alle 12:00"},
    {~r/(?<![\p{L}\p{N}])(?<!\d\s)a mezzanotte(?! e (?:mezz|un quarto))(?![\p{L}\p{N}-])/iu,
     "alle 0:00"},
    {~r/(?<![\p{L}\p{N}])mezzogiorno e mezz[ao](?!\p{L})/iu, "12:30"},
    {~r/(?<![\p{L}\p{N}])mezzanotte e mezz[ao](?!\p{L})/iu, "0:30"},
    {~r/(?<![\p{L}\p{N}])mezzogiorno(?![\p{L}\p{N}-])/iu, "12:00"},
    {~r/(?<![\p{L}\p{N}])mezzanotte(?![\p{L}\p{N}-])/iu, "0:00"},
    {~r/(?:(?<=ll' |dell' |dall' )|(?<=^l' ))una(?=\s*(?:$|[-–,.;?!])| (?:alle|e|di|del|a|in|il|domani|oggi)(?!\p{L}))/iu,
     "1:00"}
  ])

  table(
    :clock_words_parts_of_day,
    ~r/(?<![\p{L}\p{N}.,:])(?<hour>\d{1,2})(?::(?<minute>\d\d))?\s+(?:di|del|della) (?<part>mattina|mattino|pomeriggio|sera|notte)(?!\p{L})/iu
  )

  table(
    :clock_words_near_parts,
    ~r/(?<!\p{L})(?:(?<tonight>stasera|questa sera)|(?<day>domani|ieri|oggi) (?<part>mattina|pomeriggio|sera)) alle (?<hour>\d{1,2})(?::(?<minute>\d\d))?(?![\d:%\p{L}])/iu
  )

  table(:clock_words_near_days, {"oggi", " alle "})

  table(:clock_words_spoken, [
    {~r/(?<![\p{L}\p{N}] )(?<![\p{L}\p{N}])(?:un|1) quarto alle (?<hour>\d{1,2}|\p{L}+)(?![\p{L}\p{N}:])/iu,
     -15},
    {~r/(?:(?<=alle )|(?<= e le )|(?<=^le ))(?<hour>\d{1,2})(?= a \p{Lu})/u, 0},
    {~r/(?<=\ble |alle |delle |ll' )(?<hour>\d{1,2}|\p{L}+) e mezz[ao](?!\p{L})/iu, 30},
    {~r/(?<=\ble |alle |delle |ll' )(?<hour>\d{1,2}|\p{L}+) e (?:un|1) quarto(?!\p{L})/iu, 15},
    {~r/(?<=\ble |alle |delle |ll' )(?<hour>\d{1,2}|\p{L}+) meno (?:un|1) quarto(?!\p{L})/iu,
     -15},
    {~r/(?<=prima delle |dopo le )(?<hour>\d{1,2})(?![\d:,.%\p{L}])(?! (?:e|meno|or[ae]|di|del|\d)(?!\p{L}))/iu,
     0}
  ])

  table(:clock_words_beside_middles, [
    {~r/(?<![\p{L}\p{N}-])(?:a )?(?:(?<noon>mezzogiorno)|mezzanotte) e un quarto(?!\p{L})/iu, 15},
    {~r/(?<![\p{L}\p{N}-])(?:a )?(?:(?<noon>mezzogiorno)|mezzanotte) (?<way>meno) un quarto(?!\p{L})/iu,
     15},
    {~r/(?<![\p{L}\p{N}-])(?:a )?(?:(?<noon>mezzogiorno)|mezzanotte) (?:(?<way>meno)|e) (?<count>cinque|dieci|venti|venticinque)(?![\p{L}\p{N}-])(?! \p{L})/iu,
     0}
  ])

  table(:clock_words_minutes_past, [
    ~r/(?<=\balle |\ble )(?<hour>una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici) (?<count>\d\d|dieci|quindici|venti|venticinque|trenta|trentacinque|quaranta|quarantacinque|cinquanta|cinquantacinque)(?=\s*(?:$|[,;.!?)–-])| \p{L}{1,3}(?!\p{L}))/iu,
    ~r/(?<=\ble |alle |delle |ll' )(?<hour>\d{1,2}|\p{L}+) (?<way>e|meno) (?<count>\d{1,2}|cinque|dieci|venti|venticinque)(?![\p{L}\p{N}:])(?! (?:minut[oi]|or[ae]|giorn[oi])(?!\p{L}))/iu,
    # `alle 2 e trenta`
    ~r/(?<=\ble |alle |delle |ll' )(?<hour>\d{1,2}|una) (?<way>e) (?<count>quindici|trenta|trentacinque|quaranta|quarantacinque|cinquanta|cinquantacinque)(?=\s*(?:$|[,;.!?)–-])| \p{L}{1,3}(?!\p{L})| (?:ogni|tutti|tutte|domani|oggi|ieri|lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica|dopo|alle|fino|della|delle|tranne))/iu
  ])

  # `alle ventuno trenta`, `alle ventuno e mezza`
  table(:clock_words_late_minutes, [
    ~r/(?<=\ble |alle |delle )(?!\d+ \d+ \p{L}{4})(?<hour>(?:1[3-9]|2[0-3])(?= \d\d)|tredici|quattordici|quindici|sedici|diciassette|diciotto|diciannove|venti|ventuno|ventidue|ventitr[eé])(?: (?<way>e|meno))? (?:(?<half>mezz[ao])|(?<quarter>(?:un )?quarto)|(?<count>\d\d|cinque|dieci|quindici|venti|venticinque|trenta|trentacinque|quaranta|quarantacinque|cinquanta|cinquantacinque))(?![\p{L}\p{N}:])(?! (?:minut[oi]|or[ae]|giorn[oi])(?!\p{L}))/iu
  ])

  none(:clock_words_before_dash)
  none(:clock_words_before_count)
  none(:clock_words_before_tomorrow)

  # `alle 18 cena`, and not `alle 18 persone`: more than one of a thing seldom ends in `a`
  # or `o`.
  table(
    :clock_words_bare_hours,
    ~r/(?<=\b[Aa]lle |[Dd]alle |[Dd]elle |ll' |[Dd]all' |lle ore |\b[Oo]re |[Tt]ra le |[Ff]ra le |dopo le |fino le |sono le |erso le |[\s,]e le )(?<hour>[01]?\d|2[0-4])(?:[.:](?<minute>[0-5]\d))?(?![\d:%\/])(?![.,]\d)(?=\s*(?:$|[-–—,.;?!)+])| (?:alle|all'|e|ed|o|a|ad|in|il|l'|del|dal|di|da|fino|con|più|ogni|tutti|tutte|ora|domani|oggi|ieri|dopodomani|stasera|\p{L}+dì|sabato|domenica|per|meno|tranne|\p{Lu}\p{L}+|(?!(?:euro|uova|paia|miglia|migliaia|centinaia|dita|diviso|moltiplicato|elevato|gennaio|febbraio|marzo|maggio|giugno|luglio|agosto)(?!\p{L}))\p{Ll}{3,}(?<=[ao]|ione)|(?<=[.:]\d\d )(?!(?:libbre|once|sterline|tonnellate|volte|aprile|settembre|ottobre|novembre|dicembre)(?!\p{L}))\p{Ll}{4,}(?<=e)|\d)(?!\p{L}))/u
  )

  table(:clock_words_mornings, ["mattina", "mattino"])
  table(:clock_words_afternoons, ["pomeriggio", "sera"])
  table(:clock_words_late, ["sera", "notte"])
  none(:clock_words_midday)
  table(:clock_words_at_night, ["notte"])

  # Reckon.Temporal.DayQuestion

  table(:day_question_questions, [
    "che giorno è",
    "che giorno sarà",
    "che giorno era",
    "che data è",
    "che data sarà",
    "che data era"
  ])

  table(:day_question_weekdays, [
    "che giorno della settimana è",
    "che giorno della settimana sarà",
    "che giorno della settimana era"
  ])

  # Reckon.Temporal.Holidays

  table(:holidays_everywhere, %{
    "New Year’s Day" => ["capodanno"],
    "Epiphany" => ["epifania", "befana"],
    "Valentine’s Day" => ["san valentino", "giorno di san valentino"],
    "Ash Wednesday" => ["mercoledì delle ceneri"],
    "Good Friday" => ["venerdì santo"],
    "Easter Sunday" => ["pasqua", "domenica di pasqua"],
    "Easter Monday" => ["pasquetta", "lunedì dell' angelo", "lunedì di pasqua"],
    "Ascension Day" => ["ascensione", "giorno dell' ascensione"],
    "Pentecost" => ["pentecoste"],
    "Whit Monday" => ["lunedì di pentecoste"],
    "Halloween" => ["halloween"],
    "All Saints’ Day" => ["ognissanti", "tutti i santi"],
    "Christmas Eve" => ["vigilia di natale"],
    "Christmas Day" => ["natale", "giorno di natale"],
    "Boxing Day" => ["santo stefano"],
    "New Year’s Eve" => ["san silvestro", "vigilia di capodanno"]
  })

  table(:holidays_called, %{
    "festa del lavoro" => "Labour Day",
    "festa dei lavoratori" => "Labour Day",
    "immacolata" => "Immaculate Conception",
    "immacolata concezione" => "Immaculate Conception"
  })

  # Reckon.Temporal.Recurrence.Counted

  table(:counted_after_day, ["su"])
  table(:counted_every, "ogni")
  table(:counted_articles, ~w(un una 1))

  # Reckon.Temporal.Recurrence.CountedDay

  table(:counted_day_in_words, ~w(tra fra))
  table(:counted_day_one, ~w(un una uno))

  # Reckon.Temporal.Recurrence.DayNumbers

  table(
    :day_numbers_follows,
    ~w(tra fra del di e ed o a al fino durante da dal dopo tranne salvo eccetto meno per alle dalle dall' ,)
  )

  # Reckon.Temporal.Recurrence.DayParts

  table(:day_parts_parts, [
    {:morning, :morning1, ~w(mattina mattine mattino)},
    {:afternoon, :afternoon1, ~w(pomeriggio pomeriggi)},
    {:evening, :evening1, ~w(sera sere)},
    {:night, :night1, ~w(notte notti)}
  ])

  table(:day_parts_before, [~w(di), ~w(la), ~w(nella), ~w(del), ~w(della), ~w(nel)])
  table(:day_parts_day, "giorno")
  table(:day_parts_every_before_article, ~w(tutti tutte))
  none(:day_parts_plural)
  none(:day_parts_every)
  none(:day_parts_day_and_part)

  # Reckon.Temporal.Recurrence.Distance

  table(:days_away_contracted, %{"del" => "il", "dell'" => "l'", "della" => "la"})
  table(:distance_one, ~w(un una uno un'))

  # Reckon.Temporal.Recurrence.Habits

  table(:habits_every, "ogni")
  table(:habits_day_before_number, {"giorno", ["il", "ogni"]})
  table(:habits_on_day, "il")

  table(:habits_adjectives, %{
    "quotidiano" => {1, "day"},
    "quotidiana" => {1, "day"},
    "giornaliero" => {1, "day"},
    "giornaliera" => {1, "day"},
    "settimanale" => {1, "week"},
    "quindicinale" => {2, "week"},
    "mensile" => {1, "month"},
    "trimestrale" => {3, "month"},
    "annuale" => {1, "year"}
  })

  table(:habits_closed, ["chiuso", "chiusa", "aperto", "aperta", "lavoro"])
  table(:negated_before, ["non", "mai"])
  none(:negated_after)

  table(:habits_adverbs, %{
    "quotidianamente" => {1, "day"},
    "giornalmente" => {1, "day"},
    "settimanalmente" => {1, "week"},
    "mensilmente" => {1, "month"},
    "trimestralmente" => {3, "month"},
    "annualmente" => {1, "year"}
  })

  table(:habits_counted_workdays, [["giorni", "feriali"]])

  table(:habits_workdays, [
    ["nei", "giorni", "feriali"],
    ["nei", "giorni", "lavorativi"],
    ["giorni", "feriali"]
  ])

  table(:habits_days, ~w(giorno))
  table(:habits_every_workday, ["giorno", "lavorativo"])
  table(:habits_opening, ["i", "le", "nei"])
  table(:habits_coming, ["prossimi", "prossime"])
  table(:habits_over, ["ultimi", "ultime", "scorsi", "scorse"])
  table(:habits_times, "volte")
  table(:habits_invariable, ~r/(?:dì|sabato|domenica)$/u)
  table(:habits_plural, ~r/(?<=domenic)he$/u)
  table(:habits_weekends, ["fine settimana", "weekend"])
  table(:habits_weekend_days, ["sabato", "e", "domenica"])
  none(:habits_daily)

  # Reckon.Temporal.Recurrence.Hourly

  table(:hourly_in_a_word, %{})

  # Reckon.Temporal.Recurrence.Lasting

  table(:lasting_ahead, [
    ~w(per i prossimi),
    ~w(per le prossime),
    ~w(nei prossimi),
    ~w(nelle prossime),
    ~w(per)
  ])

  table(:lasting_behind, [])
  table(:lasting_one, ~w(un una uno un'))
  table(:lasting_times, ~w(volta volte x))
  none(:lasting_in_a_word)
  none(:lasting_times_ending)

  # Reckon.Temporal.Recurrence.PeriodEnds

  table(:positions_in_month, ~w(a ad))
  table(:period_ends_first_and_last, %{1 => "primo", -1 => "ultimo"})
  table(:period_ends_day, "giorno")

  table(:period_ends_edges, %{
    "inizio" => 1,
    "principio" => 1,
    "fine" => -1
  })

  table(:period_ends_stretches, ~w(primi metà verso))
  table(:placed_in_period_opens, ~w(nel nell'))
  table(:period_ends_contracted, ~w(del dell' della))
  table(:period_ends_of, "di")
  table(:period_ends_bridges, ~w(di del))
  table(:period_ends_weekend_days, ["sabato", "e", "domenica"])
  none(:period_ends_one_word)

  # Reckon.Temporal.Recurrence.YearDays

  table(:year_days_until, "al")
  none(:year_days_until_a_year)

  # Reckon.Temporal.Remaining

  table(:remaining_left, ~w(restano rimangono rimanenti restanti che resta))
  table(:remaining_around, ~w(ci sono in a nel di del dell' il la le al fino))

  # Reckon.Temporal.Scanner

  none(:scanner_is)

  # Reckon.Temporal.TimeRange

  table(:time_range_day_article, ~r/(?<!\p{L})(?:il|al|del|dal|giorno)\s+$/iu)

  # Reckon.Temporal.Within

  table(:within_around, ~w(ci sono in a ad nel nell' di del ha il la))
  table(:within_number_of, [~w(numero di), ~w(il numero di)])
  table(:within_between, ["tra", "fra"])

  # Reckon.Temporal.ZoneQuestion

  table(:zone_question_differences, [
    "quante ore di differenza ci sono tra",
    "quante ore di differenza tra",
    "ore di differenza tra",
    "differenza oraria tra",
    "differenza oraria fra",
    "differenza di fuso orario tra",
    "differenza di fuso orario fra",
    "differenza di orario tra",
    "differenza di ore tra",
    "differenza tra",
    "fuso orario tra",
    "ore tra"
  ])

  table(:zone_question_questions, ["che ora", "che ore"])
  table(:zone_question_around, ~w(che ora ore è sono sarà saranno le la a quando se , allora di))

  # Reckon.Tokenizer.AroundAmounts

  table(:around_amounts_between, [
    {["per"], :divide, :number, ["persone a persona", "persone per testa"]},
    {["con", "con il", "con uno", ""], :minus, :percentage,
     ["di sconto", "di ribasso", "di riduzione", "in meno"]},
    {["con", "con il", "con una", "e", "più il", ""], :plus, :percentage,
     ["di mancia", "di sovrapprezzo", "di aumento", "in più"]},
    {[
       "con un aumento del",
       "aumentato del",
       "aumentati del",
       "aumentata del",
       "aumentate del",
       "incrementato del",
       "incrementati del"
     ], :plus, :percentage, []},
    {[
       "con una riduzione del",
       "con un ribasso del",
       "ridotto del",
       "ridotti del",
       "scontato del",
       "scontati del",
       "ribassato del",
       "diminuito del"
     ], :minus, :percentage, []},
    {["a persona per", "ciascuno per", "ciascuna per", "per testa per", "l'uno per"], :times,
     :number, []}
  ])

  table(:around_amounts_shared, [
    "diviso tra",
    "diviso fra",
    "divisi tra",
    "divisi fra",
    "divise tra",
    "divise fra",
    "divisa tra",
    "diviso in",
    "divisi in",
    "divise in",
    "divisa in",
    "ripartito tra",
    "ripartiti tra",
    "suddivisi tra",
    "suddiviso tra",
    "condiviso tra",
    "condivisi tra"
  ])

  table(:around_amounts_before, %{"metà prezzo" => {1, 2}, "a metà prezzo" => {1, 2}})

  table(:around_amounts_after_amount, %{
    "a metà prezzo" => {1, 2},
    "metà prezzo" => {1, 2},
    "a metà" => {1, 2},
    "dimezzato" => {1, 2},
    "dimezzati" => {1, 2},
    "raddoppiato" => {2, 1},
    "raddoppiati" => {2, 1},
    "triplicato" => {3, 1},
    "triplicati" => {3, 1},
    "quadruplicato" => {4, 1},
    "quadruplicati" => {4, 1}
  })

  table(
    :around_amounts_portions,
    ~w(mancia commissione imposta tassa interessi interesse acconto sconto ribasso riduzione sovrapprezzo)
  )

  table(:around_amounts_unclear, ["risparmia"])
  none(:around_amounts_each_for)

  # Reckon.Tokenizer.BareDays

  table(:bare_days_articles, %{
    after: ["il", "lo", "al", "del", "dal", "l'", "all'", "dell'", "dall'", "giorno"],
    opens: [],
    leads: []
  })

  table(:bare_days_sides, %{"scorso" => :last, "prossimo" => :next})
  table(:bare_days_joins, ~w(al e))
  table(:bare_days_hours, ~w(a al di del da dal dalle dalle tra fra fino alle delle le))
  table(:bare_days_asked, ["un", "è"])
  table(:bare_days_workdays, ~w(lavorativo feriale))

  # Reckon.Tokenizer.BesideDays

  table(:beside_days_beside, %{
    "vigilia del" => {1, :before},
    "vigilia di" => {1, :before},
    "vigilia dell'" => {1, :before},
    "giorno successivo al" => {1, :after},
    "giorno successivo a" => {1, :after},
    "giorno dopo il" => {1, :after},
    "giorno dopo" => {1, :after},
    "giorno prima del" => {1, :before},
    "giorno prima di" => {1, :before}
  })

  table(:beside_days_sides, %{before: ["prima", "di"], after: ["dopo"]})

  table(:beside_days_counted_from, [
    "dal",
    "dall'",
    "da"
  ])

  table(:beside_days_articles, "il")

  # Reckon.Tokenizer.Bookings

  table(:bookings_for, "per")
  table(:bookings_on, ["il"])

  # Reckon.Tokenizer.DayRanges

  none(:day_ranges_month_first)
  none(:day_ranges_between_month_first)

  table(:day_ranges_month_last, [
    ~r/(?<![\p{L}\p{N}.,:\/-])(?<first>\d{1,2})(?: ?[-–—] ?| (?:al |all['’] ?|fino il ))(?<last>\d{1,2}) (?<month>\p{L}{3,10})(?!\p{L})/iu,
    ~r/(?<![\p{L}\p{N}])(?:tra|fra|dal|dall['’]) ?(?:il |l['’] ?)?(?<first>\d{1,2}) (?:e|al|all['’]) ?(?:il |l['’] ?)?(?<last>\d{1,2}) (?<month>\p{L}{3,10})(?!\p{L})/iu
  ])

  table(:decade_years, ~w(anni))
  none(:decade_ending)
  none(:decade_links)
  table(:day_ranges_to, " al ")

  # What stands between a day and its month.
  table(:day_ranges_written, " ")
  none(:day_ranges_ending)

  # Reckon.Tokenizer.EverydayUnits

  table(:every_other, %{ones: ["un", "una", "1"], out_of: ["su"], every: "ogni"})
  table(:everyday_units_for, ~w(per))
  table(:everyday_units_asking, [["sono", "quante"], ["sono", "quanti"], ["=", "?"]])
  table(:everyday_units_unknown, [])
  none(:everyday_units_metric)
  none(:everyday_units_stones)
  none(:everyday_units_at_speed)

  # Reckon.Tokenizer.WeekHours

  none(:week_hours_of)

  table(:week_hours, %{
    days:
      ~r/(?<![\p{L}\p{N}])(?:ogni giorno |tutti i giorni |ogni )?(?:dal |dalla |da )?(\p{L}+)\.?(?: ?[-–—] ?| al | alla | a )(\p{L}+)\.?(?!\p{L})/iu,
    hours:
      ~r/^,? (?:dalle |tra le |alle |prima di |prima delle |dopo |dopo le )(?:ore )?\d|^,? \d{1,2}(?::\d\d| ?[-–—] ?\d)/iu,
    # `Tuesday and Thursday 6-7pm`
    list:
      ~r/(?<![\p{L}\p{N}\-–])(?:il |la )?(?:lun(?:ed[iì])?|mar(?:ted[iì])?|mer(?:coled[iì])?|gio(?:ved[iì])?|ven(?:erd[iì])?|sab(?:ato)?|dom(?:enica)?)\.?(?:(?:, ?(?:il |la )?| e (?:il |la )?| ?& ?|\/)(?:lun(?:ed[iì])?|mar(?:ted[iì])?|mer(?:coled[iì])?|gio(?:ved[iì])?|ven(?:erd[iì])?|sab(?:ato)?|dom(?:enica)?)(?!\p{L})\.?)+(?=,? (?:\d{1,2}:\d\d ?[-–—] ?\d{1,2}:\d\d|\d{1,2} ?[-–—] ?\d{1,2}(?=\s*(?:$|[.,;!?]))|dalle (?:ore )?\d{1,2}(?::\d\d)? (?:alle|all['’])|tra le \d{1,2}(?::\d\d)? e le \d))/iu,
    name: ~r/\p{L}+/u,
    also: " e ",
    names: ~w(lunedì martedì mercoledì giovedì venerdì sabato domenica),
    every: "ogni ",
    to: " a ",
    until: " a "
  })

  # Reckon.Tokenizer.LeadingWords

  none(:genitive_periods)

  table(:leading_subjects, ~w(riunione appuntamento negozio))

  # Reckon.Tokenizer.ShortNames

  table(:short_names, [
    # `between nine & half past five`
    {~r/(?<!\p{L})(?:tra|fra) [\p{L}\d:]+(?: [\p{L}\d:]+){0,3} \K&(?= )/iu, %{"&" => "e"}},
    # `mar 16:30`, which is no March
    {~r/(?<![\p{L}\d])(?<!\d )mar(?= \d{1,2}:\d\d(?!\d))/iu, %{"mar" => "martedì"}},
    # A day at the end, after its hour: `16:30 mar`
    {~r/\d:\d\d \K(?:lun|mar|mer|gio|ven|sab|dom)(?=\s*(?:$|[,;!?]))/iu,
     %{
       "lun" => "lunedì",
       "mar" => "martedì",
       "mer" => "mercoledì",
       "gio" => "giovedì",
       "ven" => "venerdì",
       "sab" => "sabato",
       "dom" => "domenica"
     }},
    # `ogni lun`
    {~r/(?<![\p{L}\p{N}\-–])(?:lun|mer|gio|ven|sab|dom)(?:\.|(?!\p{L}))/iu,
     %{
       "lun" => "lunedì",
       "mar" => "martedì",
       "mer" => "mercoledì",
       "gio" => "giovedì",
       "ven" => "venerdì",
       "sab" => "sabato",
       "dom" => "domenica"
     }},
    # The Tuesday of `mar e gio`, which is no March.
    {~r/(?<![\p{L}\p{N}\-–])mar(?= s[iì] e )|(?<![\p{L}\p{N}\-–])mar(?=(?:, ?| e | ?& ?|\/)(?:lun|mar|mer|gio|ven|sab|dom)(?!\p{L}))|(?<=\b(?:lun|mar|mer|gio|ven|sab|dom) e |\b(?:lun|mar|mer|gio|ven|sab|dom), |\b(?:lun|mar|mer|gio|ven|sab|dom),|\b(?:lun|mar|mer|gio|ven|sab|dom)\/)mar(?!\p{L})/iu,
     %{
       "lun" => "lunedì",
       "mar" => "martedì",
       "mer" => "mercoledì",
       "gio" => "giovedì",
       "ven" => "venerdì",
       "sab" => "sabato",
       "dom" => "domenica"
     }},
    # `5 giu`, and neither the needle nor the set
    {~r/(?<![\p{L}\p{N}\-–])(?:gen|feb|apr|mag|giu|lug|ott|nov|dic)(?:\.|(?!\p{L}))|(?<=\d |primo )(?:ago|sett?)(?:\.|(?!\p{L}))/iu,
     %{
       "gen" => "gennaio",
       "feb" => "febbraio",
       "apr" => "aprile",
       "mag" => "maggio",
       "giu" => "giugno",
       "lug" => "luglio",
       "ago" => "agosto",
       "set" => "settembre",
       "sett" => "settembre",
       "ott" => "ottobre",
       "nov" => "novembre",
       "dic" => "dicembre"
     }}
  ])

  # Reckon.Tokenizer.Rephrased

  # `dell'anno` is `del` and `anno`, and `fino alle 17` is said as `hasta las 17` is.
  table(:rephrased, [
    # `fino al un marzo`
    {~r/(?<!\p{L})(?:il|al|dal|del) \Kun(?= (?:gennaio|febbraio|marzo|aprile|maggio|giugno|luglio|agosto|settembre|ottobre|novembre|dicembre)(?!\p{L}))/iu,
     "1"},
    # `da pagare entro 5 giorni`
    {~r/(?<!\p{L})da (?:pagare|consegnare|finire|fare|terminare) (?:entro|in) (?=(?:\d+|\p{L}+) (?:minut|or[ae](?!\p{L})|giorn|settiman|mes[ei](?!\p{L})|ann))/iu,
     "tra "},
    # `dalle 9 fino alle 17`
    {~r/(?<!\p{L})dalle (?:\d{1,2}(?:[:.]\d\d)?|\p{L}+)(?: (?:e|meno) (?:un )?\p{L}+)?\K fino alle(?= )/iu,
     " alle"},
    # `tra le 9:30 & le 11:15`
    {~r/(?<!\p{L})(?:tra|fra) le \d{1,2}(?:[:.]\d\d)?\K ?& ?(?=(?:le )?\d)/iu, " e "},
    # `5 & 6 giugno`
    {~r/(?<![\d.,])\d{1,2}\K ?& ?(?=\d{1,2} (?:genn|febb|mar|apr|magg|giu|lug|ago|sett|ott|nov|dic))/iu,
     " e "},
    # `venerdì 3 settimane fa`
    {~r/(?<!\p{L})(lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica),? (\d+|una|due|tre|quattro) (settiman[ae]) fa(?!\p{L})/iu,
     "\\2 \\3 prima di \\1"},
    # `affitto il 1°`
    {~r/(?<!\p{L})il 1[°º](?!\s*[CFK\p{L}\d])/iu, "l'1"},
    {~r/(?<!\p{L})il 1[°º](?= (?:alle?|dalle|ore) )/iu, "l'1"},
    # `weekend 9-17`
    {~r/^\s*(?:(?!(?:questo|il|nel|scorso|prossimo|ultimo|ogni|un|nei|i)(?!\p{L}))\p{L}+ )?\K(?:nel |nei )?(?:fine settimana|weekend)(?= (?:dalle )?\d{1,2}(?::\d\d|h|h\d\d)?(?: ?[-–—] ?| (?:a|alle) )\d)/iu,
     "ogni fine settimana"},
    # `alle 11 tutte le sere`
    {~r/^\s*(alle? \d{1,2}(?::\d\d)?|all'\d{1,2}) ((?:tutte le (?:sere|mattine|notti)|tutti i (?:pomeriggi|giorni)|ogni (?:sera|mattina|notte|pomeriggio)))(?!\p{L})/iu,
     "\\2 \\1"},
    # `alle 6 di venerdì sera`
    {~r/(?<!\p{L})alle \d{1,2}(?::\d\d)?\K di (?=(?:luned|marted|mercoled|gioved|venerd)ì (?:mattina|pomeriggio|sera|notte)(?!\p{L})|(?:sabato|domenica) (?:mattina|pomeriggio|sera|notte)(?!\p{L}))/iu,
     " "},
    # `8 bicchieri al giorno`
    {~r/^\s*\d{1,4} \p{L}+ \Kal giorno(?=\s*[.!]?\s*$)/iu, "per giorno"},
    # `lunch 12-1`, which is no difference
    {~r/^\s*(?:cena|pranzo|colazione|festa|riunione|appuntamento|lezione|turno) (?:dalle )?((?:[01]?\d|2[0-4]))(?: ?[-–—] ?| alle )((?:[01]?\d|2[0-4]))(?=\s*(?:$|[;!?]|[,.](?!\d))| (?:con|al|da|e) )/iu,
     "dalle \\1:00 alle \\+2:00"},
    # `2 pills twice a day` is four of them.
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!e |ed )[\p{L}€$£]+){0,2} \S+ volt[ae] \K(?:al giorno)(?!\p{L})/iu,
     "per giorno"},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!e |ed )[\p{L}€$£]+){0,2} \S+ volt[ae] \K(?:alla settimana|a settimana)(?!\p{L})/iu,
     "per settimana"},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!e |ed )[\p{L}€$£]+){0,2} \S+ volt[ae] \K(?:al mese)(?!\p{L})/iu,
     "per mese"},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!e |ed )[\p{L}€$£]+){0,2} \S+ volt[ae] \K(?:all'anno)(?!\p{L})/iu,
     "per anno"},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!e |ed )[\p{L}€$£]+){0,2}\K (\d{1,2}|due|tre|quattro|cinque|sei|una) volt[ae] (?=(?:(?:al|alla|a|per) (?:giorno|settimana|mese)|all'anno)(?!\p{L}))/iu,
     " * \\1 "},
    # `otto stasera` and `cena 8 e mezza domani sera`
    {~r/^\s*(?:(?:cena|pranzo|colazione|festa|riunione) )?\K(?:le )?(?=(?:\d{1,2}|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici)(?: (?:e|meno) (?:mezz[ao]|un quarto))? (?:stasera|stamattina|stanotte|questo pomeriggio|questa (?:mattina|sera|notte)|(?:domani|ieri|lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica) (?:mattina|pomeriggio|sera|notte))(?!\p{L}))/iu,
     "alle "},
    {~r/^\s*(?:(?:cena|pranzo|colazione|festa|riunione) )?\K(?:le )?(?=(?:\d{1,2}|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici) (?:e|meno) (?:mezz[ao]|un quarto) (?:oggi|domani|domattina|di domattina|lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica)\s*$)/iu,
     "alle "},
    {~r/(?<!\p{L})di domattina(?!\p{L})/iu, "domattina"},
    # `300 rpm` and `24 fps`
    {~r/(?<=\d) ?(?:bpm|rpm)(?![\p{L}\d])/iu, "/min"},
    {~r/(?<=\d) ?fps(?![\p{L}\d])/iu, "/s"},
    # `l'8 di ogni mese` and `ogni mese l'undici`
    {~r/(?<!\p{L})l['’](?:8|otto)(?= (?:di ogni|del) mese(?!\p{L}))/iu, "il 8"},
    {~r/(?<!\p{L})l['’](?:11|undici)(?= (?:di ogni|del) mese(?!\p{L}))/iu, "il 11"},
    {~r/(?<=ogni mese )l['’](?:8|otto)(?![\d\p{L}:.])/iu, "il 8"},
    {~r/(?<=ogni mese )l['’](?:11|undici)(?![\d\p{L}:.])/iu, "il 11"},
    # `10 % del 20 % di 500`
    {~r/%\K del(?= \d+(?:,\d+)? ?%)/iu, " di"},
    # `il 5 e 10 alle 9`
    {~r/(?<!\p{L})il \d{1,2} e \K(?=\d{1,2} alle \d)/iu, "il "},
    # `tavolo per 2 venerdì`
    {~r/^\s*(?:\p{L}+ )?(?:cena|pranzo|colazione|festa|tavolo|prenotazione|camera|aperitivo)\K (?:per|da) (?:\d{1,2}|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici|venti)(?=,? (?:il|alle|questo|questa|oggi|domani|dopodomani|stasera|lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica)(?!\p{L}))/iu,
     ""},
    # `costo annuale di 9,99 €/mese`
    {~r/^\s*(?:\p{L}+ ){0,2}(?:annual[ei]|annu[oa]) [^\d\n]*\d[\d.,]*\s*(?:euro|dollari|€|[$]|£|[A-Z]{3})?\s*(?:[\/]|al |all'|alla |per )(?:mese|settimana|giorno|trimestre)\K\s*$/iu,
     " per anno"},
    {~r/^\s*(?:\p{L}+ ){0,2}(?:mensil[ei]) [^\d\n]*\d[\d.,]*\s*(?:euro|dollari|€|[$]|£|[A-Z]{3})?\s*(?:[\/]|al |all'|alla |per )(?:anno|settimana|giorno|trimestre)\K\s*$/iu,
     " al mese"},
    {~r/^\s*(?:\p{L}+ ){0,2}(?:settimanal[ei]) [^\d\n]*\d[\d.,]*\s*(?:euro|dollari|€|[$]|£|[A-Z]{3})?\s*(?:[\/]|al |all'|alla |per )(?:anno|mese|giorno|trimestre)\K\s*$/iu,
     " alla settimana"},
    # `Monday/Wednesday`, with the names in full by now.
    {~r/(?<=lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica)\/(?=(?:lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica)(?!\p{L}))/iu,
     ", "},
    # `nove e mezza di sera` is an hour without its article.
    {~r/(?<![\p{L}\d:.,])(?<!\balle |\ble )(?=(?:due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici|\d{1,2}) (?:e|meno) (?:mezza|mezzo|un quarto) (?:di|del) (?:mattina|mattino|pomeriggio|sera|notte)(?!\p{L}))/iu,
     "alle "},
    # The hour of `every Monday at nine 3 times`, apart from what ends the repeat.
    {~r/(?<!\p{L})(?:alle|all['’]|e le|prima delle|dopo le) ?(?:una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici|tredici|quattordici|quindici|sedici|diciassette|diciotto|diciannove|venti|ventuno|ventidue|ventitré|venticinque|trenta|trentacinque|quaranta|quarantacinque|cinquanta|cinquantacinque)(?: (?:una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici|tredici|quattordici|quindici|sedici|diciassette|diciotto|diciannove|venti|ventuno|ventidue|ventitré|venticinque|trenta|trentacinque|quaranta|quarantacinque|cinquanta|cinquantacinque))*(?<! )\K (?=(?:\d{1,3} (?:volte|volta|x)|tranne|eccetto|salvo|dal|da|dall['’]|fino|durante|in|a partir|per \d)(?!\p{L}))/iu,
     ", "},
    {~r/(?<!\p{L})(il \d{1,2}) (?=pomeriggio(?!\p{L}))/iu, "\\1 nel "},
    # `lunedì alle 9 la sera` is nine at night.
    {~r/(?:(?<!\p{L})(?:alle|all['’]|le|ore) ?(?:\d{1,2}(?:[:.]\d\d)?|una)|(?<![\d:.,])\d{1,2}[:.]\d\d) \Kla (?=(?:sera|mattina|notte)(?!\p{L}))/iu,
     "di "},
    # `il 5 di sera` is a day, where `alle 5 di sera` is an hour.
    {~r/(?<!\p{L})((?:il|ogni) \d{1,2}) di (sera|mattina|notte)(?!\p{L})/iu, "\\1 la \\2"},
    # `nel tardo pomeriggio` is a part of the afternoon.
    {~r/(?<!\p{L})nel (?:tardo|primo) (?=pomeriggio(?!\p{L}))/iu, "nel "},
    {~r/(?<!\p{L})in (?:tarda |prima )?serata(?!\p{L})/iu, "di sera"},
    {~r/(?<!\p{L})(?:in (?:tarda |prima )?mattinata|di (?:primo mattino|prima mattina|buon mattino))(?!\p{L})/iu,
     "di mattina"},
    {~r/(?<!\p{L})a tarda notte(?!\p{L})/iu, "di notte"},
    # `tutti gli ultimi venerdì` is every last one.
    {~r/(?<!\p{L})tutti gli ultimi (?=(?:(?:lune|marte|mercole|giove|vener)dì|sabati)(?!\p{L}))/iu,
     "ogni ultimo "},
    # `giovedì 9.30`, where `giovedì 9.10` may be a day of October.
    {~r/(?<!\p{L})(?:lun|mar|mer|gio|ven|sab|dom)(?:edì|tedì|coledì|vedì|erdì|ato|enica)?\.? \K(\d{1,2})\.(00|1[3-9]|[2-5]\d)(?![\d.,]| ?[€$£%]| euro)/iu,
     "\\1:\\2"},
    {~r/(?<!\p{L})(?:chius|apert)[oaie] \K(?:il|nel) fine settimana(?! ?\d(?!\d* (?:volte|x)(?!\p{L})|\d?(?::\d| alle \d| ?[-–] ?\d))|\p{L}| pross| scors)/iu,
     "nei fine settimana"},
    # `chiuso il lunedì` is every Monday.
    {~r/(?<!\p{L})(?:chius|apert)[oaie] \K(?:il|la) (lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica) e (?:il |la )?(lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica)(?! ?\d(?!\d* (?:volte|x)(?!\p{L})|\d?(?::\d| alle \d| ?[-–] ?\d))|\p{L}| pross| scors)/iu,
     "ogni \\1 e \\2"},
    {~r/(?<!\p{L})(?:chius|apert)[oaie] \K(?:il|la) (lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica)(?! ?\d(?!\d* (?:volte|x)(?!\p{L})|\d?(?::\d| alle \d| ?[-–] ?\d))|\p{L}| pross| scors| e )/iu,
     "ogni \\1"},
    {~r/(?<!\p{L})mezzogiorno (?:solare|vero)(?!\p{L})/iu, "culminazione del sole"},
    {~r/(?:\d|di mattina|di sera|di notte|pomeriggio|mezzogiorno|mezzanotte)\K in punto(?!\p{L})/iu,
     ""},
    {~r/(?<!\p{L})lir[ae](?= sterlin[ae](?!\p{L}))/iu, ""},
    # `quando a Tokyo sono le 18 che ore sono a Roma`
    {~r/^\s*(?i:quando) \Ka (\p{Lu}[\p{L} ]*?) (sono le|è l') ?(\d{1,2}(?:[:.]\d\d)?|una)(?!\p{L})/u,
     "\\2 \\3 a \\1"},
    # `da adesso alle 18 a Tokyo`
    {~r/^\s*\K(?i:da )?(?i:adesso|ora) (?:fino )?alle (\d{1,2})(?![\d:.])(?= (?:a|di) \p{Lu}|\s*$)/u,
     "adesso a \\1:00"},
    {~r/^\s*\K(?i:da )?(?i:adesso|ora) (?:fino )?alle (\d{1,2})[:.](\d\d)(?= (?:a|di) \p{Lu}|\s*$)/u,
     "adesso a \\1:\\2"},
    # `entro le 17`, which is as far as five.
    {~r/(?<!\p{L})entro le(?= \d{1,2}(?:[:.]\d\d)?(?!\d| ?[\p{L}€%]))/iu, "fino alle"},
    {~r/(?<!\p{L})ad(?= (?:adesso|ora|agosto|aprile|ottobre)(?!\p{L}))/iu, "a"},
    # `2 ore dalle 9`, and not `ogni 8 ore dalle 7`
    {~r/(?<!ogni \d ore )(?<!ogni \d\d ore )(?<!ogni \d minuti )(?<!ogni \d\d minuti )(?<!ogni mezz['’]ora )(?<!ogni mezzora )(?<=\d ore |\d minuti |mezz['’]ora |mezzora )dalle(?= \d{1,2}(?:[:.]\d\d)?\s*$)/iu,
     "dopo le"},
    # `i lunedì alle 9` and `di sabato` are of every week.
    {~r/^\s*\K(?:i|di|le)(?= (?:lunedì|martedì|mercoledì|giovedì|venerdì|sabat[oi]|domenic(?:a|he))(?!\p{L}))/iu,
     "ogni"},
    {~r/(?<=dì |sabato |domenica )a otto(?!\p{L})/iu, "tra 1 settimana"},
    {~r/(?<!\p{L})(second|prim)a metà(?= (?:del |dell['’] ?anno )?\d{4}(?!\d))/iu,
     "\\1o semestre"},
    # So much for each hour, week, month or year, said with one word.
    {~r/(?:€|euro|\$) \Korari(?!\p{L})/iu, "all' ora"},
    {~r/(?:€|euro|\$) \Kgiornalieri(?!\p{L})/iu, "al giorno"},
    {~r/(?:€|euro|\$) \Ksettimanali(?!\p{L})/iu, "a settimana"},
    {~r/(?:€|euro|\$) \Kmensili(?!\p{L})/iu, "al mese"},
    {~r/(?:€|euro|\$) \Kannu(?:i|ali)(?!\p{L})/iu, "all' anno"},
    {~r/(?<=miglia )orarie(?!\p{L})/iu, "all' ora"},
    # `90 € in due`, `120 € tra 3 persone`
    {~r/(?:€|euro) \K(?:in|tra|fra)(?= (?:(?:due|tre|quattro|cinque|sei|sette|otto|nove|dieci)(?: persone| amici)?|\d{1,2} (?:persone|amici))\s*\??\s*$)/iu,
     "diviso"},
    {~r/(?<!\p{L})nr\.?(?= ?\d)/iu, "n."},
    {~r/(?<!\d )(?<!\d)(?<!\p{L})(?:due|tre|quattro|cinque|sei|sette|otto|nove|dieci) \p{L}+ \Kda(?= \d+(?:[.,]\d+)* ?(?:€|euro(?!\p{L})))/iu,
     "a"},
    # `le 9 e le 17`, `le 18 di Berlino`
    {~r/^\s*\Kle(?= \d{1,2}(?:[:.]\d\d)? e (?:al)?le \d)/iu, "alle"},
    {~r/(?<=\d )ora di(?= \p{Lu})/u, "a"},
    {~r/^\s*\Kche or[ae] (?:sono|è)(?: adesso| ora)?(?=\s*\??\s*$)/iu, "adesso"},
    {~r/(?<!\p{L})(?i:orario)(?= (?:a|di|in) \p{Lu})/u, "ora"},
    # An hour alone, or with a place after it.
    {~r/^\s*\Kle(?= (?:\d{1,2}|una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici|tredici|quattordici|quindici|sedici|diciassette|diciotto|diciannove|venti|ventuno|ventidue|ventitré|ventitre|ventiquattro)\s*\??\s*$| \d{1,2} (?:a|in|di|ora di) \p{L})/iu,
     "alle"},
    # A length with an article, before what it is of.
    {~r/(?<!\p{L})un['’] ?(?=ora di (?:pausa|pranzo))/iu, "1 "},
    {~r/\p{L}dì \d{1,2} \K(?:nel|del)(?= [12]\d{3}(?!\d))/iu, "in"},
    # `il 15 del mese` is that day of it.
    {~r/^\s*il \d{1,2}\K[°º]?(?= del mese(?!\p{L}))/iu, "° giorno"},
    # What is typed without its accent.
    {~r/(?<!\p{L})(?:lune|marte|mercole|giove|vener)\Kdi(?!\p{L})/iu, "dì"},
    {~r/(?<!\p{L})piu(?!\p{L})/iu, "più"},
    {~r/(?<!\p{L})ieri l['’] ?altro(?!\p{L})/iu, "altroieri"},
    # `3 giorni dopo domani` counts from tomorrow.
    {~r/^\s*\Kdopo domani(?!\p{L})/iu, "dopodomani"},
    # `un lunedì sì e uno no` and `a lunedì alterni` are every other Monday.
    {~r/(?<!\p{L})una?(?= \p{L}+ sì e una? (?:\p{L}+ )?no(?!\p{L})| \p{L}+ sì e uno no(?!\p{L}))/iu,
     "ogni 2"},
    {~r/(?<=\p{L}) sì e un[oa]? (?:\p{L}+ )?no(?!\p{L})/iu, ""},
    {~r/(?<!\p{L})a(?= \p{L}+ altern[ie](?!\p{L}))/iu, "ogni 2"},
    {~r/(?<=\p{L}) altern[ie](?!\p{L})/iu, ""},
    # The first of the month, where more than its month comes after it.
    {~r/(?<!\p{L})(?:il |dal |al |l['’])\K(?:1[°º]|primo)(?= (?:(?:al|e il|e l['’]) ?\d{1,2}(?![\d°º])|di ogni mese(?!\p{L})))/iu,
     "1"},
    # `gli anni novanta`
    {~r/(?<=anni )venti(?!\p{L})/iu, "1920"},
    {~r/(?<=anni )trenta(?!\p{L})/iu, "1930"},
    {~r/(?<=anni )quaranta(?!\p{L})/iu, "1940"},
    {~r/(?<=anni )cinquanta(?!\p{L})/iu, "1950"},
    {~r/(?<=anni )sessanta(?!\p{L})/iu, "1960"},
    {~r/(?<=anni )settanta(?!\p{L})/iu, "1970"},
    {~r/(?<=anni )ottanta(?!\p{L})/iu, "1980"},
    {~r/(?<=anni )novanta(?!\p{L})/iu, "1990"},
    # `metri quadri` is said as often as `metri quadrati`.
    {~r/(?<!\p{L})(?:metr|chilometr|centimetr|ettometr|pied|pollic|migli|iard)\p{L} \Kquadr[oi](?!\p{L})/iu,
     "quadrati"},
    # `20 € al chilo` and `7 litri ogni 100 km` are a rate, and `3 mele da 2 €` a price.
    {~r/(?:€|euro|\$) \K(?:al(?= )|all(?=['’])['’]) ?(?=(?:chilo|kg|chilogrammo|litro|metro|etto|ettogrammo|grammo|quintale|mq|m²|l|g|km|chilometro|pezzo)(?![\p{L}\p{N}]))/iu,
     "per "},
    {~r/(?<!\p{L})ogni(?= 100 ?(?:km|chilometri)(?!\p{L}))/iu, "per"},
    {~r/(?<![\p{L}\p{N}])\d+ \p{L}+ \Kda(?= \d+(?:[.,]\d+)* ?(?:€|euro(?!\p{L})))/iu, "a"},
    {~r/(?<!\p{L})sono (?:passat|trascors)[ie](?= da)/iu, ""},
    {~r/(?<!\p{L})Natali(?!\p{L})/u, "Natale"},
    # `ogni giorno d'agosto`
    {~r/(?<!\p{L})d['’] ?(?=(?!ora(?!\p{L}))\p{L})/iu, "di "},
    # `quanti giorni mancano questo mese` asks what is left of it.
    {~r/(?<!\p{L})mancano(?= (?:in |nel(?:la|l['’])? ?)?quest)/iu, "restano"},
    # `a testa` and `a notte` are for each, and no conversion.
    {~r/(?<!\p{L})a(?= (?:notte|testa|biglietto|copia|pezzo)(?!\p{L}))/iu, "per"},
    {~r/(?<=\d\/\d) di(?= (?:miglio|litro|chilo|metro|ora|tazza|cucchiaio|cucchiaino)(?!\p{L}))/iu,
     ""},
    {~r/(?<=anni )['’](?=[3-9]0(?!\d))/iu, "19"},
    {~r/(?<!\p{L})(?:intorno|attorno) al(?= \d)/iu, "circa"},
    {~r/(?<!\p{L})(?:l(?!['’]altro ?ieri)|dell|(?<!fino )all|dall|nell|sull)\K['’] ?(?=[\p{L}\d])/iu,
     "' "},
    {~r/(?<!\p{L})un['’] ?(?=\p{L})/iu, "una "},
    # `prima` alone is `before`.
    {~r/(?<!\p{L})(?:la )?\Kprima(?= (?:settimana|domenica|metà|quindicina|notte|parte|decade)(?!\p{L}))/iu,
     "1ª"},
    # The two weekdays with a plural of their own.
    {~r/(?<!\p{L})domeniche(?!\p{L})/iu, "domenica"},
    {~r/(?<!\p{L})sabati(?!\p{L})/iu, "sabato"},
    # `verso la fine di marzo` is late in it, and `a fine mese` the end of the month.
    {~r/(?<!\p{L})verso (?:la )?fine(?!\p{L})/iu, "tardo"},
    {~r/(?<!\p{L})(?:(?<!fino )a )?fine(?= (?:mese|trimestre)(?!\p{L}))/iu, "fine del"},
    {~r/(?<!\p{L})(?:(?<!fino )a )?fine(?= anno(?!\p{L}))/iu, "fine dell'"},
    {~r/(?<!\p{L})fino\K ad?(?!\p{L})/iu, ""},
    {~r/(?<!\p{L})fino \Kalle(?!\p{L})/iu, "le"},
    {~r/(?<!\p{L})fino \Kalla(?!\p{L})/iu, "la"},
    {~r/(?<!\p{L})fino \Kall['’] ?/iu, "l' "},
    {~r/(?<!\p{L})fino \Kal(?!\p{L})/iu, "il"},
    # `ore 18` and `alle ore 18` are `alle 18`, where `2 ore 30 minuti` is a length.
    {~r/(?<!\p{L})(?:dalle|alle|delle|le) \Kore (?=\d)/iu, ""},
    {~r/(?<![\p{L}\d])(?<!\d )(?<!lle )(?<!le )(?<!due )(?<!tre )(?<!sei )(?<!otto )(?<!quattro )ore(?= \d{1,2}(?:[.:][0-5]\d)?(?![\d,.:]| ?(?:e|minut|min|sec)))/iu,
     "alle"},
    # `il giorno 15` is `il 15`.
    {~r/(?<!\p{L})(?:il|al|dal|del|nel) \Kgiorno (?=\d{1,2}(?![\d.,\/:]))/iu, ""},
    {~r/(?<!\p{L})a partire (?=d(?:a|al|alla|alle|all['’])(?!\p{L}))/iu, ""}
  ])

  # Reckon.Tokenizer.HourOrNow

  table(:hour_or_now, %{
    said: ["ora", "orario"],
    after_words: ~w(da fino a e = tra fra),
    of_a_place: ~w(di a in)
  })

  # Reckon.Tokenizer.Factorials

  table(:factorials_names, "fattoriale")

  # Reckon.Tokenizer.FromDay

  table(:from_day_in, ~w(tra fra))
  table(:from_day_in_year, ~w(nel))
  table(:from_day_from_now, [["a", "partire", "da"], ["da"]])
  none(:from_day_openings)
  none(:from_day_week_further)
  none(:from_day_week_prefixes)
  none(:from_day_next_to_last)
  none(:from_day_weeks_in)
  none(:from_day_articles)
  none(:from_day_inside)
  none(:from_day_ago)
  none(:from_day_weeks)

  # Reckon.Tokenizer.HalvedMonths

  table(:halved_months_parts, ~w(metà terzo quindicina))
  table(:halved_months_positions, ~w(prima primo seconda secondo ultima ultimo))

  # Reckon.Tokenizer.HolidayNames

  table(:holiday_names_in_year, ["nel", "del"])

  table(
    :holiday_names_follows,
    ~w(o ed scorso scorsa prossimo prossima questo questa è a al ad nel di del dell' e alle all' dalle dall' fino cade era che durante ogni tutti
       un fino per tra fra da dal mattina pomeriggio sera notte meno più)
  )

  # Reckon.Tokenizer.Moments

  table(:moments_at, ~w(a al))
  table(:moments_hour_articles, ~w(le l'))
  none(:moments_hour_of_day)
  table(:moments_on, ~w(di del il))
  none(:moments_middle_articles)
  none(:moments_tomorrow)

  # Reckon.Tokenizer.MoneyPeriods

  table(:money_periods_each, [["al"], ["alla"], ["all'"], ["all’"], ["a"]])
  table(:money_periods_times, ~w(volta volte))
  table(:money_periods_articles, ~w(un una))

  # Reckon.Tokenizer.MonthDaySpans

  table(
    :month_day_spans_spans,
    ~r/(?<!\p{L})(?:ogni mese|tutti i mesi)(?<span> dal (?<first>\d{1,2}) al (?<last>\d{1,2}))(?!\d)/iu
  )

  # Reckon.Tokenizer.OperatorWords

  table(:operator_words_signs, ["negativo"])
  table(:operator_words_articles, ~w(un una uno il la lo l' i gli le dei degli delle))

  # Reckon.Tokenizer.OutOf

  table(:out_of_words, [["su"], ["di"]])
  none(:out_of_by)

  # Reckon.Tokenizer.PartsOfDay

  table(:parts_of_day_named, %{
    "stamattina" => {0, :morning},
    "stamani" => {0, :morning},
    "stasera" => {0, :evening},
    "stanotte" => {0, :night},
    "domattina" => {1, :morning}
  })

  table(:parts_of_day_this, ~w(questa questo))

  table(:parts_of_day_last_night, [
    ~w(la notte scorsa),
    ~w(la scorsa notte),
    ~w(notte scorsa),
    ~w(scorsa notte)
  ])

  table(:parts_of_day_of, ["del", "di", "dell'"])
  table(:parts_of_day_articles, ~w(il la))

  table(:parts_of_day_beside, [
    {~w(dopo il), :after},
    {~w(dopo), :after},
    {~w(prima di), :before},
    {~w(prima del), :before}
  ])

  # Reckon.Tokenizer.PerThing

  table(:per_thing_joining, ~w(per x × * ·))

  # Reckon.Tokenizer.PeriodEdges

  table(:period_edges_edges, %{"inizio" => 1, "fine" => -1})

  table(:period_edges_stretches, %{
    "primi" => :early,
    "inizi" => :early,
    "metà" => :middle,
    "tardo" => :late
  })

  none(:period_edges_one_word)
  table(:period_edges_after_words, "dopo")
  none(:period_edges_after_unit)

  # Reckon.Tokenizer.PeriodParts

  table(:period_parts_bridges, [
    "di",
    "del",
    "dell'",
    "della",
    "il",
    "la",
    "nel",
    "nella",
    "a",
    "al"
  ])

  table(:period_parts_quarters, ["Q", "T"])
  none(:period_parts_week_of_month)
  none(:period_parts_calendar_weeks)

  # Reckon.Tokenizer.Places

  table(:places_questions, {~w(che qual è sono la l' ora ore attuale adesso), ~w(ora ore l'ora)})
  none(:places_time)

  # Reckon.Tokenizer.Remainders

  table(:remainders_before, "resto")

  # Reckon.Tokenizer.SaidLengths

  table(:said_lengths_plus, ["più"])
  table(:said_lengths_times, ["per", "volte"])
  table(:said_lengths_divided, ["diviso per", "diviso"])
  table(:said_lengths_into, ["in"])
  table(:said_lengths_units, ["minuti", "secondi", "ore"])
  table(:said_lengths_per, ["al", "a"])
  table(:said_lengths_distances, ["km", "chilometro", "chilometri"])

  table(:said_lengths_lengths, [
    {~r/(?<![\p{L}\p{N}])(?:tre|3) quarti d['’]ora(?!\p{L})/iu, "45 minuti"},
    {~r/(?<![\p{L}\p{N}])(?:(?:un|1) )?quarto d['’]ora(?!\p{L})/iu, "15 minuti"},
    {~r/(?<![\p{L}\p{N}])mezz['’]? ?ora(?!\p{L})/iu, "mezza ora"},
    {~r/(?<![\p{L}\p{N}])mezza giornata(?!\p{L})/iu, "mezzo giorno"},
    {~r/(?<![\p{L}\p{N}])un['’] ?(?=ora(?!\p{L}))/iu, "una "}
  ])

  # Reckon.Tokenizer.SaidWith

  table(:said_with_each_of, ["da", "di"])
  table(:said_with_for, "per")
  table(:said_with_off, ~w(sconto ribasso))
  table(:said_with_breaks, ~w(pausa))

  # Reckon.Tokenizer.Sentence

  table(:sentence_numbered, true)

  # What a capital A stands for as the first word of a sentence.
  table(:sentence_small_a, "a")

  # Reckon.Tokenizer.SeveralPlaces

  table(:several_places_asks_time, ~r/^(?:che ore sono|che ora è|ora|adesso) a$/iu)

  # Reckon.Tokenizer.SeveralPrices

  table(:several_prices_together, "per")
  table(:several_prices_each, ~w(ciascuno ciascuna cadauno))

  table(:several_prices_apart, ~w(
      tra fra differenza o ogni ciascuno per era erano adesso ora prima dopo non resto rimborso credito
      budget limite saldo acconto stipendio salario entrata entrate guadagnato risparmiato speso
      pagato devo resta scontato senza salvo tranne meno
    ))

  table(:several_prices_more, ~w(mancia sovrapprezzo))
  table(:several_prices_less, ~w(sconto ribasso riduzione))
  table(:several_prices_with, ~w(con più))

  # Reckon.Tokenizer.ShortDates

  table(:short_dates_months, %{
    "gen" => "gennaio",
    "feb" => "febbraio",
    "mar" => "marzo",
    "apr" => "aprile",
    "mag" => "maggio",
    "giu" => "giugno",
    "lug" => "luglio",
    "ago" => "agosto",
    "set" => "settembre",
    "sett" => "settembre",
    "ott" => "ottobre",
    "nov" => "novembre",
    "dic" => "dicembre"
  })

  table(:short_dates_after_day, ~r/(?<=\d )(\p{L}{3,4})(?![\p{L}\p{N}])\.?/iu)
  none(:short_dates_month_names)
  none(:short_dates_weekdays)

  # Reckon.Tokenizer.SmallChange

  table(:small_change_hundredths, %{
    "centesimo" => [:EUR],
    "centesimi" => [:EUR],
    "cent" => [:EUR]
  })

  none(:small_change_thousands)
  none(:small_change_everyday)

  # Reckon.Tokenizer.Spelled

  table(
    :spelled_shared_by,
    ~r/(?<!\p{L})(?:divis|ripartit|condivis)[oaie]\s+(?:(?:in|tra|fra|per)\s+)?$/iu
  )

  none(:parts_of_day_compound)
  none(:parts_of_day_up_to)

  none(:spelled_ways_next)
  table(:spelled_between, ~w(di su a in da senza e o))
  none(:spelled_clock_before)
  none(:spelled_half_to)
  none(:spelled_hundreds)

  # Reckon.Tokenizer.SpokenSums

  table(:spoken_sums_before, %{
    "il doppio di" => 2,
    "doppio di" => 2,
    "il triplo di" => 3,
    "triplo di" => 3,
    "radice quadrata di" => :root,
    "radice di" => :root,
    "quadrato di" => {:power, 2},
    "cubo di" => {:power, 3},
    "sqrt" => :root,
    "√" => :root
  })

  table(:spoken_sums_after_number, %{
    "al quadrato" => {:power, 2},
    "al cubo" => {:power, 3},
    "alla seconda" => {:power, 2},
    "alla terza" => {:power, 3},
    "alla quarta" => {:power, 4},
    "alla quinta" => {:power, 5},
    "alla sesta" => {:power, 6},
    "alla settima" => {:power, 7},
    "alla ottava" => {:power, 8},
    "all' ottava" => {:power, 8},
    "alla nona" => {:power, 9},
    "alla decima" => {:power, 10}
  })

  table(:spoken_sums_verbs, [
    {~w(dividere dividi), ~w(tra fra per), :divide},
    {~w(aumentare aumenta), ~w(del di), :plus},
    {~w(ridurre riduci), ~w(del di), :minus}
  ])

  table(:spoken_sums_unanswered, [
    "che giorno dell'anno",
    "numero di settimana",
    "bisestile",
    "sin",
    "cos",
    "tan",
    "seno",
    "coseno",
    "tangente",
    "valore assoluto",
    "ln",
    "radice cubica",
    "logaritmo",
    "log",
    "in decimale",
    "come decimale",
    "come frazione"
  ])

  table(:spoken_sums_unasked, ["che settimana"])
  table(:spoken_sums_holidays, ~w(natale pasqua ramadan))
  table(:spoken_sums_left_over, ~w(rimanenti restanti))

  # Reckon.Tokenizer.TimesThere

  table(:times_there_there, ~w(a ad di))

  # Reckon.Tokenizer.ToldSums

  table(:told_sums_told, [
    {~w(somma sommare aggiungi aggiungere), ~w(e a più), :plus},
    {~w(sottrai sottrarre togli togliere), ~w(da), {:turned, :minus}},
    {~w(moltiplica moltiplicare), ~w(per), :times},
    {~w(dividi dividere), ~w(per tra fra), :divide}
  ])

  table(:spoken_sums_plus_minus, {~w(più), ~w(meno)})
  none(:spoken_sums_decade_articles)
  none(:spoken_sums_there_is_left)
  table(:told_sums_compared, %{"più di" => :plus, "meno di" => :minus})

  # Reckon.Trip

  table(:trip_counted_from, ~w(partire contare))

  # Reckon.Tokenizer.UnreadSums

  table(:unread_sums_rounding, ~w(arrotonda arrotondare arrotondato arrotondata))
  table(:unread_sums_halves, ~w(metà mezzo mezza))
  table(:unread_sums_over, ~w(su fino))

  table(
    :unread_periods_yearly,
    ~w(annualmente trimestralmente mensilmente quindicinalmente settimanalmente)
  )

  table(:unread_sums_added, ~w(più meno))
  table(:unread_sums_in_price, [])
  table(:unread_sums_growing, ~w(raddoppiare triplicare))

  # Reckon.Tokenizer.WayThere

  table(:way_there_to, ["per"])

  # Reckon.Tokenizer.WrittenOrdinals

  table(:written_ordinals_suffixes, ~w(º ª ° o a))
  none(:written_ordinals_tens)

  table(:written_ordinals_of_a_date, [
    {~r/(?<!\p{L})ogni (?<day>(?<ordinal>primo)) (?:gennaio|febbraio|marzo|aprile|maggio|giugno|luglio|agosto|settembre|ottobre|novembre|dicembre)(?!\p{L})/iu,
     ""},
    # `il quindici di ogni mese`, `l'otto di ogni mese` and `ogni cinque giugno`
    {~r/(?<!\p{L})(?<!tranne )(?<!eccetto )(?<!salvo )(?:(?:il|i) )(?<day>(?<ordinal>\p{L}+))(?= (?:di ogni|del) mese(?!\p{L}))/iu,
     ""},
    {~r/(?<!\p{L})ogni (?<day>(?<ordinal>\p{L}+))(?= (?:gennaio|febbraio|marzo|aprile|maggio|giugno|luglio|agosto|settembre|ottobre|novembre|dicembre)(?!\p{L}))/iu,
     ""}
  ])

  none(:written_ordinals_of_number)
  none(:occasions_plural_ending)

  # Days of a month one after another: what opens them, how each ends, by its number or
  # as the rest do, and what joins them.
  table(:month_day_spans_written, {" il ", %{}, "", " e il "})

  none(:weekday_on_day_at)
  none(:weekday_on_day_articles)

  # The units that Reckon has and CLDR has not, as an amount of each is written.
  table(:own_units_written, %{
    "metric-horsepower" => %{one: "{0} CV", other: "{0} CV"}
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

  table(:unread_periods_days, ~w(festivi))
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

  none(:week_last_in_a_word)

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
    ~r/^(?:cines|ebraic|islamic|musulman|persian|iranian|ind[uù]|thailandes|tibetan|vietnamit|corean|etiop|ortodoss|grec|russ|serb|ucrain|copt|armen|giulian|american|canades|britannic|ingles|frances|lunar)(?:[oaei])?$/iu
  )

  none(:holiday_names_no_noun)

  none(:kilo_word)

  none(:moved_dates_lasting)

  none(:operator_words_no_dash)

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

  none(:time_of_day_clock_hours)

  none(:time_of_day_no_hour)

  none(:times_each_degrees)

  none(:unread_sums_until)

  none(:weekday_on_day_last)

  none(:clock_marks)

  none(:named_values_beside)

  table(:holidays_unlisted, %{"Father’s Day" => "festa del papà"})

  table(:clock_words_times, ~w(volt[ae]))

  table(:clock_words_runs_on, ["alle", "fino a", "fino alle", "al?"])

  table(:clock_words_runs_to, ["fino a"])

  table(
    :clock_words_runs_to_after_time,
    ~w(mezzogiorno mezzanotte mezz[ao] quarto mattina pomeriggio sera notte)
  )

  none(:clock_words_runs_to_joined)

  table(:clock_words_no_hour_after, ["su"])

  none(:clock_words_hour_written)

  table(:clock_words_joining_hours, ["alle", "a", "e"])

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

  table(:several_days_time_before, ["alle?"])

  none(:several_days_time_marks)

  none(:scanner_after_month)

  none(:scanner_before_month)

  none(:scanner_after_year)

  none(:scanner_time_in_a_run)

  none(:compared_percent)

  table(:span_many, ["quante", "quanti"])

  table(:span_long, ["quanto tempo", "quanto"])

  none(:span_time)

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

  none(:recurrence_next_workday)

  none(:distance_in_a_word)

  none(:kinds_weekday_articles)

  table(:left_out_in, ~w(in a ad))
  table(:ago, ["fa"])

  # Reckon.Tokenizer.ClockDays

  table(:clock_days, %{
    at: " alle ",
    amounts: %{"quarto" => 15, "mezza" => 30, "mezzo" => 30},
    bare?: false,
    turned:
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<range>(?:(?:dalle|tra|fra) )?(?:le )?(?:(?:\d{1,2}|una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici) (?:e|meno) (?:un )?(?:quarto|mezz[ao]|cinque|dieci|venti|venticinque)|(?:\d{1,2}|una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici)(?::\d\d)?) ?(?:alle|e|[-–—]) ?(?:le )?(?:(?:\d{1,2}|una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici) (?:e|meno) (?:un )?(?:quarto|mezz[ao]|cinque|dieci|venti|venticinque)|(?:\d{1,2}|una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici)(?::\d\d)?)),? (?:(?<!manca |mancano |fino )a (?=Natale|Pasqua|Capodanno|Ferragosto))?(?<day>Natale|Pasqua|Capodanno|Ferragosto|(?:lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica)(?:(?:, | e )(?:lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica))+|(?:(?:lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica)|oggi|domani|dopodomani|ieri)(?: (?:mattina|pomeriggio|sera|notte))?|stamattina|stasera|stanotte|il \d{1,2} (?:gennaio|febbraio|marzo|aprile|maggio|giugno|luglio|agosto|settembre|ottobre|novembre|dicembre)(?: 20\d\d)?)(?=\s*(?:$|[,;.!?)])| (?:in|per|con)(?!\p{L}))/iu,
    ends:
      ~r/(?<!\p{L})(?:alle|tra le|fra le|e le|le|[-–—])\s+\K(?<hour>\d{1,2}|una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici)(?![\p{L}\p{N}:.-]| ?[%$€£¥]| (?:di|del|della) (?:mattina|mattino|pomeriggio|sera|notte)(?!\p{L})| (?:gennaio|febbraio|marzo|aprile|maggio|giugno|luglio|agosto|settembre|ottobre|novembre|dicembre)(?!\p{L}))/iu,
    starts:
      ~r/(?:^\s*|(?<!\p{L})(?:(?:dalle|tra le|fra le) |(?:domani|oggi|ieri),? |(?:lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica),? (?!\d)))\K(?<hour>\d{1,2}|una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici)(?= (?:alle|e|fino alle) )/iu,
    # `tra le nove e le cinque venerdì`
    bare: [
      ~r/(?<!\p{L})(?:tra|fra) le \K(?<hour>\d{1,2}|una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici)(?= e le (?:\d{1,2}|una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici)(?=\s*(?:$|[;!?]|[,.](?!\d))| (?:domani|oggi|dopodomani|il (?:prossimo )?\d|(?:lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica)(?!\p{L})|(?:ogni|fino|con|in) )))/iu,
      ~r/(?<!\p{L})(?:tra|fra) le (?:\d{1,2}|una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici) e le \K(?<hour>\d{1,2}|una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici)(?=\s*(?:$|[;!?]|[,.](?!\d))| (?:domani|oggi|dopodomani|il (?:prossimo )?\d|(?:lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica)(?!\p{L})|(?:ogni|fino|con|in) ))/iu
    ],
    ranges: [
      ~r/(?<!\p{L})(?:dalle|alle|tra le|fra le|e le|le|[-–—])\s+\K(?<hour>\d{1,2}|una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici) (?<way>e|meno) (?:un )?(?<amount>quarto|mezz[ao]|cinque|dieci|venti|venticinque)(?![\p{L}\p{N}:.-]| ?%)/iu,
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<!\bil |\bi )(?<hour>\d{1,2}|una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici) (?<way>e|meno) (?:un )?(?<amount>quarto|mezz[ao]|cinque|dieci|venti|venticinque)(?= ?(?:alle|e le|[-–—])(?!\p{L}))/iu
    ],
    patterns: [
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<!\d |una |due |tre |quattro |cinque |sei |sette |otto |nove |dieci |undici |dodici |mezza |quarto |mezzogiorno |[-–—] |e |fino )(?:(?:alle|le) |(?:all|l)[\'’] ?)(?<hour>\d{1,2}|una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici) (?<way>e|meno) (?:un )?(?<amount>quarto|mezz[ao]|cinque|dieci|venti|venticinque),? (?:(?<!manca |mancano |fino )a (?=Natale|Pasqua|Capodanno|Ferragosto))?(?<day>Natale|Pasqua|Capodanno|Ferragosto|(?:lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica)(?:(?:, | e )(?:lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica))+|(?:(?:lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica)|oggi|domani|dopodomani|ieri)(?: (?:mattina|pomeriggio|sera|notte))?|stamattina|stasera|stanotte|il \d{1,2} (?:gennaio|febbraio|marzo|aprile|maggio|giugno|luglio|agosto|settembre|ottobre|novembre|dicembre)(?: 20\d\d)?)(?=\s*(?:$|[,;.!?)])| (?:in|per|con)(?!\p{L}))/iu,
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<!\d |una |due |tre |quattro |cinque |sei |sette |otto |nove |dieci |undici |dodici |mezza |quarto |mezzogiorno |[-–—] |e |fino )(?:(?:alle|le) |(?:all|l)[\'’] ?)(?<hour>\d{1,2}|una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici)(?:[:.](?<amount>\d\d))?,? (?:(?<!manca |mancano |fino )a (?=Natale|Pasqua|Capodanno|Ferragosto))?(?<day>Natale|Pasqua|Capodanno|Ferragosto|(?:lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica)(?:(?:, | e )(?:lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica))+|(?:(?:lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica)|oggi|domani|dopodomani|ieri)(?: (?:mattina|pomeriggio|sera|notte))?|stamattina|stasera|stanotte|il \d{1,2} (?:gennaio|febbraio|marzo|aprile|maggio|giugno|luglio|agosto|settembre|ottobre|novembre|dicembre)(?: 20\d\d)?)(?=\s*(?:$|[,;.!?)])| (?:in|per|con)(?!\p{L}))/iu,
      ~r/(?<![\p{L}\p{N}:.,\/-])(?:(?<!manca |mancano |fino )a (?=Natale|Pasqua|Capodanno|Ferragosto))?(?<day>Natale|Pasqua|Capodanno|Ferragosto|(?:lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica)(?:(?:, | e )(?:lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica))+|(?:(?:lunedì|martedì|mercoledì|giovedì|venerdì|sabato|domenica)|oggi|domani|dopodomani|ieri)(?: (?:mattina|pomeriggio|sera|notte))?|stamattina|stasera|stanotte|il \d{1,2} (?:gennaio|febbraio|marzo|aprile|maggio|giugno|luglio|agosto|settembre|ottobre|novembre|dicembre)(?: 20\d\d)?),? (?:(?:alle|le) |(?:all|l)[\'’] ?)(?<hour>\d{1,2}|una|due|tre|quattro|cinque|sei|sette|otto|nove|dieci|undici|dodici) (?<way>e|meno) (?:un )?(?<amount>quarto|mezz[ao]|cinque|dieci|venti|venticinque)(?![\p{L}\p{N}:.-]| ?%)/iu
    ]
  })

  none(:times_of_day_from_hour)

  none(:unread_day_articles)

  none(:time_range_of_month)

  table(:zone_question_openings, ["la", "qual è la", "quale è la"])

  none(:day_before_yesterday)

  table(:about_portion, ~w(su))

  none(:bare_days_to)

  none(:day_ranges_unlike_to)

  none(:everyday_units_by)

  none(:moments_of_the_day)

  none(:parts_of_day_at)

  none(:period_edges_to_the_end)

  none(:period_edges_articles)

  none(:placed_weekdays_year)

  none(:places_into)

  none(:relative_months_coming)

  table(:remainders_between, ~w(modulo))

  table(:scales_before_symbol, %{"mln" => 1_000_000, "mld" => 1_000_000_000})

  none(:sentence_before_time)

  none(:sentence_at_time)

  none(:several_days_this)

  table(:spelled_sign, ~w(negativo))

  none(:spelled_before_also_words)
  none(:spelled_also_words)

  table(:spelled_into, ~w(in))

  none(:spelled_hundred_alone)

  none(:time_of_day_hours_after_at)

  none(:times_each_every)

  none(:uncounted_one_or_more)

  table(:unread_sums_bases, ~w(esadecimale binario ottale decimale romano lettere))

  none(:wages_per)

  none(:wages_of_each)

  none(:written_ordinals_genitives)

  none(:compared_adjectives)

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
  # they are the word: `6pm sale`.
  table(
    :city_words,
    ~w(adoni americana anguilla arcangelo augusta aurora bari bello beni bimbo boma braga colina colonia concordia copto coro corona costanza cuneo damasco delta derby diadema divo erode fiume foggia fontana formosa franca lampa latina lilla lima lira magnesia male man manta marchesi mascara merca merlo mesa metro miri mito mobile modesto monaco montero morbi mosca nome paradise parla pasto pili plano ponce porto potenza prato puri regina reno reunion rialto riga riunione rosario saga sale salta salto sano semel serra soma sopore sorriso tanga tanta tarso tema tiro troll turbo valletta van ventura vespasiano vigo) ++
      ["la riunione", "la banda", "la mecca", "la romana", "la serena"]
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
    il lo la gli le un uno una del dello della dei degli delle al allo alla ai agli alle dal dallo dalla dai dagli dalle nel nello nella nei negli nelle sul sullo sulla sui sugli sulle questo questa questi queste è sono era quanto quanti quant fanno calcola mio mia con per americani americano britanniche canadesi svizzeri giapponesi cinese totali primavera estate autunno inverno
  ))
end
