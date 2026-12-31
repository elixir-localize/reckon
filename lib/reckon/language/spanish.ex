defmodule Reckon.Language.Spanish do
  @moduledoc false

  use Reckon.Language, code: :es

  traits(
    so: [
      :weekdays_alike_in_plural,
      :day_before_number,
      :hour_of_a_place,
      :for_is_times,
      :bare_day_numbers,
      :morning_is_tomorrow,
      :weeks_of_eight_days,
      :article_for_every,
      :opened_plurals,
      :hours_in_words,
      :half_day_clock,
      :marked_ordinals,
      :millions_of,
      :from_and_to_with_articles,
      :plural_in_s,
      :one_word_for_to_and_at,
      :decade_after_years,
      :quarter_in_t,
      :a_begins_a_sentence
    ],
    not_so: [
      :particles,
      :unspaced,
      :kanji,
      :capital_nouns,
      :ordinal_days,
      :hours_set_apart,
      :metric_horsepower,
      :english_units,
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

  table(:link_between, ~w(entre))
  table(:link_and, ~w(y))
  table(:link_and_or, ~w(y o))
  table(:plural_articles_after_every, ~w(los las))
  table(:plural_articles, ~w(los))
  table(:day_numbers_articles, ~w(la las))
  table(:distance_joining, ~w(y e))
  table(:hourly_at, ~w(a las la))
  table(:link_any, ~w(y o e u))
  table(:left_out_articles, ~w(el))
  table(:span_to, ~w(al a))
  table(:compared_around, ~w(a de la en desde hasta el un por))
  table(:listed_of, ~w(de entre))
  table(:span_both, ~w(y))
  table(:span_articles, ~w(la el la))
  table(:clock_words_before_hour, ~w(menos))
  table(:countdown_there_are, ~w(que hay))
  table(:nested_weekday_articles, ~w(la el de del))
  table(:nested_weekday_contracted, ~w(de del))
  table(:bounds_links, ~w(y e))
  table(:day_numbers_links, ~w(y o e u))
  table(:day_numbers_articles_of_day, ~w(el))
  table(:day_numbers_plurals_and_articles, ~w(los el))
  table(:day_numbers_of_the, ~w(del))
  table(:day_numbers_to, ~w(a))
  table(:day_parts_links, ~w(y o e))
  none(:day_parts_between_days)
  none(:day_parts_whole_days)
  table(:day_parts_working_week, ~w(semana))
  none(:day_parts_bounding)
  table(:days_away_articles, ~w(los las))
  table(:days_away_lengths, ~w(durante))
  table(:days_away_the, ~w(la el))
  table(:habits_at, ~w(las la))
  table(:habits_articles, ~w(los))
  table(:habits_on, ~w(el))
  table(:habits_around, ~w(de en a las del durante))
  none(:hourly_half_hours)
  table(:hourly_articles, ~w(a))
  table(:kinds_before_a_day, ~w(la el los))
  table(:kinds_of, ~w(de del))
  table(:left_out_opening, ~w(la en de el los las del entre desde para))
  table(:left_out_links, ~w(y o e))
  table(:left_out_until, ~w(hasta))
  table(:left_out_from, ~w(desde de del))
  table(:left_out_of, ~w(de del cada el mes))
  table(:left_out_edges, %{"primeros" => 1, "primeras" => 1, "últimos" => -1, "últimas" => -1})
  none(:left_out_both)
  table(:left_out_several, ~w(dos tres cuatro))
  table(:left_out_times, ~w(veces))
  table(:shared_month_links, ~w(y o e al a))
  table(:times_of_day_at, ~w(a))
  table(:times_of_day_from, ~w(de entre desde))
  table(:times_of_day_to, ~w(a hasta))
  table(:times_of_day_at_or_to, ~w(a al))
  table(:times_of_day_one_end, ~w(hasta))
  table(:times_of_day_sides, %{before: ~w(antes hasta), after: ~w(después)})
  table(:sky_times_at, ~w(a al la el durante))
  table(:times_of_day_sides_after, %{before: [], after: []})
  table(:day_hours_until, ~w(hasta))
  table(:times_of_day_open, [["a", "partir", "de"], ["desde"]])
  table(:times_of_day_side_of, ~w(de del))
  table(:times_of_day_nearly, ~w(poco justo inmediatamente no))
  table(:times_of_day_of_place, ~w(hora de))
  table(:unread_articles, ~w(la el))
  table(:year_days_links, ~w(y o e u))
  table(:year_days_opening, ~w(la de entre el del desde))
  table(:relative_at, ~w(a las la))
  table(:relative_not_on_a_day, ~w(a antes desde))
  table(:tokenizer_not_inches, ~w(a))
  none(:tokenizer_time_of_city)
  table(:around_amounts_of_things, ~w(de))
  table(:around_amounts_linking, ~w(de del))
  table(:bare_days_another_article, ~w(la el cada))
  table(:everyday_units_converting, ~w(a como hasta))
  table(:factorials_articles, ~w(la el))
  table(:moments_until, ~w(hasta a al))
  table(:moments_only_until, ~w(hasta))
  table(:moments_from, ~w(de desde del))
  table(:moments_articles, ~w(la el las los))
  table(:operator_words_no_sign, ~w(de al lo o y))
  table(:parts_of_day_until, ~w(hasta))
  table(:per_thing_signs, ~w(por))
  table(:places_articles, ~w(la el los las))
  table(:said_with_heads, ~w(cabeza))
  table(:said_with_no_thing, ~w(más menos))
  table(:said_with_less, ~w(menos))
  table(:said_with_with, ~w(con))
  table(:said_with_linking, ~w(de))
  table(:several_days_articles, ~w(la el los))
  table(:several_places_beside, ~w(a en la las el de del))
  table(:several_times_for, ~w(durante por))
  table(:several_times_beside, ~w(la las el de del en))
  table(:small_change_bare, ~w(con))
  table(:small_change_joining, ~w(y con))
  table(:span_years_articles, ~w(el))
  table(:span_years_links, ~w(y o e))
  table(:spoken_sums_until, ~w(hasta))
  table(:spoken_sums_no_span, ~w(en como antes))
  table(:stated_tax_plus, ~w(más))
  table(:taken_numbers_people, ~w(personas invitados niños adultos))
  table(:unknown_targets_working, ~w(laborables laborable hábiles hábil))
  none(:unknown_targets_working_days)
  none(:times_each_each)
  table(:city_names_differences, ~w(horaria))
  table(:scanner_era, {~r/(?<=\d\s)([ad]\.)C\.$/u, "\\1 C."})
  table(:stated_tax_linking, ~w(de del))
  table(:times_there_on, ~w(el))
  table(:told_sums_onto, ~w(a))
  table(:way_there_counted_from_now, ~w(hace dentro en))

  # Reckon.Compared

  table(:compared_targets, ["en porcentaje", "como porcentaje", "en por ciento", "en %", "como %"])

  table(:compared_questions, [
    "qué porcentaje es",
    "qué porcentaje son",
    "qué porcentaje representa"
  ])

  table(:compared_parts, ["/", "de", "sobre", "entre", "dividido por", "dividido entre"])

  table(:compared_rises, ~w(cambio variación aumento incremento subida))

  table(:compared_falls, ~w(disminución reducción bajada descenso))

  table(:compared_differences, ["diferencia entre"])

  # Reckon.HowMany

  table(:how_many_holding, ["en", "hay en", "tiene", "son"])

  table(:how_many_equal, ~w(son es))

  table(:how_many_one, ~w(un una))

  none(:how_many_trailing)

  # Reckon.Inversion

  table(:inversion_proportions, ["como"])

  # Reckon.Lexicon

  table(:lexicons, %{
    to: ["en", "a"],
    per: ["por"],
    after: ["después", "dentro de"],
    before: ["antes", "hace"],
    of: ["de"],
    intersect: ["y", "∩"]
  })

  none(:never_ordinals)

  table(:recurrence, %{
    # `cada lunes`, `todos los martes`.
    # `cada` is "every" on its own, and `todos` and `todas` need the
    # article, exactly as French does above.
    every: ["cada", "todos", "todas", "todos los", "todas las"],
    intervals: %{},
    exceptions: %{
      before: [
        "excepto",
        "salvo",
        "a excepción de",
        "a excepción del",
        "con excepción de",
        "con excepción del",
        "pero no"
      ],
      maybe: ["menos"]
    },
    links: %{join: ["y", "e", "o", "u", "el", "los"], span: ["a", "al", "hasta"]},
    bounds: %{
      from: ["desde", "a partir de", "a partir del"],
      pair: ["de", "del", "entre"],
      after: ["después de", "después del"],
      before: ["antes de", "antes del"],
      until: ["hasta"],
      through: ["hasta finales de", "hasta el final de", "hasta fin de", "hasta el fin de"],
      to: ["a", "al", "hasta"],
      skip: ["el", "la", "las"]
    },
    weekday: ["laborable", "laborables", "hábil", "hábiles"],
    day_of_week: [["día", "semana"], ["qué", "día", "es"], ["qué", "día", "fue"]],
    what: ["qué", "cuánto"],
    how_many: ["cuántos", "cuantos", "cuántas", "cuantas"],
    ordinals: %{
      "última" => -1,
      "último" => -1,
      "penúltimo" => -2
    }
  })

  table(:aggregates, %{
    sum: ["suma", "subtotal", "total"],
    average: ["promedio", "media"],
    median: ["mediana"],
    count: ["cuenta", "recuento"],
    minimum: ["min", "mínimo", "minimo"],
    maximum: ["max", "máximo", "maximo"]
  })

  table(:subtotals, ["subtotal"])

  table(:sky, %{
    sunrise: ["amanecer", "salida del sol", "alba", "aurora"],
    sunset: ["atardecer", "puesta del sol", "puesta de sol", "ocaso", "anochecer"],
    moonrise: ["salida de la luna"],
    moonset: ["puesta de la luna"],
    solar_noon: ["culminación del sol"],
    moon_phase: ["fase lunar", "fase de la luna"],
    golden_hour: ["hora dorada de la tarde", "hora dorada"],
    morning_golden_hour: ["hora dorada de la mañana", "hora dorada del amanecer"],
    daylight: ["duración del día", "horas de luz"]
  })

  table(:trip, %{
    opens: ["viaje"],
    ends: ["fin", "termina", "acaba"],
    stays: ["noche", "noches", "día", "dia", "días", "dias"],
    at: ["en"]
  })

  table(:taxes, ["iva", "vat"])

  table(:uncertainty, %{
    within: ["en", "durante"],
    approximate: ["circa", "hacia", "aproximadamente", "alrededor"],
    before_era: ["a.c.", "ac", "bce", "bc"]
  })

  table(:finance, %{
    repayment: [
      "cuota",
      "cuotas",
      "pago",
      "amortización",
      "mensualidad",
      "mensualidades",
      "letra",
      "letras"
    ],
    loans: ["préstamo", "hipoteca", "crédito"],
    interest: ["interés", "intereses"],
    rates: ["tipo de interés", "tasa de interés"],
    present_value: ["valor actual", "valor presente"],
    joins: ["después", "a", "en", "durante", "por", "@"],
    total: ["total"],
    compounding: ["compuesto", "capitalizado"],
    frequencies: %{
      "diario" => :daily,
      "diaria" => :daily,
      "semanal" => :weekly,
      "mensual" => :monthly,
      "trimestral" => :quarterly,
      "anual" => :annually
    }
  })

  table(:preferences, ["preferido", "preferida", "preferidos", "preferidas", "local", "locales"])

  table(:at, ["a las", "a la"])

  table(:operator_words, %{
    "más" => :plus,
    "menos" => :minus,
    "por" => :times_number,
    "veces" => :times,
    "multiplicado por" => :times,
    "dividido por" => :divide,
    "dividido entre" => :divide,
    "dividida por" => :divide,
    "dividida entre" => :divide,
    "repartido entre" => :divide,
    "repartida entre" => :divide,
    "entre" => :divide_apart,
    "de descuento en" => :off,
    "de descuento sobre" => :off,
    "de rebaja sobre" => :off,
    "de rebaja en" => :off,
    "del" => :of,
    "de la" => :of,
    "de propina sobre" => :of,
    "de comisión sobre" => :of,
    "de recargo sobre" => :on,
    "de anticipo sobre" => :of,
    "de interés sobre" => :of,
    "sobre" => :on,
    "más que" => :on,
    "menos que" => :off,
    "elevado a" => :power,
    "elevado a la" => :power
  })

  table(:questions, %{
    holes: ["qué", "que", "cuánto", "cuanto"],
    comparisons: %{"de" => :percent_of, "sobre" => :percent_of},
    expressed: [
      "en % de",
      "en porcentaje de",
      "como porcentaje de",
      "como % de",
      "en por ciento de"
    ],
    compared: :after
  })

  table(:counting, %{
    until: ~w(hasta para),
    since: ~w(desde),
    before: ["antes"],
    between: ~w(entre del de desde),
    joining: ~w(y al a hasta),
    article: ~w(el las la)
  })

  table(:ages, [
    "qué edad",
    "cuántos años tiene",
    "edad si nació",
    "edad si nací",
    "edad nacido",
    "edad nacida",
    "edad de alguien nacido"
  ])

  table(:how_long, %{
    until: [
      "cuánto falta para",
      "cuánto tiempo falta para",
      "cuánto tiempo hasta",
      "cuánto tiempo queda para",
      "tiempo hasta",
      "tiempo que falta para"
    ],
    since: ["cuánto tiempo desde", "cuánto tiempo ha pasado desde", "qué edad", "tiempo desde"]
  })

  table(:appointments, ~w(cita salida llegada))

  table(:on_day, ["el", "del"])

  table(:range_openings, ["de", "desde"])

  table(:relative_months, %{
    before: %{
      "pasado" => :last,
      "pasada" => :last,
      "este" => :this,
      "esta" => :this,
      "próximo" => :next,
      "próxima" => :next
    },
    after: %{
      "pasado" => :last,
      "pasada" => :last,
      "próximo" => :next,
      "próxima" => :next,
      "que viene" => :next
    }
  })

  table(:more_deictics, %{
    :day_before_yesterday => ["antes de ayer", "anteayer", "antier"],
    :day_after_tomorrow => ["pasado mañana"],
    {:weekend, -1} => ["fin de semana pasado", "el fin de semana pasado"],
    {:weekend, 0} => ["este fin de semana", "el fin de semana", "fin de semana"],
    {:weekend, 1} => [
      "próximo fin de semana",
      "el próximo fin de semana",
      "fin de semana próximo",
      "fin de semana que viene"
    ],
    {:week, -2} => ["semana antepasada", "la semana antepasada"],
    {:week, -1} => ["semana pasada"],
    {:week, 1} => [
      "próxima semana",
      "semana próxima",
      "la semana próxima",
      "semana que viene",
      "la semana que viene"
    ],
    {:month, -2} => ["mes antepasado", "el mes antepasado"],
    {:month, -1} => ["mes pasado"],
    {:month, 1} => [
      "próximo mes",
      "mes próximo",
      "el mes próximo",
      "mes que viene",
      "el mes que viene"
    ],
    {:quarter, 1} => ["trimestre próximo", "trimestre que viene", "el trimestre que viene"],
    {:year, -2} => ["año antepasado", "el año antepasado"],
    {:year, -1} => ["año pasado"],
    {:year, 0} => ["este año"],
    {:year, 1} => [
      "próximo año",
      "año próximo",
      "el año próximo",
      "año que viene",
      "el año que viene"
    ]
  })

  table(:articles, ~w(un una))

  table(:halves, ~w(medio media))

  table(:parts, %{"y medio" => 0.5, "y media" => 0.5, "y cuarto" => 0.25})

  none(:number_compounds)
  table(:more_numbers, %{"uno" => 1, "veintiuno" => 21, "ciento" => 100})

  table(:alone, ~w(mil))

  table(:percents, ["por ciento", "por cien", "porcentaje"])

  table(:unit_words, %{
    "min." => "minute",
    "mbit" => "megabit",
    "cv" => "metric-horsepower",
    "caballos" => "metric-horsepower"
  })

  none(:kilos_of)

  none(:speeds)

  table(:never_zones, ~w(est sin))

  table(:weekends, ["fin de semana", "fines de semana"])

  table(:half_years, ~w(semestre))

  none(:before_year)

  table(:plural_units, ~w(días semanas meses años horas minutos segundos))

  table(:date_articles, ~w(el día))

  table(:rate_articles, ~w(el la))

  table(:at_rate, ["a", "@"])

  none(:wages)

  table(:rate_first, ["durante", "por"])

  table(:scales, %{
    10 => ~w(decena decenas),
    12 => ~w(docena docenas),
    20 => ~w(veintena),
    100 => ~w(centenar centenares),
    1_000 => ~w(mil),
    1_000_000 => ~w(millón millones),
    1_000_000_000_000 => ~w(billón billones)
  })

  table(:shares, %{
    2 => ~w(mitad mitades),
    3 => ~w(tercio tercios),
    4 => ~w(cuarto cuartos),
    5 => ~w(quinto quintos),
    6 => ~w(sexto sextos),
    7 => ~w(séptimo séptimos),
    8 => ~w(octavo octavos),
    9 => ~w(noveno novenos),
    10 => ~w(décimo décimos),
    100 => ~w(centésimo centésimos),
    1_000 => ~w(milésimo milésimos)
  })

  table(:counts, %{
    "dos" => 2,
    "tres" => 3,
    "cuatro" => 4,
    "cinco" => 5,
    "seis" => 6,
    "siete" => 7,
    "ocho" => 8,
    "nueve" => 9
  })

  table(:genitives, ~w(del))

  table(:never_units, ~w(luz mis))

  none(:unit_prepositions)

  none(:amounts)

  table(:until, ["a"])

  table(:calendar_openings, ["en el", "al", "según el", "a el"])

  table(:currency_nouns, %{
    USD: ["dólar", "dólares"],
    GBP: ["libra", "libras"],
    JPY: ["yen", "yenes"],
    INR: ["rupia", "rupias"],
    RUB: ["rublo", "rublos"],
    KRW: ["won", "wons"],
    ILS: ["séquel", "séqueles"],
    TRY: ["lira", "liras"],
    VND: ["dong", "dongs"],
    UAH: ["grivna", "grivnas"],
    NGN: ["naira", "nairas"],
    THB: ["bat", "bats"],
    CNY: ["yuan", "yuanes", "renminbi"],
    HUF: ["forinto", "forintos"],
    MYR: ["ringit", "ringits"],
    PLN: ["esloti", "eslotis"]
  })

  table(:shared_currency_nouns, %{
    CHF: ["franco", "francos"],
    MXN: ["peso", "pesos"],
    NOK: ["corona", "coronas"],
    KWD: ["dinar", "dinares"],
    AED: ["dírham", "dírhams", "dirham", "dirhams"],
    SAR: ["rial", "riales", "riyal", "riyales"],
    KES: ["chelín", "chelines"]
  })

  table(:money_forms, ~w(efectivo total monedas billetes cheques acciones propinas gastos))

  none(:ambiguous_currency_nouns)

  table(:usages, %{
    "moneda" => :currency,
    "altura" => :person_height,
    "peso" => :person,
    "líquido" => :fluid,
    "carretera" => :road,
    "terreno" => :land,
    "superficie" => :floor_space
  })

  # Reckon.Listed

  table(:listed_openings, ~w(el la cuál cuánto es calcular))

  table(:listed_numbers, ~w(todos los números enteros del de))

  table(:listed_products, "producto")

  # Reckon.RunningTotal

  table(
    :running_total_before,
    "de|del|de la|sobre|sobre el|sobre la|más|menos|por|dividir|repartir"
  )

  table(:running_total_following, "dividido|dividida|repartido|entre|más|menos|por|en|con")

  # Reckon.Sky.Beside

  table(:beside_articles, ~w(el la del))

  # Reckon.Sky.Phases

  table(:phases_names, %{
    new_moon: ["luna nueva"],
    first_quarter: ["cuarto creciente"],
    full_moon: ["luna llena"],
    last_quarter: ["cuarto menguante"],
    solstice: ["solsticio"],
    equinox: ["equinoccio"],
    winter_solstice: ["solsticio de invierno"],
    summer_solstice: ["solsticio de verano"],
    spring_equinox: ["equinoccio de primavera"],
    autumn_equinox: ["equinoccio de otoño"],
    waxing_crescent: ["luna creciente"],
    waxing_gibbous: ["luna gibosa creciente", "gibosa creciente"],
    waning_gibbous: ["luna gibosa menguante", "gibosa menguante"],
    waning_crescent: ["luna menguante"]
  })

  table(:phases_plurals, %{
    full_moon: ["lunas llenas"],
    new_moon: ["lunas nuevas"],
    solstice: ["solsticios"],
    equinox: ["equinoccios"]
  })

  # What says that one comes round.
  table(:phases_every, %{moon: "cada", sun: "cada"})

  table(:phases_last, ~w(última último anterior))

  table(
    :phases_around,
    ~w(próxima próximo siguiente primera primer la el cuándo cuando es fue en a de del después ?)
  )

  # `full moon after June 5`, and `last full moon before June 5`.
  table(:phases_from, ~w(después desde partir))
  table(:phases_before, ~w(antes))

  # Reckon.Sky.Side

  table(:side_sides, %{next: ~w(próximo próxima siguiente), last: ~w(último última anterior)})

  # Reckon.Sky.Span

  table(:span_words, %{open: ~w(de del desde entre), join: ~w(a al y hasta), close: []})

  table(:span_asked, ~w(tiempo el))

  # Reckon.Temporal.CalendarFact

  table(:calendar_fact_week, [
    {"número de semana del", ""},
    {"número de semana de", ""},
    {"número de la semana del", ""},
    {"qué semana es", ""},
    {"qué número de semana es", ""},
    {"en qué semana cae", ""},
    {"en qué semana está", ""}
  ])

  table(:calendar_fact_before_week, [{"número de", ""}, {"número de la", ""}])

  table(:calendar_fact_week_now, [
    "en qué semana estamos",
    "qué semana es",
    "qué número de semana es"
  ])

  table(:calendar_fact_day, [
    {"qué día del año es", ""},
    {"qué día del año fue", ""},
    {"número de día del", ""}
  ])

  table(:calendar_fact_day_now, [])

  table(:calendar_fact_leap, [
    {"es", "bisiesto"},
    {"es", "un año bisiesto"},
    {"es", "año bisiesto"},
    {"fue", "bisiesto"},
    {"fue", "un año bisiesto"},
    {"será", "bisiesto"},
    {"será", "un año bisiesto"},
    {"es bisiesto", ""}
  ])

  table(:calendar_fact_articles, ~w(el del))

  # Reckon.Temporal.ClockWords

  table(:clock_words_middles, [
    {~r/(?<![\p{L}\p{N}])(?<!\d\s)al? mediodía(?![\p{L}\p{N}-])/iu, "a las 12:00"},
    {~r/(?<![\p{L}\p{N}])(?<!\d\s)a (?:la )?medianoche(?![\p{L}\p{N}-])/iu, "a las 0:00"},
    {~r/(?<![\p{L}\p{N}])mediodía(?![\p{L}\p{N}-])/iu, "12:00"},
    {~r/(?<![\p{L}\p{N}])medianoche(?![\p{L}\p{N}-])/iu, "0:00"}
  ])

  table(
    :clock_words_parts_of_day,
    ~r/(?<![\p{L}\p{N}.,:])(?<hour>\d{1,2})(?::(?<minute>\d\d))?(?:\s*h(?:oras?)?)?\s+de la (?<part>mañana|madrugada|tarde|noche)(?!\p{L})/iu
  )

  table(
    :clock_words_near_parts,
    ~r/(?<!\p{L})(?:(?<tonight>esta noche)|(?<day>mañana|ayer|hoy) por la (?<part>mañana|tarde|noche)) a las? (?<hour>\d{1,2})(?::(?<minute>\d\d))?(?![\d:%\p{L}])/iu
  )

  table(:clock_words_near_days, {"hoy", " a las "})

  table(:clock_words_spoken, [
    {~r/(?<=\ba la )(?<hour>una)(?=\s*(?:$|[,;.!?)–-])| (?:hasta|en|hoy|mañana|cada|todos|los|con|para)(?!\p{L}))/iu,
     0},
    {~r/(?:(?<=a las )|(?<=a la )|(?<= y las )|(?<=^las ))(?<hour>\d{1,2})(?= en \p{Lu})/u, 0},
    {~r/(?<=\blas |\bla )(?<hour>\d{1,2}|\p{L}+) y media(?!\p{L})/iu, 30},
    {~r/(?<=\blas |\bla )(?<hour>\d{1,2}|\p{L}+) y cuarto(?!\p{L})/iu, 15},
    {~r/(?<=\blas |\bla )(?<hour>\d{1,2}|\p{L}+) menos cuarto(?!\p{L})/iu, -15},
    {~r/(?<=antes de las |después de las )(?<hour>\d{1,2})(?![\d:,.%\p{L}])(?! (?:y|menos|horas?|de la|\d)(?!\p{L}))/iu,
     0}
  ])

  none(:clock_words_beside_middles)

  table(:clock_words_minutes_past, [
    ~r/(?<=\blas |\bla )(?<hour>una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce) (?<count>\d\d|diez|quince|veinte|veinticinco|treinta|treinta y cinco|cuarenta|cuarenta y cinco|cincuenta|cincuenta y cinco)(?=\s*(?:$|[,;.!?)–-])| \p{L}{1,3}(?!\p{L}))/iu,
    ~r/(?<=\blas |\bla )(?<hour>\d{1,2}|\p{L}+) (?<way>y|menos) (?<count>\d{1,2}|cinco|diez|veinte|veinticinco)(?![\p{L}\p{N}:])(?! (?:minutos?|horas?|días?)(?!\p{L}))/iu
  ])

  # `a las veintiuna treinta`, `a las veintiuna y media`
  table(:clock_words_late_minutes, [
    ~r/(?<=\blas )(?!\d+ \d+ \p{L}{4})(?<hour>(?:1[3-9]|2[0-3])(?= \d\d)|trece|catorce|quince|dieci(?:s[eé]is|siete|ocho|nueve)|veinte|veinti(?:una|d[oó]s|tr[eé]s))(?: (?<way>y|menos))? (?:(?<half>media)|(?<quarter>cuarto)|(?<count>\d\d|cinco|diez|quince|veinte|veinticinco|treinta|treinta y cinco|cuarenta|cuarenta y cinco|cincuenta|cincuenta y cinco))(?![\p{L}\p{N}:])(?! (?:minutos?|horas?|días?|y)(?!\p{L}))/iu
  ])

  none(:clock_words_before_dash)
  none(:clock_words_before_count)
  none(:clock_words_before_tomorrow)

  # `a las 18` and `a las 18 cena`, and not `a las 18 personas`: no more than one of a
  # thing has an `s`. Only one hour has `a la`, and `2 elevado a
  # la 3` is a power. In `de las 9 a las 18` both are hours.
  table(
    :clock_words_bare_hours,
    ~r/(?:(?<=\b[Aa] las )|(?<=\b[Hh]asta las )|(?<=\b[Ss]on las )|(?<=\b[Ee]s la )(?=1(?!\d))|(?:(?<=\b[Dd]e las )|(?<=\b[Dd]esde las ))(?=\d{1,2}(?:\.\d\d)? (?:a|hasta) las \d)|(?<=\b[Aa] la )(?<!elevado a la )(?<!elevada a la )(?<!\d a la )(?=1(?!\d)))(?<hour>[01]?\d|2[0-4])(?:\.(?<minute>[0-5]\d))?(?![\d:%\/])(?![.,]\d)(?=\s*(?:$|[-–—,.;?!)+])| (?:a|al|en|el|la|de la|del|y|hasta|hoy|mañana|ayer|pasado|cada|todos|todas|los|para|por la|más|menos|excepto|salvo|lunes|martes|miércoles|jueves|viernes|sábado|domingo|\p{Lu}\p{L}+|(?!(?:mil|cien|por|entre|elevado|multiplicado|dividido|hora|minuto)(?!\p{L}))\p{Ll}{3,}(?<!s)|\d)(?!\p{L}))/u
  )

  table(:clock_words_mornings, ["mañana"])
  table(:clock_words_afternoons, ["tarde"])
  table(:clock_words_late, ["noche"])
  none(:clock_words_midday)
  table(:clock_words_at_night, ["noche"])

  # Reckon.Temporal.DayQuestion

  table(:day_question_questions, [
    "qué día es",
    "qué día será",
    "qué día fue",
    "qué día era",
    "qué fecha es",
    "qué fecha será",
    "qué fecha fue",
    "qué fecha era"
  ])

  table(:day_question_weekdays, [
    "qué día de la semana es",
    "qué día de la semana será",
    "qué día de la semana fue",
    "qué día de la semana era"
  ])

  # Reckon.Temporal.Holidays

  table(:holidays_everywhere, %{
    "New Year’s Day" => ["año nuevo"],
    "Epiphany" => ["día de reyes", "epifanía"],
    "Valentine’s Day" => ["san valentín", "día de san valentín"],
    "Ash Wednesday" => ["miércoles de ceniza"],
    "Good Friday" => ["viernes santo"],
    "Easter Sunday" => ["pascua", "domingo de pascua", "domingo de resurrección"],
    "Easter Monday" => ["lunes de pascua"],
    "Ascension Day" => ["día de la ascensión"],
    "Pentecost" => ["pentecostés"],
    "Whit Monday" => ["lunes de pentecostés"],
    "Halloween" => ["halloween"],
    "All Saints’ Day" => ["todos los santos", "día de todos los santos"],
    "Christmas Eve" => ["nochebuena"],
    "Christmas Day" => ["navidad", "día de navidad"],
    "New Year’s Eve" => ["nochevieja"]
  })

  table(:holidays_called, %{
    "día del trabajo" => "Labour Day",
    "día del padre" => "Saint Joseph",
    "inmaculada concepción" => "Immaculate Conception",
    "la inmaculada" => "Immaculate Conception"
  })

  # Reckon.Temporal.Recurrence.Counted

  table(:counted_after_day, ["de", "cada"])

  table(:counted_every, "cada")

  table(:counted_articles, ~w(un una 1))

  # Reckon.Temporal.Recurrence.CountedDay

  table(:counted_day_in_words, ~w(en dentro de))

  table(:counted_day_one, ~w(un una))

  # Reckon.Temporal.Recurrence.DayNumbers

  table(
    :day_numbers_follows,
    ~w(entre del de y o e a al hasta durante desde salvo excepto menos por ,)
  )

  # Reckon.Temporal.Recurrence.DayParts

  table(:day_parts_parts, [
    {:small_hours, :morning1, ~w(madrugada madrugadas)},
    {:morning, :morning2, ~w(mañana mañanas)},
    {:afternoon, :evening1, ~w(tarde tardes)},
    {:night, :night1, ~w(noche noches)}
  ])

  table(:day_parts_before, [~w(por la), ~w(en la), ~w(de la), ~w(de)])

  table(:day_parts_day, "día")

  table(:day_parts_every_before_article, ~w(todos todas))
  none(:day_parts_plural)

  none(:day_parts_every)
  none(:day_parts_day_and_part)

  # Reckon.Temporal.Recurrence.Distance

  table(:days_away_contracted, %{"del" => "el"})
  table(:distance_one, ~w(un una))

  # Reckon.Temporal.Recurrence.Habits

  table(:habits_every, "cada")

  table(:habits_day_before_number, {"día", ["el", "cada"]})
  table(:habits_on_day, "el")

  table(:habits_adjectives, %{
    "diario" => {1, "day"},
    "diaria" => {1, "day"},
    "semanal" => {1, "week"},
    "quincenal" => {2, "week"},
    "mensual" => {1, "month"},
    "trimestral" => {3, "month"},
    "anual" => {1, "year"}
  })

  table(:habits_closed, ["cerrado", "cerrada", "abierto", "abierta", "trabajo"])
  table(:negated_before, ["no", "nunca", "jamás"])
  none(:negated_after)

  table(:habits_adverbs, %{
    "diariamente" => {1, "day"},
    "semanalmente" => {1, "week"},
    "quincenalmente" => {2, "week"},
    "mensualmente" => {1, "month"},
    "trimestralmente" => {3, "month"},
    "anualmente" => {1, "year"}
  })

  table(:habits_counted_workdays, [["los", "días", "laborables"]])
  table(:habits_workdays, [["entre", "semana"], ["los", "días", "laborables"]])

  table(:habits_days, ~w(día))
  table(:habits_every_workday, ["día", "laborable"])

  table(:habits_opening, ["los"])

  table(:habits_coming, ["próximos", "siguientes"])

  table(:habits_over, ["últimos", "pasados"])

  table(:habits_times, "veces")

  table(:habits_invariable, ~r/es$/u)
  table(:habits_plural, ~r/(?<=o)s$/u)

  table(:habits_weekends, ["fines de semana"])

  table(:habits_weekend_days, ["sábado", "y", "domingo"])

  # Words that together are every day.
  table(:habits_daily, %{said: ["a", "diario"], every: "cada", day: "día"})

  # Reckon.Temporal.Recurrence.Hourly

  table(:hourly_in_a_word, %{})

  # Reckon.Temporal.Recurrence.Lasting

  table(:lasting_ahead, [~w(durante los próximos), ~w(durante las próximas), ~w(durante), ~w(por)])

  table(:lasting_behind, [])

  table(:lasting_one, ~w(un una))

  table(:lasting_times, ~w(vez veces x))

  none(:lasting_in_a_word)
  none(:lasting_times_ending)

  # Reckon.Temporal.Recurrence.PeriodEnds

  none(:positions_in_month)
  table(:period_ends_first_and_last, %{1 => "primer", -1 => "último"})

  table(:period_ends_day, "día")

  table(:period_ends_edges, %{
    "inicio" => 1,
    "comienzo" => 1,
    "principio" => 1,
    "fin" => -1,
    "final" => -1,
    "fines" => -1,
    "finales" => -1
  })

  table(:period_ends_stretches, ~w(principios comienzos mediados))

  none(:placed_in_period_opens)
  table(:period_ends_contracted, ~w(del))
  table(:period_ends_of, "de")

  table(:period_ends_bridges, ~w(de))

  table(:period_ends_weekend_days, ["sábado", "y", "domingo"])
  none(:period_ends_one_word)

  # Reckon.Temporal.Recurrence.YearDays

  table(:year_days_until, "hasta")
  none(:year_days_until_a_year)

  # Reckon.Temporal.Remaining

  table(:remaining_left, ~w(quedan faltan restan restantes que queda))

  table(:remaining_around, ~w(hay en de del el la le al))

  # Reckon.Temporal.Scanner

  none(:scanner_is)

  # Reckon.Temporal.TimeRange

  table(:time_range_day_article, ~r/(?<!\p{L})(?:el|al|del|día)\s+$/iu)

  # Reckon.Temporal.Within

  table(:within_around, ~w(hay en de del tiene el la))

  table(:within_number_of, [~w(número de), ~w(numero de), ~w(el número de)])

  table(:within_between, ["entre"])

  # Reckon.Temporal.ZoneQuestion

  table(:zone_question_differences, [
    "diferencia horaria entre",
    "diferencia de horario entre",
    "diferencia de hora entre",
    "diferencia de horas entre",
    "diferencia entre",
    "horas entre"
  ])

  table(:zone_question_questions, ["qué hora", "que hora"])

  table(
    :zone_question_around,
    ~w(qué que hora es son la las en a cuando si , entonces será serán)
  )

  # Reckon.Tokenizer.AroundAmounts

  table(:around_amounts_between, [
    {["para"], :divide, :number, ["personas por persona", "personas por cabeza"]},
    {["con", "con un", "con una", ""], :minus, :percentage,
     ["de descuento", "de rebaja", "de reducción", "menos"]},
    {["con", "con un", "con una", "y", "más un", "más una", ""], :plus, :percentage,
     ["de propina", "de recargo", "de aumento", "más"]},
    {[
       "aumentado un",
       "aumentado en un",
       "aumentados un",
       "incrementado un",
       "incrementado en un"
     ], :plus, :percentage, []},
    {[
       "reducido un",
       "reducido en un",
       "reducidos un",
       "rebajado un",
       "rebajados un",
       "disminuido un"
     ], :minus, :percentage, []},
    {["por persona para", "cada uno para", "cada una para", "por cabeza para"], :times, :number,
     []}
  ])

  table(:around_amounts_shared, [
    "repartido entre",
    "repartidos entre",
    "repartidas entre",
    "compartido entre",
    "compartidos entre",
    "divididos entre",
    "divididos en",
    "dividido en",
    "dividida en",
    "divididas en",
    "repartido en",
    "repartidos en",
    "repartidas en"
  ])

  table(:around_amounts_before, %{"mitad de precio" => {1, 2}, "a mitad de precio" => {1, 2}})

  table(:around_amounts_after_amount, %{
    "a mitad de precio" => {1, 2},
    "mitad de precio" => {1, 2},
    "por la mitad" => {1, 2},
    "duplicado" => {2, 1},
    "duplicados" => {2, 1},
    "doblado" => {2, 1},
    "doblados" => {2, 1},
    "triplicado" => {3, 1},
    "triplicados" => {3, 1},
    "cuadruplicado" => {4, 1},
    "cuadruplicados" => {4, 1},
    "a la mitad" => {1, 2}
  })

  table(:around_amounts_portions, ~w(
      propina comisión impuesto tasa intereses interés anticipo descuento rebaja reducción
      recargo
    ))

  table(:around_amounts_unclear, ["ahorra"])
  none(:around_amounts_each_for)

  # Reckon.Tokenizer.BareDays

  table(:bare_days_articles, %{after: ~w(el al del día), opens: [], leads: []})

  none(:bare_days_sides)

  table(:bare_days_joins, ~w(al y))

  table(:bare_days_hours, ~w(a al de del desde entre hasta las la el))

  table(:bare_days_asked, ["un"])

  table(:bare_days_workdays, ~w(laborable hábil))

  # Reckon.Tokenizer.BesideDays

  table(:beside_days_beside, %{
    "víspera del" => {1, :before},
    "víspera de" => {1, :before},
    "día siguiente al" => {1, :after},
    "día siguiente a" => {1, :after},
    "día siguiente del" => {1, :after},
    "día anterior al" => {1, :before},
    "día anterior a" => {1, :before}
  })

  table(:beside_days_sides, %{before: ["antes", "de"], after: ["después", "de"]})

  table(:beside_days_counted_from, [
    "a partir de",
    "a partir del",
    "desde el",
    "desde",
    "a contar desde el"
  ])

  table(:beside_days_articles, "el")

  # Reckon.Tokenizer.Bookings

  table(:bookings_for, "para")

  table(:bookings_on, ["el"])

  # Reckon.Tokenizer.DayRanges

  none(:day_ranges_month_first)

  none(:day_ranges_between_month_first)

  table(:day_ranges_month_last, [
    ~r/(?<![\p{L}\p{N}.,:\/-])(?<first>\d{1,2})(?: ?[-–—] ?| (?:al|hasta el|a) )(?<last>\d{1,2}) de (?<month>\p{L}{3,10})(?!\p{L})/iu,
    ~r/(?<![\p{L}\p{N}])entre el (?<first>\d{1,2}) y (?:el )?(?<last>\d{1,2}) de (?<month>\p{L}{3,10})(?!\p{L})/iu
  ])

  table(:decade_years, ~w(años))
  none(:decade_ending)

  # The words between a decade and its year, `la década de los 1990`.
  table(:decade_links, ~w(de los))

  table(:day_ranges_to, " al ")

  # What stands between a day and its month.
  table(:day_ranges_written, " de ")
  none(:day_ranges_ending)

  # Reckon.Tokenizer.EverydayUnits

  table(:every_other, %{ones: ["un", "una", "1"], out_of: ["de", "cada"], every: "cada"})
  table(:everyday_units_for, ~w(durante por para))

  table(:everyday_units_asking, [["son", "cuántas"], ["son", "cuántos"], ["=", "?"]])

  table(:everyday_units_unknown, [])
  none(:everyday_units_metric)
  none(:everyday_units_stones)
  none(:everyday_units_at_speed)

  # Reckon.Tokenizer.WeekHours

  none(:week_hours_of)

  table(:week_hours, %{
    days:
      ~r/(?<![\p{L}\p{N}])(?:todos los días |cada día |cada )?(?:de |del )?(\p{L}+)\.?(?: ?[-–—] ?| a | al )(\p{L}+)\.?(?!\p{L})/iu,
    hours:
      ~r/^,? (?:de |desde |entre |a |antes del? |después del? )(?:las? )?\d|^,? \d{1,2}(?::\d\d| ?h(?!\p{L})| ?(?:[-–—]|a) ?\d)/iu,
    # `Tuesday and Thursday 6-7pm`
    list:
      ~r/(?<![\p{L}\p{N}\-–])(?:el )?(?:lun(?:es)?|mar(?:tes)?|mi[eé](?:rcoles)?|jue(?:ves)?|vie(?:rnes)?|s[aá]b(?:ado)?|dom(?:ingo)?)\.?(?:(?:, ?(?:el )?| y (?:el )?| ?& ?|\/)(?:lun(?:es)?|mar(?:tes)?|mi[eé](?:rcoles)?|jue(?:ves)?|vie(?:rnes)?|s[aá]b(?:ado)?|dom(?:ingo)?)(?!\p{L})\.?)+(?=,? (?:(?:de )?\d{1,2}:\d\d(?: ?[-–—] ?| a )\d{1,2}:\d\d|(?:de |desde )?\d{1,2}(?: ?[-–—] ?| a | hasta )\d{1,2}(?=\s*(?:$|[.,;!?]))|(?:de|desde) las? \d{1,2}(?::\d\d)? (?:a|hasta) las? \d|entre las? \d{1,2}(?::\d\d)? y las? \d))/iu,
    name: ~r/\p{L}+/u,
    also: " y ",
    names: ~w(lunes martes miércoles jueves viernes sábado domingo),
    every: "cada ",
    to: " a ",
    until: " a "
  })

  # Reckon.Tokenizer.LeadingWords

  none(:genitive_periods)

  table(:leading_subjects, ~w(reunión cita tienda))

  # Reckon.Tokenizer.ShortNames

  table(:short_names, [
    # `between nine & half past five`
    {~r/(?<!\p{L})entre [\p{L}\d:]+(?: [\p{L}\d:]+){0,3} \K&(?= )/iu, %{"&" => "y"}},
    # `mar 16:30`, which is no March
    {~r/(?<![\p{L}\d])(?<!\d )mar(?= \d{1,2}:\d\d(?!\d))/iu, %{"mar" => "martes"}},
    # A day at the end, after its hour: `16:30 mar`
    {~r/\d:\d\d \K(?:lun|mar|mié|mie|jue|vie|sáb|sab|dom)(?=\s*(?:$|[,;!?]))/iu,
     %{
       "lun" => "lunes",
       "mar" => "martes",
       "mié" => "miércoles",
       "mie" => "miércoles",
       "jue" => "jueves",
       "vie" => "viernes",
       "sáb" => "sábado",
       "sab" => "sábado",
       "dom" => "domingo"
     }},
    # `cada lun`
    {~r/(?<![\p{L}\p{N}\-–])(?:lun|mi[eé]|jue|vie|s[aá]b|dom)(?:\.|(?!\p{L}))/iu,
     %{
       "lun" => "lunes",
       "mar" => "martes",
       "mié" => "miércoles",
       "mie" => "miércoles",
       "jue" => "jueves",
       "vie" => "viernes",
       "sáb" => "sábado",
       "sab" => "sábado",
       "dom" => "domingo"
     }},
    # The Tuesday of `mar y jue`, which is no March.
    {~r/(?<![\p{L}\p{N}\-–])mar(?= s[ií] y otro| por medio)|(?<![\p{L}\p{N}\-–])mar(?=(?:, ?| y | ?& ?|\/)(?:lun|mar|mi[eé]|jue|vie|s[aá]b|dom)(?!\p{L}))|(?<=\b(?:lun|mar|mi[eé]|jue|vie|s[aá]b|dom) y |\b(?:lun|mar|mi[eé]|jue|vie|s[aá]b|dom), |\b(?:lun|mar|mi[eé]|jue|vie|s[aá]b|dom),|\b(?:lun|mar|mi[eé]|jue|vie|s[aá]b|dom)\/)mar(?!\p{L})/iu,
     %{
       "lun" => "lunes",
       "mar" => "martes",
       "mié" => "miércoles",
       "mie" => "miércoles",
       "jue" => "jueves",
       "vie" => "viernes",
       "sáb" => "sábado",
       "sab" => "sábado",
       "dom" => "domingo"
     }},
    # `5 jun`
    {~r/(?<![\p{L}\p{N}\-–])(?:ene|feb|abr|jun|jul|ago|sept?|oct|nov|dic)(?:\.|(?!\p{L}))/iu,
     %{
       "ene" => "enero",
       "feb" => "febrero",
       "abr" => "abril",
       "jun" => "junio",
       "jul" => "julio",
       "ago" => "agosto",
       "sep" => "septiembre",
       "sept" => "septiembre",
       "oct" => "octubre",
       "nov" => "noviembre",
       "dic" => "diciembre"
     }}
  ])

  # Reckon.Tokenizer.Rephrased

  table(:rephrased, [
    # `cada lunes de las 9:30 al mediodía`
    {~r/(?:\d:\d\d|(?:y|menos) (?:media|cuarto|cinco|diez|veinte|veinticinco)) \Kal(?= (?:mediodía|amanecer|anochecer)(?!\p{L}))/iu,
     "a"},
    # `del un al tres de julio`
    {~r/(?<!\p{L})(?:del|el) \Kun(?= al (?:\d{1,2}|\p{L}+) de (?:enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|octubre|noviembre|diciembre)(?!\p{L}))/iu,
     "1"},
    # `hasta el un de marzo`
    {~r/(?<!\p{L})(?:el|al|del) \Kun(?= de (?:enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|octubre|noviembre|diciembre)(?!\p{L}))/iu,
     "1"},
    # `a entregar en 5 días`
    {~r/(?<!\p{L})(?:a|por) (?:entregar|pagar|terminar|acabar|hacer) (?=(?:en|dentro de) (?:\d+|\p{L}+) (?:minuto|hora|día|semana|mes|año))/iu,
     ""},
    # `hace 3 semanas el viernes`
    {~r/(?<!\p{L})hace (\d+|una|dos|tres|cuatro) (semanas?),? el (lunes|martes|miércoles|jueves|viernes|sábado|domingo)(?!\p{L})/iu,
     "\\1 \\2 antes del \\3"},
    # `5 & 6 de junio`
    {~r/(?<![\d.,])\d{1,2}\K ?& ?(?=\d{1,2} de \p{L})/iu, " y "},
    # `viernes hace 3 semanas`
    {~r/(?<!\p{L})(lunes|martes|miércoles|jueves|viernes|sábado|domingo),? hace (\d+|una|dos|tres|cuatro) (semanas?)(?!\p{L})/iu,
     "\\2 \\3 antes del \\1"},
    # `weekend 9-17`
    {~r/^\s*(?:(?!(?:este|el|próximo|último|pasado|cada|un|los|todos)(?!\p{L}))\p{L}+ )?\K(?:(?:fin de semana|fines de semana))(?= (?:de )?\d{1,2}(?::\d\d|h|h\d\d)?(?: ?[-–—] ?| (?:a) )\d)/iu,
     "cada fin de semana"},
    {~r/^\s*(?:(?!(?:este|el|próximo|último|pasado|cada|un|los|todos)(?!\p{L}))\p{L}+ )?\K(?:(?:días )?laborables)(?= (?:de )?\d{1,2}(?::\d\d|h|h\d\d)?(?: ?[-–—] ?| (?:a) )\d)/iu,
     "cada día laborable"},
    # `a las 11 todas las noches`
    {~r/^\s*(a las? \d{1,2}(?::\d\d)?) ((?:todas las|cada) (?:noche|tarde|mañana)s?)(?!\p{L})/iu,
     "\\2 \\1"},
    # `cada dos horas de 8 a 18`
    {~r/(?<!\p{L})cada (?:\d+ |\p{L}+ )?(?:horas?|minutos?) \K(?:de |desde )(\d{1,2}) (?:a|hasta) (\d{1,2})(?=\s*(?:$|[,;!?]))/iu,
     "de \\1:00 a \\2:00"},
    # `8 vasos al día`
    {~r/^\s*\d{1,4} \p{L}+ \Kal día(?=\s*[.!]?\s*$)/iu, "por día"},
    # `basura todos los mar`
    {~r/(?<!\p{L})(?:todos los|cada) \Kmar(?=\s*(?:$|[,;.!?]))/iu, "martes"},
    # `lunch 12-1`, which is no difference
    {~r/^\s*(?:cena|comida|almuerzo|desayuno|fiesta|reunión|cita|clase|turno) (?:de )?((?:[01]?\d|2[0-4]))(?: ?[-–—] ?| a )((?:[01]?\d|2[0-4]))(?=\s*(?:$|[;!?]|[,.](?!\d))| (?:con|en|y) )/iu,
     "de \\1:00 a \\+2:00"},
    # `2 pills twice a day` is four of them.
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!y |e )[\p{L}€$£]+){0,2} \S+ ve(?:z|ces) \K(?:al día|diarias)(?!\p{L})/iu,
     "por día"},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!y |e )[\p{L}€$£]+){0,2} \S+ ve(?:z|ces) \K(?:a la semana|semanales)(?!\p{L})/iu,
     "por semana"},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!y |e )[\p{L}€$£]+){0,2} \S+ ve(?:z|ces) \K(?:al mes|mensuales)(?!\p{L})/iu,
     "por mes"},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!y |e )[\p{L}€$£]+){0,2} \S+ ve(?:z|ces) \K(?:al año)(?!\p{L})/iu,
     "por año"},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!y |e )[\p{L}€$£]+){0,2}\K (\d{1,2}|dos|tres|cuatro|cinco|seis|una) ve(?:z|ces) (?=(?:(?:al|por|a la) (?:día|semana|mes|año)|diarias|semanales|mensuales)(?!\p{L}))/iu,
     " * \\1 "},
    # `ocho esta noche` and `cena 8 y media mañana`
    {~r/^\s*(?:(?:cena|comida|almuerzo|desayuno|fiesta|reunión) )?\K(?:las )?(?=(?:\d{1,2}|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce)(?: (?:y|menos) (?:media|cuarto))? esta (?:mañana|tarde|noche)(?!\p{L}))/iu,
     "a las "},
    {~r/^\s*(?:(?:cena|comida|almuerzo|desayuno|fiesta|reunión) )?\K(?:las )?(?=(?:\d{1,2}|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce) (?:y|menos) (?:media|cuarto) (?:mañana|hoy|(?:el )?(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo))(?!\p{L}))/iu,
     "a las "},
    # `viernes alternos`
    {~r/(?<!\p{L})(lunes|martes|miércoles|jueves|viernes|sábados|domingos) alternos(?!\p{L})/iu,
     "cada dos \\1"},
    # `las nueve y cuarto mañana`, which is no `de la mañana`
    {~r/^\s*\Klas (?=\p{L}+(?: (?:y|menos) \p{L}+)? mañana(?!\p{L}))/iu, "a las "},
    # `300 rpm` and `24 fps`
    {~r/(?<=\d) ?(?:bpm|rpm)(?![\p{L}\d])/iu, "/min"},
    {~r/(?<=\d) ?fps(?![\p{L}\d])/iu, "/s"},
    # `el 5 y 10 a las 9`
    {~r/(?<!\p{L})el \d{1,2} y \K(?=\d{1,2} a las? \d)/iu, "el "},
    # `sábados 9–12`
    {~r/(?<!\p{L})(?:lunes|martes|miércoles|jueves|viernes|sábados|domingos),? \d{1,2}\K ?[–—] ?(?=\d{1,2}(?:$|[ ,.](?!\d)))/iu,
     "-"},
    # `samedi 9h–12h` and `samedi 9h - 12h`
    {~r/(?<!\p{L})(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo|(?:lun|mar|mié|jue|vie|sáb|dom)\.?)s?,? \d{1,2} ?h(?:[0-5]\d)?\K ?[-–—] ?(?=\d{1,2} ?h(?!\p{L}))/iu,
     " a "},
    # `mesa para 2 el viernes`
    {~r/^\s*(?:\p{L}+ )?(?:cena|comida|almuerzo|desayuno|fiesta|mesa|reserva|habitación)\K (?:para|de) (?:\d{1,2}|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|veinte)(?=,? (?:el|a(?! (?:\d{1,2}(?!\d)|(?:una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|trece|catorce|quince|dieci\p{L}+|veint\p{L}+)(?!\p{L})))|este|esta|hoy|mañana|pasado mañana)(?!\p{L}))/iu,
     ""},
    # `entre 9 y 17 h`
    {~r/(?<!\p{L})entre (\d{1,2}) y (?=\d{1,2} ?(?:h|horas)(?!\p{L}))/iu, "de \\1h a "},
    # `coste anual de 9,99 €/mes`
    {~r/^\s*(?:\p{L}+ ){0,2}(?:anual(?:es)?) [^\d\n]*\d[\d.,]*\s*(?:euros?|dólares|€|[$]|£|[A-Z]{3})?\s*(?:[\/]|al |por |a la )(?:mes|semana|día|trimestre)\K\s*$/iu,
     " al año"},
    {~r/^\s*(?:\p{L}+ ){0,2}(?:mensual(?:es)?) [^\d\n]*\d[\d.,]*\s*(?:euros?|dólares|€|[$]|£|[A-Z]{3})?\s*(?:[\/]|al |por |a la )(?:año|semana|día|trimestre)\K\s*$/iu,
     " al mes"},
    {~r/^\s*(?:\p{L}+ ){0,2}(?:semanal(?:es)?) [^\d\n]*\d[\d.,]*\s*(?:euros?|dólares|€|[$]|£|[A-Z]{3})?\s*(?:[\/]|al |por |a la )(?:año|mes|día|trimestre)\K\s*$/iu,
     " a la semana"},
    # `Monday/Wednesday`, with the names in full by now.
    {~r/(?<=lunes|martes|miércoles|jueves|viernes|sábado|domingo)\/(?=(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo)(?!\p{L}))/iu,
     ", "},
    # `uno de junio` is the first of June.
    {~r/(?<!\p{L})uno(?= de (?:enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|setiembre|octubre|noviembre|diciembre)(?!\p{L}))/iu,
     "1"},
    # `nueve y media de la noche` is an hour without its article.
    {~r/(?<![\p{L}\d:.,])(?<!\blas |\bla )(?=(?:una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|\d{1,2}) (?:y|menos) (?:media|cuarto) de la (?:mañana|tarde|noche|madrugada)(?!\p{L}))/iu,
     "a las "},
    # The hour of `every Monday at nine 3 times`, apart from what ends the repeat.
    {~r/(?<!\p{L})(?:a las?|y las?|antes de las?|después de las?) (?:una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|trece|catorce|quince|dieciséis|diecisiete|dieciocho|diecinueve|veinte|veintiuna|veintidós|veintitrés|veinticinco|treinta|cuarenta|cincuenta|y(?= cinco))(?: (?:una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|trece|catorce|quince|dieciséis|diecisiete|dieciocho|diecinueve|veinte|veintiuna|veintidós|veintitrés|veinticinco|treinta|cuarenta|cincuenta|y(?= cinco)))*(?<! )\K (?=(?:\d{1,3} (?:veces|vez|x)|excepto|salvo|menos en|desde|del?|hasta|durante|en|a partir|por \d)(?!\p{L}))/iu,
     ", "},
    # `a partir del 5 de junio`, whose `a` would be one of two times.
    {~r/(?<!\p{L})a partir del (?=\d{1,2} de \p{L})/iu, "desde "},
    # `a última hora de la tarde` is a part of the afternoon.
    {~r/(?<!\p{L})a (?:primera|última)s? horas? de (?=la (?:mañana|tarde|noche)(?!\p{L}))/iu,
     "por "},
    {~r/(?<!\p{L})a primera hora(?! de(?!\p{L}))(?!\p{L})/iu, "por la mañana"},
    {~r/(?<!\p{L})a última hora(?! de(?!\p{L}))(?!\p{L})/iu, "por la tarde"},
    # `todos los últimos viernes` is every last one.
    {~r/(?<!\p{L})todos los últimos (?=(?:lunes|martes|miércoles|jueves|viernes|sábados|domingos)(?!\p{L}))/iu,
     "cada último "},
    # `6:30 entre semana` is of every working day.
    {~r/(?:a las? )?(?<![\p{L}\p{N}])(\d{1,2}:\d\d) entre semana(?=\s*$|,| (?:hasta|a partir|desde|excepto|salvo|durante|\d+ veces|en \p{L}))/iu,
     "entre semana a las \\1"},
    {~r/(?<!\p{L})(?:mediodía|mediodia) solar(?!\p{L})/iu, "culminación del sol"},
    # `el 15 del mes` is that day of it.
    {~r/^\s*el \d{1,2}\K(?= del mes(?!\p{L}))/iu, "º día"},
    {~r/¿/u, ""},
    # So much for each day, week, month or year, said with one word.
    {~r/(?:€|euros?|\$) \Kdiarios(?!\p{L})/iu, "por día"},
    {~r/(?:€|euros?|\$) \Ksemanales(?!\p{L})/iu, "por semana"},
    {~r/(?:€|euros?|\$) \Kmensuales(?!\p{L})/iu, "por mes"},
    {~r/(?:€|euros?|\$) \Kanuales(?!\p{L})/iu, "por año"},
    # `a las 9 mañana` is tomorrow, and `a las 9 de la mañana` is a morning.
    {~r/(?<![\p{L}\d])(?<!\d )(?<!\ba )(?<!hasta )(?<!\by )(?:a )?(las? \d{1,2}(?:[:.]\d\d)?) mañana(?!\p{L}| por)/iu,
     "mañana a \\1"},
    {~r/(?<![\p{L}\d:.,])(?<!\d )(?<!las )(?<!la )(\d{1,2}:[0-5]\d) mañana(?!\p{L}| por)/iu,
     "mañana a las \\1"},
    {~r/(?:\d|\dh|\d h|horas|la mañana|la tarde|la noche)\K en punto(?!\p{L})/iu, ""},
    # `a las 9 hora de Tokio` and `a las 9 de Tokio` are there.
    {~r/(?:(?<!\p{L})a las? \d{1,2}|(?<!\d)\d{1,2}:\d\d)\K(?: hora)? de(?= (?!Enero|Febrero|Marzo|Abril|Mayo|Junio|Julio|Agosto|Septiembre|Octubre|Noviembre|Diciembre|Lunes|Martes|Mi[eé]rcoles|Jueves|Viernes|S[aá]bado|Domingo|Año|Navidad|Nochebuena|Nochevieja|Pascua|Pentecostés|Epifanía|Reyes|San Valentín|Halloween|Todos)\p{Lu})/u,
     " en"},
    {~r/(?<!\p{L})a las? \d{1,2}(?::\d\d)? \Kpor(?= la (?:mañana|tarde|noche)(?!\p{L}))/iu, "de"},
    {~r/(?<!\p{L})(?:antes de|después de|hasta) las? \d{1,2}\K ?h(?:oras)?(?=\s*(?:$|[,.;?!)+-])| (?:a|al|en|el|del|y|hoy|mañana|ayer|todos|los)(?!\p{L}))/iu,
     ":00"},
    {~r/(?<!\p{L})(?:antes de|después de) las? (?:1[3-9]|2[0-4])\K(?=\s*(?:$|[,.;?!)+-])| (?:al|en|el|del|y|hoy|mañana|ayer|todos|los)(?!\p{L}))/iu,
     ":00"},
    {~r/(?<!\p{L})entre las? \d{1,2}\K(?= y las? \d{1,2}(?![\d.,]| (?!menos)\p{L}*s(?!\p{L})))/iu,
     ":00"},
    {~r/(?<!\p{L})entre las? \d{1,2}(?::\d\d)? y las? \d{1,2}\K(?![\d:.,]| y | menos | \p{L}*s(?!\p{L}))/iu,
     ":00"},
    {~r/(?<!\p{L})entre las? \d{1,2} (?:y|menos) (?:media|cuarto|\d{1,2}|diez|veinte|cinco|veinticinco) y las? \d{1,2}\K(?![\d:.,]| y | menos | \p{L}*s(?!\p{L}))/iu,
     ":00"},
    # `a las 9 de Navidad`
    {~r/(?<!\p{L})a las? \d{1,2}\K(?= de (?:Año Nuevo|Navidad|Nochebuena|Nochevieja|Pascua|Pentecostés|Epifanía|Halloween)(?!\p{L}))/iu,
     ":00"},
    # An hour alone, or with a place after it.
    {~r/^\s*\Klas (\d{1,2})(?=\s*$| en \p{Lu})/u, "\\1:00"},
    # `los lunes a las 9` is of every week, and `un lunes sí y otro no` of every other.
    {~r/^\s*\Klos(?= (?:lunes|martes|mi[eé]rcoles|jueves|viernes|s[aá]bados|domingos)(?!\p{L}))/iu,
     "todos los"},
    # `a las 9 los lunes`
    {~r/^\s*a las? \d{1,2}(?::\d\d)? \Klos(?= (?:lunes|martes|mi[eé]rcoles|jueves|viernes|s[aá]bados|domingos)(?!\p{L}))/iu,
     "todos los"},
    # `gimnasio los lunes a las 9`
    {~r/^\s*(?!(?:todos|cada|entre|de|desde|hasta|para|antes|después|excepto|salvo|menos|sin|los|días?|cu[aá]ntos)(?!\p{L}))\p{L}{3,} \Klos(?= (?:lunes|martes|mi[eé]rcoles|jueves|viernes|s[aá]bados|domingos)(?!\p{L}))/iu,
     "todos los"},
    {~r/(?<!\p{L})un (\p{L}+) sí y otro no(?!\p{L})/iu, "cada 2 \\1"},
    {~r/(?<!\p{L})(primer|segund)a mitad(?= (?:del año |del? )?\d{4}(?!\d))/iu, "\\1o semestre"},
    {~r/^\s*\K(?:¿?qué hora es)(?: ahora)?(?=\s*\??\s*$)/iu, "ahora"}
  ])

  # Reckon.Tokenizer.HourOrNow

  none(:hour_or_now)

  # Reckon.Tokenizer.Factorials

  table(:factorials_names, "factorial")

  # Reckon.Tokenizer.FromDay

  none(:from_day_in)
  none(:from_day_in_year)
  table(:from_day_from_now, [["a", "partir", "de"], ["desde"]])
  none(:from_day_openings)
  none(:from_day_week_further)
  none(:from_day_week_prefixes)
  none(:from_day_next_to_last)
  none(:from_day_weeks_in)

  # The articles of a day that a length follows.
  table(:from_day_articles, ~w(el El))

  # The first of two words between a day and a length, `el viernes dentro de 2 semanas`.
  table(:from_day_inside, ~w(dentro))
  none(:from_day_ago)
  none(:from_day_weeks)

  # Reckon.Tokenizer.HalvedMonths

  table(:halved_months_parts, ~w(mitad tercio quincena))

  table(:halved_months_positions, ~w(primera primer segunda segundo última último))

  # Reckon.Tokenizer.HolidayNames

  table(:holiday_names_in_year, ["en", "de"])

  table(
    :holiday_names_follows,
    ~w(o pasado pasada próximo próxima este esta es en de del y a las cae fue que durante cada todos un hasta
        por entre desde al menos más)
  )

  # Reckon.Tokenizer.Moments

  table(:moments_at, ~w(a al))

  table(:moments_hour_articles, ~w(las la))

  # The words around an hour that is a bare number, `las 9 del lunes`.
  table(:moments_hour_of_day, {"las", "del"})

  table(:moments_on, ~w(de del el))

  # The articles of noon and midnight: the one that says nothing, and the one that is
  # `at` with an article.
  table(:moments_middle_articles, %{silent: "el", at: "al", written: "a"})
  none(:moments_tomorrow)

  # Reckon.Tokenizer.MoneyPeriods

  table(:money_periods_each, [["al"], ["a", "la"]])

  table(:money_periods_times, ~w(vez veces))

  table(:money_periods_articles, ~w(un una))

  # Reckon.Tokenizer.MonthDaySpans

  table(
    :month_day_spans_spans,
    ~r/(?<!\p{L})(?:cada mes|todos los meses)(?<span> del? (?<first>\d{1,2}) al? (?<last>\d{1,2}))(?!\d)/iu
  )

  # Reckon.Tokenizer.OperatorWords

  table(:operator_words_signs, ["negativo"])

  table(:operator_words_articles, ~w(un una el la los las unos unas))

  # Reckon.Tokenizer.OutOf

  table(:out_of_words, [["de"]])
  none(:out_of_by)

  # Reckon.Tokenizer.PartsOfDay

  table(:parts_of_day_named, %{"anoche" => {-1, :night}})

  table(:parts_of_day_this, ~w(esta))

  table(:parts_of_day_last_night, [~w(la noche pasada)])

  table(:parts_of_day_of, ~w(del de))

  table(:parts_of_day_articles, ~w(el))

  table(:parts_of_day_beside, [
    {~w(después de), :after},
    {~w(después del), :after},
    {~w(antes de), :before},
    {~w(antes del), :before}
  ])

  # Reckon.Tokenizer.PerThing

  table(:per_thing_joining, ~w(para por x × * ·))

  # Reckon.Tokenizer.PeriodEdges

  table(:period_edges_edges, %{
    "inicio" => 1,
    "comienzo" => 1,
    "principio" => 1,
    "fin" => -1,
    "final" => -1
  })

  table(:period_edges_stretches, %{
    "principios" => :early,
    "comienzos" => :early,
    "inicios" => :early,
    "mediados" => :middle,
    "finales" => :late,
    "fines" => :late
  })

  none(:period_edges_one_word)

  table(:period_edges_after_words, "después")
  none(:period_edges_after_unit)

  # Reckon.Tokenizer.PeriodParts

  table(:period_parts_bridges, ~w(de del el la en))

  table(:period_parts_quarters, ["Q", "T"])
  none(:period_parts_week_of_month)
  none(:period_parts_calendar_weeks)

  # Reckon.Tokenizer.Places

  table(:places_questions, {~w(qué que cuál es son la hora actual ahora), ~w(hora)})
  none(:places_time)

  # Reckon.Tokenizer.Remainders

  table(:remainders_before, "resto")

  # Reckon.Tokenizer.SaidLengths

  table(:said_lengths_plus, ["más"])
  table(:said_lengths_times, ["por"])
  table(:said_lengths_divided, ["dividido por", "dividido entre", "entre"])
  table(:said_lengths_into, ["en"])
  table(:said_lengths_units, ["minutos", "minuto", "segundos", "segundo", "horas", "hora"])
  table(:said_lengths_per, ["por", "al"])
  table(:said_lengths_distances, ["km", "kilómetro", "kilómetros"])

  table(:said_lengths_lengths, [
    {~r/(?<![\p{L}\p{N}])(?:tres|3) cuartos de hora(?!\p{L})/iu, "45 minutos"},
    {~r/(?<![\p{L}\p{N}])(?:(?:un|1) )?cuarto de hora(?!\p{L})/iu, "15 minutos"},
    {~r/(?<![\p{L}\p{N}] )(?<!\p{L})(?=hora y (?:media|cuarto)(?!\p{L}))/iu, "una "}
  ])

  # Reckon.Tokenizer.SaidWith

  table(:said_with_each_of, ["de"])

  table(:said_with_for, "para")

  table(:said_with_off, ~w(descuento rebaja))

  table(:said_with_breaks, ~w(pausa descanso))

  # Reckon.Tokenizer.Sentence

  table(:sentence_numbered, true)

  # What a capital A stands for as the first word of a sentence.
  table(:sentence_small_a, "a")

  # Reckon.Tokenizer.SeveralPlaces

  table(:several_places_asks_time, ~r/^¿? ?(?:qué hora es|hora|ahora) en$/iu)

  # Reckon.Tokenizer.SeveralPrices

  table(:several_prices_together, "por")

  table(:several_prices_each, ~w(cada))

  table(:several_prices_apart, ~w(
      entre diferencia o u cada por era eran ahora antes después no cambio reembolso crédito
      presupuesto límite saldo anticipo salario sueldo ingreso ingresos ganado ahorrado gastado
      pagado debo queda rebajado sin salvo menos
    ))

  table(:several_prices_more, ~w(propina recargo))

  table(:several_prices_less, ~w(descuento rebaja reducción))

  table(:several_prices_with, ~w(con más))

  # Reckon.Tokenizer.ShortDates

  table(:short_dates_months, %{
    "ene" => "enero",
    "feb" => "febrero",
    "mar" => "marzo",
    "abr" => "abril",
    "may" => "mayo",
    "jun" => "junio",
    "jul" => "julio",
    "ago" => "agosto",
    "sep" => "septiembre",
    "sept" => "septiembre",
    "oct" => "octubre",
    "nov" => "noviembre",
    "dic" => "diciembre"
  })

  table(:short_dates_after_day, ~r/(?<=\d )(\p{L}{3,4})(?![\p{L}\p{N}])\.?/iu)
  none(:short_dates_month_names)
  none(:short_dates_weekdays)

  # Reckon.Tokenizer.SmallChange

  table(:small_change_hundredths, %{
    "céntimo" => [:EUR],
    "céntimos" => [:EUR],
    "centavo" => [:MXN],
    "centavos" => [:MXN]
  })

  # Reckon.Tokenizer.Spelled

  table(
    :spelled_shared_by,
    ~r/(?<!\p{L})(?:dividid|repartid|compartid)[oa]s?\s+(?:en|entre|por)\s+$/iu
  )

  none(:small_change_thousands)
  none(:small_change_everyday)
  none(:parts_of_day_compound)
  none(:parts_of_day_up_to)

  none(:spelled_ways_next)

  table(:spelled_between, ~w(de sobre a en desde sin y o))
  none(:spelled_clock_before)
  none(:spelled_half_to)
  none(:spelled_hundreds)

  # Reckon.Tokenizer.SpokenSums

  table(:spoken_sums_before, %{
    "el doble de" => 2,
    "doble de" => 2,
    "el triple de" => 3,
    "triple de" => 3,
    "raíz cuadrada de" => :root,
    "raíz de" => :root,
    "cuadrado de" => {:power, 2},
    "cubo de" => {:power, 3},
    "sqrt" => :root,
    "√" => :root
  })

  table(:spoken_sums_after_number, %{"al cuadrado" => {:power, 2}, "al cubo" => {:power, 3}})

  table(:spoken_sums_verbs, [
    {~w(dividir divide repartir reparte), ~w(entre por), :divide},
    {~w(aumentar aumenta), ~w(un en), :plus},
    {~w(reducir reduce), ~w(un en), :minus}
  ])

  table(:spoken_sums_unanswered, [
    "qué día del año",
    "número de semana",
    "bisiesto",
    "sin",
    "cos",
    "tan",
    "seno",
    "coseno",
    "tangente",
    "valor absoluto",
    "ln",
    "raíz cúbica",
    "logaritmo",
    "log",
    "en decimal",
    "como decimal",
    "como fracción"
  ])

  table(:spoken_sums_unasked, ["qué semana"])

  table(:spoken_sums_holidays, ~w(navidad nochebuena pascua ramadán))

  table(:spoken_sums_left_over, ~w(restantes))

  # Reckon.Tokenizer.TimesThere

  table(:times_there_there, ~w(en))

  # Reckon.Tokenizer.ToldSums

  table(:told_sums_told, [
    {~w(suma sumar sume añade añadir), ~w(y a más), :plus},
    {~w(resta restar reste quita quitar), ~w(de a), {:turned, :minus}},
    {~w(multiplica multiplicar multiplique), ~w(por), :times},
    {~w(divide dividir divida), ~w(entre por), :divide}
  ])

  table(:spoken_sums_plus_minus, {~w(más), ~w(menos)})
  none(:spoken_sums_decade_articles)
  none(:spoken_sums_there_is_left)

  table(:told_sums_compared, %{
    "más que" => :plus,
    "más de" => :plus,
    "menos que" => :minus
  })

  # Reckon.Trip

  none(:trip_counted_from)

  # Reckon.Tokenizer.UnreadSums

  table(:unread_sums_rounding, ~w(redondea redondear redondeado redondeada))

  table(:unread_sums_halves, ~w(mitad medio media))

  table(:unread_sums_over, ~w(sobre hasta))

  table(
    :unread_periods_yearly,
    ~w(anualmente trimestralmente mensualmente quincenalmente semanalmente)
  )

  table(:unread_sums_added, ~w(más menos))

  table(:unread_sums_in_price, [])

  table(:unread_sums_growing, ~w(duplicar duplicarse triplicar))

  # Reckon.Tokenizer.WayThere

  table(:way_there_to, ["a"])

  # Reckon.Tokenizer.WrittenOrdinals

  table(:written_ordinals_suffixes, ~w(º ª .º .ª ° .° o. a.))

  table(:written_ordinals_of_a_date, [
    # `del uno al tres de julio`
    {~r/(?<!\p{L})(?:del|desde el) (?<day>(?<ordinal>uno|primero))(?= (?:al|hasta el) (?:treinta y uno|\p{L}+|\d{1,2}) de (?:enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|octubre|noviembre|diciembre)(?!\p{L}))/iu,
     ""},
    {~r/(?<!\p{L})(?:del|desde el) (?:uno|primero|1) (?:al|hasta el) (?<day>(?<ordinal>treinta y uno|\p{L}+))(?= de (?:enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|octubre|noviembre|diciembre)(?!\p{L}))/iu,
     ""},
    # `el quince de cada mes` and `cada quince de junio`
    {~r/(?<!\p{L})(?<!excepto )(?<!salvo )(?<!menos )(?:el|los|día) (?<day>(?<ordinal>treinta y uno|\p{L}+))(?= (?:de cada|del) mes(?!\p{L}))/iu,
     ""},
    {~r/(?<!\p{L})cada (?<day>(?<ordinal>treinta y uno|\p{L}+))(?= de (?:enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|octubre|noviembre|diciembre)(?!\p{L}))/iu,
     ""}
  ])

  # An ordinal in two words, `vigésimo primero`.
  table(
    :written_ordinals_tens,
    ~r/(?<![\p{L}\p{M}])(?:vig[ée]sim|trig[ée]sim)[oa]\s+[\p{L}\p{M}]+(?![\p{L}\p{M}])/iu
  )

  # The suffixes of a number that has its own.
  table(:written_ordinals_of_number, %{
    1 => ~w(º ª .º .ª ° .° o. a. er .er),
    3 => ~w(º ª .º .ª ° .° o. a. er .er)
  })

  none(:occasions_plural_ending)

  # Days of a month one after another: what opens them, how each ends, by its number or
  # as the rest do, and what joins them.
  table(:month_day_spans_written, {" el ", %{}, "", " y el "})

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

  table(:unread_periods_days, ~w(festivos))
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
    ~r/^(?:chin|judí|islámic|musulman|pers|iran|hindú|tailandé|tibetan|vietnamit|corean|etíope|ortodox|grieg|rus|serbi|ucranian|copt|armeni|julian|estadounidens|american|canadiens|británic|inglé|frances|mexican|argentin|lunar)(?:[oa]|í|s|es?)?s?$/iu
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

  none(:holidays_unlisted)

  table(:clock_words_times, ~w(veces vez))

  table(:clock_words_runs_on, ["al?", "hasta"])

  table(:clock_words_runs_to, ["hasta(?: el| la)?"])

  table(:clock_words_runs_to_after_time, ~w(media cuarto mediodía medianoche mañana tarde noche))

  none(:clock_words_runs_to_joined)

  table(:clock_words_no_hour_after, ["cada"])

  none(:clock_words_hour_written)

  table(:clock_words_joining_hours, ["a", "y"])

  none(:clock_words_month_before)

  none(:clock_words_far_hour)

  table(:clock_words_today_after, ["esta (?:mañana|tarde|noche)"])

  none(:clock_words_past_midnight)

  none(:clock_words_part_of)

  none(:clock_words_ends_in_a_word)

  none(:clock_words_begins_a_word)

  table(:clock_words_hours_after, ["\\s*horas?(?!\\p{L})"])

  table(:clock_words_range_joining, ["a", "y", "hasta"])

  table(:clock_words_range_opening, ["de", "entre"])

  table(:clock_words_and_hour, ["y"])

  none(:scanner_year_mark)

  none(:scanner_month_mark)

  none(:time_range_hour)

  none(:time_range_no_measure)

  table(:several_days_time_before, ["a las?"])

  none(:several_days_time_marks)

  none(:scanner_after_month)

  none(:scanner_before_month)

  none(:scanner_after_year)

  none(:scanner_time_in_a_run)

  none(:compared_percent)

  table(:span_many, ["cuántas", "cuántos"])

  table(:span_long, ["cuánto", "cuánto tiempo"])

  none(:span_time)

  none(:span_shared_rise)

  table(:clock_words_hour_articles, ["las "])

  table(:clock_words_range_articles, ["las\\s+", "la\\s+"])

  table(:clock_words_runs_to_short, ["al?"])

  table(:clock_words_minutes_after, ["minutos?"])

  table(:clock_words_day_articles, ~w(el))

  table(:clock_words_distance_from, ["de"])

  table(:clock_words_not_alone, ~w(por a en de))

  table(:clock_words_is_time, ["cuando son las", "cuando es la"])

  none(:clock_words_counted_from)

  table(:clock_words_at_place, ~w(en))

  table(:clock_words_after_place, ~w(a en y))

  table(:clock_words_to_place, ~w(a en))

  table(:clock_words_to_now, ~w(a hasta))

  table(:clock_words_now, ~w(ahora))

  table(:clock_words_before_a_length, [
    "en",
    "hace",
    "dentro de",
    "desde hace",
    "durante",
    "por",
    "(?:viaje|trayecto|camino) de"
  ])

  table(:clock_words_hour_of_place, ["hora de"])

  none(:clock_words_this_day)

  table(:nested_weekday_date_articles, ~w(de del el))

  none(:recurrence_next_workday)

  none(:distance_in_a_word)

  none(:kinds_weekday_articles)

  table(:left_out_in, ~w(en))
  table(:ago, ["hace"])

  # Reckon.Tokenizer.ClockDays

  table(:clock_days, %{
    at: " a las ",
    amounts: %{"cuarto" => 15, "media" => 30},
    # `desde las 9 hasta las 11 mañana` is tomorrow with no minutes as well.
    bare?: true,
    turned:
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<range>(?:(?:de|desde|entre) )?(?:las? )?(?:(?:\d{1,2}|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce) (?:y|menos) (?:cuarto|media|cinco|diez|veinte|veinticinco)|(?:\d{1,2}|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce)(?::\d\d)?) ?(?:a|y|hasta|[-–—]) ?(?:las? )?(?:(?:\d{1,2}|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce) (?:y|menos) (?:cuarto|media|cinco|diez|veinte|veinticinco)|(?:\d{1,2}|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce)(?::\d\d)?)),? (?:en (?=Navidad|Nochebuena|Nochevieja|Año Nuevo))?(?<day>Navidad|Nochebuena|Nochevieja|Año Nuevo|(?:el )?(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo)(?:(?:, | y )(?:el )?(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo))+|(?:el )?(?:(?:próximo |pasado )?(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo)(?: próximo| pasado| que viene)?(?: por la (?:mañana|tarde|noche))?|\d{1,2} de (?:enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|octubre|noviembre|diciembre)(?: (?:de )?20\d\d)?)|(?:pasado mañana|mañana|hoy|ayer)(?: por la (?:mañana|tarde|noche))?|esta (?:mañana|tarde|noche))(?=\s*(?:$|[,;.!?)])| (?:en|durante|con)(?!\p{L}))/iu,
    ends:
      ~r/(?<!\p{L})(?:(?:a|y|hasta) las?|a|[-–—])\s+\K(?<hour>\d{1,2}|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce)(?![\p{L}\p{N}:.-]| ?[%$€£¥]| de la (?:mañana|tarde|noche|madrugada)(?!\p{L})| de (?:enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|octubre|noviembre|diciembre)(?!\p{L}))/iu,
    starts:
      ~r/(?:^\s*|(?<!\p{L})(?:(?:de|desde|entre) (?:las? )?|(?:mañana|hoy|ayer),? (?:las? )?|(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo),? (?:las? |(?!\d{1,2} (?:a|y|hasta) las? ))))\K(?<hour>\d{1,2}|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce)(?= (?:a|y|hasta) )/iu,
    # `de nueve a cinco`, which has no article to say that they are hours
    bare: [
      # `entre las nueve y las cinco el viernes`
      ~r/(?<!\p{L})entre las? \K(?<hour>\d{1,2}|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce)(?= y las? (?:\d{1,2}|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce)(?=\s*(?:$|[;!?]|[,.](?!\d))| (?:mañana|hoy|pasado mañana|el (?:próximo )?(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo|\d)|(?:todos los|cada|hasta|con|en) )))/iu,
      ~r/(?<!\p{L})entre las? (?:\d{1,2}|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce) y las? \K(?<hour>\d{1,2}|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce)(?=\s*(?:$|[;!?]|[,.](?!\d))| (?:mañana|hoy|pasado mañana|el (?:próximo )?(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo|\d)|(?:todos los|cada|hasta|con|en) ))/iu,
      ~r/(?:^\s*(?:cena|comida|almuerzo|desayuno|fiesta|reunión|cita|clase|turno) |(?<!\p{L})(?:lunes|martes|miércoles|jueves|viernes|sábados?|domingos?|mañana|hoy|días?),? )de \K(?<hour>una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|trece|catorce|quince|dieciséis|diecisiete|dieciocho|diecinueve|veinte|veintiuna|veintidós|veintitrés)(?= a (?:una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|trece|catorce|quince|dieciséis|diecisiete|dieciocho|diecinueve|veinte|veintiuna|veintidós|veintitrés)(?=\s*(?:$|[;!?]|[,.](?!\d))| (?:(?:mañana|hoy|pasado mañana|el (?:próximo )?(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo|\d)|(?:todos los|cada) )|(?:hasta|con|en) )))/iu,
      ~r/(?:^\s*(?:cena|comida|almuerzo|desayuno|fiesta|reunión|cita|clase|turno) |(?<!\p{L})(?:lunes|martes|miércoles|jueves|viernes|sábados?|domingos?|mañana|hoy|días?),? )de (?:una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|trece|catorce|quince|dieciséis|diecisiete|dieciocho|diecinueve|veinte|veintiuna|veintidós|veintitrés) a \K(?<hour>una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|trece|catorce|quince|dieciséis|diecisiete|dieciocho|diecinueve|veinte|veintiuna|veintidós|veintitrés)(?=\s*(?:$|[;!?]|[,.](?!\d))| (?:(?:mañana|hoy|pasado mañana|el (?:próximo )?(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo|\d)|(?:todos los|cada) )|(?:hasta|con|en) ))/iu,
      # `de nueve a cinco`, and not the `de dos a tres` of `subir de dos a tres`
      ~r/^\s*de \K(?<hour>siete|ocho|nueve|diez|once|doce)(?= a (?:una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|trece|catorce|quince|dieciséis|diecisiete|dieciocho|diecinueve|veinte|veintiuna|veintidós|veintitrés)(?=\s*(?:$|[;!?]|[,.](?!\d))))/iu,
      ~r/^\s*de (?:siete|ocho|nueve|diez|once|doce) a \K(?<hour>una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|trece|catorce|quince|dieciséis|diecisiete|dieciocho|diecinueve|veinte|veintiuna|veintidós|veintitrés)(?=\s*(?:$|[;!?]|[,.](?!\d)))/iu,
      ~r/^\s*de \K(?<hour>una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|trece|catorce|quince|dieciséis|diecisiete|dieciocho|diecinueve|veinte|veintiuna|veintidós|veintitrés)(?= a (?:una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|trece|catorce|quince|dieciséis|diecisiete|dieciocho|diecinueve|veinte|veintiuna|veintidós|veintitrés)(?= (?:mañana|hoy|pasado mañana|el (?:próximo )?(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo|\d)|(?:todos los|cada) )))/iu,
      ~r/^\s*de (?:una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|trece|catorce|quince|dieciséis|diecisiete|dieciocho|diecinueve|veinte|veintiuna|veintidós|veintitrés) a \K(?<hour>una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce|trece|catorce|quince|dieciséis|diecisiete|dieciocho|diecinueve|veinte|veintiuna|veintidós|veintitrés)(?= (?:mañana|hoy|pasado mañana|el (?:próximo )?(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo|\d)|(?:todos los|cada) ))/iu
    ],
    ranges: [
      ~r/(?<!\p{L})(?:(?:de|desde|entre|a|y|hasta) las?|(?:de|desde|a|hasta)|entre (?:las? )?(?:\d{1,2}|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce) y|[-–—])\s+\K(?<hour>\d{1,2}|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce) (?<way>y|menos) (?<amount>cuarto|media|cinco|diez|veinte|veinticinco)(?![\p{L}\p{N}:.-]| ?%| y (?:cuarto|media)(?!\p{L}))/iu,
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<!\bel |\blos )(?<hour>\d{1,2}|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce) (?<way>y|menos) (?<amount>cuarto|media|cinco|diez|veinte|veinticinco)(?! y (?:cuarto|media)(?!\p{L}))(?= ?(?:(?:a|y|hasta)(?: las?)?|[-–—])(?!\p{L}))/iu
    ],
    patterns: [
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<!\d |una |dos |tres |cuatro |cinco |seis |siete |ocho |nueve |diez |once |doce |media |cuarto |mediodía |[-–—] |a |y |hasta )(?:a )?las? (?<hour>\d{1,2}|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce) (?<way>y|menos) (?<amount>cuarto|media|cinco|diez|veinte|veinticinco),? (?:en (?=Navidad|Nochebuena|Nochevieja|Año Nuevo))?(?<day>Navidad|Nochebuena|Nochevieja|Año Nuevo|(?:el )?(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo)(?:(?:, | y )(?:el )?(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo))+|(?:el )?(?:(?:próximo |pasado )?(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo)(?: próximo| pasado| que viene)?(?: por la (?:mañana|tarde|noche))?|\d{1,2} de (?:enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|octubre|noviembre|diciembre)(?: (?:de )?20\d\d)?)|(?:pasado mañana|mañana|hoy|ayer)(?: por la (?:mañana|tarde|noche))?|esta (?:mañana|tarde|noche))(?=\s*(?:$|[,;.!?)])| (?:en|durante|con)(?!\p{L}))/iu,
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<!\d |una |dos |tres |cuatro |cinco |seis |siete |ocho |nueve |diez |once |doce |media |cuarto |mediodía |[-–—] |a |y |hasta )(?:a )?las? (?<hour>\d{1,2}|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce)(?::(?<amount>\d\d))?,? (?:en (?=Navidad|Nochebuena|Nochevieja|Año Nuevo))?(?<day>Navidad|Nochebuena|Nochevieja|Año Nuevo|(?:el )?(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo)(?:(?:, | y )(?:el )?(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo))+|(?:el )?(?:(?:próximo |pasado )?(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo)(?: próximo| pasado| que viene)?(?: por la (?:mañana|tarde|noche))?|\d{1,2} de (?:enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|octubre|noviembre|diciembre)(?: (?:de )?20\d\d)?)|(?:pasado mañana|mañana|hoy|ayer)(?: por la (?:mañana|tarde|noche))?|esta (?:mañana|tarde|noche))(?=\s*(?:$|[,;.!?)])| (?:en|durante|con)(?!\p{L}))/iu,
      ~r/(?<![\p{L}\p{N}:.,\/-])(?:en (?=Navidad|Nochebuena|Nochevieja|Año Nuevo))?(?<day>Navidad|Nochebuena|Nochevieja|Año Nuevo|(?:el )?(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo)(?:(?:, | y )(?:el )?(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo))+|(?:el )?(?:(?:próximo |pasado )?(?:lunes|martes|miércoles|jueves|viernes|sábado|domingo)(?: próximo| pasado| que viene)?(?: por la (?:mañana|tarde|noche))?|\d{1,2} de (?:enero|febrero|marzo|abril|mayo|junio|julio|agosto|septiembre|octubre|noviembre|diciembre)(?: (?:de )?20\d\d)?)|(?:pasado mañana|mañana|hoy|ayer)(?: por la (?:mañana|tarde|noche))?|esta (?:mañana|tarde|noche)),? (?:a )?las? (?<hour>\d{1,2}|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|diez|once|doce) (?<way>y|menos) (?<amount>cuarto|media|cinco|diez|veinte|veinticinco)(?![\p{L}\p{N}:.-]| ?%)/iu
    ]
  })

  none(:times_of_day_from_hour)

  table(:unread_day_articles, ~w(el))

  table(:time_range_of_month, ["de"])

  table(:zone_question_openings, ["la"])

  table(:day_before_yesterday, {"antes de", "ayer"})

  table(:about_portion, ~w(sobre))

  table(:bare_days_to, ~w(al))

  none(:day_ranges_unlike_to)

  none(:everyday_units_by)

  table(:moments_of_the_day, ~w(del))

  none(:parts_of_day_at)

  table(:period_edges_to_the_end, {"hasta", "finales", "final"})

  none(:period_edges_articles)

  none(:placed_weekdays_year)

  none(:places_into)

  table(:relative_months_coming, {"que", ["viene", "entra"]})

  table(:remainders_between, ~w(módulo))

  none(:scales_before_symbol)

  none(:sentence_before_time)

  none(:sentence_at_time)

  none(:several_days_this)

  table(:spelled_sign, ~w(menos negativo))

  none(:spelled_before_also_words)
  none(:spelled_also_words)

  table(:spelled_into, ~w(en))

  table(:spelled_hundred_alone, "cien")

  none(:time_of_day_hours_after_at)

  table(:times_each_every, ~w(cada))

  none(:uncounted_one_or_more)

  table(:unread_sums_bases, ~w(hexadecimal binario octal decimal romano letras))

  table(:wages_per, ~w(al))

  none(:wages_of_each)

  none(:written_ordinals_genitives)

  table(:compared_adjectives, ~w(prozentual porcentual))

  none(:compared_elided_article)

  none(:notes_out)

  none(:countdown_nights)

  none(:ordinal_suffixes)

  none(:ordinal_suffixes_of_a_day)

  none(:counted_weekends)

  none(:the)

  table(:scanner_of_a_month, ["de"])

  table(:scanner_era_next, ["[ad]\\.\\s?C\\."])

  none(:scanner_eras)

  none(:scanner_eras_last)

  table(:sentence_era, ["d\\.\\sC\\."])

  none(:spans_until)

  none(:split_words)

  none(:split_ways)

  none(:one_and_people)

  table(:number_signs, ~w(n.º nº))

  none(:city_names_clock)

  # Cities whose names are words of the language too, with no accents. In small letters
  # they are the word: `6pm pasto`.
  table(
    :city_words,
    ~w(adama agra amara amarillo americana anda angeles anguila arad arar araras armenia augusta aurora bahia balsas barinas bata bello braga breves bristol brujas buenaventura bufalo burgas calabozo callao candelaria canoas canton capas cayena central centurion chaman chico chita cocos colina colonia concepcion concordia consolacion coro corona coronel corrientes cuenca delicias delta derby diadema divo encarnacion ensenada escondido esmeraldas fontana fortaleza franca fresno gabela gallegos garua ginebra goma gorja granada guagua hincha lagarto lagos lampa latina leon libertad lima lira manta manzanillo mascara matamoros matanzas merca mesa metro milagro mito mobile modesto monteria montero morales moreno natal norman oral palma palmas parla pasto patos pelotas pergamino pescara pisco plano posadas pueblo quena resistencia reunion rio rosario saga sale salinas salta salto salvador sano santos seto soledad soma sumida sur tabaco tanga tanta tanza taza tema tete timon tiro toda trinidad troll turbo van ventura victoria) ++
      [
        "la reunion",
        "cabo frio",
        "dos hermanas",
        "el alto",
        "el cajon",
        "el limon",
        "el monte",
        "el paso",
        "el progreso",
        "el pueblito",
        "el tambo",
        "el tigre",
        "el vigia",
        "la asuncion",
        "la banda",
        "la ceiba",
        "la libertad",
        "la plata",
        "la serena",
        "la vega",
        "la victoria",
        "las cruces",
        "las cumbres",
        "las palmas",
        "las tunas",
        "las vegas",
        "los angeles",
        "monte grande",
        "ojo de agua",
        "palo negro",
        "piedras negras",
        "pueblo nuevo",
        "puente alto",
        "punta de mata",
        "punto fijo",
        "villa nueva"
      ]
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
    el la los las un una unos unas del al este esta estos estas es son era cuánto cuántos cuánta cuál mi mis con para por desde americanos americano estadounidenses británicas canadienses suizos chino primavera verano otoño invierno
  ))
end
