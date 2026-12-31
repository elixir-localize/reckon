defmodule Reckon.Language.French do
  @moduledoc false

  use Reckon.Language, code: :fr

  traits(
    so: [
      :hour_of_a_place,
      :bare_day_numbers,
      :ordinal_days,
      :weeks_of_eight_days,
      :article_for_every,
      :opened_plurals,
      :hours_in_words,
      :hours_set_apart,
      :marked_ordinals,
      :millions_of,
      :from_and_to_with_articles,
      :plural_in_s,
      :one_word_for_to_and_at,
      :decade_after_years,
      :quarter_in_t,
      :a_begins_a_sentence,
      :hour_in_h,
      :day_and_weeks,
      :elided_articles
    ],
    not_so: [
      :weekdays_alike_in_plural,
      :day_before_number,
      :for_is_times,
      :particles,
      :unspaced,
      :kanji,
      :capital_nouns,
      :morning_is_tomorrow,
      :half_day_clock,
      :metric_horsepower,
      :english_units,
      :month_before_day,
      :side_before_day,
      :am_and_pm,
      :ordinals_with_point,
      :on_is_am,
      :point_after_at,
      :times_in_one_word,
      :edge_after_period,
      :edge_has_of,
      :day_and_length,
      :day_in_a_length,
      :genitive_periods
    ]
  )

  # The words that phrases are held together with.

  table(:link_between, ~w(entre))
  table(:link_and, ~w(et))
  table(:link_and_or, ~w(et ou))
  table(:plural_articles_after_every, ~w(les))
  table(:plural_articles, ~w(les))
  table(:day_numbers_articles, ~w(la))
  table(:distance_joining, ~w(et))
  table(:hourly_at, ~w(à la))
  table(:link_any, ~w(et ou))
  table(:left_out_articles, ~w(le les))
  table(:span_to, ~w(au à))
  table(:compared_around, ~w(de à du la le une d' en un l'))
  table(:listed_of, ~w(de des entre))
  table(:span_both, ~w(et))
  table(:span_articles, ~w(le la l' l’ la))
  table(:clock_words_before_hour, ~w(moins))
  table(:countdown_there_are, ~w(y a-t-il))
  table(:nested_weekday_articles, ~w(le la de du))
  table(:nested_weekday_contracted, ~w(de du))
  table(:bounds_links, ~w(et))
  table(:day_numbers_links, ~w(et ou))
  table(:day_numbers_articles_of_day, ~w(le))
  table(:day_numbers_plurals_and_articles, ~w(les le))
  table(:day_numbers_of_the, ~w(du))
  table(:day_numbers_to, ~w(à))
  table(:day_parts_links, ~w(et ou))
  none(:day_parts_between_days)
  table(:day_parts_whole_days, ~w(week-end))
  table(:day_parts_working_week, ~w(semaine))
  none(:day_parts_bounding)
  table(:days_away_articles, ~w(les))
  table(:days_away_lengths, ~w(pendant))
  table(:days_away_the, ~w(le la))
  table(:habits_at, ~w(à la))
  table(:habits_articles, ~w(les))
  table(:habits_on, ~w(le dès))
  table(:habits_around, ~w(de du des en à dans pendant))
  table(:hourly_half_hours, ~w(demi-heure demi-heures))
  none(:hourly_articles)
  table(:kinds_before_a_day, ~w(le la les))
  table(:kinds_of, ~w(des du de le))
  table(:left_out_opening, ~w(le la les en au du de l' entre pour))
  table(:left_out_links, ~w(et ou))
  table(:left_out_until, ~w(jusqu'au jusqu'à jusqu'en))
  table(:left_out_from, ~w(du de))
  table(:left_out_of, ~w(des du de chaque))

  table(:left_out_edges, %{"premiers" => 1, "premières" => 1, "derniers" => -1, "dernières" => -1})

  none(:left_out_both)
  table(:left_out_several, ~w(deux trois quatre))
  table(:left_out_times, ~w(fois))
  table(:shared_month_links, ~w(et ou au))
  table(:times_of_day_at, ~w(à))
  table(:times_of_day_from, ~w(de des entre))
  table(:times_of_day_to, ~w(à jusqu'à jusqu’à))
  table(:times_of_day_at_or_to, ~w(à))
  table(:times_of_day_one_end, ~w(jusqu'à jusqu’à))
  table(:times_of_day_sides, %{before: ~w(avant jusqu'à jusqu’à), after: ~w(après)})
  table(:sky_times_at, ~w(au à l' la le pendant))
  table(:times_of_day_sides_after, %{before: [], after: []})
  table(:day_hours_until, ~w(jusqu'à jusqu’à))
  table(:times_of_day_open, [["à", "partir", "de"], ["dès"], ["depuis"]])
  none(:times_of_day_side_of)
  table(:times_of_day_nearly, ~w(juste peu pas))
  table(:times_of_day_of_place, ~w(heure de))
  table(:unread_articles, ~w(le la))
  table(:year_days_links, ~w(et ou))
  table(:year_days_opening, ~w(le la du de entre))
  table(:relative_at, ~w(à la))
  table(:relative_not_on_a_day, ~w(à avant))
  none(:tokenizer_not_inches)
  none(:tokenizer_time_of_city)
  none(:around_amounts_of_things)
  table(:around_amounts_linking, ~w(de d'un))
  table(:bare_days_another_article, ~w(le la chaque))
  table(:everyday_units_converting, ~w(à comme jusqu'à))
  table(:factorials_articles, ~w(la le))
  table(:moments_until, ~w(jusqu'à jusqu’à jusqu'au jusqu’au à))
  table(:moments_only_until, ~w(jusqu'à jusqu’à))
  table(:moments_from, ~w(de du des))
  table(:moments_articles, ~w(le la les))
  table(:operator_words_no_sign, ~w(au du le de ou et))
  table(:parts_of_day_until, ~w(jusqu'à jusqu’à jusqu'au jusqu’au))
  table(:per_thing_signs, ~w(fois))
  table(:places_articles, ~w(la le les))
  none(:places_time)
  table(:said_with_heads, ~w(tête))
  table(:said_with_no_thing, ~w(plus moins))
  table(:said_with_less, ~w(moins))
  table(:said_with_with, ~w(avec))
  table(:said_with_linking, ~w(de))
  table(:several_days_articles, ~w(le la les))
  table(:several_places_beside, ~w(à en le la de il))
  table(:several_times_for, ~w(pendant))
  table(:several_times_beside, ~w(le la de à en il))
  none(:small_change_bare)
  table(:small_change_joining, ~w(et))
  table(:span_years_articles, ~w(le))
  table(:span_years_links, ~w(et ou))
  table(:spoken_sums_until, ~w(jusqu'à jusqu’à))
  table(:spoken_sums_no_span, ~w(en avant))
  table(:stated_tax_plus, ~w(plus))
  table(:taken_numbers_people, ~w(personnes invités enfants adultes))
  table(:unknown_targets_working, ~w(ouvrables ouvrés ouvrable ouvré))
  none(:unknown_targets_working_days)
  table(:times_each_each, ~w(chacun chacune))
  table(:city_names_differences, ~w(décalage horaire))
  none(:scanner_era)
  table(:stated_tax_linking, ~w(de))
  table(:times_there_on, ~w(le))
  table(:told_sums_onto, ~w(à))
  table(:way_there_counted_from_now, ~w(il y dans en))

  # Reckon.Compared

  table(:compared_targets, ["en pourcentage", "en pour cent", "en %"])

  table(:compared_questions, [
    "quel pourcentage est",
    "quel pourcentage représente",
    "quel pourcentage représentent"
  ])

  table(:compared_parts, ["/", "sur", "de", "divisé par"])

  table(:compared_rises, ~w(variation changement évolution augmentation hausse))

  table(:compared_falls, ~w(baisse diminution réduction))

  table(:compared_differences, ["différence entre", "l'écart entre", "écart entre"])

  # Reckon.HowMany

  table(:how_many_holding, ["dans", "en", "par", "y a-t-il dans", "il y a dans", "a", "compte"])

  table(:how_many_equal, ~w(font fait))

  table(:how_many_one, ~w(un une))

  none(:how_many_trailing)

  # Reckon.Inversion

  table(:inversion_proportions, ["que"])

  # Reckon.Lexicon

  table(:lexicons, %{
    # `à` is the French `:to`, as `a` is the Spanish one below. Without it a
    # French reader could only name a place the zone table already knew:
    # `lever du soleil à Paris` worked because the tokenizer resolves
    # `Paris` to a zone on its own, while every other city answered
    # `:no_location`.
    to: ["en", "vers", "à"],
    per: ["par"],
    after: ["après", "dans"],
    before: ["avant", "il y a"],
    # `20 % de 700`. `de` is one of the commonest words in French, so it
    # claims more lines here than `of` does in English — the cost of a
    # vocabulary-only lexicon.
    # Elided before a vowel, as in `d'août`, with either apostrophe.
    of: ["de", "d'", "d’"],
    intersect: ["et", "∩"]
  })

  none(:never_ordinals)

  table(:recurrence, %{
    # `chaque lundi`, `tous les lundis`. `les` is noise and stays noise.
    # `chaque` is "every" on its own; `tous` and `toutes` are "every" only
    # with the definite article behind them, and `tous mois` is not French
    # at all. So the pair is a marker in its own right, and the bare words
    # stay for the lines where nothing has to stand next to the marker —
    # `tous les lundis` names its weekday wherever in the line it falls.
    every: ["chaque", "tous", "toutes", "tous les", "toutes les"],
    intervals: %{},
    # `jour ouvrable` and `jour ouvré` are two words each and the marker only
    # needs the one that carries the meaning.
    exceptions: %{
      before: [
        "sauf",
        "excepté",
        "hormis",
        "à part",
        "à l'exception de",
        "à l'exception du",
        "à l'exception des",
        "mais pas"
      ],
      maybe: ["pas"]
    },
    links: %{
      join: ["et", "ou", "le", "les"],
      span: ["à", "au", "aux", "jusqu'à", "jusqu'au", "jusqu'en"]
    },
    bounds: %{
      from: ["à partir de", "à partir du", "à partir d'", "dès", "depuis"],
      pair: ["de", "du", "d'", "entre"],
      after: ["après"],
      before: ["avant"],
      until: ["jusqu'à", "jusqu'au", "jusqu'en"],
      through: ["jusqu'à la fin de", "jusqu'à la fin d'", "jusqu'à fin", "jusqu'à la fin du"],
      to: ["à", "au", "jusqu'à", "jusqu'au", "jusqu'en"],
      skip: ["le", "la", "mois", "de"]
    },
    weekday: ["ouvrable", "ouvrables", "ouvré", "ouvrés"],
    day_of_week: [["jour", "de", "semaine"], ["quel", "jour", "est"], ["quel", "jour", "était"]],
    what: ["quoi", "combien"],
    how_many: ["combien", "de", "d'", "d’"],
    # `second` is a synonym for `deuxième` rather than a form of it, so the
    # rule sets do not produce it.
    ordinals: %{
      "dernier" => -1,
      "avant-dernier" => -2,
      "dernière" => -1,
      "second" => 2,
      "seconde" => 2
    }
  })

  table(:aggregates, %{
    sum: ["somme", "sous-total", "total"],
    average: ["moyenne"],
    median: ["médiane", "mediane"],
    count: ["compte", "nombre"],
    minimum: ["min", "minimum"],
    maximum: ["max", "maximum"]
  })

  table(:subtotals, ["sous-total"])

  table(:sky, %{
    sunrise: ["lever du soleil", "lever de soleil", "aube", "aurore"],
    sunset: ["coucher du soleil", "coucher de soleil", "crépuscule"],
    moonrise: ["lever de la lune", "lever de lune"],
    moonset: ["coucher de la lune", "coucher de lune"],
    solar_noon: ["culmination du soleil"],
    moon_phase: ["phase de la lune", "phase lunaire"],
    golden_hour: ["heure dorée du soir", "heure dorée"],
    morning_golden_hour: ["heure dorée du matin"],
    daylight: ["durée du jour", "heures de jour", "heures de lumière"]
  })

  table(:trip, %{
    opens: ["voyage"],
    ends: ["fin", "finit", "termine", "termine le"],
    stays: ["nuit", "nuits", "jour", "jours"],
    at: ["à", "a", "en"]
  })

  table(:taxes, ["tva", "vat"])

  table(:uncertainty, %{
    within: ["dans", "pendant"],
    approximate: ["circa", "environ", "vers", "approximativement"],
    before_era: ["av.j.-c.", "avjc", "bce", "bc"]
  })

  table(:finance, %{
    repayment: [
      "mensualité",
      "mensualités",
      "remboursement",
      "rembourser",
      "échéance",
      "échéances",
      "annuité"
    ],
    loans: ["prêt", "crédit", "emprunt", "emprunter", "hypothèque"],
    interest: ["intérêt", "intérêts"],
    rates: ["taux d'intérêt"],
    present_value: ["valeur actuelle", "valeur présente"],
    joins: ["après", "à", "sur", "pendant", "pour", "@"],
    total: ["total"],
    compounding: ["composé", "capitalisé"],
    frequencies: %{
      "mensualité" => :monthly,
      "mensualités" => :monthly,
      "quotidien" => :daily,
      "quotidienne" => :daily,
      "hebdomadaire" => :weekly,
      "mensuel" => :monthly,
      "mensuelle" => :monthly,
      "trimestriel" => :quarterly,
      "trimestrielle" => :quarterly,
      "annuel" => :annually,
      "annuelle" => :annually
    }
  })

  table(:preferences, [
    "préféré",
    "préférée",
    "préférés",
    "préférées",
    "local",
    "locale",
    "locales"
  ])

  table(:at, ["à"])

  table(:operator_words, %{
    "plus" => :plus,
    "moins" => :minus,
    "fois" => :times,
    "multiplié par" => :times,
    "divisé par" => :divide,
    "divisée par" => :divide,
    "partagé en" => :divide,
    "partagée en" => :divide,
    "de réduction sur" => :off,
    "de remise sur" => :off,
    "de rabais sur" => :off,
    "du" => :of,
    "de la" => :of,
    "de l'" => :of,
    "de pourboire sur" => :of,
    "de commission sur" => :of,
    "de frais sur" => :of,
    "de supplément sur" => :on,
    "de majoration sur" => :on,
    "d'acompte sur" => :of,
    "d'intérêts sur" => :of,
    "sur" => :on,
    "de plus que" => :on,
    "de moins que" => :off,
    "puissance" => :power,
    "à la puissance" => :power
  })

  table(:questions, %{
    holes: ["quoi", "combien de", "combien", "quel"],
    comparisons: %{"de" => :percent_of, "sur" => :percent_of},
    expressed: ["en % de", "en pourcentage de", "en pour cent de"],
    compared: :after
  })

  table(:counting, %{
    until: ["jusqu'au", "jusqu’au", "jusqu'à", "jusqu’à", "jusqu'en", "jusqu’en"],
    since: ~w(depuis),
    before: ["avant"],
    between: ~w(entre du de),
    joining: ~w(et au à),
    article: ~w(le la)
  })

  table(:ages, ["quel âge", "âge si né", "âge si née", "âge né", "âge née", "âge de quelqu'un né"])

  table(:how_long, %{
    until: [
      "combien de temps jusqu'à",
      "combien de temps jusqu'au",
      "combien de temps avant",
      "temps jusqu'à",
      "temps avant",
      "temps restant avant"
    ],
    since: ["combien de temps depuis", "temps depuis"]
  })

  table(:appointments, ~w(rendez-vous rdv départ arrivée))

  table(:on_day, ["le"])

  table(:range_openings, ["de"])

  table(:relative_months, %{
    before: %{"ce" => :this, "cette" => :this},
    after: %{
      "dernier" => :last,
      "dernière" => :last,
      "passé" => :last,
      "passée" => :last,
      "prochain" => :next,
      "prochaine" => :next
    }
  })

  table(:more_deictics, %{
    {:weekend, -1} => ["week-end dernier", "weekend dernier", "le week-end dernier"],
    {:weekend, 0} => ["ce week-end", "ce weekend", "le week-end", "le weekend"],
    {:weekend, 1} => [
      "week-end prochain",
      "weekend prochain",
      "le week-end prochain",
      "le weekend prochain"
    ],
    :today => ["d'aujourd'hui", "d’aujourd’hui"],
    {:year, -1} => ["l’an dernier", "l’an passé", "l’année passée"],
    {:year, 1} => ["l’an prochain"],
    {:week, -1} => ["la semaine passée", "semaine dernière", "semaine passée"],
    {:week, 1} => ["semaine prochaine"],
    {:month, -1} => ["mois dernier", "mois passé"],
    {:month, 0} => ["ce mois"],
    {:month, 1} => ["mois prochain"],
    {:quarter, -1} => ["trimestre dernier"],
    {:quarter, 1} => ["trimestre prochain"]
  })

  table(:articles, ~w(un une))

  table(:halves, ~w(demi demie))

  table(:parts, %{"et demi" => 0.5, "et demie" => 0.5})

  none(:number_compounds)
  none(:more_numbers)

  table(:alone, ~w(cent mille))

  table(:percents, ["pourcent", "pourcents", "pourcentage"])

  table(:unit_words, %{
    "mbit" => "megabit",
    "gbit" => "gigabit",
    "min." => "minute",
    "an" => "year",
    "année" => "year",
    "années" => "year",
    "journée" => "day",
    "journées" => "day",
    "ko" => "kilobyte",
    "mo" => "megabyte",
    "go" => "gigabyte",
    "to" => "terabyte",
    "ch" => "metric-horsepower",
    "chevaux" => "metric-horsepower"
  })

  none(:kilos_of)

  none(:speeds)

  table(:never_zones, ~w(est Est cet Cet art tête))

  table(:weekends, ["week-end", "week-ends", "weekend", "weekends"])

  table(:half_years, ~w(semestre))

  none(:before_year)

  table(:plural_units, ~w(jours semaines mois années ans heures minutes secondes))

  table(:date_articles, ~w(le la))

  table(:rate_articles, ["le", "la", "l'", "l’"])

  table(:at_rate, ["à", "@"])

  none(:wages)

  table(:rate_first, ["pendant", "pour"])

  table(:scales, %{
    10 => ~w(dizaine dizaines),
    12 => ~w(douzaine douzaines),
    20 => ~w(vingtaine),
    30 => ~w(trentaine),
    40 => ~w(quarantaine),
    50 => ~w(cinquantaine),
    60 => ~w(soixantaine),
    100 => ~w(centaine centaines),
    1_000 => ~w(mille millier milliers),
    1_000_000 => ~w(million millions),
    1_000_000_000 => ~w(milliard milliards md mds),
    1_000_000_000_000 => ~w(billion billions)
  })

  table(:shares, %{
    2 => ~w(moitié moitiés),
    3 => ~w(tiers),
    4 => ~w(quart quarts),
    5 => ~w(cinquième cinquièmes),
    6 => ~w(sixième sixièmes),
    7 => ~w(septième septièmes),
    8 => ~w(huitième huitièmes),
    9 => ~w(neuvième neuvièmes),
    10 => ~w(dixième dixièmes),
    100 => ~w(centième centièmes),
    1_000 => ~w(millième millièmes)
  })

  table(:counts, %{
    "deux" => 2,
    "trois" => 3,
    "quatre" => 4,
    "cinq" => 5,
    "six" => 6,
    "sept" => 7,
    "huit" => 8,
    "neuf" => 9
  })

  table(:genitives, ~w(du des))

  table(:never_units, ~w(mis ses ton))

  table(:unit_prepositions, ~w(au))

  none(:amounts)

  table(:until, ["à"])

  table(:calendar_openings, ["dans le", "au", "selon le", "suivant le", "vers le"])

  table(:currency_nouns, %{
    USD: ["dollar", "dollars"],
    GBP: ["livre", "livres"],
    JPY: ["yen", "yens"],
    INR: ["roupie", "roupies"],
    RUB: ["rouble", "roubles"],
    KRW: ["won", "wons"],
    ILS: ["shekel", "shekels"],
    VND: ["dông", "dôngs"],
    UAH: ["hryvnia", "hryvnias"],
    NGN: ["naira", "nairas"],
    THB: ["baht", "bahts"],
    CNY: ["yuan", "yuans", "renminbi"],
    HUF: ["forint", "forints"],
    MYR: ["ringgit", "ringgits"],
    PLN: ["zloty", "zlotys"]
  })

  table(:shared_currency_nouns, %{
    CHF: ["franc", "francs"],
    MXN: ["peso", "pesos"],
    NOK: ["couronne", "couronnes"],
    KWD: ["dinar", "dinars"],
    AED: ["dirham", "dirhams"],
    SAR: ["riyal", "riyals", "rial", "rials"],
    KES: ["shilling", "shillings"]
  })

  table(:money_forms, ~w(espèces liquide total tout pièces billets chèques actions avance frais))

  none(:ambiguous_currency_nouns)

  table(:usages, %{
    "devise" => :currency,
    "monnaie" => :currency,
    "taille" => :person_height,
    "poids" => :person,
    "liquide" => :fluid,
    "route" => :road,
    "terrain" => :land,
    "surface" => :floor_space
  })

  # Reckon.Listed

  table(:listed_openings, ~w(la le quelle quel est calculer))

  table(:listed_numbers, ~w(tous les des nombres entiers de))

  table(:listed_products, "produit")

  # Reckon.RunningTotal

  table(:running_total_before, "de|du|de la|sur|sur le|sur la|plus|moins|fois|partager|diviser")

  table(
    :running_total_following,
    "divisé|divisée|partagé|partagée|entre|plus|moins|fois|en|par|avec"
  )

  # Reckon.Sky.Beside

  table(:beside_articles, ~w(le la l' l’ du))

  # Reckon.Sky.Phases

  table(:phases_names, %{
    new_moon: ["nouvelle lune"],
    first_quarter: ["premier quartier de lune", "premier quartier"],
    full_moon: ["pleine lune"],
    last_quarter: ["dernier quartier de lune", "dernier quartier"],
    solstice: ["solstice"],
    equinox: ["équinoxe"],
    winter_solstice: ["solstice d'hiver"],
    summer_solstice: ["solstice d'été"],
    spring_equinox: ["équinoxe de printemps", "équinoxe du printemps"],
    autumn_equinox: ["équinoxe d'automne"],
    waxing_crescent: ["premier croissant de lune", "premier croissant"],
    waxing_gibbous: ["lune gibbeuse croissante", "gibbeuse croissante"],
    waning_gibbous: ["lune gibbeuse décroissante", "gibbeuse décroissante"],
    waning_crescent: ["dernier croissant de lune", "dernier croissant"]
  })

  table(:phases_plurals, %{
    full_moon: ["pleines lunes"],
    new_moon: ["nouvelles lunes"],
    solstice: ["solstices"],
    equinox: ["équinoxes"]
  })

  # What says that one comes round.
  table(:phases_every, %{moon: "chaque", sun: "chaque"})

  table(:phases_last, ~w(dernier dernière précédent précédente))

  table(
    :phases_around,
    ~w(prochaine prochain première premier la le l' d' du quand est était en au après de à ?)
  )

  # `full moon after June 5`, and `last full moon before June 5`.
  table(:phases_from, ~w(après depuis dès partir))
  table(:phases_before, ~w(avant))

  # Reckon.Sky.Side

  table(:side_sides, %{
    next: ~w(prochain prochaine),
    last: ~w(dernier dernière précédent précédente)
  })

  # Reckon.Sky.Span

  table(:span_words, %{
    open: ~w(de du entre depuis),
    join: ["à", "au", "et", "jusqu'au", "jusqu’au"],
    close: []
  })

  table(:span_asked, ~w(temps le durée la))

  # Reckon.Temporal.CalendarFact

  table(:calendar_fact_week, [
    {"numéro de semaine du", ""},
    {"numéro de semaine de", ""},
    {"numéro de la semaine du", ""},
    {"quelle semaine est", ""},
    {"quel numéro de semaine est", ""},
    {"dans quelle semaine est", ""},
    {"dans quelle semaine tombe", ""}
  ])

  table(:calendar_fact_before_week, [{"numéro de", ""}, {"numéro de la", ""}])

  table(:calendar_fact_week_now, [
    "quelle semaine sommes-nous",
    "en quelle semaine sommes-nous",
    "dans quelle semaine sommes-nous",
    "quel est le numéro de la semaine"
  ])

  table(:calendar_fact_day, [
    {"quel jour de l'année est", ""},
    {"quel jour de l'année était", ""},
    {"numéro du jour du", ""}
  ])

  table(:calendar_fact_day_now, ["quel jour de l'année sommes-nous"])

  table(:calendar_fact_leap, [
    {"", "est-elle bissextile"},
    {"", "est-elle une année bissextile"},
    {"", "est-il bissextile"},
    {"l'année", "est-elle bissextile"},
    {"est-ce que", "est bissextile"},
    {"est-ce que", "est une année bissextile"}
  ])

  table(:calendar_fact_articles, ~w(le du))

  # Reckon.Temporal.ClockWords

  table(:clock_words_middles, [
    {~r/(?<![\p{L}\p{N}-])midi(?![\p{L}\p{N}-])/iu, "12:00"},
    {~r/(?<![\p{L}\p{N}-])minuit(?![\p{L}\p{N}-])/iu, "0:00"}
  ])

  table(
    :clock_words_parts_of_day,
    ~r/(?<![\p{L}\p{N}.,:])(?<hour>\d{1,2})(?:\s?h\s?|\s*heures?\s*|:)(?<minute>\d\d)?\s*(?<part>du matin|de l['’]après-midi|du soir)(?!\p{L})/iu
  )

  table(
    :clock_words_near_parts,
    ~r/(?<!\p{L})(?:(?<tonight>ce soir)|(?<day>demain|hier|ce|cet) (?<part>matin|après-midi|soir)) à (?<hour>\d{1,2})(?:(?: ?h ?|:)(?<minute>\d\d)?| heures)?(?![\d:%\p{L}])/iu
  )

  table(:clock_words_near_days, {"aujourd'hui", " à "})

  table(:clock_words_spoken, [
    # `à une heure de Paris` is how far it is.
    {~r/(?<=\bà )(?<hour>une) heure(?!\p{L}| ?\d| (?:de|du|des|et|moins|trente|quinze)(?!\p{L})| d['’])/iu,
     0},
    {~r/(?<![\p{L}\p{N}])(?<hour>\d{1,2}|\p{L}+)(?: heures?|(?<=\d) ?h) et quart(?!\p{L})/iu, 15},
    {~r/(?<![\p{L}\p{N}])(?<hour>\d{1,2}|\p{L}+)(?: heures?|(?<=\d) ?h) moins le quart(?!\p{L})/iu,
     -15},
    {~r/(?<=à |entre )(?<hour>\d{1,2}|\p{L}+)(?: heures?|(?<=\d) ?h) et demie?(?!\p{L})/iu, 30},
    {~r/(?<=de )(?<hour>\d{1,2}) ?h et demie?(?= (?:à|jusqu['’]à) )/iu, 30},
    # The second of two, `à 9h et 10h et demie`.
    {~r/(?<!\p{L})(?:à|de|entre) (?:\d{1,2}(?: ?h ?(?:\d\d)?|:\d\d)|midi|minuit)(?: et demie?| et quart| du soir| du matin)? (?:et|à|jusqu['’]à) (?:à )?\K(?<hour>\d{1,2}) ?h et demie?(?!\p{L})/iu,
     30},
    {~r/(?<![\p{L}\p{N}:.,])(?<!de )(?<hour>\d{1,2}) ?h et demie?(?= à \p{Lu})/u, 30},
    {~r/(?<=avant |après )(?<hour>\d{1,2}) ?h et demie?(?!\p{L}| de )/iu, 30},
    {~r/(?<![\p{L}\p{N}:])(?:midi|minuit|\d{1,2}:\d\d|\d{1,2} ?h du (?:soir|matin)) et \K(?<hour>\d{1,2}) ?h et demie?(?!\p{L}| de )/iu,
     30},
    {~r/(?<=avant |après )(?<hour>\d{1,2}) ?h(?![\d\p{L}])(?! \d| et demie?)/iu, 0}
  ])

  table(:clock_words_beside_middles, [
    {~r/(?<![\p{L}\p{N}-])(?:(?<noon>midi)|minuit) et demie?(?!\p{L})/iu, 30},
    {~r/(?<![\p{L}\p{N}-])(?:(?<noon>midi)|minuit) et quart(?!\p{L})/iu, 15},
    {~r/(?<![\p{L}\p{N}-])(?:(?<noon>midi)|minuit) (?<way>moins) le quart(?!\p{L})/iu, 15},
    {~r/(?<![\p{L}\p{N}-])(?:(?<noon>midi)|minuit) (?:(?<way>moins) )?(?<count>cinq|dix|vingt|vingt[- ]cinq)(?![\p{L}\p{N}-])(?! \p{L})/iu,
     0}
  ])

  table(:clock_words_minutes_past, [
    ~r/(?<![\p{L}\p{N}-])(?<hour>\d{1,2}|\p{L}+)(?: heures?|(?<=\d) ?h) (?<way>moins) (?<count>cinq|dix|vingt|vingt[- ]cinq)(?![\p{L}\p{N}-])(?! (?:minutes?|heures?|jours?)(?!\p{L}))/iu,
    ~r/(?<=à )(?<hour>\d{1,2}|\p{L}+)(?: heures?|(?<=\d) ?h) (?<count>cinq|dix|vingt|vingt[- ]cinq)(?![\p{L}\p{N}-])(?! (?:minutes?|heures?|jours?)(?!\p{L}))/iu,
    # `à 2 heures trente`
    ~r/(?<=à )(?<hour>\d{1,2})(?: heures?| ?h) (?<count>quinze|trente|trente[- ]cinq|quarante|quarante[- ]cinq|cinquante|cinquante[- ]cinq)(?=\s*(?:$|[,;.!?)–-])| \p{L}{1,3}(?!\p{L})| (?:chaque|tous|toutes|demain|aujourd|hier|lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche|dans|pour|avec|sauf|jusqu))/iu
  ])

  # `à dix-neuf heures cinq`
  table(:clock_words_late_minutes, [
    ~r/(?<=à )(?!\d+ \d+ \p{L}{4})(?<hour>1[3-9]|2[0-3]|treize|quatorze|quinze|seize|dix[- ](?:sept|huit|neuf)|vingt(?:[- ]et[- ]une|[- ]deux|[- ]trois)?) heures (?<count>\d{1,2}(?! \p{L}{4})|cinq|dix|vingt|vingt[- ]cinq)(?![\p{L}\p{N}-])(?! (?:minutes?|heures?|jours?)(?!\p{L}))/iu
  ])

  none(:clock_words_before_dash)
  none(:clock_words_before_count)
  none(:clock_words_before_tomorrow)

  none(:clock_words_bare_hours)
  table(:clock_words_mornings, ["matin"])
  table(:clock_words_afternoons, ["du soir", "de l'après-midi", "de l’après-midi"])
  table(:clock_words_late, ["soir"])
  none(:clock_words_midday)
  none(:clock_words_at_night)

  # Reckon.Temporal.DayQuestion

  table(:day_question_questions, [
    "quel jour serons-nous",
    "quel jour sera-t-on",
    "quel jour étions-nous",
    "quel jour était-on",
    "quelle est la date",
    "quelle date sera-t-on",
    "quelle date serons-nous",
    "quelle date était-ce",
    "quelle sera la date",
    "quelle était la date"
  ])

  table(:day_question_weekdays, [
    "quel jour de la semaine",
    "quel jour de la semaine sera-t-on",
    "quel jour de la semaine serons-nous",
    "quel jour de la semaine était-on",
    "quel jour de la semaine étions-nous"
  ])

  # Reckon.Temporal.Holidays

  table(:holidays_everywhere, %{
    "New Year’s Day" => ["nouvel an", "le nouvel an", "jour de l'an"],
    "Epiphany" => ["épiphanie"],
    "Valentine’s Day" => ["saint-valentin", "saint valentin"],
    "Ash Wednesday" => ["mercredi des cendres"],
    "Good Friday" => ["vendredi saint"],
    "Easter Sunday" => ["pâques", "dimanche de pâques"],
    "Easter Monday" => ["lundi de pâques"],
    "Ascension Day" => ["ascension", "l'ascension", "jeudi de l'ascension"],
    "Pentecost" => ["pentecôte", "la pentecôte"],
    "Whit Monday" => ["lundi de pentecôte"],
    "Halloween" => ["halloween"],
    "All Saints’ Day" => ["toussaint", "la toussaint"],
    "Christmas Eve" => ["veille de noël", "réveillon de noël"],
    "Christmas Day" => ["noël", "jour de noël"],
    "New Year’s Eve" => ["saint-sylvestre", "réveillon du nouvel an"]
  })

  table(:holidays_called, %{
    "fête nationale" => "Bastille Day",
    "armistice" => "Armistice Day",
    "victoire 1945" => "Victory Day"
  })

  # Reckon.Temporal.Recurrence.Counted

  table(:counted_after_day, ["sur"])

  table(:counted_every, "chaque")

  table(:counted_articles, ~w(un une 1))

  # Reckon.Temporal.Recurrence.CountedDay

  table(:counted_day_in_words, ~w(dans))

  table(:counted_day_one, ~w(un une))

  # Reckon.Temporal.Recurrence.DayNumbers

  table(
    :day_numbers_follows,
    ~w(du de et ou à a jusqu'à jusqu'au jusqu'en pendant durant dès depuis sauf pour entre ,)
  )

  # Reckon.Temporal.Recurrence.DayParts

  table(:day_parts_parts, [
    {:morning, :morning1, ~w(matin matins)},
    {:afternoon, :afternoon1, ~w(après-midi après-midis l'après-midi l’après-midi)},
    {:evening, :evening1, ~w(soir soirs)},
    {:night, :night1, ~w(nuit nuits)}
  ])

  table(:day_parts_before, [~w(dans la), ~w(le), ~w(au), ~w(la)])

  table(:day_parts_day, "jour")

  table(:day_parts_every_before_article, ~w(tous toutes))
  none(:day_parts_plural)

  none(:day_parts_every)
  none(:day_parts_day_and_part)

  # Reckon.Temporal.Recurrence.Distance

  none(:days_away_contracted)
  table(:distance_one, ~w(un une))

  # Reckon.Temporal.Recurrence.Habits

  table(:habits_every, "chaque")

  none(:habits_day_before_number)
  table(:habits_on_day, "le")

  table(:habits_adjectives, %{
    "quotidien" => {1, "day"},
    "quotidienne" => {1, "day"},
    "journalier" => {1, "day"},
    "journalière" => {1, "day"},
    "hebdomadaire" => {1, "week"},
    "bimensuel" => {2, "week"},
    "bimensuelle" => {2, "week"},
    "mensuel" => {1, "month"},
    "mensuelle" => {1, "month"},
    "trimestriel" => {3, "month"},
    "trimestrielle" => {3, "month"},
    "annuel" => {1, "year"},
    "annuelle" => {1, "year"}
  })

  table(:habits_closed, ["fermé", "fermée", "ouvert", "ouverte", "travail"])
  table(:negated_before, ["pas", "jamais"])
  none(:negated_after)

  table(:habits_adverbs, %{
    "quotidiennement" => {1, "day"},
    "hebdomadairement" => {1, "week"},
    "mensuellement" => {1, "month"},
    "trimestriellement" => {3, "month"},
    "annuellement" => {1, "year"}
  })

  table(:habits_counted_workdays, [["les", "jours", "ouvrés"]])

  table(:habits_workdays, [
    ["en", "semaine"],
    ["les", "jours", "ouvrés"],
    ["les", "jours", "de", "semaine"]
  ])

  table(:habits_days, ~w(jour))
  table(:habits_every_workday, ["jour", "ouvré"])

  table(:habits_opening, ["les"])

  table(:habits_coming, ["prochains"])

  table(:habits_over, ["derniers"])

  table(:habits_times, "fois")

  none(:habits_invariable)
  table(:habits_plural, ~r/s$/u)

  table(:habits_weekends, ["week-ends", "weekends"])

  table(:habits_weekend_days, ["samedi", "et", "dimanche"])
  none(:habits_daily)

  # Reckon.Temporal.Recurrence.Hourly

  table(:hourly_in_a_word, %{})

  # Reckon.Temporal.Recurrence.Lasting

  table(:lasting_ahead, [~w(pendant), ~w(durant), ~w(pour), ~w(sur)])

  table(:lasting_behind, [])

  table(:lasting_one, ~w(un une))

  table(:lasting_times, ~w(fois x))

  none(:lasting_in_a_word)
  none(:lasting_times_ending)

  # Reckon.Temporal.Recurrence.PeriodEnds

  none(:positions_in_month)
  table(:period_ends_first_and_last, %{1 => "premier", -1 => "dernier"})

  table(:period_ends_day, "jour")

  table(:period_ends_edges, %{"début" => 1, "débuts" => 1, "fin" => -1, "fins" => -1})

  table(:period_ends_stretches, ~w(milieu mi))

  none(:placed_in_period_opens)
  table(:period_ends_contracted, ~w(du))
  table(:period_ends_of, "de")

  table(:period_ends_bridges, ~w(de))

  table(:period_ends_weekend_days, ["samedi", "et", "dimanche"])
  none(:period_ends_one_word)

  # Reckon.Temporal.Recurrence.YearDays

  table(:year_days_until, "jusqu'au")
  none(:year_days_until_a_year)

  # Reckon.Temporal.Remaining

  table(:remaining_left, ~w(reste-t-il restent restants restant restantes reste))

  table(:remaining_around, ~w(il y a en dans de du le la l' l’ avant))

  # Reckon.Temporal.Scanner

  table(:scanner_is, "est")

  # Reckon.Temporal.TimeRange

  table(:time_range_day_article, ~r/(?<!\p{L})(?:le|au|du|pour|sur)\s+$/iu)

  # Reckon.Temporal.Within

  table(:within_around, ~w(y a-t-il il a en au dans de du le la y-a-t-il))

  table(:within_number_of, [~w(nombre de), ~w(le nombre de)])

  table(:within_between, ["entre"])

  # Reckon.Temporal.ZoneQuestion

  table(:zone_question_differences, [
    "décalage horaire entre",
    "décalage entre",
    "différence d'heure entre",
    "différence horaire entre",
    "différence entre",
    "heures entre"
  ])

  table(:zone_question_questions, ["quelle heure"])

  table(
    :zone_question_around,
    ~w(quelle heure est est-il il à en quand si , alors c'est lorsqu'il qu'il sera)
  )

  # Reckon.Tokenizer.AroundAmounts

  table(:around_amounts_between, [
    {["entre"], :divide, :number, :last},
    {["entre", "à"], :divide, :number, ["personnes", "gens", "amis"]},
    {["pour"], :divide, :number, ["personnes par personne", "personnes par tête"]},
    {["avec", "avec une", ""], :minus, :percentage,
     ["de réduction", "de remise", "de rabais", "de moins"]},
    {["avec", "et", ""], :plus, :percentage,
     ["de pourboire", "de supplément", "de majoration", "de plus"]},
    {["ht plus", "ht +", "plus"], :plus, :percentage, ["de tva"]},
    {["augmenté de", "augmentés de", "majoré de", "en hausse de"], :plus, :percentage, []},
    {["réduit de", "réduits de", "diminué de", "diminués de", "en baisse de", "remisé de"],
     :minus, :percentage, []},
    {["par personne pour", "chacun pour", "chacune pour", "par tête pour", "pièce pour"], :times,
     :number, []}
  ])

  table(:around_amounts_shared, [
    "partagé entre",
    "partagés entre",
    "réparti entre",
    "répartis entre",
    "partagée entre",
    "partagées entre",
    "divisé entre",
    "divisés entre",
    "partagé en",
    "partagés en",
    "divisé en",
    "divisés en",
    "coupé en",
    "coupés en"
  ])

  table(:around_amounts_before, %{
    "moitié prix" => {1, 2},
    "demi-tarif" => {1, 2},
    "à moitié prix" => {1, 2}
  })

  table(:around_amounts_after_amount, %{
    "en deux" => {1, 2},
    "doublé" => {2, 1},
    "doublés" => {2, 1},
    "doublée" => {2, 1},
    "triplé" => {3, 1},
    "triplés" => {3, 1},
    "triplée" => {3, 1},
    "quadruplé" => {4, 1},
    "quadruplés" => {4, 1},
    "à moitié prix" => {1, 2},
    "moitié prix" => {1, 2},
    "demi-tarif" => {1, 2}
  })

  table(:around_amounts_portions, ~w(
      pourboire commission frais taxe intérêts intérêt acompte remise réduction rabais
      supplément majoration
    ))

  table(:around_amounts_unclear, ["économisez"])
  none(:around_amounts_each_for)

  # Reckon.Tokenizer.BareDays

  table(:bare_days_articles, %{after: ~w(le au du jusqu'au jusqu’au), opens: [], leads: []})

  table(:bare_days_sides, %{"dernier" => :last, "prochain" => :next})

  table(:bare_days_joins, ~w(au et))

  table(:bare_days_hours, ~w(à de entre partir dès jusqu'à jusqu’à))

  table(:bare_days_asked, ["un", "est-il"])

  table(:bare_days_workdays, ~w(ouvrable ouvré))

  # Reckon.Tokenizer.BesideDays

  table(:beside_days_beside, %{
    "lendemain du" => {1, :after},
    "lendemain de" => {1, :after},
    "surlendemain du" => {2, :after},
    "surlendemain de" => {2, :after},
    "veille du" => {1, :before},
    "veille de" => {1, :before},
    "avant-veille du" => {2, :before}
  })

  table(:beside_days_sides, %{before: ["avant"], after: ["après"]})

  table(:beside_days_counted_from, [
    "dès",
    "à partir de",
    "à partir du",
    "à compter de",
    "à compter du"
  ])

  table(:beside_days_articles, "le")

  # Reckon.Tokenizer.Bookings

  table(:bookings_for, "pour")

  table(:bookings_on, ["le"])

  # Reckon.Tokenizer.DayRanges

  none(:day_ranges_month_first)

  none(:day_ranges_between_month_first)

  table(:day_ranges_month_last, [
    ~r/(?<![\p{L}\p{N}.,:\/-])(?<first>\d{1,2})(?:er)?(?: ?[-–—] ?| (?:au|jusqu['’]au) )(?<last>\d{1,2})(?:er)? (?<month>\p{L}{3,9})(?!\p{L})/iu,
    ~r/(?<![\p{L}\p{N}])entre le (?<first>\d{1,2})(?:er)? et (?:le )?(?<last>\d{1,2})(?:er)? (?<month>\p{L}{3,9})(?!\p{L})/iu
  ])

  table(:decade_years, ~w(années))
  none(:decade_ending)
  none(:decade_links)
  table(:day_ranges_to, " au ")

  # What stands between a day and its month.
  table(:day_ranges_written, " ")

  # What is written with the first day, `1st`, `1.` and `1er`.
  table(:day_ranges_ending, ~r/^er/)

  # Reckon.Tokenizer.EverydayUnits

  table(:every_other, %{ones: ["un", "une", "1", "chaque"], out_of: ["sur"], every: "chaque"})
  table(:everyday_units_for, ~w(pendant durant))

  table(:everyday_units_asking, [["font", "combien", "de"], ["fait", "combien", "de"], ["=", "?"]])

  table(:everyday_units_unknown, ~w(cv))
  none(:everyday_units_metric)
  none(:everyday_units_stones)
  none(:everyday_units_at_speed)

  # Reckon.Tokenizer.WeekHours

  table(:week_hours_of, ~w(d'ouverture d’ouverture bureau visite réception))

  table(:week_hours, %{
    days:
      ~r/(?<![\p{L}\p{N}])(?:tous les jours |chaque jour |chaque )?(?:du |de )?(\p{L}+)\.?(?: ?[-–—] ?| au | à )(\p{L}+)\.?(?!\p{L})/iu,
    hours:
      ~r/^,? (?:de |entre |à |avant |après )?\d{1,2}(?::\d\d| ?h(?:eures?)?(?!\p{L})| ?(?:[-–—]|à|et) ?\d)/iu,
    # `Tuesday and Thursday 6-7pm`
    list:
      ~r/(?<![\p{L}\p{N}\-–])(?:le )?(?:lun(?:di)?|mar(?:di)?|mer(?:credi)?|jeu(?:di)?|ven(?:dredi)?|sam(?:edi)?|dim(?:anche)?)\.?(?:(?:, ?(?:le )?| et (?:le )?| ?& ?|\/)(?:lun(?:di)?|mar(?:di)?|mer(?:credi)?|jeu(?:di)?|ven(?:dredi)?|sam(?:edi)?|dim(?:anche)?)(?!\p{L})\.?)+(?!(?<=vendredi) 13 à )(?!(?<=ven) 13 à )(?=,? (?:(?:de )?\d{1,2}(?::\d\d| ?h(?: ?\d\d)?)?(?: ?[-–—] ?| à )\d{1,2}(?::\d\d| ?h(?: ?\d\d)?(?!\p{L}))|(?:de )?\d{1,2}(?: ?[-–—] ?| à )\d{1,2}(?=\s*(?:$|[.,;!?]))|entre \d{1,2}(?::\d\d| ?h(?: ?\d\d)?(?!\p{L})) et \d{1,2}(?::\d\d| ?h(?: ?\d\d)?(?!\p{L}))))/iu,
    name: ~r/\p{L}+/u,
    also: " et ",
    names: ~w(lundi mardi mercredi jeudi vendredi samedi dimanche),
    every: "chaque ",
    to: " au ",
    until: " à "
  })

  # Reckon.Tokenizer.LeadingWords

  none(:genitive_periods)

  table(:leading_subjects, ~w(réunion rendez-vous magasin))

  # Reckon.Tokenizer.ShortNames

  table(:short_names, [
    # `between nine & half past five`
    {~r/(?<!\p{L})entre [\p{L}\d:]+(?: [\p{L}\d:]+){0,3} \K&(?= )/iu, %{"&" => "et"}},
    # A day at the end, after its hour: `16:30 mar`
    {~r/\d ?h(?: ?\d\d)? \K(?:lun|mar|mer|jeu|ven|sam|dim)(?=\s*(?:$|[,;!?]))/iu,
     %{
       "lun" => "lundi",
       "mar" => "mardi",
       "mer" => "mercredi",
       "jeu" => "jeudi",
       "ven" => "vendredi",
       "sam" => "samedi",
       "dim" => "dimanche"
     }},
    # `le lun.`
    {~r/(?<![\p{L}\p{N}\-–])(?:lun|mar|mer|jeu|ven|sam|dim)\.(?=[ ,\/&-]|$)/iu,
     %{
       "lun" => "lundi",
       "mar" => "mardi",
       "mer" => "mercredi",
       "jeu" => "jeudi",
       "ven" => "vendredi",
       "sam" => "samedi",
       "dim" => "dimanche"
     }},
    # `lun, mer et ven`, `lun 9h` and `sam et dim 10h`. `Sam 8h` may be a name.
    {~r/(?<![\p{L}\p{N}\-–])(?:[Ll]un|[Mm]ar|[Mm]er|[Jj]eu|[Vv]en|[Dd]im|sam)(?=(?:, ?| et | ?& ?|\/)(?:lun|mar|mer|jeu|ven|sam|dim)(?!\p{L})| (?:à |de |entre )?\d{1,2}(?: ?h(?!\p{L})|h\d\d|:\d\d)(?!\p{L}))|(?:(?<=(?:lun|mar|mer|jeu|ven|sam|dim) et )|(?<=(?:lun|mar|mer|jeu|ven|sam|dim)\/)|(?<=(?:lun|mar|mer|jeu|ven|sam|dim), ))(?:lun|mar|mer|jeu|ven|sam|dim)(?!\p{L})/u,
     %{
       "lun" => "lundi",
       "mar" => "mardi",
       "mer" => "mercredi",
       "jeu" => "jeudi",
       "ven" => "vendredi",
       "sam" => "samedi",
       "dim" => "dimanche"
     }},
    # `5 déc.`
    {~r/(?<![\p{L}\p{N}\-–])(?:(?:janv|févr|avr|juil|oct|nov|déc)(?:\.|(?!\p{L}))|sept(?:\.|(?= \d{4}(?!\d)))|(?<=\d )sept(?!\p{L})(?! (?:fois|heures?|jours?|semaines?|mois|ans?|minutes?)))/iu,
     %{
       "janv" => "janvier",
       "févr" => "février",
       "avr" => "avril",
       "juil" => "juillet",
       "sept" => "septembre",
       "oct" => "octobre",
       "nov" => "novembre",
       "déc" => "décembre"
     }}
  ])

  # Reckon.Tokenizer.Rephrased

  table(:rephrased, [
    # `les lundis & mercredis`
    {~r/(?<=dis|manches) ?& ?(?=(?:les )?(?:lun|mar|mercre|jeu|vendre|same)dis?(?!\p{L})|(?:les )?dimanches?(?!\p{L}))/iu,
     " et "},
    # `à rendre dans 5 jours`
    {~r/(?<!\p{L})à (?:rendre|payer|livrer|faire|finir|terminer|remettre) (?=dans (?:\d+|\p{L}+(?:-\p{L}+)*) (?:minute|heure|jour|semaine|mois|ans?(?!\p{L})))/iu,
     ""},
    # `5 & 6 juin`
    {~r/(?<![\d.,])\d{1,2}(?:er)?\K ?& ?(?=\d{1,2} (?:janv|févr|mars|avr|mai|juin|juil|août|sept|oct|nov|déc))/iu,
     " et "},
    # `vendredi il y a 3 semaines`
    {~r/(?<!\p{L})(lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche),? il y a (\d+|une|deux|trois|quatre) (semaines?)(?!\p{L})/iu,
     "\\2 \\3 avant \\1"},
    # `tous les vendredis 13` is each that is both.
    {~r/(?<!\p{L})(?:tous )?les (lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche)s (?=\d{1,2}(?![\d:.,]| ?(?:h|heures?|[-–—€%$]|à \d|janv|févr|mars|avr|mai|juin|juil|août|sept|oct|nov|déc)))/iu,
     "chaque \\1 "},
    # `lundis de janvier 2027`, `yoga mardis à 9h`
    {~r/^\s*(?:(?!(?:les?|tous|toutes|des|aux|ces|mes|nos|sauf|certains|premiers|derniers|deux|trois|quatre|chaque|et|\p{L}+s)(?!\p{L}))\p{L}+ )?\K(lundis|mardis|mercredis|jeudis|vendredis|samedis|dimanches)(?!\p{L}|-)/iu,
     "les \\1"},
    # `vers 17h` is about that time, and no 17 hours from now.
    {~r/(?<!\p{L})vers (?=\d{1,2} ?h(?: ?\d\d)?(?!\p{L}))/iu, "à "},
    # `yoga quotidien 7h`
    {~r/(?<!\p{L})quotidien(?:ne)?\K (?=\d{1,2} ?h(?: ?\d\d)?\s*$)/iu, " à "},
    # `weekend 9-17`
    {~r/^\s*(?:(?!(?:ce|le|chaque|les|un|du|au|dernier|prochain)(?!\p{L}))\p{L}+ )?\K(?:les? )?(?:week-?ends?)(?= (?:de )?\d{1,2}(?::\d\d|h|h\d\d)?(?: ?[-–—] ?| (?:à) )\d)/iu,
     "chaque week-end"},
    {~r/^\s*(?:(?!(?:ce|le|chaque|les|un|du|au|dernier|prochain)(?!\p{L}))\p{L}+ )?\K(?:jours ouvr(?:ables|és))(?= (?:de )?\d{1,2}(?::\d\d|h|h\d\d)?(?: ?[-–—] ?| (?:à) )\d)/iu,
     "en semaine"},
    # `à 11h tous les soirs`
    {~r/^\s*(?:à )?(\d{1,2} ?h(?: ?\d\d)?|\d{1,2}:\d\d) ((?:tous les|toutes les|chaque) (?:matin|après-midi|soir|nuit)s?)(?!\p{L})/iu,
     "\\2 à \\1"},
    # `lunch 12-1`, which is no difference
    {~r/^\s*(?:dîner|déjeuner|brunch|petit-déjeuner|fête|réunion|rendez-vous|cours|apéro) (?:de )?((?:[01]?\d|2[0-4]))(?: ?[-–—] ?| à )((?:[01]?\d|2[0-4]))(?=\s*(?:$|[;!?]|[,.](?!\d))| (?:avec|au|chez|et) )/iu,
     "de \\1h à \\+2h"},
    # `2 pills twice a day` is four of them.
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!et )[\p{L}€$£]+){0,2}\K (\d{1,2}|deux|trois|quatre|cinq|six|une) fois (?=(?:par (?:jour|semaine|mois|an))(?!\p{L}))/iu,
     " * \\1 "},
    # `8h ce soir` and `sept heures et demie demain soir`
    {~r/^\s*(?:(?:dîner|déjeuner|brunch|fête|réunion|apéro|soirée) )?\K(?=(?:\d{1,2} ?h(?: ?\d\d)?|(?:\d{1,2}|une|deux|trois|quatre|cinq|six|sept|huit|neuf|dix|onze|douze) heures?(?: et (?:demie?|quart)| moins le quart)?) (?:ce (?:matin|soir)|cet après-midi|(?:demain|hier|lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche) (?:matin|après-midi|soir))(?!\p{L}))/iu,
     "à "},
    # `sept heures et demie demain`
    {~r/^\s*\K(?=(?:\d{1,2}|une|deux|trois|quatre|cinq|six|sept|huit|neuf|dix|onze|douze) heures?(?: et (?:demie?|quart)| moins le quart) (?:aujourd['’]hui|demain|hier|lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche)\s*$)/iu,
     "à "},
    # `sept heures et demie chaque lundi`
    {~r/^\s*\K(?=(?:\d{1,2}|une|deux|trois|quatre|cinq|six|sept|huit|neuf|dix|onze|douze|treize|quatorze|quinze|seize|dix-sept|dix-huit|dix-neuf|vingt|vingt et une|vingt-deux|vingt-trois) heures?(?: et (?:demie|quart)| moins le quart| trente| quinze) (?:chaque|tous les|toutes les) )/iu,
     "à "},
    # `à partager entre 4 personnes`
    {~r/(?<!\p{L})(?:à partager|partagés?|à diviser) (?:entre|en|par) (?=\d|deux|trois|quatre|cinq|six|sept|huit|neuf|dix)/iu,
     "divisé par "},
    # `300 rpm` and `24 fps`
    {~r/(?<=\d) ?(?:bpm|rpm)(?![\p{L}\d])/iu, "/min"},
    {~r/(?<=\d) ?fps(?![\p{L}\d])/iu, "/s"},
    # `le 5 et 10 à 9h`
    {~r/(?<!\p{L})le \d{1,2} et \K(?=\d{1,2} à \d)/iu, "le "},
    # `samedi 9h–12h` and `samedi 9h - 12h`
    {~r/(?<!\p{L})(?:lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche|week-end|(?:lun|mar|mer|jeu|ven|sam|dim)\.?)s?,? \d{1,2} ?h(?:[0-5]\d)?\K ?[-–—] ?(?=\d{1,2} ?h(?!\p{L}))/iu,
     " à "},
    # `table pour 2 vendredi`
    {~r/^\s*(?:\p{L}+ )?(?:dîner|déjeuner|brunch|fête|table|réservation|chambre|soirée|repas|apéro)\K (?:pour|de) (?:\d{1,2}|deux|trois|quatre|cinq|six|sept|huit|neuf|dix|onze|douze|vingt)(?=,? (?:le|à(?! \d{1,2}\s*(?:$|avec|et))|ce|dès|aujourd'hui|demain|après-demain|lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche)(?!\p{L}))/iu,
     ""},
    # `entre 9 et 17h`
    {~r/(?<!\p{L})entre (\d{1,2}) et (?=\d{1,2} ?(?:h|heures)(?!\p{L}))/iu, "de \\1h à "},
    # `coût annuel de 9,99 €/mois`
    {~r/^\s*(?:\p{L}+ ){0,2}(?:annuel(?:le)?s?) [^\d\n]*\d[\d.,]*\s*(?:euros?|dollars?|€|[$]|£|[A-Z]{3})?\s*(?:[\/]|par )(?:mois|semaine|jour|trimestre)\K\s*$/iu,
     " par an"},
    {~r/^\s*(?:\p{L}+ ){0,2}(?:mensuel(?:le)?s?) [^\d\n]*\d[\d.,]*\s*(?:euros?|dollars?|€|[$]|£|[A-Z]{3})?\s*(?:[\/]|par )(?:an|année|semaine|jour|trimestre)\K\s*$/iu,
     " par mois"},
    {~r/^\s*(?:\p{L}+ ){0,2}(?:hebdomadaires?) [^\d\n]*\d[\d.,]*\s*(?:euros?|dollars?|€|[$]|£|[A-Z]{3})?\s*(?:[\/]|par )(?:an|année|mois|jour|trimestre)\K\s*$/iu,
     " par semaine"},
    # `heures d'ouverture lun-ven 9h-17h`, which are no length.
    {~r/(?<!\p{L})(?<!\d )heures (?:d['’]|de )(?=(?:ouverture|bureau|visite|réception)(?!\p{L}))/iu,
     ""},
    # `Monday/Wednesday`, with the names in full by now.
    {~r/(?<=lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche)\/(?=(?:lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche)(?!\p{L}))/iu,
     ", "},
    # `7h30 tous les lundis`, as `9h tous les lundis` is at nine.
    {~r/(?:^|,)\s*\K(\d{1,2}) ?h ?(\d\d)(?= (?:tous|toutes|chaque|un \p{L}+ sur|les \d|ouvert[es]*|fermé[es]*|pleines lunes|nouvelles lunes|réunion (?:mensuelle|hebdomadaire|quotidienne)|mensuellement|du (?:lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche)|(?:le )?(?:premier|dernier|\d{1,2} de chaque))(?!\p{L}))/iu,
     "\\1:\\2"},
    # `14h pendant 90 minutes`
    {~r/^(?:à )?(\d{1,2}) ?h(?= (?:pendant|durant) \d)/iu, "à \\1:00"},
    # `Noël 7h`
    {~r/(?<!\p{L})(?:Noël|Pâques|Pentecôte|Toussaint|Ascension|Halloween|jour de l['’]An)\K (?=\d{1,2} ?h(?: ?\d\d)?\s*(?:$|[,;!?]))/iu,
     " à "},
    {~r/^\s*\K(?=\d{1,2} ?h(?: ?\d\d)? (?:Noël|Pâques)(?!\p{L}))/iu, "à "},
    # `7h30 le 5 juin` and `vendredi prochain 7h30`, where `7h30` alone is how long.
    {~r/(?<![\p{L}\p{N}.,:])(\d{1,2}) ?h ?(\d\d)(?= (?:le )?(?:\d{1,2}|1er) (?:janvier|février|mars|avril|mai|juin|juillet|août|septembre|octobre|novembre|décembre)(?!\p{L}))/iu,
     "\\1:\\2"},
    {~r/(?<!\p{L})(?:lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche) (?:prochain|dernier) \K(\d{1,2}) ?h ?(\d\d)(?!\d)/iu,
     "\\1:\\2"},
    {~r/(?<!\p{L})(?:lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche) (?:prochain|dernier) \K(\d{1,2}) ?h(?=\s*$)/iu,
     "\\1:00"},
    # The hour of `every Monday at nine 3 times`, apart from what ends the repeat.
    {~r/(?<!\p{L})(?:à|et|avant|après|de) (?:une?|deux|trois|quatre|cinq|six|sept|huit|neuf|dix|onze|douze|treize|quatorze|quinze|seize|vingt|trente|quarante|cinquante|et(?= une)|heures?)(?:[ -](?:une?|deux|trois|quatre|cinq|six|sept|huit|neuf|dix|onze|douze|treize|quatorze|quinze|seize|vingt|trente|quarante|cinquante|et(?= une)|heures?))*(?<! )\K (?=(?:\d{1,3} (?:fois|x)|sauf|excepté|hormis|du|dès|jusqu['’]|pendant|durant|en|au \d|à partir)(?!\p{L}))/iu,
     ", "},
    # `à partir du 5 juin`, whose `à` would be one of two times.
    {~r/(?<!\p{L})à (?:partir|compter) du (?=\d{1,2}(?:er)? \p{L})/iu, "dès "},
    # `17h quotidien` is at that hour every day.
    {~r/(?<![\p{L}\p{N}])(\d{1,2} ?h(?:\d\d)?) quotidien(?:nement)?(?!\p{L})/iu,
     "tous les jours à \\1"},
    # `lundi à 9h le soir` is nine at night.
    {~r/(?<![\p{L}\p{N}])(?:\d{1,2} ?h(?:\d\d)?|\d{1,2}:\d\d|\d{1,2} heures?) \K(?:le soir|en soirée|dans la soirée)(?!\p{L})/iu,
     "du soir"},
    {~r/(?<![\p{L}\p{N}])(?:\d{1,2} ?h(?:\d\d)?|\d{1,2}:\d\d|\d{1,2} heures?) \K(?:le matin|en matinée|dans la matinée)(?!\p{L})/iu,
     "du matin"},
    {~r/(?<![\p{L}\p{N}])(?:\d{1,2} ?h(?:\d\d)?|\d{1,2}:\d\d|\d{1,2} heures?) \K(?:dans )?(?=l['’]après-midi(?!\p{L}))/iu,
     "de "},
    # `en fin d'après-midi` is a part of the afternoon.
    {~r/(?<!\p{L})en (?:fin|début) d['’](?=après-midi(?!\p{L}))/iu, "l'"},
    {~r/(?<!\p{L})en (?:fin|début) de soirée(?!\p{L})/iu, "le soir"},
    {~r/(?<!\p{L})en (?:fin|début) de matinée(?!\p{L})/iu, "le matin"},
    # `lundi dans l'après-midi`, `demain en soirée`
    {~r/(?<!\p{L})dans (?=l['’]après-midi(?!\p{L}))/iu, ""},
    {~r/(?<!\p{L})(?:en|dans la) soirée(?!\p{L})/iu, "le soir"},
    {~r/(?<!\p{L})(?:en|dans la) matinée(?!\p{L})/iu, "le matin"},
    # `trois heures et quart de l'après-midi`, whose hours are counted as those of the evening.
    {~r/(?<!\p{L})heures? (?:et (?:demie?|quart)|moins (?:le )?\p{L}+) \Kde l['’]après-midi(?!\p{L})/iu,
     "du soir"},
    # `neuf heures et demie du soir` is no nine hours and a half.
    {~r/(?<!\p{L})(?<!à )(?=(?:\p{L}+|\d{1,2}) heures? et demie (?:du matin|du soir|de l['’]après-midi)(?!\p{L}))/iu,
     "à "},
    # `tous les derniers vendredis` is every last one.
    {~r/(?<!\p{L})tous les derniers (?=(?:lun|mar|mercre|jeu|vendre|same)dis(?!\p{L}))/iu,
     "chaque dernier "},
    {~r/(?<!\p{L})tous les derniers (?=dimanches(?!\p{L}))/iu, "chaque dernier "},
    # `chaque dernier vendredi de l'année`, whose article is in the word for the year.
    {~r/(?<!\p{L})chaque (\p{L}+ \p{L}+(?: \p{L}+)?) de l['’]année(?!\p{L})/iu,
     "\\1 de chaque année"},
    # `6h30 en semaine` is of every working day.
    {~r/(?:à )?(?<![\p{L}\p{N}])(\d{1,2}h(?:\d\d)?|\d{1,2}:\d\d) en semaine(?=\s*$|,| (?:jusqu|à partir|dès|sauf|pendant|\d+ fois|en \p{L}))/iu,
     "en semaine à \\1"},
    # `dernière pleine lune de l'année`
    {~r/(?:lune|quartier|solstice|équinoxe)s?(?: d['’]\p{L}+)? de \Kl['’]année(?!\p{L})/iu,
     "cette année"},
    # `9h tous les lundis`, which is not nine hours.
    {~r/(?:^|,)\s*\K(?=\d{1,2}h,? (?:tous les|toutes les|chaque|du (?:lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche))(?!\p{L}))/iu,
     "à "},
    # `à partir de 9h15`, which is not from so long.
    {~r/(?<!\p{L})à partir de \K(\d{1,2}) ?h ?(\d\d)(?!\d)/iu, "\\1:\\2"},
    {~r/(?<!\p{L})à partir de \K(\d{1,2}) ?h et demie?(?!\p{L})/iu, "\\1:30"},
    {~r/(?<!\p{L})à partir de \K(\d{1,2}) ?h(?! ?\d\d?(?!\d| fois)|\p{L}| (?:et (?:demi|quart)|moins|par|de) ?|\/)/iu,
     "\\1:00"},
    # `à une heure trente`
    {~r/(?<!\p{L})à \Kune heure(?= (?:\d|dix|quinze|vingt|trente|quarante|cinquante)(?!\p{L}))/iu,
     "1 heure"},
    {~r/(?<!\p{L})(?:fermée?|ouverte?)s? \Kle week-end(?! ?\d(?!\d* (?:fois|x)(?!\p{L})|\d?(?: ?h(?!\p{L})|:\d| à \d| ?[-–] ?\d))|\p{L}| proch| derni)/iu,
     "les week-ends"},
    # `fermé le lundi` is every Monday.
    {~r/(?<!\p{L})(?:fermée?|ouverte?)s? \Kle (lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche) et le (lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche)(?! ?\d(?!\d* (?:fois|x)(?!\p{L})|\d?(?: ?h(?!\p{L})|:\d| à \d| ?[-–] ?\d))|\p{L}| proch| derni)/iu,
     "les \\1s et les \\2s"},
    {~r/(?<!\p{L})(?:fermée?|ouverte?)s? \Kle (lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche)(?! ?\d(?!\d* (?:fois|x)(?!\p{L})|\d?(?: ?h(?!\p{L})|:\d| à \d| ?[-–] ?\d))|\p{L}| proch| derni| et le)/iu,
     "les \\1s"},
    {~r/(?<!\p{L})midi (?:solaire|vrai)(?!\p{L})/iu, "culmination du soleil"},
    # `heure d'Athènes`
    {~r/(?<!\p{L})heure \Kd['’](?=(?!été|hiver)\p{L})/u, "de "},
    # `18h, heure de New York demain` is the hour there.
    {~r/(?<=\dh|\d h|h\d\d|:\d\d|demain),? heure (?:de |d['’])(?=\p{Lu})/u, " à "},
    {~r/(?<!\p{L})(?:après|avant) \d{1,2}\K heures(?=\s*(?:$|[,.;?!)+-])| (?:à|le|demain|hier|aujourd)(?!\p{L}))/iu,
     "h"},
    # `18h dîner` is an hour, and `2h réunion` may be how long it is.
    {~r/(?<![\p{L}\p{N}.,:])(1[3-9]|2[0-3]) ?h (?=(?:dîner|déjeuner|goûter|apéro|souper|réunion|rendez-vous|rdv|cours|concert|spectacle|film)(?!\p{L}))/iu,
     "\\1:00 "},
    # `18h pile` is no length.
    {~r/(?<![\p{L}\p{N}.,:])(\d{1,2}) ?h pile(?!\p{L})/iu, "\\1:00"},
    {~r/(?<![\p{L}\p{N}.,:])(\d{1,2}) ?[h:] ?(\d\d) pile(?!\p{L})/iu, "\\1:\\2"},
    {~r/combien \Kd['’](?=euros(?!\p{L}))/iu, "de "},
    # `le 15 du mois` is that day of it.
    {~r/^\s*le \d{1,2}\K(?= du mois(?!\p{L}))/iu, "e jour"},
    # So much for each day, week, month or year, said with one word.
    {~r/(?:€|euros?|\$) \Kjournaliers(?!\p{L})/iu, "par jour"},
    {~r/(?:€|euros?|\$) \Khebdomadaires(?!\p{L})/iu, "par semaine"},
    {~r/(?:€|euros?|\$) \Kmensuels(?!\p{L})/iu, "par mois"},
    {~r/(?:€|euros?|\$) \Kannuels(?!\p{L})/iu, "par an"},
    {~r/(?<!\p{L})((?:premi|deuxi|second)\p{L}*) moitié(?= (?:de l['’]année |de )?\d{4}(?!\d))/iu,
     "\\1 semestre"},
    {~r/^\s*\K(?:quelle heure est[- ]il|il est quelle heure)(?: maintenant)?(?=\s*\??\s*$)/iu,
     "maintenant"}
  ])

  # Reckon.Tokenizer.HourOrNow

  none(:hour_or_now)

  # Reckon.Tokenizer.Factorials

  table(:factorials_names, "factorielle")

  # Reckon.Tokenizer.FromDay

  none(:from_day_in)
  none(:from_day_in_year)
  table(:from_day_from_now, [["à", "partir", "de"]])
  none(:from_day_openings)
  none(:from_day_week_further)
  none(:from_day_week_prefixes)
  none(:from_day_next_to_last)
  none(:from_day_weeks_in)
  none(:from_day_articles)
  none(:from_day_inside)
  none(:from_day_ago)

  # Numbers of days after a weekday that are weeks, `vendredi en huit`.
  table(:from_day_weeks, %{"huit" => 1, "8" => 1, "quinze" => 2, "15" => 2})

  # Reckon.Tokenizer.HalvedMonths

  table(:halved_months_parts, ~w(moitié tiers quinzaine))

  table(
    :halved_months_positions,
    ~w(première premier deuxième seconde second dernière dernier 1ère 2e)
  )

  # Reckon.Tokenizer.HolidayNames

  table(:holiday_names_in_year, ["en"])

  table(
    :holiday_names_follows,
    ~w(ou dernier dernière prochain prochaine cet cette est en de et à tombe était pendant chaque tous un sur
        matin après-midi soir nuit au dans
        jusqu'en jusqu’en jusqu'au jusqu’au jusqu'à jusqu’à durant pour dès depuis entre moins plus dans l'après-midi l’après-midi)
  )

  # Reckon.Tokenizer.Moments

  table(:moments_at, ~w(à))

  none(:moments_hour_articles)
  none(:moments_hour_of_day)
  table(:moments_on, ~w(le à))
  none(:moments_middle_articles)
  none(:moments_tomorrow)

  # Reckon.Tokenizer.MoneyPeriods

  none(:money_periods_each)

  none(:money_periods_times)

  table(:money_periods_articles, ~w(un une))

  # Reckon.Tokenizer.MonthDaySpans

  table(
    :month_day_spans_spans,
    ~r/(?<!\p{L})(?:tous les mois|chaque mois)(?<span> du (?<first>\d{1,2})(?:er)? au (?<last>\d{1,2}))(?!\d)/iu
  )

  # Reckon.Tokenizer.OperatorWords

  table(:operator_words_signs, [])

  table(:operator_words_articles, ~w(un une le la les environ))

  # Reckon.Tokenizer.OutOf

  table(:out_of_words, [["sur"]])

  # The words that are `by` between two lengths, `10 m sur 12 m`.
  table(:out_of_by, [["sur"]])

  # Reckon.Tokenizer.PartsOfDay

  table(:parts_of_day_named, %{})

  table(:parts_of_day_this, ~w(ce cet cette))

  table(:parts_of_day_last_night, [~w(la nuit dernière), ~w(nuit dernière)])

  table(:parts_of_day_of, ~w(du de))

  table(:parts_of_day_articles, ~w(le))

  table(:parts_of_day_beside, [{~w(après), :after}, {~w(avant), :before}])
  none(:parts_of_day_compound)
  none(:parts_of_day_up_to)

  # Reckon.Tokenizer.PerThing

  table(:per_thing_joining, ~w(pour fois x × * ·))

  # Reckon.Tokenizer.PeriodEdges

  table(:period_edges_edges, %{"début" => 1, "fin" => -1})

  table(:period_edges_stretches, %{"mi" => :middle, "milieu" => :middle})

  none(:period_edges_one_word)

  table(:period_edges_after_words, "après")
  none(:period_edges_after_unit)

  # Reckon.Tokenizer.PeriodParts

  table(:period_parts_bridges, ~w(de du des en le la d' d’ l' l’))

  table(:period_parts_quarters, ["Q", "T"])
  none(:period_parts_week_of_month)
  none(:period_parts_calendar_weeks)

  # Reckon.Tokenizer.Places

  table(
    :places_questions,
    {~w(quelle quel est est-il il l'heure l’heure heure actuelle maintenant),
     ~w(heure l'heure l’heure)}
  )

  # Reckon.Tokenizer.Remainders

  table(:remainders_before, "reste")

  # Reckon.Tokenizer.SaidLengths

  none(:said_lengths_plus)
  table(:said_lengths_times, ["fois"])
  table(:said_lengths_divided, ["divisé par"])
  table(:said_lengths_into, ["en"])
  table(:said_lengths_units, ["minutes", "minute", "secondes", "seconde", "heures", "heure"])
  table(:said_lengths_per, ["par", "au"])
  table(:said_lengths_distances, ["km", "kilomètre", "kilomètres"])

  table(:said_lengths_lengths, [
    {~r/(?<![\p{L}\p{N}])(?:trois|3) quarts d['’]heure(?!\p{L})/iu, "45 minutes"},
    {~r/(?<![\p{L}\p{N}])(?:(?:un|1) )?quart d['’]heure(?!\p{L})/iu, "15 minutes"}
  ])

  # Reckon.Tokenizer.SaidWith

  table(:said_with_each_of, ["de", "à"])

  table(:said_with_for, "pour")

  table(:said_with_off, ~w(remise réduction rabais))

  table(:said_with_breaks, ~w(pause))

  # Reckon.Tokenizer.Sentence

  table(:sentence_numbered, true)

  # What a capital A stands for as the first word of a sentence.
  table(:sentence_small_a, "à")

  # Reckon.Tokenizer.SeveralPlaces

  table(
    :several_places_asks_time,
    ~r/^(?:quelle heure est-il|quelle heure est il|heure|maintenant) à$/iu
  )

  # Reckon.Tokenizer.SeveralPrices

  table(:several_prices_together, "pour")

  table(:several_prices_each, ~w(chacun chacune pièce))

  table(:several_prices_apart, ~w(
      entre différence ou chacun chacune par était étaient maintenant avant après pas monnaie
      remboursement avoir budget limite solde acompte salaire revenu gagné économisé dépensé payé
      dois reste réduit sans sauf moins
    ))

  table(:several_prices_more, ~w(pourboire supplément majoration))

  table(:several_prices_less, ~w(remise réduction rabais))

  table(:several_prices_with, ~w(avec plus))

  # Reckon.Tokenizer.ShortDates

  table(:short_dates_months, %{
    "janv" => "janvier",
    "jan" => "janvier",
    "fév" => "février",
    "févr" => "février",
    "avr" => "avril",
    "juil" => "juillet",
    "sept" => "septembre",
    "sep" => "septembre",
    "oct" => "octobre",
    "nov" => "novembre",
    "déc" => "décembre"
  })

  table(:short_dates_after_day, ~r/(?<=\d )(\p{L}{3,4})(?![\p{L}\p{N}])\.?/iu)
  none(:short_dates_month_names)

  # A weekday cut short, and what it needs after it to be read as one.
  table(
    :short_dates_weekdays,
    {~r/(?<![\p{L}\p{N}])(lun|mar|mer|jeu|ven|sam|dim)(?= \d{1,2} \p{L})/iu, "."}
  )

  # Reckon.Tokenizer.SmallChange

  table(:small_change_hundredths, %{"centime" => [:EUR, :CHF], "centimes" => [:EUR, :CHF]})
  none(:small_change_thousands)
  none(:small_change_everyday)

  # Reckon.Tokenizer.Spelled

  table(
    :spelled_shared_by,
    ~r/(?:(?<!\p{L})(?:divisé|partagé|réparti|coupé)e?s?\s+(?:en|entre|par)|[\d€]\s*entre)\s+$/iu
  )

  none(:spelled_ways_next)

  table(:spelled_between, ~w(de sur à pour en après avant avec sans depuis dès et ou))

  # The word before an hour of the clock that is written out, `à trois heures et demie`.
  table(:spelled_clock_before, ~r/(?<!\p{L})à\s+$/iu)
  none(:spelled_half_to)

  # A hundred that is no scale, since it is a coin as well.
  table(:spelled_hundreds, ~w(cent cents))

  # Reckon.Tokenizer.SpokenSums

  table(:spoken_sums_before, %{
    "le double de" => 2,
    "double de" => 2,
    "le triple de" => 3,
    "triple de" => 3,
    "racine carrée de" => :root,
    "racine de" => :root,
    "carré de" => {:power, 2},
    "cube de" => {:power, 3},
    "sqrt" => :root,
    "√" => :root
  })

  table(:spoken_sums_after_number, %{"au carré" => {:power, 2}, "au cube" => {:power, 3}})

  table(:spoken_sums_verbs, [
    {~w(partager partage diviser divise), ~w(entre par en), :divide},
    {~w(augmenter augmente), ~w(de), :plus},
    {~w(réduire réduis diminuer), ~w(de), :minus}
  ])

  table(:spoken_sums_unanswered, [
    "quel jour de l'année",
    "numéro de semaine",
    "bissextile",
    "sin",
    "cos",
    "tan",
    "sinus",
    "cosinus",
    "tangente",
    "valeur absolue",
    "ln",
    "racine cubique",
    "logarithme",
    "log",
    "en décimal",
    "en décimale",
    "en fraction"
  ])

  table(:spoken_sums_unasked, ["quelle semaine"])

  table(:spoken_sums_holidays, ~w(noël pâques pentecôte toussaint ramadan))

  table(:spoken_sums_left_over, ~w(reste restants restant restantes restent))

  # Reckon.Tokenizer.TimesThere

  table(:times_there_there, ~w(à au aux en))

  # Reckon.Tokenizer.ToldSums

  table(:told_sums_told, [
    {~w(ajoute ajouter ajoutez additionne additionner additionnez), ~w(à et), :plus},
    {~w(soustrais soustraire soustrayez retire retirer retirez enlève enlever enlevez), ~w(de à),
     {:turned, :minus}},
    {~w(multiplie multiplier multipliez), ~w(par), :times},
    {~w(divise diviser divisez), ~w(par), :divide}
  ])

  table(:spoken_sums_plus_minus, {~w(plus), ~w(moins)})
  none(:spoken_sums_decade_articles)

  # What opens a line that says how much is left, `il reste 5 jours avant juin`.
  table(:spoken_sums_there_is_left, {~w(il), ~w(reste)})

  table(:told_sums_compared, %{"de plus que" => :plus, "de moins que" => :minus})

  # Reckon.Trip

  table(:trip_counted_from, ~w(compter partir))

  # Reckon.Tokenizer.UnreadSums

  table(:unread_sums_rounding, ~w(arrondi arrondir arrondis arrondie))

  table(:unread_sums_halves, ~w(moitié demi demie))

  table(:unread_sums_over, ~w(sur par jusqu'à jusqu’à))

  table(:unread_periods_yearly, ~w(annuellement trimestriellement mensuellement hebdomadairement))
  table(:unread_sums_added, ~w(plus moins))

  table(:unread_sums_in_price, [])

  table(:unread_sums_growing, ~w(doubler tripler))

  # Reckon.Tokenizer.WayThere

  table(:way_there_to, ["à"])

  # Reckon.Tokenizer.WrittenOrdinals

  table(:written_ordinals_suffixes, ~w(e ème eme nd nde))
  none(:written_ordinals_tens)

  table(:written_ordinals_of_a_date, [
    # `du premier au trois juillet`
    {~r/(?<!\p{L})(?:du|le) (?<day>(?<ordinal>premier))(?= (?:au|jusqu['’]au) (?:\p{L}+(?:-\p{L}+)?|\d{1,2}) (?:janvier|février|mars|avril|mai|juin|juillet|août|septembre|octobre|novembre|décembre)(?!\p{L}))/iu,
     "er"},
    {~r/(?<!\p{L})(?:du|le) (?:premier|1er) (?:au|jusqu['’]au) (?<day>(?<ordinal>\p{L}+(?:-\p{L}+)?))(?= (?:janvier|février|mars|avril|mai|juin|juillet|août|septembre|octobre|novembre|décembre)(?!\p{L}))/iu,
     ""},
    {~r/(?<!\p{L})(?:chaque|tous les) (?<day>(?<ordinal>premier))s? (?:janvier|février|mars|avril|mai|juin|juillet|août|septembre|octobre|novembre|décembre)(?!\p{L})/iu,
     "er"},
    # `le quinze de chaque mois` and `chaque cinq juin`
    {~r/(?<!\p{L})(?<!sauf )(?<!excepté )(?<!hormis )(?:le|les|du|au) (?<day>(?<ordinal>\p{L}+(?:[- ](?:et[- ])?(?:un|une|\p{L}{2,5}))?))(?= (?:de chaque|du) mois(?!\p{L}))/iu,
     ""},
    {~r/(?<!\p{L})(?:chaque|tous les) (?<day>(?<ordinal>\p{L}+(?:[- ](?:et[- ])?(?:un|\p{L}{2,5}))?))(?= (?:janvier|février|mars|avril|mai|juin|juillet|août|septembre|octobre|novembre|décembre)(?!\p{L}))/iu,
     ""}
  ])

  # The suffixes of a number that has its own.
  table(:written_ordinals_of_number, %{1 => ~w(er re ère)})

  none(:occasions_plural_ending)

  # Days of a month one after another: what opens them, how each ends, by its number or
  # as the rest do, and what joins them.
  table(:month_day_spans_written, {" le ", %{}, "", " et le "})

  # The word before an hour that follows a day, `vendredi 13 à 9h`.
  table(:weekday_on_day_at, ~w(à jusqu'à jusqu’à))
  none(:weekday_on_day_articles)

  # The units that Reckon has and CLDR has not, as an amount of each is written.
  table(:own_units_written, %{
    "metric-horsepower" => %{one: "{0} ch", other: "{0} ch"}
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

  table(:unread_periods_days, ["jours fériés"])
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
    ~r/^(?:chinois|lunaire|juif|juive|islamique|musulman|hégirien|persan|iranien|hindou|thaï|tibétain|vietnamien|coréen|éthiopien|orthodoxe|grec|grecque|russe|serbe|ukrainien|copte|arménien|julien|américain|canadien|britannique|anglais|belge|suisse|québécois|mexicain|indien|berbère)(?:n?e)?s?$/iu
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

  table(:holidays_unlisted, %{"Father’s Day" => "fête des pères"})

  table(:clock_words_times, ~w(fois))

  table(:clock_words_runs_on, ["à", "jusqu['’]à"])

  table(:clock_words_runs_to, ["jusqu['’]à"])

  table(:clock_words_runs_to_after_time, ~w(midi minuit demie quart soir matin))

  none(:clock_words_runs_to_joined)

  table(:clock_words_no_hour_after, ["sur"])

  table(:clock_words_hour_written, [" ?h", " heures?"])

  table(:clock_words_joining_hours, ["à", "et"])

  none(:clock_words_month_before)

  none(:clock_words_far_hour)

  table(:clock_words_today_after, ["ce matin", "ce soir", "cet après-midi", "cette nuit"])

  none(:clock_words_past_midnight)

  none(:clock_words_part_of)

  none(:clock_words_ends_in_a_word)

  none(:clock_words_begins_a_word)

  table(:clock_words_hours_after, ["\\s?h(?!\\p{L})", "\\s*heures?(?!\\p{L})"])

  table(:clock_words_range_joining, ["à", "et", "jusqu['’]à"])

  table(:clock_words_range_opening, ["de", "entre", "à"])

  table(:clock_words_and_hour, ["et"])

  none(:scanner_year_mark)

  none(:scanner_month_mark)

  none(:time_range_hour)

  none(:time_range_no_measure)

  table(:several_days_time_before, ["à"])

  table(:several_days_time_marks, ["h\\b"])

  none(:scanner_after_month)

  none(:scanner_before_month)

  none(:scanner_after_year)

  none(:scanner_time_in_a_run)

  none(:compared_percent)

  table(:span_many, ["combien d'", "combien d’", "combien de"])

  table(:span_long, ["combien de temps"])

  none(:span_time)

  table(:span_shared_rise, {"lever", ["du", "soleil"]})

  table(:clock_words_hour_articles, ["le "])

  none(:clock_words_range_articles)

  table(:clock_words_runs_to_short, ["à"])

  table(:clock_words_minutes_after, ["minutes?"])

  table(:clock_words_day_articles, ~w(le))

  table(:clock_words_distance_from, ["de", "d['’]"])

  table(:clock_words_not_alone, ~w(par à en de))

  table(:clock_words_is_time, ["il est", "temps depuis"])

  table(:clock_words_counted_from, ~w(avant après))

  table(:clock_words_at_place, ~w(à en))

  table(:clock_words_after_place, ~w(à en vers et))

  table(:clock_words_to_place, ~w(à en vers))

  table(:clock_words_to_now, ["à", "jusqu['’]à"])

  table(:clock_words_now, ~w(maintenant))

  table(:clock_words_before_a_length, [
    "dans",
    "il y a",
    "depuis",
    "pendant",
    "pour",
    "en",
    "(?:trajet|voyage|route|marche) (?:de|d['’])"
  ])

  table(:clock_words_hour_of_place, ["heure de"])

  table(:clock_words_this_day, ~w(ce cet))

  none(:nested_weekday_date_articles)

  none(:recurrence_next_workday)

  table(:distance_in_a_word, %{"demi-heure" => "hour", "demi-journée" => "day"})

  none(:kinds_weekday_articles)

  table(:left_out_in, ~w(en))
  none(:ago)

  # Reckon.Tokenizer.ClockDays

  table(:clock_days, %{
    at: " à ",
    amounts: %{"quart" => 15, "demi" => 30, "demie" => 30},
    bare?: false,
    turned: nil,
    # `- 1 heure` is an hour less.
    ends:
      ~r/(?<!\p{L})(?:à|et|jusqu['’]à|[-–—](?! [\p{L}\d]+ heures?(?!\p{L})))\s+\K(?<hour>\d{1,2}|une|deux|trois|quatre|cinq|six|sept|huit|neuf|dix|onze|douze)(?: ?h| heures?)?(?![\p{L}\p{N}:.-]| ?[%$€£¥]| ?(?:h |heures? )?(?:du (?:matin|soir)|de l['’]après-midi)(?!\p{L})| (?:janvier|février|mars|avril|mai|juin|juillet|août|septembre|octobre|novembre|décembre)(?!\p{L}))/iu,
    starts:
      ~r/(?:^\s*|(?<!\p{L})(?:(?:de|entre) |(?:demain|hier|aujourd['’]hui),? |(?:lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche),? (?!\d{1,2} (?!h))))\K(?<hour>\d{1,2}|une|deux|trois|quatre|cinq|six|sept|huit|neuf|dix|onze|douze)(?: ?h| heures?)?(?= (?:à|et|jusqu['’]à) )/iu,
    ranges: [
      ~r/(?<!\p{L})(?:de|entre|à|et|jusqu['’]à|[-–—])\s+\K(?<hour>\d{1,2}|une|deux|trois|quatre|cinq|six|sept|huit|neuf|dix|onze|douze)(?: ?h| heures?)(?: et (?:un |le )?| (?<way>moins) (?:le )?| )(?<amount>quart|demie?|cinq|dix|vingt(?:-cinq)?)(?![\p{L}\p{N}:.-]| ?%| ?h(?:eures?)?(?!\p{L}))/iu,
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<hour>\d{1,2}|une|deux|trois|quatre|cinq|six|sept|huit|neuf|dix|onze|douze)(?: ?h| heures?)(?: et (?:un |le )?| (?<way>moins) (?:le )?| )(?<amount>quart|demie?|cinq|dix|vingt(?:-cinq)?)(?= ?(?:à|et|jusqu['’]à|[-–—])(?!\p{L}))/iu
    ],
    patterns: [
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<!\d |h |heures |heure |demie |quart |midi |à |et |jusqu |[-–—] )(?<!\bde une |\bde deux |\bde trois |\bde quatre |\bde cinq |\bde six |\bde sept |\bde huit |\bde neuf |\bde dix |\bde onze |\bde douze )(?:à )?(?<hour>\d{1,2}|une|deux|trois|quatre|cinq|six|sept|huit|neuf|dix|onze|douze)(?: ?h| heures?)(?: et (?:un |le )?| (?<way>moins) (?:le )?| )(?<amount>quart|demie?|cinq|dix|vingt(?:-cinq)?|5|10|20|25),? (?:(?<!['’])à (?=Noël|Pâques))?(?<day>Noël|Pâques|(?:le )?(?:lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche)(?:(?:, | et )(?:le )?(?:lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche))+|(?:le )?(?:(?:lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche)(?: prochain| dernier)?(?: (?:matin|midi|après-midi|soir))?|(?:\d{1,2}|1er) (?:janvier|février|mars|avril|mai|juin|juillet|août|septembre|octobre|novembre|décembre)(?: 20\d\d)?)|(?:aujourd[\'’]hui|demain|après-demain|hier)(?: (?:matin|midi|après-midi|soir))?|ce (?:matin|soir)|cet après-midi)(?=\s*(?:$|[,;.!?)])| (?:pendant|pour|avec|chez)(?!\p{L}))/iu,
      ~r/(?<![\p{L}\p{N}:.,\/-])(?:(?<!['’])à (?=Noël|Pâques))?(?<day>Noël|Pâques|(?:le )?(?:lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche)(?:(?:, | et )(?:le )?(?:lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche))+|(?:le )?(?:(?:lundi|mardi|mercredi|jeudi|vendredi|samedi|dimanche)(?: prochain| dernier)?(?: (?:matin|midi|après-midi|soir))?|(?:\d{1,2}|1er) (?:janvier|février|mars|avril|mai|juin|juillet|août|septembre|octobre|novembre|décembre)(?: 20\d\d)?)|(?:aujourd[\'’]hui|demain|après-demain|hier)(?: (?:matin|midi|après-midi|soir))?|ce (?:matin|soir)|cet après-midi),? (?:à )?(?<hour>\d{1,2}|une|deux|trois|quatre|cinq|six|sept|huit|neuf|dix|onze|douze)(?: ?h| heures?)(?: et (?:un |le )?| (?<way>moins) (?:le )?| )(?<amount>quart|demie?|cinq|dix|vingt(?:-cinq)?|5|10|20|25)(?![\p{L}\p{N}:.-]| ?%| (?:janvier|février|mars|avril|mai|juin|juillet|août|septembre|octobre|novembre|décembre)(?!\p{L}))/iu
    ]
  })

  table(:times_of_day_from_hour, ~w(de dès depuis))

  table(:unread_day_articles, ~w(le))

  none(:time_range_of_month)

  table(:zone_question_openings, ["la", "le"])

  none(:day_before_yesterday)

  table(:about_portion, ~w(sur))

  table(:bare_days_to, ~w(au))

  table(:day_ranges_unlike_to, ["jusqu.*"])

  table(:everyday_units_by, ~w(par))

  none(:moments_of_the_day)

  none(:parts_of_day_at)

  none(:period_edges_to_the_end)

  none(:period_edges_articles)

  table(:placed_weekdays_year, ["l'année", "l’année"])

  table(:places_into, ~w(au aux))

  none(:relative_months_coming)

  table(:remainders_between, ~w(modulo))

  table(:scales_before_symbol, %{"Md" => 1_000_000_000})

  none(:sentence_before_time)

  none(:sentence_at_time)

  none(:several_days_this)

  table(:spelled_sign, ~w(moins))

  table(:spelled_before_also_words, ~w(à de le au du les entre et))
  table(:spelled_also_words, ~w(neuf))

  table(:spelled_into, ~w(en))

  none(:spelled_hundred_alone)

  table(:time_of_day_hours_after_at, ~w(h heures))

  none(:times_each_every)

  table(:uncounted_one_or_more, ~w(mois))

  table(:unread_sums_bases, ~w(hexadécimal binaire octal décimal romain lettres))

  none(:wages_per)

  table(:wages_of_each, {"de", "l"})

  none(:written_ordinals_genitives)

  none(:compared_adjectives)

  table(:compared_elided_article, ["[dl]['’]"])

  none(:notes_out)

  none(:countdown_nights)

  none(:ordinal_suffixes)

  table(:ordinal_suffixes_of_a_day, ~w(er))

  table(:counted_weekends, ~w(week-end))

  none(:the)

  table(:scanner_of_a_month, ["de"])

  none(:scanner_era_next)

  none(:scanner_eras)

  none(:scanner_eras_last)

  none(:sentence_era)

  none(:spans_until)

  none(:split_words)

  none(:split_ways)

  none(:one_and_people)

  table(:number_signs, ~w(n° nº n.))

  none(:city_names_clock)

  # Cities whose names are words of the language too, with no accents. In small letters
  # they are the word: `6pm surprise`.
  table(
    :city_words,
    ~w(americana assis badin baise balsas bam blanc boise bordeaux breves bristol brusque canton capas carrefour center centurion chaman cocos damas delta derby erode ganja genes gent grenade hub lampa lens lima lira londres man mascara mati messine metairie metro mobile muscat natal nome oral orange palma parme pau phoenix plaisance ponce providence reno reunion roseau rosette ruse saga sale sari sens sour sur surate surprise tarse timon tours trente troll turbo valence van vienne) ++
      ["la reunion", "la banda", "la victoria"]
  )

  none(:moments_now)

  none(:money_periods_adverbs)

  none(:out_of_plainly)

  table(:period_parts_middle, ~w(mi))

  none(:short_dates_before_day)

  none(:spelled_qualifiers)

  none(:spelled_to_hour)

  none(:spoken_sums_weekdays)

  none(:scanner_at)

  none(:sky_day_ago)

  table(:telling_words, ~w(
    le la les un une des du au aux ce cette ces est sont était combien quel quelle quels mon ma mes avec pour dans chez américains américain britanniques canadiens canadien suisses chinois printemps été automne hiver
  ))
end
