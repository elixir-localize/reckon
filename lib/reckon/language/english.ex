defmodule Reckon.Language.English do
  @moduledoc false

  use Reckon.Language, code: :en

  traits(
    so: [
      :ordinal_days,
      :half_day_clock,
      :metric_horsepower,
      :english_units,
      :plural_in_s,
      :month_before_day,
      :a_begins_a_sentence,
      :side_before_day,
      :am_and_pm,
      :edge_after_period,
      :edge_has_of,
      :day_and_length
    ],
    not_so: [
      :weekdays_alike_in_plural,
      :day_before_number,
      :for_is_times,
      :hour_of_a_place,
      :particles,
      :unspaced,
      :kanji,
      :capital_nouns,
      :bare_day_numbers,
      :morning_is_tomorrow,
      :weeks_of_eight_days,
      :article_for_every,
      :opened_plurals,
      :hours_in_words,
      :hours_set_apart,
      :marked_ordinals,
      :millions_of,
      :from_and_to_with_articles,
      :one_word_for_to_and_at,
      :decade_after_years,
      :quarter_in_t,
      :hour_in_h,
      :ordinals_with_point,
      :on_is_am,
      :point_after_at,
      :times_in_one_word,
      :day_and_weeks,
      :day_in_a_length,
      :genitive_periods,
      :elided_articles
    ]
  )

  # The words that phrases are held together with.

  table(:link_between, ~w(between))
  table(:link_and, ~w(and))
  table(:link_and_or, ~w(and or))
  none(:plural_articles_after_every)
  none(:plural_articles)
  none(:day_numbers_articles)
  table(:distance_joining, ~w(and))
  table(:hourly_at, ~w(at))
  table(:link_any, ~w(and or))
  table(:left_out_articles, ~w(the))
  table(:span_to, ~w(to through thru))
  table(:compared_around, ~w(from to the of in as is))
  table(:listed_of, ~w(of from between))
  table(:span_both, ~w(and))
  table(:span_articles, ~w(the))
  table(:clock_words_before_hour, ~w(to))
  table(:countdown_there_are, ~w(are there))
  table(:nested_weekday_articles, ~w(the))
  none(:nested_weekday_contracted)
  table(:bounds_links, ~w(and))
  none(:day_numbers_links)
  none(:day_numbers_articles_of_day)
  none(:day_numbers_plurals_and_articles)
  none(:day_numbers_of_the)
  none(:day_numbers_to)
  table(:day_parts_links, ~w(and or))
  table(:day_parts_between_days, ~w(and or))
  table(:day_parts_whole_days, ~w(weekend weekends weekdays))
  none(:day_parts_working_week)
  table(:day_parts_bounding, ~w(at from until till between except starting in on))
  none(:days_away_articles)
  table(:days_away_lengths, ~w(for))
  table(:days_away_the, ~w(the))
  table(:habits_at, ~w(at))
  table(:habits_articles, ~w(the))
  table(:habits_on, ~w(on the))
  table(:habits_around, ~w(at in of during the from in))
  table(:hourly_half_hours, ~w(half-hour))
  table(:hourly_articles, ~w(a an))
  table(:kinds_before_a_day, ~w(on the an))
  table(:kinds_of, ~w(of the))
  table(:left_out_opening, ~w(on in the during from between for))
  table(:left_out_links, ~w(and or))
  table(:left_out_until, ~w(until till))
  table(:left_out_from, ~w(from))
  table(:left_out_of, ~w(of the each every in))
  none(:left_out_edges)
  table(:left_out_both, ~w(both))
  table(:left_out_several, ~w(two three four few couple))
  table(:left_out_times, ~w(times))
  table(:shared_month_links, ~w(and or to through thru a))
  table(:times_of_day_at, ~w(at at.))
  table(:times_of_day_from, ~w(from between))
  table(:times_of_day_to, ~w(to until till))
  none(:times_of_day_at_or_to)
  table(:times_of_day_one_end, ~w(to until till by))
  table(:times_of_day_sides, %{before: ~w(before until till by), after: ~w(after)})
  table(:sky_times_at, ~w(at the during))
  table(:times_of_day_sides_after, %{before: [], after: ["onwards", "onward"]})
  table(:day_hours_until, ~w(until till))
  table(:times_of_day_open, [["from"]])
  none(:times_of_day_side_of)
  table(:times_of_day_nearly, ~w(shortly just right soon immediately not))
  table(:times_of_day_of_place, ~w(time))
  table(:unread_articles, ~w(the on))
  table(:year_days_links, ~w(and or))
  table(:year_days_opening, ~w(on the from between))
  table(:relative_at, ~w(at))
  table(:relative_not_on_a_day, ~w(to until till as before from a))
  table(:tokenizer_not_inches, ~w(the a an my our your his her their this that total all stock))
  none(:tokenizer_time_of_city)
  none(:around_amounts_of_things)
  table(:around_amounts_linking, ~w(of))
  table(:bare_days_another_article, ~w(the every each))
  table(:everyday_units_converting, ~w(to as into until till))
  table(:factorials_articles, ~w(the))
  table(:moments_until, ~w(to until till by))
  table(:moments_only_until, ~w(until till by))
  table(:moments_from, ~w(from))
  table(:moments_articles, ~w(the))
  table(:operator_words_no_sign, ~w(or and))
  none(:parts_of_day_until)
  table(:per_thing_signs, ~w(times))
  table(:places_articles, ~w(the))

  # The time of a place, after its name.
  table(:places_time, ~w(time))

  table(:said_with_heads, ~w(head))
  table(:said_with_no_thing, ~w(out more less each all))
  table(:said_with_less, ~w(minus less))
  table(:said_with_with, ~w(with including))
  none(:said_with_linking)
  table(:several_days_articles, ~w(the an))
  table(:several_places_beside, ~w(the on an at a))
  table(:several_times_for, ~w(for))
  table(:several_times_beside, ~w(on an at the))
  none(:small_change_bare)
  table(:small_change_joining, ~w(and))
  table(:span_years_articles, ~w(the))
  table(:span_years_links, ~w(and or))
  table(:spoken_sums_until, ~w(until till))
  table(:spoken_sums_no_span, ~w(in as before by))
  table(:stated_tax_plus, ~w(plus))
  table(:taken_numbers_people, ~w(people persons guests adults kids children))
  table(:unknown_targets_working, ~w(work working business))
  table(:unknown_targets_working_days, ~w(workdays weekdays))
  table(:times_each_each, ~w(each apiece))
  table(:city_names_differences, ~w(difference))
  none(:scanner_era)
  table(:stated_tax_linking, ~w(of at))
  table(:times_there_on, ~w(on))
  table(:told_sums_onto, ~w(to))
  table(:way_there_counted_from_now, ~w(in))

  # Reckon.Compared

  table(:compared_targets, [
    "as a percentage",
    "as a percent",
    "as percentage",
    "as percent",
    "as a %",
    "as %",
    "in percent",
    "in %",
    "to percent",
    "to a percentage",
    "to %"
  ])

  table(:compared_questions, ["what percent is", "what percentage is", "what % is"])

  table(:compared_parts, ["/", "out of", "of", "over", "divided by"])

  table(:compared_rises, ~w(change changed increase increased rise growth gain difference))

  table(:compared_falls, ~w(decrease decreased drop fall reduction loss decline))

  table(:compared_differences, ["difference between", "the difference between"])

  # Reckon.HowMany

  table(:how_many_holding, ["in", "are in", "are there in", "does", "of"])

  table(:how_many_equal, ~w(is are))

  table(:how_many_one, ~w(a an one))

  table(:how_many_trailing, ["have"])

  # Reckon.Inversion

  table(:inversion_proportions, ["as"])

  # Reckon.Lexicon

  table(:lexicons, %{
    # Conversion. "in" is also the unit `inch`; the tokenizer reports both
    # readings and the parser picks by position.
    to: ["to", "in", "as", "->"],

    # Division in prose. "$99 per week", "3 hours a day".
    per: ["per", "a", "an", "each"],

    # Relative dates. "3 weeks after March 14" puts the duration first and
    # the date second, which is the reverse of "March 14 + 3 weeks" — the
    # evaluator swaps the operands rather than the parser, so the two
    # phrasings share one code path.
    after: ["after", "from"],
    before: ["before", "ago", "until", "till"],

    # Percentage phrasing. "who can remember if it's times or divide" is
    # exactly the problem these solve, so they are core vocabulary rather
    # than a convenience.
    of: ["of"],
    off: ["off"],
    on: ["on"],

    # Set intersection over spans of time. "when are London and New York
    # both at work" is the question; `and` is how people write it.
    intersect: ["and", "∩", "overlap", "overlapping"]
  })

  none(:never_ordinals)

  table(:recurrence, %{
    every: ["every", "each"],
    # How many periods apart, where the word is not a number at all.
    # `every other week` is every second one, and `other` says so without
    # counting; the spelled numbers that do the same job — `second`, `two`
    # — are generated from CLDR and need no entry. See `build_recurrence/1`.
    intervals: %{"other" => 2, "alternate" => 2},
    # The words that may stand between two weekdays: those that add another,
    # articles among them, and those that run from one to the other.
    links: %{join: ["and", "or", "on", "the"], span: ["to", "through", "thru", "until", "till"]},
    # The words before the day a recurrence begins or ends on. `until` stops
    # short of a month and `through` has it whole, as `by` has its day; `to` ends only what has
    # begun, and `pair` begins only what ends. `skip` may stand in between.
    bounds: %{
      from: ["from", "starting", "beginning", "on or after"],
      pair: ["between"],
      by: ["on or before"],
      after: ["after"],
      before: ["before"],
      until: ["until", "till"],
      through: [
        "through",
        "thru",
        "until the end of",
        "till the end of",
        "through the end of"
      ],
      to: ["to", "to the end of"],
      skip: ["the", "on", "in", "from"]
    },
    # The words that leave days out. Those under `maybe` do it only in front of
    # a weekday, and Japanese writes its own `after` the days.
    exceptions: %{
      before: [
        "except",
        "except for",
        "excluding",
        "other than",
        "apart from",
        "aside from",
        "but not",
        "with the exception of"
      ],
      maybe: ["but", "not", "without"]
    },
    # `business` and `working` qualify the day rather than naming it, which
    # is why they stand alone here: `business day` and `working day` are
    # read from the one word, as `jour ouvrable` and `día laborable` are
    # below. The working week is every locale's, so each carries its own
    # synonyms — German both Werktag and Arbeitstag, Spanish both laborable
    # and hábil.
    weekday: ["workday", "workdays", "weekday", "weekdays", "business", "working"],
    # Word sets, each of which must appear in full. `day` and `week` together
    # catch "what day of the week is…" without claiming either word alone.
    day_of_week: [["day", "of", "week"], ["what", "day", "is"], ["what", "day", "was"]],
    what: ["what"],
    how_many: ["how", "many"],
    # Only what the rule sets cannot spell. `last` is a position rather than
    # an ordinal number, so no locale spells it and every locale needs it.
    ordinals: %{
      "last" => -1,
      "penultimate" => -2
    }
  })

  table(:aggregates, %{
    sum: ["sum", "subtotal", "total"],
    average: ["average", "avg", "mean"],
    median: ["median"],
    count: ["count"],
    minimum: ["min", "minimum", "lowest", "smallest"],
    maximum: ["max", "maximum", "highest", "largest"]
  })

  table(:subtotals, ["subtotal"])

  table(:sky, %{
    sunrise: ["sunrise", "sunup", "dawn"],
    sunset: ["sunset", "sundown", "dusk"],
    moonrise: ["moonrise"],
    moonset: ["moonset"],
    solar_noon: ["solar transit", "solar noon"],
    moon_phase: ["moon phase", "phase of the moon", "lunar phase", "moonphase"],
    golden_hour: ["evening golden hour", "golden hour"],
    morning_golden_hour: [
      "morning golden hour",
      "golden hour in the morning",
      "sunrise golden hour"
    ],
    daylight: [
      "day length",
      "length of the day",
      "length of day",
      "hours of daylight",
      "daylight hours",
      "daylight in"
    ]
  })

  table(:trip, %{
    opens: ["trip", "itinerary"],
    ends: ["end", "ends", "ending", "finish", "finishes", "finishing"],
    stays: ["night", "nights", "day", "days"],
    at: ["in", "at"]
  })

  table(:taxes, ["vat", "gst", "sales tax"])

  table(:uncertainty, %{
    within: ["in", "during"],
    approximate: ["circa", "c.", "ca.", "about", "approximately", "around"],
    before_era: ["bce", "bc"]
  })

  table(:finance, %{
    repayment: [
      "repayment",
      "repayments",
      "instalment",
      "instalments",
      "installment",
      "installments",
      "emi",
      "repay"
    ],
    loans: [
      "loan",
      "mortgage",
      "payment",
      "payments",
      "loans",
      "borrow",
      "borrowed",
      "borrowing"
    ],
    interest: ["interest"],
    rates: ["interest rate"],
    present_value: ["present value"],
    joins: ["after", "at", "@", "over", "for"],
    total: ["total"],
    compounding: ["compounding", "compounded"],
    frequencies: %{
      "daily" => :daily,
      "weekly" => :weekly,
      "monthly" => :monthly,
      "quarterly" => :quarterly,
      "annual" => :annually,
      "annually" => :annually,
      "yearly" => :annually
    }
  })

  table(:preferences, ["preferred", "local", "locally"])

  table(:at, ["at"])

  table(:operator_words, %{
    "plus" => :plus,
    "minus" => :minus,
    "times" => :times,
    "multiplied by" => :times,
    "divided by" => :divide,
    "discount on" => :off,
    "of the" => :of,
    "of my" => :of,
    "of our" => :of,
    "tip on" => :of,
    "commission on" => :of,
    "cashback on" => :of,
    "deposit on" => :of,
    "interest on" => :of,
    "fee on" => :of,
    "royalty on" => :of,
    "gratuity on" => :of,
    "reduction on" => :off,
    "service charge on" => :of,
    "less" => :minus,
    "by" => :times_length,
    "more than" => :on,
    "higher than" => :on,
    "less than" => :off,
    "lower than" => :off,
    "to the power of" => :power,
    "to the power" => :power
  })

  table(:questions, %{
    holes: ["what", "which", "how many", "how much"],
    comparisons: %{
      "of" => :percent_of,
      "off" => :percent_off,
      "more" => :percent_more,
      "above" => :percent_more,
      "less" => :percent_less,
      "below" => :percent_less
    },
    expressed: [
      "as a % of",
      "as % of",
      "in % of",
      "as a percent of",
      "as a percentage of",
      "as percentage of"
    ],
    compared: :after
  })

  table(:counting, %{
    until: ~w(until till to),
    since: ~w(since),
    before: ["before"],
    between: ~w(between from),
    joining: ~w(and to until),
    article: ~w(the)
  })

  table(:ages, ["how old", "age born", "age if born", "age of someone born", "age when born"])

  table(:how_long, %{
    until: [
      "how long until",
      "how long till",
      "how long to",
      "how long is it until",
      "time until",
      "time till",
      "time left until"
    ],
    since: [
      "how long since",
      "how long ago was",
      "how long has it been since",
      "time since"
    ]
  })

  none(:appointments)

  table(:on_day, ["on"])

  table(:range_openings, ["from"])

  table(:relative_months, %{before: %{"last" => :last, "this" => :this, "next" => :next}})

  table(:more_deictics, %{
    :day_before_yesterday => ["the day before yesterday"],
    :day_after_tomorrow => ["the day after tomorrow"],
    {:week, -2} => ["week before last", "the week before last"],
    {:week, 2} => ["week after next", "the week after next"],
    {:month, -2} => ["month before last", "the month before last"],
    {:month, 2} => ["month after next", "the month after next"],
    {:year, -2} => ["year before last", "the year before last"],
    {:year, 2} => ["year after next", "the year after next"],
    {:weekend, -1} => ["last weekend"],
    {:weekend, 0} => ["this weekend", "the weekend"],
    {:weekend, 1} => ["next weekend"]
  })

  table(:articles, ["a", "an"])

  table(:halves, ["half"])

  table(:parts, %{
    "and a half" => 0.5,
    "and one half" => 0.5,
    "and a quarter" => 0.25,
    "and three quarters" => 0.75
  })

  none(:number_compounds)
  none(:more_numbers)

  none(:alone)

  table(:percents, ["per cent", "pct", "percentage"])

  table(:unit_words, %{
    "mo" => "month",
    "mos" => "month",
    "min." => "minute",
    "mins." => "minute",
    "hr." => "hour",
    "hrs." => "hour"
  })

  none(:kilos_of)

  none(:speeds)

  table(:never_zones, ~w(met Met eat art bit wake Wake wet hat sin male))

  table(:weekends, ["weekend", "weekends"])

  none(:half_years)

  none(:before_year)

  table(:plural_units, ~w(days weeks months years hours minutes seconds))

  table(:date_articles, ~w(the))

  none(:rate_articles)

  table(:at_rate, ["at", "@"])

  none(:wages)

  table(:rate_first, ["for"])

  table(:scales, %{
    12 => ~w(dozen),
    100 => ~w(hundred),
    1_000 => ~w(thousand thousands),
    100_000 => ~w(lakh lakhs),
    1_000_000 => ~w(million millions mn),
    10_000_000 => ~w(crore crores),
    1_000_000_000 => ~w(billion billions bn),
    1_000_000_000_000 => ~w(trillion trillions)
  })

  table(:shares, %{
    2 => ~w(half halves),
    3 => ~w(third thirds),
    4 => ~w(quarter quarters fourth fourths),
    5 => ~w(fifth fifths),
    6 => ~w(sixth sixths),
    7 => ~w(seventh sevenths),
    8 => ~w(eighth eighths),
    9 => ~w(ninth ninths),
    10 => ~w(tenth tenths),
    100 => ~w(hundredth hundredths),
    1_000 => ~w(thousandth thousandths)
  })

  table(:counts, %{
    "one" => 1,
    "two" => 2,
    "three" => 3,
    "four" => 4,
    "five" => 5,
    "six" => 6,
    "seven" => 7,
    "eight" => 8,
    "nine" => 9
  })

  none(:genitives)

  table(:never_units, ~w(has))

  none(:unit_prepositions)

  none(:amounts)

  table(:until, ["to"])

  table(:calendar_openings, [
    "in the",
    "to the",
    "into the",
    "as the",
    "on the",
    "by the",
    "according to the"
  ])

  table(:currency_nouns, %{
    USD: ["dollar", "dollars"],
    GBP: ["pound", "pounds", "pound sterling", "pounds sterling", "sterling"],
    JPY: ["yen"],
    INR: ["rupee", "rupees"],
    RUB: ["ruble", "rubles", "rouble", "roubles"],
    KRW: ["won"],
    ILS: ["shekel", "shekels"],
    TRY: ["lira", "liras"],
    VND: ["dong"],
    UAH: ["hryvnia", "hryvnias"],
    NGN: ["naira", "nairas"],
    THB: ["baht"],
    CNY: ["yuan", "renminbi"],
    HUF: ["forint", "forints"],
    MYR: ["ringgit", "ringgits"],
    PLN: ["zloty", "zlotys"],
    SEK: ["kronor"]
  })

  table(:shared_currency_nouns, %{
    CHF: ["franc", "francs"],
    MXN: ["peso", "pesos"],
    NOK: ["krone", "kroner"],
    SEK: ["krona"],
    KWD: ["dinar", "dinars"],
    AED: ["dirham", "dirhams"],
    SAR: ["riyal", "riyals", "rial", "rials"],
    KES: ["shilling", "shillings"]
  })

  table(
    :money_forms,
    ~w(cash total tips fees change coins notes bills cheques checks stamps vouchers savings
           stock stocks shares bonds advance full person credit debt taxes tax interest rent
           breakfast brunch lunch dinner supper food meals drinks coffee groceries petrol gas fuel
           clothes books gifts donations travel transport parking tolls postage shipping materials
           supplies repairs tuition insurance utilities bookings sales revenue income expenses costs
           damages losses profit profits wages salary salaries bonuses commission deposits)
  )

  table(:ambiguous_currency_nouns, ["won", "sterling"])

  table(:usages, %{
    # Not a CLDR unit usage but the same shape of question: what the reader
    # wants the answer expressed in. `in preferred currency` converts money
    # the way `in preferred units` converts a quantity.
    "currency" => :currency,
    "height" => :person_height,
    "weight" => :person,
    "body" => :person,
    "fluid" => :fluid,
    "drink" => :fluid,
    "road" => :road,
    "land" => :land,
    "floor" => :floor_space
  })

  # Reckon.Listed

  table(:listed_openings, ~w(the what what's is calculate find))

  table(:listed_numbers, ~w(the all whole numbers integers from))

  table(:listed_products, "product")

  # Reckon.RunningTotal

  table(
    :running_total_before,
    "of|of the|of our|on|on the|off|off the|from|plus|minus|times|split|divide|share"
  )

  table(
    :running_total_following,
    "split|shared|divided|between|among|plus|minus|less|times|in|per|with|as"
  )

  # Reckon.Sky.Beside

  table(:beside_articles, ~w(the))

  # Reckon.Sky.Phases

  table(:phases_names, %{
    new_moon: ["new moon"],
    first_quarter: ["first quarter moon", "first quarter of the moon"],
    full_moon: ["full moon"],
    last_quarter: ["last quarter moon", "third quarter moon", "last quarter of the moon"],
    solstice: ["solstice"],
    equinox: ["equinox"],
    winter_solstice: ["winter solstice"],
    summer_solstice: ["summer solstice"],
    spring_equinox: ["spring equinox", "vernal equinox"],
    autumn_equinox: ["autumn equinox", "autumnal equinox", "fall equinox"],
    waxing_crescent: ["waxing crescent moon", "waxing crescent"],
    waxing_gibbous: ["waxing gibbous moon", "waxing gibbous"],
    waning_gibbous: ["waning gibbous moon", "waning gibbous"],
    waning_crescent: ["waning crescent moon", "waning crescent"]
  })

  table(:phases_plurals, %{
    full_moon: ["full moons"],
    new_moon: ["new moons"],
    solstice: ["solstices"],
    equinox: ["equinoxes"]
  })

  # What says that one comes round.
  table(:phases_every, %{moon: "every", sun: "every"})

  table(:phases_last, ~w(last previous))

  table(:phases_around, ~w(next first the when is was in on after since of ? a coming))

  # `full moon after June 5`, and `last full moon before June 5`.
  table(:phases_from, ~w(after from since))
  table(:phases_before, ~w(before))

  # Reckon.Sky.Side

  table(:side_sides, %{next: ~w(next), last: ~w(last previous)})

  # Reckon.Sky.Span

  table(:span_words, %{open: ~w(from between), join: ~w(to until till and), close: ~w(are there)})

  table(:span_asked, ~w(time the))

  # Reckon.Temporal.CalendarFact

  table(:calendar_fact_week, [
    {"week number of", ""},
    {"week number for", ""},
    {"week number on", ""},
    {"the week number of", ""},
    {"what is the week number of", ""},
    {"what is the week number for", ""},
    {"what week number is", ""},
    {"what week number was", ""},
    {"what week is", ""},
    {"what week was", ""},
    {"what week is", "in"},
    {"which week is", ""},
    {"which week is", "in"},
    {"what week of the year is", ""},
    {"which week of the year is", ""},
    {"calendar week of", ""}
  ])

  none(:calendar_fact_before_week)

  table(:calendar_fact_week_now, [
    "what week is it",
    "what week number is it",
    "which week is it",
    "what is the week number",
    "what week of the year is it",
    "which week of the year is it",
    "current week number"
  ])

  table(:calendar_fact_day, [
    {"what day of the year is", ""},
    {"what day of the year was", ""},
    {"which day of the year is", ""},
    {"day of the year of", ""},
    {"day of the year for", ""},
    {"day of year of", ""},
    {"day of year for", ""}
  ])

  table(:calendar_fact_day_now, ["what day of the year is it", "which day of the year is it"])

  table(:calendar_fact_leap, [
    {"is", "a leap year"},
    {"was", "a leap year"},
    {"will", "be a leap year"},
    {"is", "leap year"},
    {"", "is a leap year"}
  ])

  table(:calendar_fact_articles, ~w(the))

  # Reckon.Temporal.ClockWords

  table(:clock_words_middles, [
    {~r/(?<![\p{L}\p{N}.])(?:12\s+)?(?:noon|midday)(?![\p{L}\p{N}-])/iu, "12:00 pm"},
    {~r/(?<![\p{L}\p{N}.])(?:12\s+)?midnight(?![\p{L}\p{N}-])/iu, "12:00 am"}
  ])

  table(
    :clock_words_parts_of_day,
    ~r/(?<![\p{L}\p{N}\p{Sc}.,:\/])(?<!(?<!\d)-)(?<!first )(?<!last )(?<!next )(?<!\d\d-\d\d-)(?<hour>\d{1,2})(?::(?<minute>\d\d))?(?:\s*o['’]clock)?\s+(?:in the (?<part>morning|afternoon|evening)|(?<night>at night))(?!\p{L})/iu
  )

  table(
    :clock_words_near_parts,
    ~r/(?<!\p{L})(?:(?<tonight>tonight)|(?<day>tomorrow|yesterday|this) (?<part>morning|afternoon|evening|night)) at (?<hour>\d{1,2})(?::(?<minute>\d\d))?(?: ?(?<said>[ap])\.?m\.?)?(?![\d:%\p{L}])/iu
  )

  table(:clock_words_near_days, {"today", " at "})

  table(:clock_words_spoken, [
    # `at one`, which is no number of anything
    {~r/(?<=\bat )(?<hour>one)(?=\s*(?:$|[,;.!?)–-])| ?[ap]\.?m(?!\p{L})| (?:to|until|till|and|on|for|with|every|each|today|tonight|tomorrow)(?!\p{L}))/iu,
     0},
    {~r/(?<![\p{L}\p{N}])half past (?<hour>\d{1,2}|\p{L}+)(?!(?! ?[ap]\.?m)[\p{L}\p{N}:])/iu, 30},
    # As the British say it, where something says that it is a time.
    {~r/(?<=\bat |\bby |\buntil |\btill |\bbefore |\bafter )half (?<hour>\d{1,2}|\p{L}+)(?!(?! ?[ap]\.?m)[\p{L}\p{N}:.%])/iu,
     30},
    {~r/(?<![\p{L}\p{N}])(?:a )?quarter past (?<hour>\d{1,2}|\p{L}+)(?!(?! ?[ap]\.?m)[\p{L}\p{N}:])/iu,
     15},
    {~r/(?<![\p{L}\p{N}])(?:a )?quarter to (?!(?:12|twelve) ?[ap]\.?m)(?<hour>\d{1,2}|\p{L}+)(?!(?! ?[ap]\.?m)[\p{L}\p{N}:])/iu,
     -15},
    {~r/(?<![\p{L}\p{N}\p{Sc}.,:])(?<hour>\d{1,2}|\p{L}+) o['’]clock(?!\p{L})/iu, 0}
  ])

  table(:clock_words_beside_middles, [
    {~r/(?<![\p{L}\p{N}])half past (?:(?<noon>noon|midday)|midnight)(?![\p{L}\p{N}-])/iu, 30},
    {~r/(?<![\p{L}\p{N}])(?:a )?quarter (?<way>past|to) (?:(?<noon>noon|midday)|midnight)(?![\p{L}\p{N}-])/iu,
     15},
    {~r/(?<![\p{L}\p{N}:.,-])(?<count>\d{1,2}|five|ten|twenty|twenty[- ]five)(?: min(?:ute)?s?)? (?<way>past) (?:(?<noon>noon|midday)|midnight)(?![\p{L}\p{N}-])/iu,
     0},
    # `from 8 to midnight` and `9 to noon` are hours, and `10 to midnight` is a time.
    {~r/(?<![\p{L}\p{N}:.,-])(?<!from )(?<!between )(?<count>\d{1,2}(?= min)|5|10|20|25|five|ten|twenty|twenty[- ]five)(?: min(?:ute)?s?)? (?<way>to) (?:(?<noon>noon|midday)|midnight)(?![\p{L}\p{N}-])/iu,
     0}
  ])

  table(:clock_words_minutes_past, [
    # `at nine thirty` and `at nine oh five`
    ~r/(?:^(?=[^,;]* (?:to|until|till|today|tonight|tomorrow|every|[ap]\.?m)(?!\p{L}))|(?<=\bat |\bby |\bfrom |\buntil |\btill |\bto |\bbefore |\bafter |\bbetween |\bis |['’]s |day ))(?<hour>\d{1,2}(?= oh? ?-?\d)|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve) (?:(?<count>\d\d|ten|eleven|twelve|thirteen|fourteen|fifteen|sixteen|seventeen|eighteen|nineteen|(?:twenty|thirty|forty|fifty)(?:[- ](?:one|two|three|four|five|six|seven|eight|nine))?)|(?:oh|o)[- ](?<few>\d|one|two|three|four|five|six|seven|eight|nine))(?=\s*(?:$|[,;.!?)–-])| ?[ap]\.?m(?!\p{L})| (?:to|until|till|and|on|in|at|for|with|every|each|today|tonight|tomorrow|sharp|except|but|from|starting|beginning|through|during|before|after|\d{1,3} (?:times?|x|days?|weeks?|months?|years?)|(?:mon|tues|wednes|thurs|fri|satur|sun)days?)(?!\p{L}))/iu,
    ~r/(?<![\p{L}\p{N}:.,-])(?<count>\d{1,2}|five|ten|twenty|twenty[- ]five)(?: min(?:ute)?s?)? (?<way>past) (?<hour>\d{1,2}|\p{L}+)(?!(?! ?[ap]\.?m)[\p{L}\p{N}:])/iu,
    ~r/(?<![\p{L}\p{N}:.,-])(?<count>five|ten|twenty|twenty[- ]five) (?<way>to) (?!(?:12|twelve) ?[ap]\.?m)(?<hour>\d{1,2}|\p{L}+)(?= ?[ap]\.?m)/iu,
    ~r/(?<![\p{L}\p{N}:.,-])(?<count>\d{1,2}|five|ten|twenty|twenty[- ]five) min(?:ute)?s? (?<way>to) (?<hour>\d{1,2}|\p{L}+)(?=\s*(?:$|[,;.!?)]))/iu,
    ~r/(?:^|(?<=\bat |\bby |\buntil |\btill |\bbefore |\bafter |\bis |['’]s ))(?<count>five|ten|twenty|twenty[- ]five) (?<way>to) (?<hour>\p{L}+)(?=\s*(?:$|[,;.!?)]))/iu
  ])

  # `at twenty one thirty`
  table(:clock_words_late_minutes, [
    ~r/(?:^(?=[^,;]* (?:to|until|till|today|tonight|tomorrow|every|[ap]\.?m)(?!\p{L}))|(?<=\bat |\bby |\bfrom |\buntil |\btill |\bto |\bbefore |\bafter |\bbetween |\bis |['’]s |day ))(?<hour>(?:1[3-9]|2[0-3])(?= oh? ?-?\d)|thirteen|fourteen|fifteen|sixteen|seventeen|eighteen|nineteen|twenty(?:[- ](?:one|two|three))?) (?:(?<count>\d\d|ten|eleven|twelve|thirteen|fourteen|fifteen|sixteen|seventeen|eighteen|nineteen|(?:twenty|thirty|forty|fifty)(?:[- ](?:one|two|three|four|five|six|seven|eight|nine))?)|(?:oh|o)[- ](?<few>\d|one|two|three|four|five|six|seven|eight|nine))(?=\s*(?:$|[,;.!?)–-])| ?[ap]\.?m(?!\p{L})| (?:to|until|till|and|on|in|at|for|with|every|each|today|tonight|tomorrow|sharp|except|but|from|starting|beginning|through|during|before|after|\d{1,3} (?:times?|x|days?|weeks?|months?|years?)|(?:mon|tues|wednes|thurs|fri|satur|sun)days?)(?!\p{L}))/iu
  ])

  none(:clock_words_before_dash)
  none(:clock_words_before_count)
  none(:clock_words_before_tomorrow)

  none(:clock_words_bare_hours)
  table(:clock_words_mornings, ["morning"])
  table(:clock_words_afternoons, ["afternoon", "evening"])
  table(:clock_words_late, ["evening", "night"])
  none(:clock_words_midday)
  table(:clock_words_at_night, ["at night"])

  # Reckon.Temporal.DayQuestion

  table(:day_question_questions, [
    "what day is it",
    "what day is",
    "what day was it",
    "what day was",
    "what day will it be",
    "what date is it",
    "what date is",
    "what date was it",
    "what date was",
    "what date will it be",
    "what is the date",
    "what's the date",
    "what will the date be",
    "what was the date"
  ])

  table(:day_question_weekdays, [
    "what day of the week is it",
    "what day of the week is",
    "what day of the week will it be",
    "what day of the week was it",
    "what day of the week was",
    "what weekday is it",
    "what weekday is",
    "what weekday will it be",
    "what weekday was it",
    "which day of the week is it",
    "which weekday is it",
    "day of the week"
  ])

  # Reckon.Temporal.Holidays

  table(:holidays_everywhere, %{
    "New Year’s Day" => ["new year", "new years", "new year's", "new year's day"],
    "Epiphany" => ["epiphany"],
    "Valentine’s Day" => ["valentine's day", "valentine's"],
    "St. Patrick’s Day" => ["st. patrick's day", "saint patrick's day"],
    "Ash Wednesday" => ["ash wednesday"],
    "Good Friday" => ["good friday"],
    "Easter Sunday" => ["easter", "easter sunday"],
    "Easter Monday" => ["easter monday"],
    "Ascension Day" => ["ascension day"],
    "Pentecost" => ["pentecost", "whit sunday"],
    "Whit Monday" => ["whit monday"],
    "Halloween" => ["halloween"],
    "All Saints’ Day" => ["all saints' day"],
    "Christmas Eve" => ["christmas eve"],
    "Christmas Day" => ["christmas", "christmas day", "xmas"],
    "Boxing Day" => ["boxing day"],
    "New Year’s Eve" => ["new year's eve"]
  })

  table(:holidays_called, %{
    "thanksgiving" => "Thanksgiving Day",
    "labor day" => "Labour Day",
    "mlk day" => "Martin Luther King Jr. Day",
    "martin luther king day" => "Martin Luther King Jr. Day",
    "presidents' day" => "Washington’s Birthday",
    "president's day" => "Washington’s Birthday",
    "black friday" => "Day after Thanksgiving Day"
  })

  # Reckon.Temporal.Recurrence.Counted

  none(:counted_after_day)

  none(:counted_every)

  none(:counted_articles)

  # Reckon.Temporal.Recurrence.CountedDay

  table(:counted_day_in_words, ~w(in))

  table(:counted_day_one, ~w(a an one))

  # Reckon.Temporal.Recurrence.DayNumbers

  none(:day_numbers_follows)

  # Reckon.Temporal.Recurrence.DayParts

  table(:day_parts_parts, [
    {:morning, :morning1, ~w(morning mornings)},
    {:afternoon, :afternoon1, ~w(afternoon afternoons)},
    {:evening, :evening1, ~w(evening evenings)},
    {:night, :night1, ~w(night nights)}
  ])

  table(:day_parts_before, [~w(in the), ~w(at)])

  table(:day_parts_day, "day")

  none(:day_parts_every_before_article)
  table(:day_parts_plural, ~w(mornings afternoons evenings nights))

  table(:day_parts_every, "every")
  none(:day_parts_day_and_part)

  # Reckon.Temporal.Recurrence.Distance

  none(:days_away_contracted)
  table(:distance_one, ~w(a an one))

  # Reckon.Temporal.Recurrence.Habits

  table(:habits_every, "every")

  none(:habits_day_before_number)
  none(:habits_on_day)

  table(:habits_adjectives, %{"nightly" => {1, "day"}, "annual" => {1, "year"}})
  table(:habits_closed, ["closed", "open", "shut", "off", "work", "working"])
  table(:negated_before, ["not", "never"])
  none(:negated_after)

  table(:habits_adverbs, %{
    "daily" => {1, "day"},
    "weekly" => {1, "week"},
    "biweekly" => {2, "week"},
    "bi-weekly" => {2, "week"},
    "fortnightly" => {2, "week"},
    "monthly" => {1, "month"},
    "bimonthly" => {2, "month"},
    "quarterly" => {3, "month"},
    "annually" => {1, "year"},
    "yearly" => {1, "year"}
  })

  table(:habits_counted_workdays, [["weekdays"]])
  table(:habits_workdays, [["on", "weekdays"], ["weekdays"]])

  none(:habits_days)
  table(:habits_every_workday, ["weekday"])

  table(:habits_opening, ["on"])

  table(:habits_coming, ["next", "coming", "following"])

  table(:habits_over, ["last", "past", "previous"])

  table(:habits_times, "times")

  none(:habits_invariable)
  table(:habits_plural, ~r/s$/u)

  table(:habits_weekends, ["weekends"])

  table(:habits_weekend_days, ["Saturday", "and", "Sunday"])
  none(:habits_daily)

  # Reckon.Temporal.Recurrence.Hourly

  table(:hourly_in_a_word, %{"hourly" => {1, "hour"}, "half-hourly" => {30, "minute"}})

  # Reckon.Temporal.Recurrence.Lasting

  table(:lasting_ahead, [
    ~w(for the next),
    ~w(over the next),
    ~w(during the next),
    ~w(for),
    ~w(over)
  ])

  table(:lasting_behind, [])

  table(:lasting_one, ~w(a an one))

  table(:lasting_times, ~w(time times x))

  table(:lasting_in_a_word, %{"once" => 1, "twice" => 2, "thrice" => 3})
  none(:lasting_times_ending)

  # Reckon.Temporal.Recurrence.PeriodEnds

  none(:positions_in_month)
  table(:period_ends_first_and_last, %{1 => "first", -1 => "last"})

  table(:period_ends_day, "day")

  table(:period_ends_edges, %{"start" => 1, "beginning" => 1, "end" => -1, "ends" => -1})

  table(:period_ends_stretches, ~w(middle mid))

  none(:placed_in_period_opens)
  none(:period_ends_contracted)
  table(:period_ends_of, "of")

  table(:period_ends_bridges, ~w(of the in))

  table(:period_ends_weekend_days, ["Saturday", "and", "Sunday"])
  none(:period_ends_one_word)

  # Reckon.Temporal.Recurrence.YearDays

  table(:year_days_until, "until")
  none(:year_days_until_a_year)

  # Reckon.Temporal.Remaining

  table(:remaining_left, ~w(left remaining remain))

  table(:remaining_around, ~w(are there is do we i have in of for the))

  # Reckon.Temporal.Scanner

  none(:scanner_is)

  # Reckon.Temporal.TimeRange

  none(:time_range_day_article)

  # Reckon.Temporal.Within

  table(:within_around, ~w(are there do we i have in of during the))

  table(:within_number_of, [~w(number of), ~w(the number of)])

  table(:within_between, ["between"])

  # Reckon.Temporal.ZoneQuestion

  table(:zone_question_differences, [
    "time difference between",
    "time difference from",
    "time zone difference between",
    "difference in time between",
    "difference between",
    "hours between"
  ])

  table(:zone_question_questions, ["what time", "what's the time"])

  table(
    :zone_question_around,
    ~w(what what's time is it it's its in at when if the then , will be local)
  )

  # Reckon.Tokenizer.AroundAmounts

  table(:around_amounts_between, [
    {["among", "between"], :divide, :number, ["people", "friends", "of us", "persons"]},
    {["among", "between"], :divide, :number, :last},
    {[""], :divide, :number, ["ways", "equal parts"]},
    {["for"], :divide, :number, ["people per person", "people per head", "people a head"]},
    {["with", "with a", "at", "at a", "less a", ""], :minus, :percentage,
     ["off", "discount", "reduction"]},
    {["with", "with a", "plus a", "and a", "and", ""], :plus, :percentage,
     ["tip", "surcharge", "markup", "service charge", "service"]},
    {["increased by", "raised by", "marked up by", "plus a tip of", "plus tip of", "up"], :plus,
     :percentage, []},
    {[
       "decreased by",
       "reduced by",
       "lowered by",
       "marked down by",
       "discounted by",
       "with a discount of",
       "down"
     ], :minus, :percentage, []},
    {[
       "each for",
       "apiece for",
       "per person for",
       "a person for",
       "per head for",
       "a head for",
       "pp for",
       "each times",
       "each x"
     ], :times, :number, []}
  ])

  table(:around_amounts_shared, [
    "split",
    "split in",
    "split into",
    "cut in",
    "cut into",
    "divided in",
    "divided into",
    "split between",
    "split among",
    "split by",
    "split equally between",
    "split equally among",
    "split evenly between",
    "split evenly among",
    "shared",
    "shared by",
    "shared between",
    "shared among",
    "shared equally between",
    "shared equally among",
    "divided",
    "divided between",
    "divided among",
    "divided equally between",
    "divided equally among"
  ])

  table(:around_amounts_before, %{
    "half off" => {1, 2},
    "half price" => {1, 2},
    "half price on" => {1, 2},
    "half the price of" => {1, 2},
    "a third off" => {2, 3},
    "one third off" => {2, 3},
    "a quarter off" => {3, 4},
    "one quarter off" => {3, 4},
    "time and a half on" => {3, 2},
    "time and a half at" => {3, 2},
    "time and a half of" => {3, 2},
    "double time on" => {2, 1},
    "double time at" => {2, 1}
  })

  table(:around_amounts_after_amount, %{
    "half off" => {1, 2},
    "in half" => {1, 2},
    "split in half" => {1, 2},
    "cut in half" => {1, 2},
    "half price" => {1, 2},
    "at half price" => {1, 2},
    "for half price" => {1, 2},
    "a third off" => {2, 3},
    "a quarter off" => {3, 4},
    "halved" => {1, 2},
    "doubled" => {2, 1},
    "tripled" => {3, 1},
    "trebled" => {3, 1},
    "quadrupled" => {4, 1}
  })

  table(:around_amounts_portions, ~w(
      tip gratuity tax commission royalty fee interest deposit discount reduction rebate
      surcharge markup
    ))

  table(:around_amounts_unclear, ["save"])
  none(:around_amounts_each_for)

  # Reckon.Tokenizer.BareDays

  table(:bare_days_articles, %{
    after: [],
    opens: ["the"],
    leads: ~w(on by until till from to since before after between due is and -)
  })

  none(:bare_days_sides)

  table(:bare_days_joins, ~w(and))

  table(:bare_days_hours, ~w(at from between until till))

  table(:bare_days_asked, ["a"])

  table(:bare_days_workdays, ~w(workday weekday working business))

  # Reckon.Tokenizer.BesideDays

  table(:beside_days_beside, %{
    "eve of" => {1, :before},
    "day following" => {1, :after},
    "day preceding" => {1, :before}
  })

  table(:beside_days_sides, %{before: ["before"], after: ["after"]})

  table(:beside_days_counted_from, [
    "starting",
    "starting on",
    "starting from",
    "beginning",
    "beginning on",
    "counting from"
  ])

  none(:beside_days_articles)

  # Reckon.Tokenizer.Bookings

  table(:bookings_for, "for")

  table(:bookings_on, ["on"])

  # Reckon.Tokenizer.DayRanges

  table(
    :day_ranges_month_first,
    ~r/(?<![\p{L}\p{N}])(?<month>\p{L}{3,9})\.? (?<first>\d{1,2})(?:st|nd|rd|th)?(?: ?[-–—] ?| (?:to|through|thru|until|till) (?:the )?)(?<last>\d{1,2})(?:st|nd|rd|th)?(?=\s*(?:$|[?!;)]|,(?!\d)|\.(?!\d)|\d{4}(?!\d)|(?:in(?! the (?:morning|afternoon|evening))|minus|plus|without|excluding)(?!\p{L})))/iu
  )

  table(
    :day_ranges_between_month_first,
    ~r/(?<![\p{L}\p{N}])between (?<month>\p{L}{3,9})\.? (?<first>\d{1,2})(?:st|nd|rd|th)? and (?:the )?(?<last>\d{1,2})(?:st|nd|rd|th)?(?=\s*(?:$|[?!;)]|,(?!\d)|\.(?!\d)|\d{4}(?!\d)))/iu
  )

  table(:day_ranges_month_last, [
    ~r/(?<![\p{L}\p{N}.,:\/-])(?<first>\d{1,2})(?:st|nd|rd|th)?(?: ?[-–—] ?| (?:to|through|until|till) (?:the )?)(?<last>\d{1,2})(?:st|nd|rd|th)? (?:of )?(?<month>\p{L}{3,9})(?!\p{L})/iu,
    ~r/(?<![\p{L}\p{N}])between (?:the )?(?<first>\d{1,2})(?:st|nd|rd|th)? and (?:the )?(?<last>\d{1,2})(?:st|nd|rd|th)? (?:of )?(?<month>\p{L}{3,9})(?!\p{L})/iu
  ])

  none(:decade_years)
  none(:decade_ending)
  none(:decade_links)
  table(:day_ranges_to, " to ")

  # What stands between a day and its month.
  table(:day_ranges_written, " ")

  # What is written with the first day, `1st`, `1.` and `1er`.
  table(:day_ranges_ending, ~r/^(?:st|nd|rd|th)/i)

  # Reckon.Tokenizer.EverydayUnits

  none(:every_other)
  table(:everyday_units_for, ~w(for over during))

  table(:everyday_units_asking, [
    ["is", "how", "many"],
    ["equals", "how", "many"],
    ["are", "how", "many"],
    ["=", "how", "many"],
    ["=", "?"],
    ["is", "what", "in"],
    ["into"]
  ])

  table(:everyday_units_unknown, [])

  # What makes the horsepower the metric one.
  table(:everyday_units_metric, ~w(metric Metric))

  # The unit whose second number is of a smaller one, `11 stone 4`.
  table(:everyday_units_stones, ~w(stone st))
  none(:everyday_units_at_speed)

  # Reckon.Tokenizer.WeekHours

  table(:week_hours_of, ~w(office opening business shop store visiting trading reception))

  table(:week_hours, %{
    days:
      ~r/(?<![\p{L}\p{N}])(?:every day |daily |every )?(?:from )?(\p{L}+)\.?(?: ?[-–—] ?| to | through | thru )(\p{L}+)\.?(?!\p{L})/iu,
    hours:
      ~r/^,? (?:from |between |at )?\d{1,2}(?::\d\d| ?[ap]\.?m(?!\p{L})| ?(?:[-–—]|to|until|till|and) ?\d)|^,? at \d|^,? (?:before|after) \d|^,? (?:in the )?(?:mornings|afternoons|evenings|nights)(?!\p{L})/iu,
    # `Tuesday and Thursday 6-7pm`
    list:
      ~r/(?<![\p{L}\p{N}\-–])(?:on )?(?:Mon(?:day)?|Tue(?:s(?:day)?)?|Wed(?:nesday)?|Thu(?:r?s(?:day)?)?|Fri(?:day)?|Sat(?:urday)?|Sun(?:day)?)\.?(?:(?:, and |, ?| and | ?& ?|\/)(?:Mon(?:day)?|Tue(?:s(?:day)?)?|Wed(?:nesday)?|Thu(?:r?s(?:day)?)?|Fri(?:day)?|Sat(?:urday)?|Sun(?:day)?)(?!\p{L})\.?)+(?=,? (?:(?:from )?\d{1,2}(?::\d\d)?(?: ?[ap]\.?m\.?)?(?: ?[-–—] ?| to | till | until )\d{1,2}(?::\d\d)?(?: ?[ap]\.?m\.?(?!\p{L}))?(?![\d:]| ?[%€$£\/]| (?!(?:until|till|from|starting|except|in|for|at|through|every)(?!\p{L}))\p{L})|between \d{1,2}(?::\d\d)?(?: ?[ap]\.?m\.?)? and \d))/iu,
    name: ~r/\p{L}+/u,
    also: " and ",
    names: ~w(Monday Tuesday Wednesday Thursday Friday Saturday Sunday),
    every: "every ",
    to: " to ",
    until: " to "
  })

  # Reckon.Tokenizer.LeadingWords

  none(:genitive_periods)

  table(:leading_subjects, ~w(meeting meetings call standup))

  # Reckon.Tokenizer.ShortNames

  table(:short_names, [
    # `between nine & half past five`
    {~r/(?<!\p{L})between [\p{L}\d:]+(?: [\p{L}\d:]+){0,3} \K&(?= )/iu, %{"&" => "and"}},
    # `every Mon`
    {~r/(?<![\p{L}\p{N}\-–])(?:Mon|Tues?|Wed|Thu(?:rs?)?|Fri)\.?(?!\p{L})/u,
     %{
       "mon" => "Monday",
       "tue" => "Tuesday",
       "tues" => "Tuesday",
       "wed" => "Wednesday",
       "thu" => "Thursday",
       "thur" => "Thursday",
       "thurs" => "Thursday",
       "fri" => "Friday"
     }},
    # `every Sat`, and neither `Sun 5 hours` nor `Sat down`
    {~r/(?<=every |each |next |last |this |first |second |third |fourth |on |until |till |and |or |by |to |from |, |\/)(?:Sat|Sun)(?!\p{L})|(?<![\p{L}\p{N}\-–])(?:Sat|Sun)(?=,? ?(?:and|&|or|\/|-|–|to|at|mornings?|afternoons?|evenings?|nights?|\d)(?!\p{Ll})| ?, (?:Mon|Tue|Wed|Thu|Fri|Sat|Sun))/u,
     %{
       "sat" => "Saturday",
       "sun" => "Sunday"
     }},
    # `until Dec`
    {~r/(?<=\bin |until |till |from |since |by |before |after |every |each |next |last |this |of |to |and |on |\d |\dst |\dnd |\drd |\dth )(?:Jan|Feb|Apr|Jun|Jul|Aug|Sept?|Oct|Nov|Dec)\.?(?!\p{L})|(?<![\p{L}\p{N}\-–])(?:Jan|Feb|Apr|Jun|Jul|Aug|Sept?|Oct|Nov|Dec)\.?(?= \d)/u,
     %{
       "jan" => "January",
       "feb" => "February",
       "apr" => "April",
       "jun" => "June",
       "jul" => "July",
       "aug" => "August",
       "sep" => "September",
       "sept" => "September",
       "oct" => "October",
       "nov" => "November",
       "dec" => "December"
     }}
  ])

  # Reckon.Tokenizer.Rephrased

  table(:rephrased, [
    # `from the 3rd to the 5th` is the days, where `from the 3rd` alone begins a repeat
    {~r/^\s*from (?:the )?(\d{1,2}(?:st|nd|rd|th)) (?:to|until|till|through) (?:the )?(\d{1,2}(?:st|nd|rd|th))(?=\s*[.!?]?$)/iu,
     "the \\1 to the \\2"},
    # `end of q3`, whose capital a reader leaves out
    {~r/(?<!\p{L})(?:(?:end|start|beginning|middle|half|month|day|week|rest) of|in|during|until|till|by|before|after|this|next|last|since)\K q(?=[1-4](?![\p{L}\p{N}]))/iu,
     " Q"},
    # `twenty-five euros & ten cents`
    {~r/(?<=\p{L}) & (?=(?:\p{L}+(?:-\p{L}+)?|\d{1,2}) (?:cents?|pence|pennies)(?!\p{L}))/iu,
     " and "},
    # `June 5th & 6th`
    {~r/(?<![\p{L}\d.,$£€])(?:(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)\p{L}*\.? )\d{1,2}(?:st|nd|rd|th)?\K ?& ?(?=\d{1,2}(?:st|nd|rd|th)?(?![\p{L}\d:.%]))/iu,
     " and "},
    {~r/(?<![\p{L}\d.,$£€])\d{1,2}(?:st|nd|rd|th)?\K ?& ?(?=\d{1,2}(?:st|nd|rd|th)? (?:of )?(?:Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec))/iu,
     " and "},
    # `Friday 3 weeks ago`
    {~r/(?<!\p{L})((?:Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day),? (\d+|a|one|two|three|four|five|six) (weeks?) ago(?!\p{L})/iu,
     "\\2 \\3 ago on \\1"},
    # `Saturday 10ish`
    {~r/(?<!\p{L})(?:around |about )?(?<![\d:])(\d{1,2})[- ]?ish(?= (?:tomorrow|today|tonight|(?:on )?\p{L}+day)(?!\p{L}))/iu,
     "\\1:00"},
    {~r/(?<=day|tomorrow|today) (\d{1,2}(?::\d\d)?)[- ]?ish(?!\p{L})/iu, " at \\1"},
    {~r/(?<!day |tomorrow |today )(?<![\d:])(\d{1,2}(?::\d\d)?)[- ]?ish(?!\p{L}| (?:tomorrow|today|tonight|(?:on )?\p{L}+day))/iu,
     "\\1"},
    # `weekend 9-17`
    {~r/^\s*(?:(?!(?:this|next|last|coming|following|the|every|each|all|per|a|on|at|over|past|previous)(?!\p{L}))\p{L}+ )?\K(?:on )?(?:weekend)(?= (?:from )?\d{1,2}(?::\d\d|h|h\d\d)?(?: ?[-–—] ?| (?:to) )\d)/iu,
     "every weekend"},
    {~r/^\s*(?:(?!(?:this|next|last|coming|following|the|every|each|all|per|a|on|at|over|past|previous)(?!\p{L}))\p{L}+ )?\K(?:week ?days?)(?= (?:from )?\d{1,2}(?::\d\d|h|h\d\d)?(?: ?[-–—] ?| (?:to) )\d)/iu,
     "every weekday"},
    # `Monday morning 9` and `tonight 7`
    {~r/(?<!\p{L})(?:(?:(?:Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day|tomorrow|this|yesterday) (?:morning|afternoon|evening|night)|tonight)\K (?=\d{1,2}\s*(?:$|[,;!?]))/iu,
     " at "},
    # `every 2 hours from 8 to 18`
    {~r/(?<!\p{L})every (?:\d+ |\p{L}+ )?(?:hours?|minutes?|mins?),? \K(?:from |between )?((?:[7-9]|1\d|2[0-4]))(?: ?[-–—] ?| to | until | and )([1-6])(?=\s*(?:$|[,;!?]))/iu,
     "from \\1:00 to \\2 pm"},
    {~r/(?<!\p{L})every (?:\d+ |\p{L}+ )?(?:hours?|minutes?|mins?),? \K(?:from |between )?(\d{1,2})(?: ?[-–—] ?| to | until | and )([7-9]|1\d|2[0-4])(?=\s*(?:$|[,;!?]))/iu,
     "from \\1:00 to \\2:00"},
    # `lunch 12-1`, which is no difference, and whose one is after noon
    {~r/^\s*(?:\p{L}+ )?(?:dinner|lunch|brunch|breakfast|drinks|meeting|call|appointment|party|class|shift) (?:from )?((?:[01]?\d|2[0-4]))(?: ?[-–—] ?| to | until | till )((?:[01]?\d|2[0-4]))(?=\s*(?:$|[;!?]|[,.](?!\d))| (?:with|in|at the|and) )/iu,
     "\\1:00 to \\+2:00"},
    # `2 pills twice a day` is four of them.
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!and )[\p{L}€$£]+){0,2} (?:twice|once|\S+ times) \K(?:daily)(?!\p{L})/iu,
     "per day"},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!and )[\p{L}€$£]+){0,2} (?:twice|once|\S+ times) \K(?:weekly)(?!\p{L})/iu,
     "per week"},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!and )[\p{L}€$£]+){0,2} (?:twice|once|\S+ times) \K(?:monthly)(?!\p{L})/iu,
     "per month"},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!and )[\p{L}€$£]+){0,2}\K twice (?=(?:(?:a|per|each) (?:day|week|month|year)|daily|weekly|monthly)(?!\p{L}))/iu,
     " * 2 "},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!and )[\p{L}€$£]+){0,2}\K (\d{1,2}|two|three|four|five|six) times (?=(?:(?:a|per|each) (?:day|week|month|year)|daily|weekly|monthly)(?!\p{L}))/iu,
     " * \\1 "},
    {~r/^\s*(?:\p{L}+ )?[$€£]?\d[\d.,]*(?: ?(?!and )[\p{L}€$£]+){0,2}\K once (?=(?:(?:a|per|each) (?:day|week|month|year)|daily|weekly|monthly)(?!\p{L}))/iu,
     " * 1 "},
    # `seven tonight` and `dinner 7 tomorrow evening`
    {~r/^\s*(?:(?:dinner|lunch|brunch|breakfast|drinks|party|meeting|call) )?\K(?=(?:half |quarter (?:past|to) )?(?:\d{1,2}|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve) (?:tonight|this (?:morning|afternoon|evening)|(?:tomorrow|yesterday|(?:Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day) (?:morning|afternoon|evening|night))(?!\p{L}))/iu,
     "at "},
    # `one hundred & five`
    {~r/(?<=hundred|thousand|million) & (?=\p{L})/iu, " and "},
    # `net 30 from June 5`
    {~r/(?<!\p{L})net (10|14|15|30|45|60|90) (?=(?:from|after) )/iu, "\\1 days "},
    # `3 for 2 at $4 each`
    {~r/^\s*\K\d{1,2} for (\d{1,2})(?= at [^ ]+ each)/iu, "\\1"},
    # `300 rpm` and `24 fps`
    {~r/(?<=\d) ?(?:bpm|rpm)(?![\p{L}\d])/iu, "/min"},
    {~r/(?<=\d) ?fps(?![\p{L}\d])/iu, "/s"},
    # `Mondays & Wednesdays`, and `the 5 & 10`
    {~r/(?:Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)days\K ?& ?(?=(?:Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)days(?!\p{L}))/iu,
     " and "},
    {~r/(?<!\p{L})the \d{1,2}(?:st|nd|rd|th)?\K ?& ?(?=(?:the )?\d{1,2}(?:st|nd|rd|th)?(?![\d\p{L}.:]))/iu,
     " and "},
    # `dinner for 4 on Friday`
    {~r/^\s*(?:\p{L}+ )?(?:dinner|lunch|breakfast|brunch|supper|party|table|booking|reservation|room|drinks|reception|picnic)\K (?:for|of) (?:\d{1,2}|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|twenty)(?=,? (?:on|at|from|this|next|today|tomorrow|tonight|Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday)(?!\p{L}))/iu,
     ""},
    # `between 9 and 10pm`
    {~r/(?<!\p{L})between ((?:at )?\d{1,2}(?::[0-5]\d)?)(?: o'clock)? (?:and|&) (?=\d{1,2}(?::[0-5]\d)?\s?[ap]\.?m(?!\p{L}))/iu,
     "from \\1 to "},
    # `one to 100`
    {~r/(?<!\p{L})(?:one|1) to (?=(?:\d+|ten|twenty|fifty|a hundred|one hundred)\s*$)/iu,
     "1 to "},
    # `yearly cost of $9.99/month`
    {~r/^\s*(?:\p{L}+ ){0,2}(?:yearly|annual) [^\d\n]*\d[\d.,]*\s*(?:euros?|dollars?|pounds?|€|[$]|£|[A-Z]{3})?\s*(?:[\/]|an? |per )(?:month|week|day|quarter)\K\s*$/iu,
     " per year"},
    {~r/^\s*(?:\p{L}+ ){0,2}(?:monthly) [^\d\n]*\d[\d.,]*\s*(?:euros?|dollars?|pounds?|€|[$]|£|[A-Z]{3})?\s*(?:[\/]|an? |per )(?:year|week|day|quarter)\K\s*$/iu,
     " per month"},
    {~r/^\s*(?:\p{L}+ ){0,2}(?:weekly) [^\d\n]*\d[\d.,]*\s*(?:euros?|dollars?|pounds?|€|[$]|£|[A-Z]{3})?\s*(?:[\/]|an? |per )(?:year|month|day|quarter)\K\s*$/iu,
     " per week"},
    # `180c in f`, which is no money.
    {~r/(?<=\d)(?: ?)c(?= (?:in|to|as) f(?!\p{L}))/u, " °C"},
    {~r/(?<=\d)(?: ?)f(?= (?:in|to|as) c(?!\p{L}))/u, " °F"},
    # `sunset in la` and `5pm est`, which are codes with their capitals.
    {~r/(?<=\bin )la(?=\s*(?:$|[?,)]| in | time))/u, "LA"},
    {~r/(?<=\bin )nyc(?=\s*(?:$|[?,)]| in | time))/u, "NYC"},
    {~r/(?<=\bin )sf(?=\s*(?:$|[?,)]| in | time))/u, "SF"},
    {~r/(?<=\bin )dc(?=\s*(?:$|[?,)]| in | time))/u, "DC"},
    {~r/(?:(?<=\b[ap]m |:\d\d )|(?<=\bin |\bto ))est(?=\s*(?:$|[?,)]| in | to ))/u, "EST"},
    {~r/(?:(?<=\b[ap]m |:\d\d )|(?<=\bin |\bto ))edt(?=\s*(?:$|[?,)]| in | to ))/u, "EDT"},
    {~r/(?:(?<=\b[ap]m |:\d\d )|(?<=\bin |\bto ))cst(?=\s*(?:$|[?,)]| in | to ))/u, "CST"},
    {~r/(?:(?<=\b[ap]m |:\d\d )|(?<=\bin |\bto ))cdt(?=\s*(?:$|[?,)]| in | to ))/u, "CDT"},
    {~r/(?:(?<=\b[ap]m |:\d\d )|(?<=\bin |\bto ))mst(?=\s*(?:$|[?,)]| in | to ))/u, "MST"},
    {~r/(?:(?<=\b[ap]m |:\d\d )|(?<=\bin |\bto ))mdt(?=\s*(?:$|[?,)]| in | to ))/u, "MDT"},
    {~r/(?:(?<=\b[ap]m |:\d\d )|(?<=\bin |\bto ))pst(?=\s*(?:$|[?,)]| in | to ))/u, "PST"},
    {~r/(?:(?<=\b[ap]m |:\d\d )|(?<=\bin |\bto ))pdt(?=\s*(?:$|[?,)]| in | to ))/u, "PDT"},
    {~r/(?:(?<=\b[ap]m |:\d\d )|(?<=\bin |\bto ))gmt(?=\s*(?:$|[?,)]| in | to ))/u, "GMT"},
    {~r/(?:(?<=\b[ap]m |:\d\d )|(?<=\bin |\bto ))utc(?=\s*(?:$|[?,)]| in | to ))/u, "UTC"},
    {~r/(?:(?<=\b[ap]m |:\d\d )|(?<=\bin |\bto ))bst(?=\s*(?:$|[?,)]| in | to ))/u, "BST"},
    {~r/(?:(?<=\b[ap]m |:\d\d )|(?<=\bin |\bto ))cet(?=\s*(?:$|[?,)]| in | to ))/u, "CET"},
    {~r/(?:(?<=\b[ap]m |:\d\d )|(?<=\bin |\bto ))jfk(?=\s*(?:$|[?,)]| in | to ))/u, "JFK"},
    # `office hours Tue 2-4pm` and `opening hours 9 to 5`, which are no length.
    {~r/(?<!\p{L})(?:office|opening|business|shop|store|visiting|trading|reception)\K hours:?(?= (?:on|from|every|daily|weekdays|weekends|(?:Mon|Tue|Wed|Thu|Fri|Sat|Sun)\p{L}*)(?!\p{L}))/iu,
     ""},
    {~r/^\s*(?:office|opening|business|shop|store|visiting|trading|reception) hours:? (?=\d)/iu,
     ""},
    {~r/^\s*(?:office|opening|business|shop|store|visiting|trading|reception) hours:? \d{1,2}\K ?[-–—] ?(?=\d{1,2}\s*$)/iu,
     " to "},
    # `Monday/Wednesday`, with the names in full by now.
    {~r/(?<=Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday)\/(?=(?:Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday)(?!\p{L}))/iu,
     ", "},
    # `root 16`, and not `root 2 plants`.
    {~r/^\s*\Kroot(?= \d+(?:\.\d+)?\s*(?:$|[-+*\/=)]))/iu, "square root of"},
    # `nine thirty in the evening` is an hour without its `at`.
    {~r/(?<![\p{L}\d:.,-])(?<!at |past |to |from |until |till |before |after |by |and |between )(?=(?:one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve) (?:fifteen|thirty|forty[- ]five) (?:in the (?:morning|afternoon|evening)|at night)(?!\p{L}))/iu,
     "at "},
    # `on Monday evenings` and `at 9 Monday evenings` are of every week.
    {~r/(?:(?<!\p{L})on |(?<=:\d\d )|(?<=at \d )|(?<=at \d\d ))(?=(?:weekday|weekend|(?:Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday)(?:(?:,| and| &) (?:Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday))*) (?:mornings|afternoons|evenings|nights)(?!\p{L}))/iu,
     "every "},
    {~r/(?<!\p{L})on the (?=weekends(?!\p{L}))/iu, "on "},
    # The hour of `every Monday at nine 3 times`, apart from what ends the repeat.
    {~r/(?<!\p{L})(?:at|and|to|until|before|after|from|between) (?:one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|thirteen|fourteen|fifteen|sixteen|seventeen|eighteen|nineteen|twenty|thirty|forty|fifty|oh|o)(?:[ -](?:one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve|thirteen|fourteen|fifteen|sixteen|seventeen|eighteen|nineteen|twenty|thirty|forty|fifty|oh|o))*(?<! )\K (?=(?:(?:\d{1,3}|two|three|four|five|six|eight|ten|twelve) (?:times?|x|days?|weeks?|months?|years?)|except|but not|from|starting|beginning|through|during|for \d)(?!\p{L}))/iu,
     ", "},
    # `in the evening of June 5`
    {~r/^\s*\Kin the (?=(?:morning|afternoon|evening) (?:of|on) )/iu, ""},
    # `late afternoon` is a part of the afternoon.
    {~r/(?<!\p{L})(?:early|late|mid)[- ](?=(?:mornings?|afternoons?|evenings?)(?!\p{L}))/iu, ""},
    {~r/(?<!\p{L})(?:late|early) (?=(?:at|in the) (?:night|morning|afternoon|evening)(?!\p{L}))/iu,
     ""},
    {~r/(?<!\p{L})solar noon(?!\p{L})/iu, "solar transit"},
    {~r/^\s*\K(?:what(?:['’]s| is) the time|what time is it)(?: now)?(?=\s*\??\s*$)/iu, "now"}
  ])

  # Reckon.Tokenizer.HourOrNow

  none(:hour_or_now)

  # Reckon.Tokenizer.Factorials

  table(:factorials_names, "factorial")

  # Reckon.Tokenizer.FromDay

  none(:from_day_in)
  none(:from_day_in_year)
  none(:from_day_from_now)

  # What may open the line before a weekday that is a week further.
  table(:from_day_openings, ~w(the The))

  # The words after a weekday that is a week further, `Monday after next`.
  table(:from_day_week_further, %{
    {:after, "next"} => {:next, :plus},
    {:before, "last"} => {:last, :minus}
  })

  none(:from_day_week_prefixes)

  # The words for the last but one, and the one word for it.
  table(
    :from_day_next_to_last,
    {[["second", "to", "last"], ["next", "to", "last"]], "penultimate"}
  )

  # The word between a day and the weeks after it, `Friday in 2 weeks`.
  table(:from_day_weeks_in, ~w(in))
  none(:from_day_articles)
  none(:from_day_inside)
  none(:from_day_ago)
  none(:from_day_weeks)

  # Reckon.Tokenizer.HalvedMonths

  table(:halved_months_parts, ~w(half third fortnight))

  table(:halved_months_positions, ~w(first second last latter middle other))

  # Reckon.Tokenizer.HolidayNames

  table(:holiday_names_in_year, ["in"])

  table(
    :holiday_names_follows,
    ~w(and or last next this of in is was falls on at will it for each every a holiday between from
      morning afternoon evening night minus plus)
  )

  # Reckon.Tokenizer.Moments

  table(:moments_at, ~w(at))

  none(:moments_hour_articles)
  none(:moments_hour_of_day)
  table(:moments_on, ~w(on))
  none(:moments_middle_articles)
  none(:moments_tomorrow)

  # Reckon.Tokenizer.MoneyPeriods

  none(:money_periods_each)

  none(:money_periods_times)

  table(:money_periods_articles, ~w(a an one))

  # Reckon.Tokenizer.MonthDaySpans

  table(
    :month_day_spans_spans,
    ~r/(?<!\p{L})(?:every|each) month(?<span> (?:from|between) the (?<first>\d{1,2})(?:st|nd|rd|th)? (?:to|through|until|till|and) the (?<last>\d{1,2})(?:st|nd|rd|th)?)(?!\d)/iu
  )

  # Reckon.Tokenizer.OperatorWords

  table(:operator_words_signs, ["negative"])

  table(:operator_words_articles, ~w(a an the my our about roughly around))

  # Reckon.Tokenizer.OutOf

  table(:out_of_words, [["out", "of"], ["of"]])
  none(:out_of_by)

  # Reckon.Tokenizer.PartsOfDay

  table(:parts_of_day_named, %{"tonight" => {0, :night}})

  table(:parts_of_day_this, ~w(this))

  table(:parts_of_day_last_night, [~w(last night)])

  table(:parts_of_day_of, ~w(of on))

  table(:parts_of_day_articles, ~w(the))

  table(:parts_of_day_beside, [{~w(after), :after}, {~w(before), :before}])
  none(:parts_of_day_compound)

  # The words for before that lead from one part of a day to another.
  table(:parts_of_day_up_to, ~w(until Until till Till))

  # Reckon.Tokenizer.PerThing

  table(:per_thing_joining, ~w(for times x × * ·))

  # Reckon.Tokenizer.PeriodEdges

  table(:period_edges_edges, %{"start" => 1, "beginning" => 1, "end" => -1})

  table(:period_edges_stretches, %{
    "early" => :early,
    "mid" => :middle,
    "middle" => :middle,
    "late" => :late
  })

  table(:period_edges_one_word, %{
    "month-end" => {:month, -1},
    "quarter-end" => {:quarter, -1},
    "year-end" => {:year, -1}
  })

  table(:period_edges_after_words, "after")

  # The word for the end of a period that comes after it, `month end`.
  table(:period_edges_after_unit, ~w(end))

  # Reckon.Tokenizer.PeriodParts

  table(:period_parts_bridges, ~w(of in the))

  table(:period_parts_quarters, ["Q"])
  none(:period_parts_week_of_month)
  none(:period_parts_calendar_weeks)

  # Reckon.Tokenizer.Places

  table(
    :places_questions,
    {~w(what what's what’s whats is the current local time it now right), ~w(time)}
  )

  # Reckon.Tokenizer.Remainders

  table(:remainders_before, "remainder")

  # Reckon.Tokenizer.SaidLengths

  table(:said_lengths_plus, ["plus"])
  table(:said_lengths_times, ["times"])
  table(:said_lengths_divided, ["divided by"])
  table(:said_lengths_into, ["in", "to", "as"])

  table(:said_lengths_units, [
    "minutes",
    "minute",
    "mins",
    "min",
    "seconds",
    "second",
    "hours",
    "hour"
  ])

  table(:said_lengths_per, ["per", "a", "an"])

  table(:said_lengths_distances, [
    "km",
    "mi",
    "mile",
    "miles",
    "kilometer",
    "kilometers",
    "kilometre",
    "kilometres"
  ])

  table(:said_lengths_lengths, [
    {~r/(?<![\p{L}\p{N}])(?:three|3)[ -]quarters of an hour(?!\p{L})/iu, "45 minutes"},
    {~r/(?<![\p{L}\p{N}])(?:(?:a|one|1) )?quarter of an hour(?!\p{L})/iu, "15 minutes"},
    {~r/(?<=\d)-(?=(?:hour|minute|day|week|month|night|mile|km)\s+\p{L})/iu, " "}
  ])

  # Reckon.Tokenizer.SaidWith

  table(:said_with_each_of, ["of"])

  table(:said_with_for, "for")

  table(:said_with_off, ~w(off discount))

  table(:said_with_breaks, ~w(break lunch))

  # Reckon.Tokenizer.Sentence

  table(:sentence_numbered, true)

  # What a capital A stands for as the first word of a sentence.
  table(:sentence_small_a, "a")

  # Reckon.Tokenizer.SeveralPlaces

  table(
    :several_places_asks_time,
    ~r/^(?:what time is it|what(?:'s| is) the time|(?:current |local )?time|now) in$/iu
  )

  # Reckon.Tokenizer.SeveralPrices

  table(:several_prices_together, "for")

  table(:several_prices_each, ~w(each apiece))

  table(:several_prices_apart, ~w(
      between difference or versus vs each apiece per was were now instead before after not
      change refund refunded credit budget limit balance deposit salary income wage wages pay
      earn earned earnings savings saved save spent paid owe owed owes left reduced down up
      from cheaper dearer minus less except without of off worth
    ))

  table(:several_prices_more, ~w(tip gratuity service surcharge markup))

  table(:several_prices_less, ~w(discount reduction rebate))

  table(:several_prices_with, ~w(with plus))

  # Reckon.Tokenizer.ShortDates

  table(:short_dates_months, %{"sep" => "September", "sept" => "September"})

  table(:short_dates_after_day, ~r/(?<=\d )(\p{L}{3,4})(?![\p{L}\p{N}])\.?/iu)
  none(:short_dates_month_names)
  none(:short_dates_weekdays)

  # Reckon.Tokenizer.SmallChange

  table(:small_change_hundredths, %{
    "cent" => ~w(USD EUR AUD CAD NZD SGD HKD)a,
    "cents" => ~w(USD EUR AUD CAD NZD SGD HKD)a,
    "penny" => [:GBP],
    "pennies" => [:GBP],
    "pence" => [:GBP],
    "p" => [:GBP]
  })

  # Reckon.Tokenizer.Spelled

  table(
    :spelled_shared_by,
    ~r/(?:(?<!\p{L})(?:split|divided|shared|cut)\s+(?:\p{L}+\s+|\p{Sc}\d[\d.,]*\s+)?(?:into|in|by|between|among)|[\d€]\s*(?:between|among))\s+$/iu
  )

  # A thousand of money, `$5 grand`.
  table(:small_change_thousands, ~w(grand))

  # Everyday names of money, and the currencies that each may be.
  table(:small_change_everyday, %{
    "buck" => [:USD, :AUD, :CAD, :NZD, :SGD, :HKD],
    "bucks" => [:USD, :AUD, :CAD, :NZD, :SGD, :HKD],
    "quid" => [:GBP]
  })

  table(:spelled_ways_next, ~r/^\s+(?:ways|equal ways)(?!\p{L})/iu)
  none(:spelled_clock_before)
  none(:spelled_half_to)
  none(:spelled_hundreds)

  table(
    :spelled_between,
    ~w(of on off at for in to until after from before by with without over or and as)
  )

  # Reckon.Tokenizer.SpokenSums

  table(:spoken_sums_before, %{
    "double" => 2,
    "twice" => 2,
    "twice as much as" => 2,
    "triple" => 3,
    "treble" => 3,
    "thrice" => 3,
    "quadruple" => 4,
    "square root of" => :root,
    "root of" => :root,
    "square of" => {:power, 2},
    "cube of" => {:power, 3},
    "sqrt" => :root,
    "√" => :root
  })

  table(:spoken_sums_after_number, %{"squared" => {:power, 2}, "cubed" => {:power, 3}})

  table(:spoken_sums_verbs, [
    {~w(split divide share splitting divided cut), ~w(between among by into in), :divide},
    {~w(increase raise), ~w(by), :plus},
    {~w(decrease reduce lower), ~w(by), :minus}
  ])

  table(:spoken_sums_unanswered, [
    "what day of the year",
    "which day of the year",
    "day of year",
    "week number",
    "what week number",
    "leap year",
    "plus or minus",
    "sin",
    "cos",
    "tan",
    "sine",
    "cosine",
    "tangent",
    "absolute value",
    "ln",
    "choose",
    "cube root",
    "logarithm",
    "log",
    "as a decimal",
    "as decimal",
    "as a fraction"
  ])

  table(:spoken_sums_unasked, ["what week", "which week"])

  table(
    :spoken_sums_holidays,
    ~w(christmas easter thanksgiving halloween hanukkah ramadan diwali passover)
  )

  table(:spoken_sums_left_over, ~w(left remaining))

  # Reckon.Tokenizer.TimesThere

  table(:times_there_there, ~w(in at))

  # Reckon.Tokenizer.ToldSums

  table(:told_sums_told, [
    {~w(add), ~w(to and), :plus},
    {~w(subtract take deduct), ~w(from), {:turned, :minus}},
    {~w(multiply), ~w(by with and), :times},
    {~w(divide split), ~w(by), :divide}
  ])

  table(:spoken_sums_plus_minus, {~w(plus), ~w(minus)})

  # The article of a decade in two digits, `the 80s`.
  table(:spoken_sums_decade_articles, ~w(the The))
  none(:spoken_sums_there_is_left)

  table(:told_sums_compared, %{
    "more than" => :plus,
    "less than" => :minus,
    "fewer than" => :minus
  })

  # Reckon.Trip

  none(:trip_counted_from)

  # Reckon.Tokenizer.UnreadSums

  table(:unread_sums_rounding, ~w(round rounded))

  table(:unread_sums_halves, ~w(half))

  table(:unread_sums_over, ~w(over by))

  table(:unread_periods_yearly, ~w(yearly annually quarterly monthly fortnightly biweekly weekly))
  table(:unread_sums_added, ~w(plus minus))

  table(:unread_sums_in_price, [])

  table(:unread_sums_growing, ~w(double triple))

  # Reckon.Tokenizer.WayThere

  table(:way_there_to, ["to"])

  # Reckon.Tokenizer.WrittenOrdinals

  none(:written_ordinals_suffixes)
  none(:written_ordinals_tens)

  table(:written_ordinals_of_a_date, [
    # `Friday the thirteenth`
    {~r/(?<!\p{L})(?:Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day,? the (?<day>(?<ordinal>(?:(?:twenty|thirty)[- ])?\p{L}+))(?=\s*(?:$|[,.;?!)]|(?:at|from|until|till|and|for|before|after|in)(?!\p{L})))/iu,
     {"th", %{1 => "st", 2 => "nd", 3 => "rd", 21 => "st", 22 => "nd", 23 => "rd", 31 => "st"}}},
    {~r/(?<!\p{L})Friday (?<day>(?<ordinal>thirteenth))(?=\s*(?:$|[,.;?!)]|(?:at|from|until|till|and|for|before|after|in)(?!\p{L})))/iu,
     "th"},
    # `from the first to the third of July`
    {~r/(?<!\p{L})the (?<day>(?<ordinal>(?:(?:twenty|thirty)[- ])?\p{L}+))(?= (?:to|through|until) (?:the )?(?:(?:twenty|thirty)[- ])?\p{L}+ of (?:January|February|March|April|May|June|July|August|September|October|November|December)(?!\p{L}))/iu,
     {"th", %{1 => "st", 2 => "nd", 3 => "rd", 21 => "st", 22 => "nd", 23 => "rd", 31 => "st"}}},
    {~r/(?<!\p{L})the (?:(?:twenty|thirty)[- ])?\p{L}+ (?:to|through|until) (?:the )?(?<day>(?<ordinal>(?:(?:twenty|thirty)[- ])?\p{L}+))(?= of (?:January|February|March|April|May|June|July|August|September|October|November|December)(?!\p{L}))/iu,
     {"th", %{1 => "st", 2 => "nd", 3 => "rd", 21 => "st", 22 => "nd", 23 => "rd", 31 => "st"}}},
    {~r/(?<!\p{L})(?:January|February|March|April|May|June|July|August|September|October|November|December|Jan|Feb|Mar|Apr|Jun|Jul|Aug|Sept?|Oct|Nov|Dec) (?<day>(?:the )?(?<ordinal>(?:twenty|thirty)[- ]\p{L}+|\p{L}+))(?=\s*(?:$|[,.;:?!)]|[-–—] |\d|(?:at|from|to|until|till|and|for|before|after|through|every|or|noon|midnight|is|was)(?!\p{L})))/iu,
     ""},
    # `the twenty-first of June`, whose hyphen is no minus
    {~r/(?<!\p{L})(?<day>(?<ordinal>(?:twenty|thirty)[- ](?:first|second|third|fourth|fifth|sixth|seventh|eighth|ninth)))(?= of (?:January|February|March|April|May|June|July|August|September|October|November|December|(?:the|each|every|next|this|last) month)(?!\p{L}))/iu,
     {"th", %{21 => "st", 22 => "nd", 23 => "rd", 31 => "st"}}},
    # `on the fifteenth`
    {~r/(?<!\p{L})on the (?<day>(?<ordinal>(?:twenty|thirty)[- ](?:first|second|third|fourth|fifth|sixth|seventh|eighth|ninth)))(?!\p{L})/iu,
     {"th", %{21 => "st", 22 => "nd", 23 => "rd", 31 => "st"}}},
    {~r/(?<!\p{L})on the (?<day>(?<ordinal>(?:twenty|thirty)[- ]\p{L}+|\p{L}+))(?=\s*(?:$|[,.;?!)]|(?:at|from|until|till|and|for|before|after)(?!\p{L})))/iu,
     {"th", %{1 => "st", 2 => "nd", 3 => "rd", 21 => "st", 22 => "nd", 23 => "rd", 31 => "st"}}}
  ])

  none(:written_ordinals_of_number)
  none(:occasions_plural_ending)

  # Days of a month one after another: what opens them, how each ends, by its number or
  # as the rest do, and what joins them.
  table(
    :month_day_spans_written,
    {" on the ",
     %{1 => "st", 2 => "nd", 3 => "rd", 21 => "st", 22 => "nd", 23 => "rd", 31 => "st"}, "th",
     " and the "}
  )

  none(:weekday_on_day_at)
  none(:weekday_on_day_articles)

  # The units that Reckon has and CLDR has not, as an amount of each is written.
  table(:own_units_written, %{
    "metric-horsepower" => %{one: "{0} metric horsepower", other: "{0} metric horsepower"},
    "zentner" => %{one: "{0} Zentner", other: "{0} Zentner"},
    "tsubo" => %{one: "{0} tsubo", other: "{0} tsubo"},
    "sho-jp" => %{one: "{0} shō", other: "{0} shō"},
    "go-jp" => %{one: "{0} gō", other: "{0} gō"}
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

  table(:unread_periods_days, ~w(holidays))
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
    ~r/^(?:chinese|lunar|jewish|hebrew|islamic|muslim|hijri|persian|iranian|hindu|tamil|thai|khmer|lao|burmese|tibetan|vietnamese|korean|balinese|ethiopian|assyrian|orthodox|greek|russian|serbian|ukrainian|romanian|bulgarian|coptic|armenian|julian|eastern|western|canadian|american|u\.?s\.?|british|uk|irish|scottish|mexican|indian|australian|french|german|spanish|italian|japanese)$/iu
  )

  none(:holiday_names_no_noun)

  none(:kilo_word)

  none(:moved_dates_lasting)

  table(:operator_words_no_dash, ["less"])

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

  table(:clock_words_times, ~w(times? x))

  table(:clock_words_runs_on, ["to", "until", "till"])

  table(:clock_words_runs_to, ["to", "until", "till"])

  none(:clock_words_runs_to_after_time)

  none(:clock_words_runs_to_joined)

  none(:clock_words_no_hour_after)

  none(:clock_words_hour_written)

  table(:clock_words_joining_hours, ["to", "until", "till", "and"])

  table(
    :clock_words_month_before,
    ~r/(?<!\p{L})(?:Jan(?:uary)?|Feb(?:ruary)?|Mar(?:ch)?|Apr(?:il)?|May|June?|July?|Aug(?:ust)?|Sept?(?:ember)?|Oct(?:ober)?|Nov(?:ember)?|Dec(?:ember)?)\.?\s+$/iu
  )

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

  table(:time_range_no_measure, ~w(st nd rd th))

  table(:several_days_time_before, ["at"])

  table(:several_days_time_marks, ["[ap]\\.?m"])

  none(:scanner_after_month)

  none(:scanner_before_month)

  none(:scanner_after_year)

  none(:scanner_time_in_a_run)

  table(:compared_percent, ~w(percent))

  table(:span_many, ["how many"])

  table(:span_long, ["how long", "how long is it"])

  table(:span_time, ~w(time))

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

  table(:clock_words_this_day, ~w(this))

  none(:nested_weekday_date_articles)

  table(:recurrence_next_workday, ~w(next following))

  none(:distance_in_a_word)

  none(:kinds_weekday_articles)

  table(:left_out_in, ~w(in))
  table(:ago, ["ago"])

  # Reckon.Tokenizer.ClockDays

  table(:clock_days, %{
    at: " at ",
    amounts: %{"quarter" => 15, "half" => 30},
    bare?: false,
    turned: nil,
    ends:
      ~r/(?<!\p{L})(?:to|until|till|and|[-–—])\s+\K(?<hour>\d{1,2}|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve)(?![\p{L}\p{N}:.-]| ?[%$€£¥]| in the (?:morning|afternoon|evening)(?!\p{L})| at night(?!\p{L}))/iu,
    starts:
      ~r/(?:^\s*|(?<!\p{L})(?:(?:from|between) |(?:Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day,? |(?:today|tomorrow|yesterday),? ))\K(?<hour>\d{1,2}|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve)(?= (?:to|until|till|and) )/iu,
    ranges: [
      # `from ten to seven` is from one to the other.
      ~r/(?<!\p{L})(?:(?:from|between)(?! (?:five|ten) to [\da-z]++(?! (?:to|until|till|and) ))|to|until|till|and|[-–—])\s+\K(?:a )?(?<amount>quarter|half|five|ten|twenty(?:[- ]five)?)(?: minutes)? (?<way>past|after|to) (?<hour>\d{1,2}|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve)(?![\p{L}\p{N}:.-]| ?%)/iu,
      ~r/(?<![\p{L}\p{N}:.,\/-])(?:a )?(?<amount>quarter|half|five|ten|twenty(?:[- ]five)?)(?: minutes)? (?<way>past|after|to) (?<hour>\d{1,2}|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve)(?= ?(?:to|until|till|and|[-–—])(?!\p{L}))/iu,
      ~r/(?<!\p{L})(?:from|between|to|until|till|and|[-–—])\s+\K(?<hour>one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve) (?<amount>ten|fifteen|twenty(?:[- ]five)?|thirty(?:[- ]five)?|forty(?:[- ]five)?|fifty(?:[- ]five)?)(?![\p{L}\p{N}:.-]| ?%)/iu,
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<hour>one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve) (?<amount>ten|fifteen|twenty(?:[- ]five)?|thirty(?:[- ]five)?|forty(?:[- ]five)?|fifty(?:[- ]five)?)(?= ?(?:to|until|till|and|[-–—])(?!\p{L}))/iu
    ],
    patterns: [
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<!to |until |till |and |[-–—] )(?:at )?(?:a )?(?<amount>quarter|half|five|ten|twenty(?:[- ]five)?)(?: minutes)? (?<way>past|after|to) (?<hour>\d{1,2}|one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve),? (?:on )?(?<day>(?:Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day(?:(?:, | and )(?:Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day)+|(?:this (?:morning|afternoon|evening|night)|(?:today|tomorrow|yesterday|(?:Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day)(?: (?:morning|afternoon|evening|night))?|tonight|(?:January|February|March|April|May|June|July|August|September|October|November|December) (?:\d{1,2}(?:st|nd|rd|th)?|(?:(?:twenty|thirty)[- ])?(?:one|two|three|four|five|six|seven|eight|nine|first|second|third|fourth|fifth|sixth|seventh|eighth|ninth)|(?:ten|eleven|twelf|twelve|(?:thir|four|fif|six|seven|eigh|nine)teen|twenty|thirty|twentie|thirtie)(?:th)?)(?:,? 20\d\d)?))(?=\s*(?:$|[,;.!?)])| (?:in|for|with)(?!\p{L}))/iu,
      ~r/(?<![\p{L}\p{N}:.,\/-])(?<!to |until |till |and |[-–—] )(?:at )?(?<hour>one|two|three|four|five|six|seven|eight|nine|ten|eleven|twelve) (?<amount>ten|fifteen|twenty(?:[- ]five)?|thirty(?:[- ]five)?|forty(?:[- ]five)?|fifty(?:[- ]five)?),? (?:on )?(?<day>(?:Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day(?:(?:, | and )(?:Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day)+|(?:this (?:morning|afternoon|evening|night)|(?:today|tomorrow|yesterday|(?:Mon|Tues|Wednes|Thurs|Fri|Satur|Sun)day)(?: (?:morning|afternoon|evening|night))?|tonight|(?:January|February|March|April|May|June|July|August|September|October|November|December) (?:\d{1,2}(?:st|nd|rd|th)?|(?:(?:twenty|thirty)[- ])?(?:one|two|three|four|five|six|seven|eight|nine|first|second|third|fourth|fifth|sixth|seventh|eighth|ninth)|(?:ten|eleven|twelf|twelve|(?:thir|four|fif|six|seven|eigh|nine)teen|twenty|thirty|twentie|thirtie)(?:th)?)(?:,? 20\d\d)?))(?=\s*(?:$|[,;.!?)])| (?:in|for|with)(?!\p{L}))/iu
    ]
  })

  none(:times_of_day_from_hour)

  none(:unread_day_articles)

  none(:time_range_of_month)

  table(:zone_question_openings, ["the", "what is the", "how many"])

  none(:day_before_yesterday)

  none(:about_portion)

  none(:bare_days_to)

  table(:day_ranges_unlike_to, ["(?:through|thru|until|till)(?!\\p{L}).*"])

  none(:everyday_units_by)

  none(:moments_of_the_day)

  table(:parts_of_day_at, ~w(at))

  none(:period_edges_to_the_end)

  none(:period_edges_articles)

  none(:placed_weekdays_year)

  none(:places_into)

  none(:relative_months_coming)

  table(:remainders_between, ~w(mod modulo))

  none(:scales_before_symbol)

  none(:sentence_before_time)

  none(:sentence_at_time)

  table(:several_days_this, ["this"])

  table(:spelled_sign, ~w(minus negative))

  none(:spelled_before_also_words)
  none(:spelled_also_words)

  table(:spelled_into, ~w(in))

  none(:spelled_hundred_alone)

  none(:time_of_day_hours_after_at)

  none(:times_each_every)

  none(:uncounted_one_or_more)

  table(:unread_sums_bases, ~w(hex hexadecimal binary octal decimal base roman words))

  none(:wages_per)

  none(:wages_of_each)

  none(:written_ordinals_genitives)

  none(:compared_adjectives)

  none(:compared_elided_article)

  table(:notes_out, ~w(out))

  table(:countdown_nights, ~w(nights))

  table(:ordinal_suffixes, ~w(st nd rd th))

  none(:ordinal_suffixes_of_a_day)

  table(:counted_weekends, ~w(weekend))

  table(:the, ~w(the))

  none(:scanner_of_a_month)

  none(:scanner_era_next)

  table(:scanner_eras, ["AD", "A\\.D\\.", "CE"])

  table(:scanner_eras_last, ["AD", "CE", "BCE?"])

  none(:sentence_era)

  table(:spans_until, ~w(until till))

  table(:split_words, ~w(split shared divided))

  table(:split_ways, ~w(ways equal parts))

  table(:one_and_people, {"person", "people"})

  none(:number_signs)

  table(:city_names_clock, ~w(time))

  # Cities whose names are words of the language too, with no accents. In small letters
  # they are the word: `6pm reading`.
  table(
    :city_words,
    ~w(angers aurora bam bath batman beed bend billings bimbo bo bole bologna boulder buffalo canton carrefour centennial center centurion chandler cochin cologne concord cork corona delta derby divo easter enterprise erode fishers fontana fuji ganja garland hail ho hub hull independence jersey kara lima lira macon madras man manta mascara meridian mesa mesquite metro midland mobile natal nice oral orange paradise parang perm phoenix pisco providence provo pueblo puri ray reading regina resolute reunion rosetta ruse saga sale santos sari savannah slough soma sparks split surprise tamale tanga tete tonk tours troll turbo tyre van warren worthing) ++
      [
        "broken arrow",
        "broken hill",
        "college station",
        "federal way",
        "gold coast",
        "grand prairie",
        "green bay",
        "high point",
        "little rock",
        "long beach",
        "round rock",
        "spring hill",
        "spring valley",
        "sunshine coast",
        "the woodlands",
        "thousand oaks"
      ]
  )

  table(:moments_now, ~w(now))

  table(:money_periods_adverbs, %{
    "hourly" => "hour",
    "daily" => "day",
    "weekly" => "week",
    "monthly" => "month",
    "yearly" => "year",
    "annually" => "year"
  })

  table(:out_of_plainly, ~w(out of))

  table(:period_parts_middle, ~w(mid))

  table(:short_dates_before_day, ["sept?"])

  table(:spelled_qualifiers, ~w(business working))

  table(:spelled_to_hour, ~w(to))

  table(
    :spoken_sums_weekdays,
    ~w(mondays tuesdays wednesdays thursdays fridays saturdays sundays)
  )

  table(:scanner_at, ~w(at))

  table(:sky_day_ago, ~w(ago))

  table(:telling_words, ~w(
    the this these those is are was were how what which my our your with for from about total cost costs buy american british canadian australian swiss chinese spring summer autumn winter
  ))
end
