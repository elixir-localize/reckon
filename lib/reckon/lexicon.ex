defmodule Reckon.Lexicon do
  @moduledoc """
  The operator vocabulary of the calculation language, per locale.

  A lexicon maps *roles* — what a word does — to the surface forms that express
  it. `:to` is the conversion role; `to`, `in` and `as` all express it in
  English.

  ## Why this is hand-authored and not derived

  Almost everything else a line needs is CLDR data reached through Localize:
  month and weekday names, era markers, unit display names and their plurals,
  currency names and symbols, timezone city names, and the decimal and grouping
  separators that decide how a number reads. None of that appears here.

  What CLDR does not supply is the vocabulary of *operators* a person types
  when writing a calculation in prose — `of`, `off`, `per`, `each`, `after`,
  `ago`. Those are the entries in this file, and they are the reason a locale
  can be added for roughly a hundred lines of data rather than thousands.

  ## Why not Gettext

  These are input alternatives, not output messages: many surface forms map to
  one role, which is the opposite of a msgid mapping to one rendering. A plain
  data table is the right vehicle. Translatable *output* still goes through
  `Reckon.Gettext` and MF2.

  ## Scope

  English, German, French, Spanish and Japanese. German is the proof that the thesis holds: everything
  *except* this table — month names, weekday names, unit names, currency
  symbols, number separators, date field order — comes from CLDR, so adding a
  locale is a page of operator words rather than a translation project.

  It is also where the limit shows. `nach` is both "in" (conversion) and
  "after" (relative date), and one word cannot carry both roles here; German
  keeps `nach` for "after" and uses `in` for conversion. Word *order* is the
  larger version of the same problem — `20 is 10% of what` has no word-for-word
  German form — and phrase rules per locale, rather than vocabulary per locale,
  are what that will eventually need.

  """

  alias Almanac.{HourMarkers, Name}
  alias Reckon.Lexicon.{Tables, Words}
  alias Reckon.Locales

  @type role ::
          :to
          | :per
          | :after
          | :before
          | :of
          | :off
          | :on
          | :intersect
          | :of_reversed
          | :per_reversed

  @type aggregate :: :sum | :average | :median | :count | :minimum | :maximum

  @type deictic ::
          :now
          | :today
          | :tomorrow
          | :yesterday
          | :day_after_tomorrow
          | :day_before_yesterday
          | {period(), -1..1}

  @type period :: :week | :month | :year | :quarter

  # The periods a locale names relatively, and the offsets it names them at.
  # CLDR carries -2 to 2 for each, and the forms at -2 and 2 are absent for
  # every period but the day — no locale has a word for the month before last
  # — so reading past -1 and 1 gathers nothing.
  #
  @lexicons %{
    en: %{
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
    },
    de: %{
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
    },
    fr: %{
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
    },
    es: %{
      to: ["en", "a"],
      per: ["por"],
      after: ["después", "dentro de"],
      before: ["antes", "hace"],
      of: ["de"],
      intersect: ["y", "∩"]
    },
    ja: %{
      # Japanese marks its arguments with postpositional particles rather than
      # with infix words. `100キロメートルをマイルで` reads "100 kilometres, as
      # miles" — and `を` happens to sit *between* the two operands in the same
      # order English uses, so an infix parser can take it as-is.
      to: ["を", "は"],
      after: ["後", "後に"],
      before: ["前", "前に"],
      intersect: ["と", "∩"],

      # These two do not have that luck. `の` is a genitive: `700の20%` is
      # "700's 20%", so the whole comes *first* where English puts it last.
      # `あたり` is the same shape — `1日あたり100` is "100 per day", not "1 day
      # per 100", and reading it in English order answered 0.01.
      #
      # Recorded as their own roles rather than corrected in the evaluator,
      # because the reversal is a fact about Japanese and the evaluator has no
      # locale. See `Reckon.Parser`, which swaps the operands.
      of_reversed: ["の"],
      per_reversed: ["あたり", "ごと"]
    }
  }

  # Recurrence vocabulary. Weekday and month names are *not* here — CLDR
  # supplies those, so `every Monday` and `jeden Montag` find their day the
  # same way. What is left is the three things CLDR has no table for: the word
  # that marks a phrase as recurring, the spelled ordinals that position an
  # occurrence within its period, and the word for a working day.
  #
  # Inflection is the reason these lists are longer than the operator ones. A
  # German ordinal agrees with its noun and a French one with its gender, and
  # a lexicon that matches surface forms has to carry every form a person might
  # type. Listing them is dull and it is also the whole job — there is no
  # morphological analyser here, and adding one to save thirty words would be a
  # far larger thing to get wrong.
  # How many periods apart a spelled interval puts its occurrences, from two:
  # `every first week` is not a phrase, and one is what a period already
  # means, so a position of 1 is no interval. `last` is -1 and is a position
  # rather than a count, which the same floor keeps out. See
  # `intervals/1`.
  @intervals 2..12

  @apostrophes ["'", "’"]

  @recurrence %{
    en: %{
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
    },
    de: %{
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
    },
    fr: %{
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
    },
    es: %{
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
    },
    ja: %{
      # `毎週月曜日` — "every week, Monday". The prefix is written joined to
      # what it repeats, so the segmenter has to split it off before any of
      # this matches; see the note in `Reckon.Temporal.Recurrence`.
      every: [
        "毎週",
        "毎月",
        "毎年",
        "毎日",
        "毎",
        "隔週",
        "隔月",
        "隔年",
        "隔日"
      ],
      # Nothing to author: the interval is inside the marker, below.
      intervals: %{},
      # The marker carries the period with it, and how often it comes round.
      # Every other locale writes the parts apart — `every month`, `every
      # other week` — and the period is the unit beside the marker, which
      # CLDR names, while the interval is a word the lexicon reads. Japanese
      # writes all of it as one word, so the pairing is spelled out here and
      # resolves to the same CLDR unit identifiers the separated forms do.
      # 毎 is "every" and 隔 is "every other", which is why they pair the same
      # four periods twice.
      periods: %{
        "毎日" => {"day", 1},
        "毎週" => {"week", 1},
        "毎月" => {"month", 1},
        "毎年" => {"year", 1},
        "隔日" => {"day", 2},
        "隔週" => {"week", 2},
        "隔月" => {"month", 2},
        "隔年" => {"year", 2}
      },
      exceptions: %{after: ["以外", "を 除く", "を 除 い て", "を 除い て", "を 除 き", "を 除き"]},
      links: %{join: ["と", "や", "か"], span: ["から"]},
      bounds: %{
        from: ["から", "以降"],
        after: ["後", "の 後", "より 後"],
        before: ["前", "の 前", "より 前"],
        through: ["まで", "末 まで"],
        skip: []
      },
      weekday: ["平日", "営業日"],
      # The segmenter splits 何曜日 into 何 and 曜日, so the set is the pair.
      day_of_week: [["何", "曜日"], ["何曜日"]],
      what: ["何"],
      # `第1` is the Arabic-numeral form. The rule sets spell `第一` and its
      # siblings, but a reader typing digits writes these.
      ordinals: %{
        "最初" => 1,
        "第1" => 1,
        "第2" => 2,
        "第3" => 3,
        "第4" => 4,
        "第5" => 5,
        "最後" => -1,
        "最終" => -1
      }
    }
  }

  # The words that summarise the entries above them. Soulver uses a keystroke
  # for a subtotal; a pad that has to survive being pasted into a chat window
  # needs a word you can type — and it has to be a word in the reader's
  # language, or a German sheet cannot add itself up.
  #
  # `total` appears in more than one language because more than one language
  # borrowed it. `mean` and `average` are the same function under two names,
  # which is why the table maps a function to its surface forms rather than the
  # other way round.
  #
  # Spanish is the reminder that these are near neighbours in every language:
  # `media` is the average and `mediana` is the median, one letter apart and
  # two different answers.
  #
  # `min` is also the abbreviation for a minute, so a line reading nothing but
  # `min` answers the smallest entry above it rather than one minute. Only a
  # line that is *entirely* the word is read this way — `5 min` is still five
  # minutes — and nobody writes a bare `min` meaning a duration.
  @aggregates %{
    en: %{
      sum: ["sum", "subtotal", "total"],
      average: ["average", "avg", "mean"],
      median: ["median"],
      count: ["count"],
      minimum: ["min", "minimum", "lowest", "smallest"],
      maximum: ["max", "maximum", "highest", "largest"]
    },
    de: %{
      sum: ["summe", "zwischensumme", "gesamt", "gesamtsumme", "total"],
      average: ["durchschnitt", "mittelwert", "mittel"],
      median: ["median", "zentralwert"],
      count: ["anzahl"],
      minimum: ["min", "minimum", "kleinster wert"],
      maximum: ["max", "maximum", "größter wert", "grösster wert"]
    },
    fr: %{
      sum: ["somme", "sous-total", "total"],
      average: ["moyenne"],
      median: ["médiane", "mediane"],
      count: ["compte", "nombre"],
      minimum: ["min", "minimum"],
      maximum: ["max", "maximum"]
    },
    es: %{
      sum: ["suma", "subtotal", "total"],
      average: ["promedio", "media"],
      median: ["mediana"],
      count: ["cuenta", "recuento"],
      minimum: ["min", "mínimo", "minimo"],
      maximum: ["max", "máximo", "maximo"]
    },
    ja: %{
      sum: ["合計", "小計", "計"],
      average: ["平均", "平均値"],
      median: ["中央値", "メジアン"],
      count: ["件数", "個数", "カウント"],
      minimum: ["最小", "最小値"],
      maximum: ["最大", "最大値"]
    }
  }

  # The words of `sum` above that say there is more to come.
  @subtotals %{
    en: ["subtotal"],
    de: ["zwischensumme"],
    fr: ["sous-total"],
    es: ["subtotal"],
    ja: ["小計"]
  }

  # The events `Reckon.Sky` answers for, in the reader's own words.
  #
  # Most are compounds — `Sonnenaufgang`, `lever du soleil`, `salida del sol`,
  # `日の出` — so a form here may be one word or several, and both are matched
  # against the line rather than against a single token.
  #
  # Japanese is why the unspaced line is searched as well as the spaced one.
  # The segmenter's dictionary knows `日の出` and hands it back whole, but
  # splits `月の出` into three tokens and `月相` into two, so a form written the
  # way a reader types it would otherwise match one and miss the others. Only
  # forms with no Latin letters are looked for that way: joining an English
  # line's words would make `the sun set` contain `sunset`.
  @sky %{
    en: %{
      sunrise: ["sunrise", "sunup", "dawn"],
      sunset: ["sunset", "sundown", "dusk"],
      moonrise: ["moonrise"],
      moonset: ["moonset"],
      moon_phase: ["moon phase", "phase of the moon", "lunar phase", "moonphase"],
      daylight: [
        "day length",
        "length of the day",
        "length of day",
        "hours of daylight",
        "daylight hours",
        "daylight in"
      ]
    },
    de: %{
      sunrise: ["sonnenaufgang", "morgendämmerung"],
      sunset: ["sonnenuntergang", "abenddämmerung"],
      moonrise: ["mondaufgang"],
      moonset: ["monduntergang"],
      moon_phase: ["mondphase", "mondphasen"],
      daylight: ["tageslänge", "länge des tages", "stunden tageslicht"]
    },
    fr: %{
      sunrise: ["lever du soleil", "lever de soleil", "aube", "aurore"],
      sunset: ["coucher du soleil", "coucher de soleil", "crépuscule"],
      moonrise: ["lever de la lune", "lever de lune"],
      moonset: ["coucher de la lune", "coucher de lune"],
      moon_phase: ["phase de la lune", "phase lunaire"],
      daylight: ["durée du jour", "heures de jour", "heures de lumière"]
    },
    es: %{
      sunrise: ["amanecer", "salida del sol", "alba", "aurora"],
      sunset: ["atardecer", "puesta del sol", "puesta de sol", "ocaso", "anochecer"],
      moonrise: ["salida de la luna"],
      moonset: ["puesta de la luna"],
      moon_phase: ["fase lunar", "fase de la luna"],
      daylight: ["duración del día", "horas de luz"]
    },
    ja: %{
      sunrise: ["日の出", "日出"],
      sunset: ["日の入り", "日の入", "日没"],
      moonrise: ["月の出"],
      moonset: ["月の入り", "月の入", "月没"],
      moon_phase: ["月相", "月の満ち欠け"],
      daylight: ["昼の長さ", "日の長さ"]
    }
  }

  # The words `Reckon.Trip` is built from: the noun that opens an
  # itinerary, the words that close one, the units a stay is counted in, and
  # the preposition that puts a stay somewhere.
  #
  # `at` is its own list rather than the `:to` role because the two disagree.
  # French says `3 nuits à Paris` and converts with `en`, so adding `à` to the
  # conversion role to serve trips would change what `3 mètres à pieds` means.
  # Japanese marks the place with `に`, which sits *after* it — see
  # `Reckon.Trip` on why that order is read only inside a trip.
  @trip %{
    en: %{
      opens: ["trip", "itinerary"],
      ends: ["end", "ends", "ending", "finish", "finishes", "finishing"],
      stays: ["night", "nights", "day", "days"],
      at: ["in", "at"]
    },
    de: %{
      opens: ["reise"],
      ends: ["endet", "ende", "endend", "schluss"],
      stays: ["nacht", "nächte", "naechte", "tag", "tage"],
      at: ["in"]
    },
    fr: %{
      opens: ["voyage"],
      ends: ["fin", "finit", "termine", "termine le"],
      stays: ["nuit", "nuits", "jour", "jours"],
      at: ["à", "a", "en"]
    },
    es: %{
      opens: ["viaje"],
      ends: ["fin", "termina", "acaba"],
      stays: ["noche", "noches", "día", "dia", "días", "dias"],
      at: ["en"]
    },
    ja: %{
      opens: ["旅程", "旅行"],
      ends: ["終了", "まで"],
      stays: ["泊", "日"],
      at: ["に", "で"]
    }
  }

  # The taxes a sheet can name. Every territory calls its own something else,
  # and the abbreviation is what people write: `VAT` in Britain, `MwSt` in
  # Germany, `TVA` in France, `IVA` in Spain, `消費税` in Japan.
  #
  # The English list travels with each of them. A tax is written on invoices
  # that cross borders, and somebody reading a German sheet with a British
  # invoice beside it types what the invoice says.
  @taxes %{
    en: ["vat", "gst", "sales tax"],
    de: ["mwst", "mwst.", "mehrwertsteuer", "ust", "umsatzsteuer", "vat"],
    fr: ["tva", "vat"],
    es: ["iva", "vat"],
    ja: ["消費税", "vat"]
  }

  # `circa 1955`. The qualifier that says a year is approximate, and the marker
  # that puts it before the common era.
  @uncertainty %{
    en: %{approximate: ["circa", "about", "approximately", "around"], before_era: ["bce", "bc"]},
    de: %{
      approximate: ["circa", "ca", "ca.", "etwa", "ungefähr", "gegen"],
      before_era: ["v.chr.", "vchr", "vuz", "bce", "bc"]
    },
    fr: %{
      approximate: ["circa", "environ", "vers", "approximativement"],
      before_era: ["av.j.-c.", "avjc", "bce", "bc"]
    },
    es: %{
      approximate: ["circa", "hacia", "aproximadamente", "alrededor"],
      before_era: ["a.c.", "ac", "bce", "bc"]
    },
    ja: %{approximate: ["約", "頃", "ごろ", "年頃", "年ごろ", "circa"], before_era: ["紀元前", "bce", "bc"]}
  }

  # The financial phrases. Only the nouns and qualifiers are here, because only
  # they are words: the amount, the rate and the term are recognised by *type*
  # — one money token, one percentage, one duration — and a type is the same in
  # every language. That is why a page of vocabulary buys the whole feature.
  #
  # `present value` is two words in English and French and one in German, so
  # the forms are matched as written rather than assembled from a pair.
  @finance %{
    en: %{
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
    },
    de: %{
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
    },
    fr: %{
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
    },
    es: %{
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
    },
    ja: %{
      repayment: ["返済", "返済額"],
      loans: ["ローン", "住宅ローン", "借入", "借りる", "借金"],
      interest: ["利息", "利子"],
      rates: ["金利", "年利", "利率"],
      present_value: ["現在価値"],
      joins: ["後", "で", "@"],
      total: ["合計", "総額"],
      compounding: ["複利"],
      frequencies: %{
        "毎日" => :daily,
        "毎週" => :weekly,
        "毎月" => :monthly,
        "月々" => :monthly,
        "四半期" => :quarterly,
        "毎年" => :annually,
        "年間" => :annually
      }
    }
  }

  # Words that name the reader's own units as a conversion target: `42 km in
  # preferred units`. The answer comes from CLDR's unit preferences for the
  # sheet's territory, so `en-AU` keeps kilometres where `en-US` gets miles.
  #
  # `preferred` first because it is CLDR's own word for this, and it says what
  # the answer depends on. `local` reads well too and both are kept: a sheet
  # already written with one must not stop working because the other reads
  # better.
  #
  # Single words only, deliberately. `local units` and `unités locales` then
  # work without a multi-word matcher, because the second word falls through as
  # trailing prose the way `19 + 22 for breakfast` already does.
  #
  # These are *targets*, not operators, so they sit here rather than in the
  # role table — the same reason `today` does.
  @preferences %{
    en: ["preferred", "local", "locally"],
    de: ["bevorzugt", "bevorzugte", "bevorzugten", "lokal", "lokale", "lokalen", "ortsüblich"],
    fr: ["préféré", "préférée", "préférés", "préférées", "local", "locale", "locales"],
    es: ["preferido", "preferida", "preferidos", "preferidas", "local", "locales"],
    ja: ["優先", "現地", "ローカル"]
  }

  # What stands between a day and the time on it: `tomorrow at 6 PM`, `morgen um
  # 18 Uhr`, `mañana a las 18:00`.
  @at %{
    en: ["at"],
    de: ["um"],
    fr: ["à"],
    es: ["a las", "a la"],
    ja: ["の"]
  }

  # The words of a sum between two values, and those that say a percentage is
  # taken off an amount or put on it. `:times_number` multiplies only by a bare
  # number, and `:divide_apart` is no operator before `y`. See
  # `Reckon.Tokenizer.OperatorWords`.
  @operator_words %{
    en: %{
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
    },
    de: %{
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
    },
    fr: %{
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
    },
    es: %{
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
    },
    ja: %{
      "足す" => :plus,
      "たす" => :plus,
      "加える" => :plus,
      "プラス" => :plus,
      "引く" => :minus,
      "ひく" => :minus,
      "マイナス" => :minus,
      "掛ける" => :times,
      "かける" => :times,
      "割る" => :divide,
      "わる" => :divide,
      "引き" => :off,
      "引" => :off,
      "割引" => :off,
      "オフ" => :off,
      "OFF" => :off,
      "off" => :off,
      "増し" => :on,
      "増" => :on,
      "上乗せ" => :on,
      "増やす" => :on,
      "減らす" => :off,
      "多い" => :on,
      "少ない" => :off
    }
  }

  # What asks for a value, `20 is 10% of what`, the words that say what a
  # percentage compares, and the questions with no such word: `20 as a % of 200`.
  # `compared` is where the whole stands from its word. See `Reckon.Inversion`.
  @questions %{
    en: %{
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
    },
    de: %{
      holes: ["was", "wie viel", "wie viele", "wieviel", "wieviele", "welcher", "welchem"],
      comparisons: %{"von" => :percent_of},
      expressed: ["in % von", "in prozent von", "als prozent von", "als prozentsatz von"],
      compared: :after
    },
    fr: %{
      holes: ["quoi", "combien de", "combien", "quel"],
      comparisons: %{"de" => :percent_of, "sur" => :percent_of},
      expressed: ["en % de", "en pourcentage de", "en pour cent de"],
      compared: :after
    },
    es: %{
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
    },
    ja: %{
      holes: ["何", "いくつ", "いくら", "はい くつ"],
      comparisons: %{},
      expressed: [],
      compared: :before
    }
  }

  # The words of a question about how far off a day is, and the articles that may
  # stand before the day.
  @counting %{
    en: %{
      until: ~w(until till to),
      since: ~w(since),
      before: ["before"],
      between: ~w(between from),
      joining: ~w(and to until),
      article: ~w(the)
    },
    de: %{
      until: ~w(bis),
      since: ~w(seit),
      before: ["vor"],
      between: ~w(zwischen von vom),
      joining: ~w(und bis),
      article: ~w(zum zur dem der)
    },
    fr: %{
      until: ["jusqu'au", "jusqu’au", "jusqu'à", "jusqu’à", "jusqu'en", "jusqu’en"],
      since: ~w(depuis),
      before: ["avant"],
      between: ~w(entre du de),
      joining: ~w(et au à),
      article: ~w(le la)
    },
    es: %{
      until: ~w(hasta para),
      since: ~w(desde),
      before: ["antes"],
      between: ~w(entre del de desde),
      joining: ~w(y al a hasta),
      article: ~w(el las la)
    },
    ja: %{until: [], since: [], before: [], between: [], joining: [], article: []}
  }

  # What asks how far off a day or a time is, with no unit to say it in, and how
  # long ago one was.
  @ages %{
    en: ["how old", "age born", "age if born", "age of someone born", "age when born"],
    de: ["wie alt", "alter bei geburt", "alter wenn geboren"],
    fr: ["quel âge", "âge si né", "âge si née", "âge de quelqu'un né"],
    es: ["qué edad", "cuántos años tiene", "edad si nació", "edad de alguien nacido"]
  }

  @how_long %{
    en: %{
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
    },
    de: %{
      until: ["wie lange bis", "wie lange noch bis", "wie lange ist es noch bis", "zeit bis"],
      since: ["wie lange seit", "zeit seit"]
    },
    fr: %{
      until: [
        "combien de temps jusqu'à",
        "combien de temps jusqu'au",
        "combien de temps avant",
        "temps jusqu'à",
        "temps avant",
        "temps restant avant"
      ],
      since: ["combien de temps depuis", "temps depuis"]
    },
    es: %{
      until: [
        "cuánto falta para",
        "cuánto tiempo falta para",
        "cuánto tiempo hasta",
        "cuánto tiempo queda para",
        "tiempo hasta",
        "tiempo que falta para"
      ],
      since: ["cuánto tiempo desde", "cuánto tiempo ha pasado desde", "qué edad", "tiempo desde"]
    },
    ja: %{until: [], since: []}
  }

  # What is at a time of day, before a time that could be a length: `rendez-vous
  # 9h30`. A meeting, a flight or a lesson may be `2h30` long, so none is here.
  @appointments %{
    fr: ~w(rendez-vous rdv départ arrivée),
    es: ~w(cita salida llegada)
  }

  # What stands between a time and the day it is on: `6 PM on June 15`, `18 Uhr
  # am 15. Juni`.
  @on_day %{en: ["on"], de: ["am"], fr: ["le"], es: ["el", "del"], ja: []}

  # What a range of time begins with, after the day it is on: `tomorrow from
  # 9:00 to 17:00`.
  @range_openings %{en: ["from"], de: ["von"], fr: ["de"], es: ["de", "desde"], ja: []}

  # Which June `last June` and `juin prochain` are, by whether the word stands
  # before the month or after it.
  @relative_months %{
    en: %{before: %{"last" => :last, "this" => :this, "next" => :next}},
    de: %{
      before:
        Map.merge(
          Map.new(~w(letzter letzten letztem letztes), &{&1, :last}),
          Map.merge(
            Map.new(~w(dieser diesen diesem dieses), &{&1, :this}),
            Map.new(~w(nächster nächsten nächstem nächstes), &{&1, :next})
          )
        )
    },
    fr: %{
      before: %{"ce" => :this, "cette" => :this},
      after: %{
        "dernier" => :last,
        "dernière" => :last,
        "passé" => :last,
        "passée" => :last,
        "prochain" => :next,
        "prochaine" => :next
      }
    },
    es: %{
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
    },
    ja: %{before: %{"前" => :last, "この" => :this, "今度" => :next, "次" => :next}}
  }

  # The periods CLDR names in one form, in the others they are written in: the
  # genitive of `1. Juni nächsten Jahres` and the bare noun of `del año pasado`.
  @more_deictics %{
    en: %{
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
    },
    de: %{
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
      {:quarter, -1} => ["letztes quartal", "letzten quartal", "vorigen quartal"],
      {:quarter, 0} => ["dieses quartal", "diesem quartal"],
      {:quarter, 1} => ["nächstes quartal", "nächsten quartal", "kommendes quartal"],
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
    },
    fr: %{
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
    },
    es: %{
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
    },
    ja: %{
      :today => ["本日", "きょう"],
      :tomorrow => ["あした", "あす", "明日"],
      :yesterday => ["きのう", "昨日"],
      :day_before_yesterday => ["おととい", "一昨日"],
      :day_after_tomorrow => ["あさって", "明後日"],
      {:weekend, -1} => ["先週末"],
      {:weekend, 0} => ["週末", "今週末", "今度の週末"],
      {:weekend, 1} => ["来週末", "次の週末"],
      {:quarter, -1} => ["先四半期", "前四半期"],
      {:quarter, 1} => ["来四半期"],
      {:week, -2} => ["先々週"],
      {:week, 2} => ["再来週"],
      {:month, -2} => ["先々月"],
      {:month, 2} => ["再来月"],
      {:year, -2} => ["一昨年", "おととし"],
      {:year, -1} => ["去年"],
      {:year, 2} => ["再来年"]
    }
  }

  # The articles that count one: `a million`, `an hour and a half`. The
  # languages that say `one` with them have them among their numbers.
  @articles %{en: ["a", "an"], de: ~w(ein eine einen einem einer), fr: ~w(un une), es: ~w(un una)}

  # Half of what comes next: `half an hour`, `eine halbe Stunde`.
  @halves %{
    en: ["half"],
    de: ~w(halb halbe halben halbem halber halbes),
    fr: ~w(demi demie),
    es: ~w(medio media)
  }

  # The part that comes after a whole number, or after its unit: `2 and a half
  # hours`, `deux heures et demie`.
  @parts %{
    en: %{
      "and a half" => 0.5,
      "and one half" => 0.5,
      "and a quarter" => 0.25,
      "and three quarters" => 0.75
    },
    de: %{"einhalb" => 0.5, "und eine halbe" => 0.5, "und ein halb" => 0.5},
    fr: %{"et demi" => 0.5, "et demie" => 0.5},
    es: %{"y medio" => 0.5, "y media" => 0.5, "y cuarto" => 0.25}
  }

  @part_words (for {language, parts} <- @parts, into: %{} do
                 {language, for({phrase, part} <- parts, do: {String.split(phrase), part})}
               end)

  # Numbers that CLDR does not spell, or spells only inside another.
  @more_numbers %{de: %{"eins" => 1}, es: %{"uno" => 1, "veintiuno" => 21, "ciento" => 100}}

  # A scale that is a number with nothing before it: `mille euros`.
  @alone %{de: ~w(hundert tausend), fr: ~w(cent mille), es: ~w(mil)}

  # Percent as it is written beside CLDR's name for it. `per cent` begins with
  # a word that divides, so it cannot be found as a unit is.
  @percents %{
    en: ["per cent", "pct", "percentage"],
    ja: ["パーセント"],
    de: ["v.h."],
    fr: ["pourcent", "pourcents", "pourcentage"],
    es: ["por ciento", "por cien", "porcentaje"]
  }

  # Abbreviations that are written alike in every language.
  @unit_symbols %{
    "mpg" => "mile-per-gallon",
    "kbps" => "kilobit-per-second",
    "mbps" => "megabit-per-second",
    "gbps" => "gigabit-per-second",
    "tbps" => "terabit-per-second",
    "kib" => "kibibyte",
    "mib" => "mebibyte",
    "gib" => "gibibyte",
    "tib" => "tebibyte"
  }

  # `MBps` is eight times `Mbps`, so only the capital says which is meant.
  @bytes_a_second %{
    "kBps" => "kilobyte-per-second",
    "KBps" => "kilobyte-per-second",
    "MBps" => "megabyte-per-second",
    "GBps" => "gigabyte-per-second",
    "TBps" => "terabyte-per-second"
  }

  # Names of units that neither CLDR nor Unity has. A German or a French reader
  # writes the point of an abbreviation.
  @unit_words %{
    en: %{
      "mo" => "month",
      "mos" => "month",
      "min." => "minute",
      "mins." => "minute",
      "hr." => "hour",
      "hrs." => "hour"
    },
    de: %{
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
    },
    fr: %{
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
    },
    es: %{
      "min." => "minute",
      "mbit" => "megabit",
      "cv" => "metric-horsepower",
      "caballos" => "metric-horsepower"
    },
    ja: %{
      "坪" => "tsubo",
      "升" => "sho-jp",
      "合" => "go-jp",
      "平米" => "square-meter",
      "センチ" => "centimeter",
      "ミリ" => "millimeter",
      "メガ" => "megabyte",
      "ギガ" => "gigabyte",
      "秒間" => "second",
      "分間" => "minute",
      "日間" => "day",
      "か月間" => "month",
      "ヶ月間" => "month",
      "ヵ月間" => "month",
      "カ月間" => "month",
      "ケ月間" => "month",
      "箇月間" => "month",
      "四半期間" => "quarter",
      "年間" => "year",
      "週" => "week",
      "時" => "hour"
    }
  }

  # What says whether a Japanese `キロ` is a length or a weight.
  @kilos_of %{
    ja: %{
      "kilometer" => ~w(時速 距離 走 歩 徒歩 先 道 マラソン ジョギング ランニング ドライブ 移動),
      "kilogram" => ~w(体重 重さ 重量 重 米 肉 野菜 荷物 痩せ 太 減量 ダンベル)
    }
  }

  # A speed whose time comes first, as a wage's does: `時速80キロ`.
  @speeds %{ja: %{"時速" => "hour", "分速" => "minute", "秒速" => "second"}}

  # What everyone calls a kilogram, in each language written in Latin letters.
  # Japanese `キロ` is a kilometre as often.
  @kilograms ~w(kilo kilos)

  @never_zones %{de: ~w(ist Ist), fr: ~w(est Est), es: ~w(est sin)}

  @weekends %{
    en: ["weekend", "weekends"],
    de: ["wochenende", "wochenenden"],
    fr: ["week-end", "week-ends", "weekend", "weekends"],
    es: ["fin de semana", "fines de semana"],
    ja: ["週末"]
  }

  @half_years %{de: ~w(halbjahr halbjahrs), fr: ~w(semestre), es: ~w(semestre)}

  @before_year %{de: ["um"]}

  @plural_units %{
    en: ~w(days weeks months years hours minutes seconds),
    de: ~w(tage wochen monate jahre stunden minuten sekunden),
    fr: ~w(jours semaines mois années ans heures minutes secondes),
    es: ~w(días semanas meses años horas minutos segundos)
  }

  @date_articles %{
    en: ~w(the),
    de: ~w(den dem der),
    fr: ~w(le la),
    es: ~w(el día),
    ja: []
  }

  # The article between a price and what it is for: `5 € das Kilo`, `20 € la hora`.
  @rate_articles %{
    de: ~w(der die das),
    fr: ["le", "la", "l'", "l’"],
    es: ~w(el la)
  }

  # What stands between a quantity and its rate: `8 hours at $20/hour`, `8
  # Stunden zu 20 €/Stunde`. Most of them also convert.
  @at_rate %{
    en: ["at", "@"],
    de: ["zu", "à", "bei", "@"],
    fr: ["à", "@"],
    es: ["a", "@"],
    ja: ["@"]
  }

  # Words that say how often an amount is paid, and so make a rate of it:
  # `時給2500円` is 2,500 yen an hour.
  @wages %{
    ja: %{
      "時給" => "hour",
      "日給" => "day",
      "週給" => "week",
      "月給" => "month",
      "年収" => "year",
      "月" => "month",
      "週" => "week"
    }
  }

  # The particle between such a rate and how long it is paid for: `時給2500円で
  # 8時間`.
  @rate_first %{
    en: ["for"],
    de: ["für"],
    fr: ["pendant", "pour"],
    es: ["durante", "por"],
    ja: ["で"]
  }

  # Words that make a number larger, and by how much. German, French and
  # Spanish count a billion as a million million. French `cent` is left out,
  # since `5 cents` are coins, and Spanish `miles`, which are a distance. A
  # `quinzaine` and a `quincena` are two weeks.
  @scales %{
    en: %{
      12 => ~w(dozen),
      100 => ~w(hundred),
      1_000 => ~w(thousand thousands),
      100_000 => ~w(lakh lakhs),
      1_000_000 => ~w(million millions mn),
      10_000_000 => ~w(crore crores),
      1_000_000_000 => ~w(billion billions bn),
      1_000_000_000_000 => ~w(trillion trillions)
    },
    de: %{
      12 => ~w(dutzend),
      100 => ~w(hundert),
      1_000 => ~w(tausend tsd),
      1_000_000 => ~w(million millionen mio),
      1_000_000_000 => ~w(milliarde milliarden mrd),
      1_000_000_000_000 => ~w(billion billionen)
    },
    fr: %{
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
    },
    es: %{
      10 => ~w(decena decenas),
      12 => ~w(docena docenas),
      20 => ~w(veintena),
      100 => ~w(centenar centenares),
      1_000 => ~w(mil),
      1_000_000 => ~w(millón millones),
      1_000_000_000_000 => ~w(billón billones)
    },
    ja: %{
      100 => ~w(百),
      1_000 => ~w(千),
      10_000 => ~w(万),
      100_000_000 => ~w(億),
      1_000_000_000_000 => ~w(兆),
      12 => ~w(ダース)
    }
  }

  @scale_words (for {language, scales} <- @scales, into: %{} do
                  words = for {scale, forms} <- scales, form <- forms, do: {form, scale}

                  {language, Name.folded_index(Map.new(words))}
                end)

  # The nouns for one of so many equal parts. Japanese writes any other than a
  # half with its numbers, `3分の1`.
  @shares %{
    en: %{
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
    },
    de: %{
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
    },
    fr: %{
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
    },
    es: %{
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
    },
    ja: %{2 => ~w(半分)}
  }

  @share_words (for {language, shares} <- @shares, into: %{} do
                  words = for {share, forms} <- shares, form <- forms, do: {form, share}

                  {language, Name.folded_index(Map.new(words))}
                end)

  # How many of them there are: `two thirds`.
  @counts %{
    en: %{
      "one" => 1,
      "two" => 2,
      "three" => 3,
      "four" => 4,
      "five" => 5,
      "six" => 6,
      "seven" => 7,
      "eight" => 8,
      "nine" => 9
    },
    de: %{
      "zwei" => 2,
      "drei" => 3,
      "vier" => 4,
      "fünf" => 5,
      "sechs" => 6,
      "sieben" => 7,
      "acht" => 8,
      "neun" => 9
    },
    fr: %{
      "deux" => 2,
      "trois" => 3,
      "quatre" => 4,
      "cinq" => 5,
      "six" => 6,
      "sept" => 7,
      "huit" => 8,
      "neuf" => 9
    },
    es: %{
      "dos" => 2,
      "tres" => 3,
      "cuatro" => 4,
      "cinco" => 5,
      "seis" => 6,
      "siete" => 7,
      "ocho" => 8,
      "nueve" => 9
    }
  }

  # The articles that have `of` in them, `die Hälfte der Kosten` and `la moitié
  # du prix`. They mean it after a share and are ordinary words elsewhere.
  @genitives %{de: ~w(der des), fr: ~w(du des), es: ~w(del)}

  # Words that an abbreviation with an `s` after it spells: `3 aus dem Haus` is
  # not three astronomical units, nor `Team 5 has` five hectares. Spanish `has`
  # is not here, since hectares are written so.
  @never_units %{
    de: ~w(aus ins ums teilen),
    en: ~w(has),
    es: ~w(luz mis),
    fr: ~w(mis ses ton)
  }

  # Prepositions that are an abbreviation too, `um` as µm is typed and `au` the
  # astronomical unit. What follows says which: `3 um den Tisch`, `5 um in mm`.
  @unit_prepositions %{de: ~w(um), fr: ~w(au)}

  # What makes the number before it an amount and is no unit: how one thing
  # differs from another, `um 2.50 teurer`, and money that several countries
  # have. Only German asks, whose `um` says when and by how much.
  @amounts %{
    de: ~w(
      mehr weniger höher niedriger länger kürzer größer kleiner breiter schwerer leichter teurer
      billiger günstiger schneller langsamer mal pro je
      erhöht erhöhen erhöhte gestiegen steigen steigt stieg angehoben anheben gewachsen
      gesenkt senken senkt sinken sinkt gesunken gefallen fallen fällt fiel reduziert reduzieren
      gekürzt kürzen verringert verringern verlängert verlängern verkürzt verkürzen
      franken kronen rappen cent punkte
    )
  }

  # What stands between the two ends of a range of time: `9 to 5pm`, `9 bis 17
  # Uhr`. Each is one of the conversion words, and the others ask for a zone.
  @until %{
    en: ["to"],
    de: ["bis"],
    fr: ["à"],
    es: ["a"],
    ja: []
  }

  # What may stand between a date and the calendar it is asked for in, where a
  # conversion word does not: `im jüdischen Kalender`, `au calendrier hébreu`.
  # An article after a conversion word is here too. A calendar's name has to
  # follow, so none of these words means anything on its own.
  @calendar_openings %{
    en: ["in the", "to the", "into the", "as the", "on the", "by the", "according to the"],
    de: ["im", "in den", "in dem", "in einen", "zum", "nach dem", "gemäß dem", "laut"],
    fr: ["dans le", "au", "selon le", "suivant le", "vers le"],
    es: ["en el", "al", "según el", "a el"],
    ja: []
  }

  # What a currency is called without its country, which CLDR never says: it
  # has `US dollar` and `British pound`, and no plain `dollar` or `pound`.
  #
  # Each is the currency its bare symbol already means in `Reckon.Currency`
  # — `dollars` is `$` and `pounds` is `£` — with a few more that belong to one
  # country alone. A name that could be several, such as `franc`, `peso` or
  # `krone`, is left out, and so is one that is an ordinary word: `real`,
  # `rand` and `mark` would turn prose into money.
  #
  # The first form is the noun itself, as CLDR writes it inside the full name.
  @currency_nouns %{
    en: %{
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
    },
    de: %{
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
    },
    fr: %{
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
    },
    es: %{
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
    },
    ja: %{
      USD: ["ドル"],
      GBP: ["ポンド"],
      JPY: ["円"],
      INR: ["ルピー"],
      RUB: ["ルーブル"],
      KRW: ["ウォン"],
      ILS: ["シェケル"],
      TRY: ["リラ"],
      VND: ["ドン"],
      UAH: ["フリヴニャ"],
      NGN: ["ナイラ"],
      THB: ["バーツ"],
      CNY: ["人民元"],
      HUF: ["フォリント"],
      MYR: ["リンギット"],
      PLN: ["ズウォティ"]
    }
  }

  # Looked up with accents folded away, as every other name a reader types is.
  @currency_codes (for {language, nouns} <- @currency_nouns, into: %{} do
                     codes = for {code, forms} <- nouns, form <- forms, do: {form, code}

                     {language, Name.folded_index(Map.new(codes))}
                   end)

  # The nouns that several countries have one of, each under the currency to
  # offer as an example. They are money where the reader's own currency is
  # called that, and otherwise there is no telling which is meant.
  @shared_currency_nouns %{
    en: %{
      CHF: ["franc", "francs"],
      MXN: ["peso", "pesos"],
      NOK: ["krone", "kroner"],
      SEK: ["krona"],
      KWD: ["dinar", "dinars"],
      AED: ["dirham", "dirhams"],
      SAR: ["riyal", "riyals", "rial", "rials"],
      KES: ["shilling", "shillings"]
    },
    de: %{
      CHF: ["franc", "francs"],
      MXN: ["peso", "pesos"],
      NOK: ["krone", "kronen"],
      KWD: ["dinar", "dinare"],
      AED: ["dirham", "dirhams"],
      SAR: ["riyal", "riyals", "rial", "rials"],
      KES: ["schilling"]
    },
    fr: %{
      CHF: ["franc", "francs"],
      MXN: ["peso", "pesos"],
      NOK: ["couronne", "couronnes"],
      KWD: ["dinar", "dinars"],
      AED: ["dirham", "dirhams"],
      SAR: ["riyal", "riyals", "rial", "rials"],
      KES: ["shilling", "shillings"]
    },
    es: %{
      CHF: ["franco", "francos"],
      MXN: ["peso", "pesos"],
      NOK: ["corona", "coronas"],
      KWD: ["dinar", "dinares"],
      AED: ["dírham", "dírhams", "dirham", "dirhams"],
      SAR: ["rial", "riales", "riyal", "riyales"],
      KES: ["chelín", "chelines"]
    },
    ja: %{
      CHF: ["フラン"],
      MXN: ["ペソ"],
      NOK: ["クローネ"],
      SEK: ["クローナ"],
      KWD: ["ディナール"],
      AED: ["ディルハム"],
      SAR: ["リヤル", "リアル"],
      KES: ["シリング"]
    }
  }

  @shared_currency_codes (for {language, nouns} <- @shared_currency_nouns, into: %{} do
                            codes = for {code, forms} <- nouns, form <- forms, do: {form, code}

                            {language, Name.folded_index(Map.new(codes))}
                          end)

  # What money is in without being converted, `100 EUR in cash`, or is spent on,
  # `200 EUR in breakfast`.
  @money_forms %{
    en: ~w(cash total tips fees change coins notes bills cheques checks stamps vouchers savings
           stock stocks shares bonds advance full person credit debt taxes tax interest rent
           breakfast brunch lunch dinner supper food meals drinks coffee groceries petrol gas fuel
           clothes books gifts donations travel transport parking tolls postage shipping materials
           supplies repairs tuition insurance utilities bookings sales revenue income expenses costs
           damages losses profit profits wages salary salaries bonuses commission deposits),
    de: ~w(bar bargeld summe münzen scheinen raten schecks gutscheinen aktien steuern gebühren
           trinkgeld kleingeld frühstück mittagessen abendessen essen lebensmitteln kleidung
           büchern geschenken spenden miete benzin material reparaturen),
    fr: ~w(espèces liquide total tout pièces billets chèques actions avance frais),
    es: ~w(efectivo total monedas billetes cheques acciones propinas gastos),
    ja: ~w(現金 合計)
  }

  # Nouns that are as likely to be another word after a number: `3 won games`,
  # `5 sterling silver rings`. They are read as what to convert to.
  @ambiguous_currency_nouns %{en: ["won", "sterling"]}

  # What the quantity is *for*, which is the other half of what CLDR needs to
  # pick a unit. The territory alone says an American measures length in feet;
  # the usage is what makes 1.8 m come back as `5 foot 10.87 inch` rather than
  # `5.91 foot`, and what gives a British weight in stone.
  #
  # These words are only read as usages directly after the preference word —
  # `in local height units`, never `height` on its own. That is what keeps
  # `height = 1.8 m` a declaration: a calculator whose vocabulary quietly
  # claimed `height`, `weight` and `floor` would break more sheets than the
  # feature is worth.
  @usages %{
    en: %{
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
    },
    de: %{
      "währung" => :currency,
      "körpergröße" => :person_height,
      "größe" => :person_height,
      "gewicht" => :person,
      "flüssigkeit" => :fluid,
      "straße" => :road,
      "land" => :land,
      "wohnfläche" => :floor_space
    },
    fr: %{
      "devise" => :currency,
      "monnaie" => :currency,
      "taille" => :person_height,
      "poids" => :person,
      "liquide" => :fluid,
      "route" => :road,
      "terrain" => :land,
      "surface" => :floor_space
    },
    es: %{
      "moneda" => :currency,
      "altura" => :person_height,
      "peso" => :person,
      "líquido" => :fluid,
      "carretera" => :road,
      "terreno" => :land,
      "superficie" => :floor_space
    },
    ja: %{
      "通貨" => :currency,
      "身長" => :person_height,
      "体重" => :person,
      "液体" => :fluid,
      "道路" => :road,
      "土地" => :land
    }
  }

  @doc """
  The function a word names, when that word is alone on a line.

  ### Arguments

  * `word` is the line's whole text, trimmed.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, function}` where function is `:sum`, `:average`, `:median`,
    `:count`, `:minimum` or `:maximum`.

  * `:error` when the word names no function in this locale, which is what
    makes `somme` a calculation on a French sheet and prose on an English one.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.aggregate("sum", english)
      {:ok, :sum}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.aggregate("Mean", english)
      {:ok, :average}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.aggregate("Durchschnitt", german)
      {:ok, :average}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.aggregate("breakfast", english)
      :error

  """
  @spec aggregate(String.t(), Locales.tag()) :: {:ok, aggregate()} | :error
  def aggregate(word, locale) when is_binary(word) do
    word = String.downcase(word)

    @aggregates
    |> Map.get(language(locale), @aggregates.en)
    |> Enum.find_value(:error, fn {function, words} ->
      if word in words do
        {:ok, function}
      end
    end)
  end

  @doc false
  # Whether a word is a subtotal, which a total below it has in it.
  @spec subtotal?(String.t(), Locales.tag()) :: boolean()
  def subtotal?(word, locale) do
    String.downcase(word) in Map.get(@subtotals, language(locale), @subtotals.en)
  end

  @doc false
  # The words for a total, longest first.
  @spec totals(Locales.tag()) :: [String.t()]
  def totals(locale) do
    @aggregates
    |> Map.get(language(locale), @aggregates.en)
    |> Map.fetch!(:sum)
    |> Enum.sort_by(&String.length/1, :desc)
  end

  @doc """
  The sun or moon events that a line of words names.

  ### Arguments

  * `words` are the line's words, in order.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A list of `{event, form}` with no event twice, where `event` is `:sunrise`,
    `:sunset`, `:moonrise`, `:moonset`, `:moon_phase` or `:daylight` and `form` is
    how it is written. It is empty for nearly every line.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.sky_events(["sunrise", "tomorrow"], english)
      [sunrise: "sunrise"]

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.sky_events(["lever", "du", "soleil"], french)
      [sunrise: "lever du soleil"]

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.sky_events(["月", "の", "出"], japanese)
      [moonrise: "月の出"]

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.sky_events(["breakfast"], english)
      []

  """
  @spec sky_events([String.t()], Locales.tag()) :: [{atom(), String.t()}]
  def sky_events(words, locale) when is_list(words) do
    spaced = Enum.map_join(words, " ", &String.downcase/1)

    @sky
    |> Map.get(language(locale), @sky.en)
    |> sky_forms()
    |> Enum.reduce({[], spaced}, &event_named/2)
    |> elem(0)
    |> Enum.reverse()
    |> Enum.uniq_by(fn {event, _form} -> event end)
  end

  # The form is taken out, so the `日の出` of a longer one is not named again.
  defp event_named({form, event}, {events, line}) do
    words = String.split(line)
    tight = Enum.join(words)

    cond do
      not names_event?(form, words, line, tight) -> {events, line}
      latin_script?(form) -> {[{event, form} | events], String.replace(line, form, "·")}
      true -> {[{event, form} | events], String.replace(tight, form, "·")}
    end
  end

  # Longest first, so `phase of the moon` is read as the phase rather than
  # `moon` alone being caught by a shorter form.
  defp sky_forms(table) do
    for({event, forms} <- table, form <- forms, do: {form, event})
    |> Enum.sort_by(fn {form, _event} -> -String.length(form) end)
  end

  defp names_event?(form, words, spaced, tight) do
    cond do
      String.contains?(form, " ") -> String.contains?(spaced, form)
      form in words -> true
      latin_script?(form) -> false
      true -> String.contains?(tight, form)
    end
  end

  defp latin_script?(form) do
    String.match?(form, ~r/[a-z]/u)
  end

  @doc """
  The currency a bare noun such as `dollars` names by custom.

  ### Arguments

  * `noun` is the noun as written, in any case, with or without its accents.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, code}` where `code` is an ISO 4217 code as an atom. Whether a reader
    means their own country's instead is for `Reckon.Currency` to say.

  * `:error` when the noun names no currency, or could name several.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.currency_noun("pounds", english)
      {:ok, :GBP}

      iex> {:ok, spanish} = Reckon.Locales.resolve("es")
      iex> Reckon.Lexicon.currency_noun("Dolares", spanish)
      {:ok, :USD}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.currency_noun("francs", english)
      :error

  """
  @spec currency_noun(String.t(), Locales.tag()) :: {:ok, atom()} | :error
  def currency_noun(noun, locale) when is_binary(noun) do
    @currency_codes
    |> Map.get(language(locale), @currency_codes.en)
    |> Map.fetch(Name.fold(noun))
  end

  @doc """
  An example of the currencies a noun such as `francs` could be, where several
  countries have one.

  ### Arguments

  * `noun` is the noun as written, in any case, with or without its accents.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * An ISO 4217 code as an atom, or

  * `nil` when the noun names no currency, or one alone.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.shared_currency_noun("francs", english)
      :CHF

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.shared_currency_noun("yen", english)
      nil

  """
  @spec shared_currency_noun(String.t(), Locales.tag()) :: atom() | nil
  def shared_currency_noun(noun, locale) when is_binary(noun) do
    @shared_currency_codes
    |> Map.get(language(locale), @shared_currency_codes.en)
    |> Map.get(Name.fold(noun))
  end

  @doc """
  Whether a word says what form money is in or what it is spent on, and not
  what to convert it to: the `cash` of `100 EUR in cash`.

  ### Arguments

  * `word` is the word as written, in any case.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.money_form?("cash", english)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.money_form?("bananas", english)
      false

  """
  @spec money_form?(String.t(), Locales.tag()) :: boolean()
  def money_form?(word, locale) when is_binary(word) do
    String.downcase(word) in Map.get(@money_forms, language(locale), [])
  end

  @doc """
  Whether a currency's noun is another word as often, after a number.

  ### Arguments

  * `noun` is the noun as written.

  * `locale` is the locale whose vocabulary to read. English alone has such
    nouns.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.ambiguous_currency_noun?("won", english)
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.ambiguous_currency_noun?("won", german)
      false

  """
  @spec ambiguous_currency_noun?(String.t(), Locales.tag()) :: boolean()
  def ambiguous_currency_noun?(noun, locale) when is_binary(noun) do
    String.downcase(noun) in Map.get(@ambiguous_currency_nouns, language(locale), [])
  end

  @doc """
  The bare nouns for each currency that has one.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A map from an ISO 4217 code to its forms, the noun itself first.

  ### Example

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.currency_nouns(german)[:GBP]
      ["pfund", "pfund sterling"]

  """
  @spec currency_nouns(Locales.tag()) :: %{atom() => [String.t()]}
  def currency_nouns(locale) do
    Map.get(@currency_nouns, language(locale), @currency_nouns.en)
  end

  @doc """
  The trip vocabulary for a locale.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A map with `:opens`, `:ends`, `:stays` and `:at`, each a list of lowercased
    forms.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.trip(german).opens
      ["reise"]

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> "nuits" in Reckon.Lexicon.trip(french).stays
      true

  """
  @spec trip(Locales.tag()) :: %{
          opens: [String.t()],
          ends: [String.t()],
          stays: [String.t()],
          at: [String.t()]
        }
  def trip(locale) do
    Map.get(@trip, language(locale), @trip.en)
  end

  @doc """
  Whether a word names a sales tax.

  ### Arguments

  * `word` is the word to test.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.tax?("VAT", english)
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.tax?("MwSt", german)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.tax?("breakfast", english)
      false

  """
  @spec tax?(String.t(), Locales.tag()) :: boolean()
  def tax?(word, locale) when is_binary(word) do
    String.downcase(word) in Map.get(@taxes, language(locale), @taxes.en)
  end

  @doc """
  The words that qualify a year as uncertain.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A map with `:approximate` and `:before_era`, each a list of lowercased
    forms.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> "ungefähr" in Reckon.Lexicon.uncertainty(german).approximate
      true

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> "紀元前" in Reckon.Lexicon.uncertainty(japanese).before_era
      true

  """
  @spec uncertainty(Locales.tag()) :: %{approximate: [String.t()], before_era: [String.t()]}
  def uncertainty(locale) do
    Map.get(@uncertainty, language(locale), @uncertainty.en)
  end

  @doc """
  The financial vocabulary for a locale.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A map with `:repayment`, `:interest`, `:present_value`, `:joins`,
    `:total` and `:compounding` — each a list of lowercased forms — and
    `:frequencies`, a map from form to `:daily`, `:weekly`, `:monthly`,
    `:quarterly` or `:annually`.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> "zinsen" in Reckon.Lexicon.finance(german).interest
      true

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.finance(french).frequencies["mensuelle"]
      :monthly

  """
  @spec finance(Locales.tag()) :: map()
  def finance(locale) do
    Map.get(@finance, language(locale), @finance.en)
  end

  @doc """
  Returns the moment a word or phrase names relative to the present, if any.

  A day is named: `now`, `today`, `tomorrow`, `yesterday` and, where the
  locale has words for them, the day either side of those. A period is
  described, as `{period, offset}` — `{:month, 1}` for `next month` — for a
  month, a year and a quarter, at an offset of -1, 0 or 1.

  ### Arguments

  * `word` is the surface form to look up. A phrase is written with one space
    between its words, as the tokenizer rejoins it.

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, deictic}` where deictic names a day, such as `:today`, or
    describes a period, such as `{:month, -1}`, or

  * `:error` otherwise.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.deictic("today", english)
      {:ok, :today}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.deictic("next month", english)
      {:ok, {:month, 1}}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.deictic("letztes Jahr", german)
      {:ok, {:year, -1}}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.deictic("Tuesday", english)
      :error

  """
  @spec deictic(String.t(), Locales.tag()) :: {:ok, deictic()} | :error
  def deictic(word, locale) when is_binary(word) do
    downcased = String.downcase(word)

    locale
    |> deictics()
    |> Enum.find_value(:error, fn {moment, forms} ->
      if downcased in forms do
        {:ok, moment}
      end
    end)
  end

  @doc """
  Returns the role a word plays in the given locale, if any.

  Lookup is case-insensitive.

  ### Arguments

  * `word` is the surface form to look up.

  * `locale` is a locale identifier. Only locales with an authored lexicon
    resolve.

  ### Returns

  * `{:ok, role}` when the word is in the locale's lexicon.

  * `:error` otherwise.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.role("to", english)
      {:ok, :to}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.role("PER", english)
      {:ok, :per}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.role("meters", english)
      :error

  """
  @spec role(String.t(), Locales.tag()) :: {:ok, role()} | :error
  def role(word, locale) when is_binary(word) do
    downcased = String.downcase(word)

    locale
    |> lexicon()
    |> Enum.find_value(:error, fn {role, forms} ->
      if downcased in forms do
        {:ok, role}
      end
    end)
  end

  @doc """
  Parts a word from the "of" elided onto the front of it.

  French writes `de` as `d'` before a vowel and joins it to the word after, so
  `d'août` is two words with no space between them.

  ### Arguments

  * `word` is the word to part, in any case.

  * `locale` is a locale identifier. Only a locale whose lexicon has an elided
    form parts anything.

  ### Returns

  * `{elided, rest}`, which put together are the word. `elided` is empty when
    there is nothing to part.

  ### Examples

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.split_elision("d'août", french)
      {"d'", "août"}

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.split_elision("mars", french)
      {"", "mars"}

  """
  @spec split_elision(String.t(), Locales.tag()) :: {String.t(), String.t()}
  def split_elision(word, locale) when is_binary(word) do
    if String.contains?(word, @apostrophes) do
      part_elision(word, locale)
    else
      {"", word}
    end
  end

  defp part_elision(word, locale) do
    {opening, rest} = String.split_at(word, 2)

    if rest != "" and String.ends_with?(opening, @apostrophes) and
         match?({:ok, :of}, role(opening, locale)) do
      {opening, rest}
    else
      {"", word}
    end
  end

  @doc """
  Returns the whole lexicon table for a locale.

  ### Arguments

  * `locale` is a locale identifier.

  ### Returns

  * A map of role to surface forms. Locales without an authored lexicon return
    the `:en` table, so a sheet degrades to English operator words rather than
    losing the ability to calculate.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Map.fetch!(Reckon.Lexicon.lexicon(english), :to)
      ["to", "in", "as", "->"]

  """
  @spec lexicon(Locales.tag()) :: %{role() => [String.t()]}
  def lexicon(locale) do
    Map.get(@lexicons, language(locale), @lexicons.en)
  end

  @doc """
  Every surface form this locale had to be told, rather than read from CLDR.

  The five authored tables and nothing else: the operator lexicon, the
  recurrence words a rule set cannot spell, preference targets, usages and the
  totalling words. It deliberately excludes everything CLDR supplies through
  `Reckon.Lexicon.Words`, so `heute` and `zweiter` do not appear while
  `jeden` and `letzte` do — which is the distinction being shown.

  ### Arguments

  * `locale` is the locale whose authored vocabulary is wanted.

  ### Returns

  * A `MapSet` of lowercased forms.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> authored = Reckon.Lexicon.authored(english)
      iex> MapSet.member?(authored, "every")
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> authored = Reckon.Lexicon.authored(english)
      iex> MapSet.member?(authored, "friday")
      false

  """
  @spec authored(Locales.tag()) :: MapSet.t(String.t())
  def authored(locale) do
    language = language(locale)
    recurrence = Map.get(@recurrence, language, @recurrence.en)

    [
      @lexicons
      |> Map.get(language, @lexicons.en)
      |> Map.values()
      |> List.flatten(),
      recurrence.every,
      recurrence.weekday,
      recurrence.what,
      List.flatten(recurrence.day_of_week),
      Map.keys(recurrence.ordinals),
      recurrence.links
      |> Map.values()
      |> List.flatten(),
      recurrence.exceptions
      |> Map.values()
      |> List.flatten()
      |> Enum.flat_map(&String.split/1),
      @aggregates
      |> Map.get(language, @aggregates.en)
      |> Map.values()
      |> List.flatten(),
      Map.get(@preferences, language, @preferences.en),
      @usages
      |> Map.get(language, @usages.en)
      |> Map.keys(),
      # Split, because a form may be several words — `lever du soleil` is three
      # — and what the underline marks is words.
      @sky
      |> Map.get(language, @sky.en)
      |> Map.values()
      |> List.flatten()
      |> Enum.flat_map(&String.split/1),
      @trip
      |> Map.get(language, @trip.en)
      |> Map.values()
      |> List.flatten(),
      Map.get(@taxes, language, @taxes.en),
      Map.get(@at_rate, language, @at_rate.en),
      Map.get(@rate_first, language, []),
      Map.get(@halves, language, []),
      @wages
      |> Map.get(language, %{})
      |> Map.keys(),
      for table <- [@scales, @shares] do
        table
        |> Map.get(language, table.en)
        |> Map.values()
      end,
      @counts
      |> Map.get(language, %{})
      |> Map.keys(),
      @currency_nouns
      |> Map.get(language, @currency_nouns.en)
      |> Map.values()
      |> List.flatten()
      |> Enum.flat_map(&String.split/1),
      @finance
      |> Map.get(language, @finance.en)
      |> Map.drop([:frequencies])
      |> Map.values()
      |> List.flatten()
      |> Enum.flat_map(&String.split/1),
      @finance
      |> Map.get(language, @finance.en)
      |> Map.fetch!(:frequencies)
      |> Map.keys(),
      @uncertainty
      |> Map.get(language, @uncertainty.en)
      |> Map.values()
      |> List.flatten()
      # CLDR supplies the rest: month and weekday names, unit names, currency
      # symbols and the words for a calendar unit, so a duration and an amount
      # are read in every locale without a word of them being written here.
    ]
    |> List.flatten()
    |> Enum.map(&String.downcase/1)
    |> MapSet.new()
  end

  @doc false
  # The words from CLDR with the forms it leaves out, and each apostrophe as it
  # is typed.
  @spec build_deictics(atom(), %{deictic() => [String.t()]}) :: %{deictic() => [String.t()]}
  def build_deictics(language, words) do
    words
    |> Map.merge(Map.get(@more_deictics, language, %{}), fn _moment, forms, more ->
      forms ++ more
    end)
    |> Map.new(fn {moment, forms} ->
      {moment, Enum.uniq(forms ++ Enum.map(forms, &String.replace(&1, "’", "'")))}
    end)
  end

  @doc """
  Returns the deictic table for a locale.

  Used by the tokenizer to build a segmentation vocabulary for scripts written
  without word spaces.

  ### Arguments

  * `locale` is a locale identifier.

  ### Returns

  * A map of moment to surface forms.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Map.fetch!(Reckon.Lexicon.deictics(english), :today)
      ["today"]

  """
  @spec deictics(Locales.tag()) :: %{deictic() => [String.t()]}
  def deictics(locale) do
    locale
    |> language()
    |> Tables.deictics()
  end

  @doc """
  Returns whether a word or a phrase marks a line as recurring.

  Most locales mark it with one word — `every`, `jeden`, `chaque`, `cada` —
  and French and Spanish also mark it with two, because `tous` and `todos`
  mean "every" only with the definite article behind them: `tous les mois`,
  `todos los meses`. Both are entries here, so a caller tests whichever it
  has in hand.

  ### Arguments

  * `word` is the surface form to test, already downcased. A two-word marker
    is written with one space between its words.

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.every?("every", english)
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.every?("jeden", german)
      true

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.every?("tous les", french)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.every?("jeden", english)
      false

  """
  @spec every?(String.t(), Locales.tag()) :: boolean()
  def every?(word, locale) when is_binary(word) do
    word in recurrence(locale).every
  end

  @doc """
  Returns the period a recurrence marker carries in its own word.

  Most locales write the marker and the period apart — `every month`, `every
  other week` — and the period is the unit standing beside the marker, which
  CLDR already names, while the interval is a word `interval/2` reads.
  Japanese joins all of it, so `毎月` is "every month" in one word and `隔月`
  is "every other month", with no unit in the line to read. Those pairings
  are authored per locale, beside the markers themselves, and answer with the
  same CLDR unit identifier the separated forms resolve to.

  ### Arguments

  * `word` is the surface form to test, already downcased.

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, {unit, interval}}` where `unit` is a CLDR unit identifier such as
    `"month"` and `interval` is how many of them apart the occurrences fall,
    or

  * `:error` when the word carries no period.

  ### Examples

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.period("毎月", japanese)
      {:ok, {"month", 1}}

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.period("隔月", japanese)
      {:ok, {"month", 2}}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.period("every", english)
      :error

  """
  @spec period(String.t(), Locales.tag()) :: {:ok, {String.t(), pos_integer()}} | :error
  def period(word, locale) when is_binary(word) do
    periods = Map.get(recurrence(locale), :periods, %{})

    Map.fetch(periods, word)
  end

  @doc """
  Returns how many periods apart a word spaces a recurrence.

  `every other week` is every second week, and the word saying so may be an
  idiom with no number in it (`other`), the locale's spelling of the number
  (`two`, `zwei`, `deux`, `dos`) or of the position (`second`, `zweiten`,
  `segundo`). Both spellings come from the locale's own CLDR rule sets; only
  the idiom is authored.

  ### Arguments

  * `word` is the surface form to test, already downcased.

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, count}` where `count` is two or more, or

  * `:error` when the word spaces nothing out.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.interval("other", english)
      {:ok, 2}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.interval("zwei", german)
      {:ok, 2}

      iex> {:ok, spanish} = Reckon.Locales.resolve("es")
      iex> Reckon.Lexicon.interval("segundo", spanish)
      {:ok, 2}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.interval("week", english)
      :error

  """
  @spec interval(String.t(), Locales.tag()) :: {:ok, pos_integer()} | :error
  def interval(word, locale) when is_binary(word) do
    intervals = Map.get(recurrence(locale), :intervals, %{})

    Map.fetch(intervals, word)
  end

  @doc """
  Returns whether a word names a working day.

  ### Arguments

  * `word` is the surface form to test, already downcased.

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.weekday?("weekdays", english)
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.weekday?("werktage", german)
      true

  """
  @spec weekday?(String.t(), Locales.tag()) :: boolean()
  def weekday?(word, locale) when is_binary(word) do
    word in recurrence(locale).weekday
  end

  @doc """
  Returns how a word joins two weekdays, if it does.

  ### Arguments

  * `word` is the surface form to look up, already downcased.

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, :join}` for a word that adds another day, `{:ok, :span}` for one
    that runs from the first to the second, and `:error` otherwise.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.link("and", english)
      {:ok, :join}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.link("bis", german)
      {:ok, :span}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.link("except", english)
      :error

  """
  @spec link(String.t(), Locales.tag()) :: {:ok, :join | :span} | :error
  def link(word, locale) when is_binary(word) do
    links = recurrence(locale).links

    cond do
      word in links.join -> {:ok, :join}
      word in links.span -> {:ok, :span}
      true -> :error
    end
  end

  @doc """
  Returns the words that say when a recurrence begins or ends.

  ### Arguments

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * A map with `:words`, a list of `{phrase, kind}` with the longest phrase
    first; `:skip`, the words that may stand between the phrase and the date;
    and `:side`, which is `:after` where the phrase is written behind the date
    and `:before` otherwise.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {["until"], :until} in Reckon.Lexicon.bounds(english).words
      true

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.bounds(japanese).side
      :after

  """
  @spec bounds(Locales.tag()) :: %{
          words: [{[String.t()], atom()}],
          skip: [String.t()],
          side: :before | :after
        }
  def bounds(locale) do
    {skip, phrases} = Map.pop!(recurrence(locale).bounds, :skip)

    words =
      for {kind, phrases} <- phrases, phrase <- phrases do
        {String.split(phrase), kind}
      end

    side =
      if Locales.language(locale) == :ja do
        :after
      else
        :before
      end

    # `bis` is both `until` and `to`, and is `to` where there is a beginning.
    %{
      words: Enum.sort_by(words, fn {words, kind} -> {-length(words), kind != :to} end),
      skip: skip,
      side: side
    }
  end

  @doc """
  Returns the phrases that leave days out of a recurrence.

  ### Arguments

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * A list of `{words, kind}`, the longest phrase first. `kind` is `:before`
    for a phrase written in front of the days it leaves out, `:after` for one
    written behind them, and `:maybe` for one that leaves days out only when a
    weekday follows it.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> {["except"], :before} in Reckon.Lexicon.exceptions(english)
      true

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> List.last(Reckon.Lexicon.exceptions(japanese))
      {["以外"], :after}

  """
  @spec exceptions(Locales.tag()) :: [{[String.t()], :before | :after | :maybe}]
  def exceptions(locale) do
    phrases =
      for {kind, phrases} <- recurrence(locale).exceptions, phrase <- phrases do
        {String.split(phrase), kind}
      end

    Enum.sort_by(phrases, fn {words, _kind} -> length(words) end, :desc)
  end

  @doc """
  Returns the position a spelled ordinal names, if any.

  Written ordinals — `4th`, `4.`, `4e` — are not here. Those reach the parser
  as `:ordinal` tokens, having been assembled from a number and its suffix by
  the tokenizer.

  ### Arguments

  * `word` is the surface form to look up, already downcased.

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `{:ok, position}`, where `-1` means the last. `:error` otherwise.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.ordinal("fourth", english)
      {:ok, 4}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.ordinal("letzten", german)
      {:ok, -1}

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.ordinal("dernière", french)
      {:ok, -1}

      iex> {:ok, british} = Reckon.Locales.resolve("en-GB")
      iex> Reckon.Lexicon.ordinal("fourth", british)
      {:ok, 4}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.ordinal("Tuesday", english)
      :error

  """
  @spec ordinal(String.t(), Locales.tag()) :: {:ok, integer()} | :error
  def ordinal(word, locale) when is_binary(word) do
    Map.fetch(recurrence(locale).ordinals, word)
  end

  @doc """
  Returns whether a word is one that `how many` is asked with.

  ### Arguments

  * `word` is the surface form to test, already downcased.

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.how_many?("many", english)
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.how_many?("viele", german)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.how_many?("few", english)
      false

  """
  @spec how_many?(String.t(), Locales.tag()) :: boolean()
  def how_many?(word, locale) when is_binary(word) do
    word in Map.get(recurrence(locale), :how_many, [])
  end

  @doc """
  Returns whether the words name a "which day of the week" question.

  Matched as word *sets* rather than single markers, because the question is a
  compound in most languages — `day` and `week` in English, `jour` and
  `semaine` in French — and claiming either word alone would swallow far too
  many ordinary lines.

  German is why this is separate from `weekday?/2` at all: `Werktag` is a
  working day and `Wochentag` a day of the week, and a table that flattened
  them would answer the wrong one of the two questions.

  ### Arguments

  * `words` are the line's words, already downcased.

  * `locale` is a `t:Localize.LanguageTag.t/0`.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.day_of_week?(~w(what day of the week is it), english)
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.day_of_week?(~w(welcher wochentag), german)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.day_of_week?(~w(is it a workday), english)
      false

  """
  @spec day_of_week?([String.t()], Locales.tag()) :: boolean()
  def day_of_week?(words, locale) when is_list(words) do
    locale
    |> recurrence()
    |> Map.get(:day_of_week, [])
    |> Enum.any?(fn required -> Enum.all?(required, &(&1 in words)) end)
  end

  @doc """
  Returns the recurrence table for a locale.

  Used by the tokenizer to build a segmentation vocabulary for scripts written
  without word spaces.

  ### Arguments

  * `locale` is a locale identifier.

  ### Returns

  * A map with `:every`, `:weekday`, `:links` and `:ordinals` keys, among
    others.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.recurrence(english).every
      ["every", "each"]

  """
  @spec recurrence(Locales.tag()) :: map()
  def recurrence(locale) do
    locale
    |> language()
    |> Tables.recurrence()
  end

  # Joins the words written here with the ones CLDR supplies, which are spelled
  # numbers, spelled positions and the words for a day of the week. Called by
  # `Lexicon.Tables` when it compiles.
  #
  # What stays written is `every`, the working-day words, and `last`. `last`
  # is not an ordinal number but a position, and no rule set spells it; the
  # working-day words are not in CLDR at all — `Werktag` appears nowhere in
  # the whole common tree, because CLDR models which days are the weekend and
  # not what the concept is called.
  #
  # A recurrence is spaced out with a number (`alle zwei Wochen`) or with a
  # position (`every second week`), so the intervals are drawn from both. Only
  # an idiom with no number in it is written here, which in these five
  # languages is English's `other` alone. The ordinals include the ones written
  # here, so that `chaque second mois` is read as `chaque deuxième mois` is.
  @doc false
  @spec build_recurrence(atom(), Words.t()) :: map()
  def build_recurrence(language, words) do
    authored = Map.fetch!(@recurrence, language)
    ordinals = Map.merge(words.ordinals, authored.ordinals)

    intervals =
      words.cardinals
      |> Map.merge(intervals(ordinals))
      |> Map.merge(authored.intervals)

    %{
      authored
      | ordinals: ordinals,
        intervals: intervals,
        day_of_week: Enum.uniq(authored.day_of_week ++ words.day_of_week)
    }
  end

  defp intervals(ordinals) do
    Map.filter(ordinals, fn {_spelled, position} -> position in @intervals end)
  end

  @doc """
  Returns the locales that have an authored lexicon.

  ### Returns

  * A list of locale identifiers.

  ### Example

      iex> Reckon.Lexicon.known_locales()
      [:de, :en, :es, :fr, :ja]

  """
  @spec known_locales() :: [atom()]
  def known_locales do
    @lexicons
    |> Map.keys()
    |> Enum.sort()
  end

  @doc """
  Whether a word asks for the answer in the reader's own units.

  Lookup is case-insensitive.

  ### Arguments

  * `word` is the surface form to look up.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.preference?("local", english)
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.preference?("lokal", german)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.preference?("kilometer", english)
      false

  """
  @spec preference?(String.t(), Locales.tag()) :: boolean()
  def preference?(word, locale) when is_binary(word) do
    String.downcase(word) in Map.get(@preferences, language(locale), @preferences.en)
  end

  @doc """
  The words that stand between a day and the time on it.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A list of phrases, each a list of words.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.at(german)
      [["um"]]

      iex> {:ok, spanish} = Reckon.Locales.resolve("es")
      iex> Reckon.Lexicon.at(spanish)
      [["a", "las"], ["a", "la"]]

  """
  @spec at(Locales.tag()) :: [[String.t()]]
  def at(locale) do
    @at
    |> Map.get(language(locale), @at.en)
    |> Enum.map(&String.split/1)
  end

  @doc false
  # The surface forms of one role.
  @spec surfaces(atom(), Locales.tag()) :: [String.t()]
  def surfaces(role, locale) do
    @lexicons
    |> Map.fetch!(language(locale))
    |> Map.get(role, [])
  end

  @doc false
  @spec rate_articles(Locales.tag()) :: [String.t()]
  def rate_articles(locale) do
    Map.get(@rate_articles, language(locale), [])
  end

  @doc false
  # Words that an abbreviation of a time zone spells: `ist` is no Israel Time.
  @spec never_zone?([String.t()], Locales.tag()) :: boolean()
  def never_zone?(words, locale) do
    match?([_word], words) and hd(words) in Map.get(@never_zones, language(locale), [])
  end

  @doc false
  # The questions of how long it is `:until` a day or `:since` one.
  @spec how_long(:until | :since, Locales.tag()) :: [String.t()]
  def how_long(side, locale) do
    @how_long
    |> Map.get(language(locale), @how_long.en)
    |> Map.fetch!(side)
  end

  @doc false
  # What begins a question about an age, which is one of `how_long/2`.
  @spec ages(Locales.tag()) :: [String.t()]
  def ages(locale) do
    Map.get(@ages, language(locale), [])
  end

  @doc false
  # How many of the words begin with a weekend, one of them or several.
  @spec weekend([String.t()], Locales.tag()) :: 1..3 | nil
  def weekend(words, locale) do
    names = Map.get(@weekends, language(locale), @weekends.en)

    Enum.find(1..3, fn count ->
      words
      |> Enum.take(count)
      |> Enum.join(" ")
      |> named_in?(names)
    end)
  end

  defp named_in?(phrase, names) do
    phrase in names
  end

  @doc false
  # Six months by their own name: the French `semestre`.
  @spec half_year?(String.t(), Locales.tag()) :: boolean()
  def half_year?(word, locale) do
    word in Map.get(@half_years, language(locale), [])
  end

  @doc false
  # The words that are about a year only straight before one.
  @spec before_year(Locales.tag()) :: [String.t()]
  def before_year(locale) do
    Map.get(@before_year, language(locale), [])
  end

  @doc false
  # Whether a unit is written as more than one of it: `days before June 1` counts
  # them, and `day before June 1` is one day.
  @spec plural_unit?(String.t(), Locales.tag()) :: boolean()
  def plural_unit?(word, locale) do
    word in Map.get(@plural_units, language(locale), [])
  end

  @doc false
  # What stands between a weekday and its date: `Samstag, den 5. Juni`.
  @spec date_articles(Locales.tag()) :: [String.t()]
  def date_articles(locale) do
    Map.fetch!(@date_articles, language(locale))
  end

  @doc false
  # The words of a question with a hole in it, each phrase a list of words.
  @spec question(Locales.tag()) :: %{
          holes: [[String.t()]],
          comparisons: %{String.t() => atom()},
          expressed: [[String.t()]],
          compared: :after | :before
        }
  def question(locale) do
    question = Map.fetch!(@questions, language(locale))

    %{
      question
      | holes: Enum.map(question.holes, &String.split/1),
        expressed: Enum.map(question.expressed, &String.split/1)
    }
  end

  @doc false
  # The words of a sum, downcased, and what each does.
  @spec operator_words(Locales.tag()) :: %{String.t() => atom()}
  def operator_words(locale) do
    Map.fetch!(@operator_words, language(locale))
  end

  @doc """
  The words that stand between a quantity and its rate, as in `8 hours at
  $20/hour`.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A list of lowercased words.

  ### Examples

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.at_rate(french)
      ["à", "@"]

  """
  @spec at_rate(Locales.tag()) :: [String.t()]
  def at_rate(locale) do
    Map.get(@at_rate, language(locale), @at_rate.en)
  end

  @doc """
  The number that a word or a few of them spell, up to a thousand.

  A German number is one word however long it is, so it is read from its parts:
  `zweitausendfünfhundert`.

  ### Arguments

  * `name` is the number, downcased, with a space where it has a hyphen.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, number}` where `number` has a fraction in `eineinhalb`, or

  * `:error`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.number("twenty five", english)
      {:ok, 25}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.number("zweitausendfünfhundert", german)
      {:ok, 2500}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.number("apple", english)
      :error

  """
  @spec number(String.t(), Locales.tag()) :: {:ok, number()} | :error
  def number(name, locale) when is_binary(name) do
    name
    |> Name.fold()
    |> number_in(language(locale))
  end

  defp number_in(name, language) do
    with :error <- Map.fetch(Tables.numbers(language), name),
         :error <- Map.fetch(Map.get(@more_numbers, language, %{}), name) do
      compound(name, language)
    end
  end

  defp compound("anderthalb", :de) do
    {:ok, 1.5}
  end

  defp compound(name, :de) do
    case Regex.run(~r/^(.*?)(tausend|hundert|einhalb)(.*)$/, name) do
      [_whole, before, "einhalb", ""] when before != "" -> compound_sum(before, 0.5)
      [_whole, before, "tausend", rest] -> compound_scale(before, 1000, rest)
      [_whole, before, "hundert", rest] -> compound_scale(before, 100, rest)
      _not_a_number -> :error
    end
  end

  defp compound(_name, _language) do
    :error
  end

  defp compound_sum(name, part) do
    with {:ok, number} <- number_in(name, :de) do
      {:ok, number + part}
    end
  end

  defp compound_scale(before, scale, rest) do
    with {:ok, times} <- compound_part(before, 1),
         {:ok, more} <- compound_part(String.replace_prefix(rest, "und", ""), 0) do
      {:ok, times * scale + more}
    end
  end

  defp compound_part("", absent) do
    {:ok, absent}
  end

  defp compound_part(name, _absent) do
    number_in(name, :de)
  end

  @doc """
  Whether a word is an article that may count one.

  ### Arguments

  * `word` is the word to test, already downcased.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.article?("an", english)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.article?("the", english)
      false

  """
  @spec article?(String.t(), Locales.tag()) :: boolean()
  def article?(word, locale) when is_binary(word) do
    word in Map.get(@articles, language(locale), [])
  end

  @doc """
  Whether a word halves what comes after it.

  ### Arguments

  * `word` is the word to test, already downcased.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.half?("halbe", german)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.half?("whole", english)
      false

  """
  @spec half?(String.t(), Locales.tag()) :: boolean()
  def half?(word, locale) when is_binary(word) do
    word in Map.get(@halves, language(locale), [])
  end

  @doc """
  The phrases that add a part to a whole number, such as `and a half`.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A list of `{words, part}` tuples.

  ### Examples

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.parts(french)
      [{["et", "demi"], 0.5}, {["et", "demie"], 0.5}]

  """
  @spec parts(Locales.tag()) :: [{[String.t()], float()}]
  def parts(locale) do
    Map.get(@part_words, language(locale), [])
  end

  @doc """
  Whether a scale is a number with nothing before it, as `mille` is.

  ### Arguments

  * `word` is the word to test, already downcased.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, spanish} = Reckon.Locales.resolve("es")
      iex> Reckon.Lexicon.scale_alone?("mil", spanish)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.scale_alone?("thousand", english)
      false

  """
  @spec scale_alone?(String.t(), Locales.tag()) :: boolean()
  def scale_alone?(word, locale) when is_binary(word) do
    word in Map.get(@alone, language(locale), [])
  end

  @doc """
  Whether a word or two say that the number before them is a percentage.

  ### Arguments

  * `phrase` is the word, or the two words with a space between them, in any
    case.

  * `locale` is the locale whose vocabulary to read. The English words are read
    in every one.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, spanish} = Reckon.Locales.resolve("es")
      iex> Reckon.Lexicon.percent?("por ciento", spanish)
      true

      iex> {:ok, spanish} = Reckon.Locales.resolve("es")
      iex> Reckon.Lexicon.percent?("por hora", spanish)
      false

  """
  @spec percent?(String.t(), Locales.tag()) :: boolean()
  def percent?(phrase, locale) when is_binary(phrase) do
    phrase = String.downcase(phrase)

    phrase in Map.get(@percents, language(locale), []) or phrase in @percents.en
  end

  @doc """
  The unit that an everyday name or an abbreviation stands for, where CLDR has
  neither: `kilo`, `Std.`.

  ### Arguments

  * `word` is the word as written.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, unit}` where `unit` is a CLDR unit name, or

  * `:error`.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.unit_word("Kilo", german)
      {:ok, "kilogram"}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.unit_word("Std.", german)
      {:ok, "hour"}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.unit_word("Std.", english)
      :error

  """
  @spec unit_word(String.t(), Locales.tag()) :: {:ok, String.t()} | :error
  def unit_word(word, locale) when is_binary(word) do
    with :error <- Map.fetch(@bytes_a_second, word) do
      word
      |> String.downcase()
      |> lowercase_unit(locale)
    end
  end

  defp lowercase_unit(word, _locale) when word in @kilograms do
    {:ok, "kilogram"}
  end

  defp lowercase_unit(word, locale) do
    words = Map.get(@unit_words, language(locale), %{})

    with :error <- Map.fetch(words, word) do
      Map.fetch(@unit_symbols, word)
    end
  end

  @doc """
  The unit of time a word says an amount is paid for.

  ### Arguments

  * `word` is the word as written.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, unit}` where `unit` is a CLDR unit name, or

  * `:error`.

  ### Examples

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.wage("時給", japanese)
      {:ok, "hour"}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.wage("wage", english)
      :error

  """
  @spec wage(String.t(), Locales.tag()) :: {:ok, String.t()} | :error
  def wage(word, locale) when is_binary(word) do
    @wages
    |> Map.get(language(locale), %{})
    |> Map.fetch(word)
  end

  @doc """
  The unit of time that a word makes the distance after it a speed of.

  ### Arguments

  * `word` is the word as written.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, unit}` where `unit` is a CLDR unit name, or

  * `:error`.

  ### Examples

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.speed("時速", japanese)
      {:ok, "hour"}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.speed("時速", english)
      :error

  """
  @spec speed(String.t(), Locales.tag()) :: {:ok, String.t()} | :error
  def speed(word, locale) when is_binary(word) do
    @speeds
    |> Map.get(language(locale), %{})
    |> Map.fetch(word)
  end

  @doc """
  The units that a word in the line says a Japanese `キロ` is one of.

  ### Arguments

  * `word` is the word as written.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A list of CLDR unit names, which is empty for most words.

  ### Examples

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.kilo_of("体重", japanese)
      ["kilogram"]

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.kilo_of("予算", japanese)
      []

  """
  @spec kilo_of(String.t(), Locales.tag()) :: [String.t()]
  def kilo_of(word, locale) when is_binary(word) do
    for {unit, words} <- Map.get(@kilos_of, language(locale), %{}),
        Enum.any?(words, &String.contains?(word, &1)) do
      unit
    end
  end

  @doc """
  Whether a word joins a rate to a quantity that comes after it.

  ### Arguments

  * `word` is the word as written.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.after_rate?("で", japanese)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.after_rate?("with", english)
      false

  """
  @spec after_rate?(String.t(), Locales.tag()) :: boolean()
  def after_rate?(word, locale) when is_binary(word) do
    word in Map.get(@rate_first, language(locale), [])
  end

  @doc """
  How much larger a word makes the number before it.

  ### Arguments

  * `word` is the word as written, in any case, with or without its accents or
    the point of an abbreviation.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, scale}` where `scale` is an integer, or

  * `:error`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.scale("million", english)
      {:ok, 1_000_000}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.scale("Mio.", german)
      {:ok, 1_000_000}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.scale("people", english)
      :error

  """
  @spec scale(String.t(), Locales.tag()) :: {:ok, pos_integer()} | :error
  def scale(word, locale) when is_binary(word) do
    @scale_words
    |> Map.get(language(locale), %{})
    |> Map.fetch(Name.fold(String.trim_trailing(word, ".")))
  end

  @doc """
  How many equal parts a share is one of: `third` is one of three.

  ### Arguments

  * `noun` is the noun as written, in any case, with or without its accents.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, parts}` where `parts` is an integer, or

  * `:error`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.share("thirds", english)
      {:ok, 3}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.share("Hälfte", german)
      {:ok, 2}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.share("price", english)
      :error

  """
  @spec share(String.t(), Locales.tag()) :: {:ok, pos_integer()} | :error
  def share(noun, locale) when is_binary(noun) do
    @share_words
    |> Map.get(language(locale), %{})
    |> Map.fetch(Name.fold(noun))
  end

  @doc """
  The number a word before a share counts: the `two` of `two thirds`.

  ### Arguments

  * `word` is the word to look up, already downcased.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, count}` or `:error`.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.count("zwei", german)
      {:ok, 2}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.count("the", english)
      :error

  """
  @spec count(String.t(), Locales.tag()) :: {:ok, pos_integer()} | :error
  def count(word, locale) when is_binary(word) do
    @counts
    |> Map.get(language(locale), %{})
    |> Map.fetch(word)
  end

  @doc """
  Whether a word says what a share is of: `of`, or an article that holds it.

  ### Arguments

  * `word` is the word to test.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.genitive?("of", english)
      true

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.genitive?("du", french)
      true

  """
  @spec genitive?(String.t(), Locales.tag()) :: boolean()
  def genitive?(word, locale) when is_binary(word) do
    role(word, locale) == {:ok, :of} or
      String.downcase(word) in Map.get(@genitives, language(locale), [])
  end

  @doc """
  Whether a word only looks like a unit: `aus` is not the plural of `au`.

  ### Arguments

  * `word` is the word to test.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.never_unit?("aus", german)
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.never_unit?("km", german)
      false

  """
  @spec never_unit?(String.t(), Locales.tag()) :: boolean()
  def never_unit?(word, locale) when is_binary(word) do
    String.downcase(word) in Map.get(@never_units, language(locale), [])
  end

  @doc """
  Whether a word is a preposition and the abbreviation of a unit as well.

  ### Arguments

  * `word` is the word to test.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.unit_preposition?("um", german)
      true

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.unit_preposition?("um", english)
      false

  """
  @spec unit_preposition?(String.t(), Locales.tag()) :: boolean()
  def unit_preposition?(word, locale) when is_binary(word) do
    String.downcase(word) in Map.get(@unit_prepositions, language(locale), [])
  end

  @doc """
  Whether a word makes the number before it an amount, and is not a unit.

  ### Arguments

  * `word` is the word to test.

  * `locale` is the locale whose vocabulary to read. German alone has such
    words.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.amount?("teurer", german)
      true

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.amount?("Zahnarzt", german)
      false

  """
  @spec amount?(String.t(), Locales.tag()) :: boolean()
  def amount?(word, locale) when is_binary(word) do
    String.downcase(word) in Map.get(@amounts, language(locale), [])
  end

  @doc false
  # Only in a line that is nothing but the question: `to` and `de` have other
  # work everywhere else.
  @spec counting(:before | :until | :since | :between | :joining | :article, Locales.tag()) ::
          [String.t()]
  def counting(kind, locale) do
    @counting
    |> Map.get(language(locale), @counting.en)
    |> Map.fetch!(kind)
  end

  @doc false
  # `18 Uhr`, and `18 uhr` as it is typed.
  @spec hour_word?(String.t(), Locales.tag()) :: boolean()
  def hour_word?(word, locale) do
    String.downcase(word) in hour_words(locale)
  end

  @doc false
  @spec hour_words(Locales.tag()) :: [String.t()]
  def hour_words(locale) do
    locale
    |> HourMarkers.words()
    |> Enum.map(&String.downcase/1)
  end

  @doc """
  Whether a word names something that is at a time of day.

  ### Arguments

  * `word` is the word to look up, in any case.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `true` or `false`.

  ### Examples

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.appointment?("Départ", french)
      true

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.appointment?("durée", french)
      false

  """
  @spec appointment?(String.t(), Locales.tag()) :: boolean()
  def appointment?(word, locale) when is_binary(word) do
    String.downcase(word) in Map.get(@appointments, language(locale), [])
  end

  @doc """
  The words that stand between a time and the day it is on.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A list of words.

  ### Example

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.on_day(german)
      ["am"]

  """
  @spec on_day(Locales.tag()) :: [String.t()]
  def on_day(locale) do
    Map.get(@on_day, language(locale), @on_day.en)
  end

  @doc """
  The words that a range of time begins with, after the day it is on.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A list of words.

  ### Example

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.range_openings(english)
      ["from"]

  """
  @spec range_openings(Locales.tag()) :: [String.t()]
  def range_openings(locale) do
    Map.get(@range_openings, language(locale), @range_openings.en)
  end

  @doc """
  Resolves the word that says which June is meant.

  ### Arguments

  * `word` is the surface form to look up, already downcased.

  * `position` is `:before` or `:after`, by where the word stands from the
    month.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, side}` where side is `:last`, `:this` or `:next`, or

  * `:error`.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.relative_month("last", :before, english)
      {:ok, :last}

      iex> {:ok, french} = Reckon.Locales.resolve("fr")
      iex> Reckon.Lexicon.relative_month("prochain", :after, french)
      {:ok, :next}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.relative_month("of", :before, english)
      :error

  """
  @spec relative_month(String.t(), :before | :after, Locales.tag()) ::
          {:ok, :last | :this | :next} | :error
  def relative_month(word, position, locale) when is_binary(word) do
    @relative_months
    |> Map.get(language(locale), @relative_months.en)
    |> Map.get(position, %{})
    |> Map.fetch(word)
  end

  @doc """
  The words that stand between the two ends of a range of time.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A list of words, which is empty for a language that writes one after the
    first time instead.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.until(german)
      ["bis"]

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.until(japanese)
      []

  """
  @spec until(Locales.tag()) :: [String.t()]
  def until(locale) do
    Map.get(@until, language(locale), @until.en)
  end

  @doc """
  The words that may stand between a date and the calendar it is asked for in.

  Only meaningful directly before a calendar's name. The conversion words are
  not here: see `lexicon/1`.

  ### Arguments

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * A list of phrases, each a list of words, the longest first.

  ### Examples

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> ["im"] in Reckon.Lexicon.calendar_openings(german)
      true

      iex> {:ok, japanese} = Reckon.Locales.resolve("ja")
      iex> Reckon.Lexicon.calendar_openings(japanese)
      []

  """
  @spec calendar_openings(Locales.tag()) :: [[String.t()]]
  def calendar_openings(locale) do
    @calendar_openings
    |> Map.get(language(locale), @calendar_openings.en)
    |> Enum.map(&String.split/1)
    |> Enum.sort_by(&length/1, :desc)
  end

  @doc """
  What a word says the quantity is used for, if anything.

  Only meaningful directly after a preference word — see `preference?/2`.
  Lookup is case-insensitive.

  ### Arguments

  * `word` is the surface form to look up.

  * `locale` is the locale whose vocabulary to read.

  ### Returns

  * `{:ok, usage}` where usage is a CLDR unit-preference usage.

  * `:error` when the word names no usage.

  ### Examples

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.usage("height", english)
      {:ok, :person_height}

      iex> {:ok, german} = Reckon.Locales.resolve("de")
      iex> Reckon.Lexicon.usage("Gewicht", german)
      {:ok, :person}

      iex> {:ok, english} = Reckon.Locales.resolve("en")
      iex> Reckon.Lexicon.usage("units", english)
      :error

  """
  @spec usage(String.t(), Locales.tag()) :: {:ok, atom()} | :error
  def usage(word, locale) when is_binary(word) do
    @usages
    |> Map.get(language(locale), @usages.en)
    |> Map.fetch(String.downcase(word))
  end

  # The tables above are keyed by language, and a sheet carries a whole
  # language tag. The language subtag rather than `cldr_locale_id`, because
  # vocabulary is a property of the language: `de-AT` says `von` exactly as
  # `de` does, and keying on the resolved data file would send `en-AU` to
  # English by luck and a future `de-AT` table to English by mistake.
  defp language(locale) do
    Locales.language(locale)
  end
end
