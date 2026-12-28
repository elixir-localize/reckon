defmodule Reckon.Temporal.ClockWords do
  @moduledoc false

  # Times of day that are said and not written with a colon, put into the form
  # that the date and time parser reads: `noon`, `half past two`, `9 in the
  # evening`, `halb drei`, `à 9 heures`, `las tres menos cuarto` and `夜8時`.
  #
  # What each was and how long it is now go with the text, as
  # `Reckon.Plain.replaced/1` has it, so that places in the line can be found
  # again.
  #
  # `9 heures` is as often a length of time as a time. It is a time only where
  # something says so: `à` before it, a day beside it, or a range that it is one
  # end of. `2h30` and `2 heures 30` are lengths too, but for an hour of the
  # afternoon, a nought before the hour or for the minutes, or a meeting beside
  # it.

  alias Almanac.{Name, Weekdays}
  alias Reckon.{Lexicon, Locales, Plain}
  alias Reckon.Sky.Place
  alias Reckon.Temporal.Zones
  alias Reckon.Tokenizer.Spelled

  # The middle of the day and of the night. English has the half of the day with
  # it, so that `noon to 5` ends in the afternoon.
  @middles %{
    en: [
      {~r/(?<![\p{L}\p{N}.])(?:12\s+)?(?:noon|midday)(?![\p{L}\p{N}-])/iu, "12:00 pm"},
      {~r/(?<![\p{L}\p{N}.])(?:12\s+)?midnight(?![\p{L}\p{N}-])/iu, "12:00 am"}
    ],
    de: [
      {~r/(?<![\p{L}\p{N}])Mitternacht(?![\p{L}\p{N}-])/iu, "0:00"},
      {~r/(?<=heute |morgen |gestern )Mittag(?![\p{L}\p{N}-])/iu, "um 12:00"}
    ],
    fr: [
      {~r/(?<![\p{L}\p{N}-])midi(?![\p{L}\p{N}-])/iu, "12:00"},
      {~r/(?<![\p{L}\p{N}-])minuit(?![\p{L}\p{N}-])/iu, "0:00"}
    ],
    es: [
      {~r/(?<![\p{L}\p{N}])(?<!\d\s)al? mediodía(?![\p{L}\p{N}-])/iu, "a las 12:00"},
      {~r/(?<![\p{L}\p{N}])(?<!\d\s)a (?:la )?medianoche(?![\p{L}\p{N}-])/iu, "a las 0:00"},
      {~r/(?<![\p{L}\p{N}])mediodía(?![\p{L}\p{N}-])/iu, "12:00"},
      {~r/(?<![\p{L}\p{N}])medianoche(?![\p{L}\p{N}-])/iu, "0:00"}
    ],
    ja: [{~r/正午/u, "12:00"}, {~r/零時(?!間)/u, "0時"}]
  }

  # A word for the middle of the day in a line with a price is a remark: `Lunch
  # at noon $20`.
  @priced ~r/\p{Sc}|\d\s*[A-Z]{3}(?!\p{L})/u
  @amount_next ~r/^\s*\d(?!\d*\s*(?:times|x|mal|fois|veces|vez)(?!\p{L}))/iu

  # But one that a time runs from or to is none, `noon to midnight at $20/hour`.
  @runs_on ~r/^\s*(?:to|until|till|bis|à|jusqu['’]à|al?|hasta|から|[-–—])(?!\p{L}| *\p{Sc}| *\d+(?:[.,]\d+)? *(?:\p{Sc}|[A-Z]{3}))/iu
  @runs_to ~r/(?:(?:\d|\p{L}) (?:to|until|till|bis|jusqu['’]à|hasta(?: el| la)?)|(?:\d ?h?|midi|minuit|demie|quart|soir|matin|media|cuarto|mediodía|medianoche|mañana|tarde|noche) (?:à|al?)|から|\d ?[-–—])\s*$/iu

  # An hour with the part of the day it is in: `9 in the evening`. The groups are
  # the hour, its minutes and the part.
  @parts_of_day %{
    en:
      ~r/(?<![\p{L}\p{N}\p{Sc}.,:\/])(?<!(?<!\d)-)(?<!\d\d-\d\d-)(?<hour>\d{1,2})(?::(?<minute>\d\d))?(?:\s*o['’]clock)?\s+(?:in the (?<part>morning|afternoon|evening)|(?<night>at night))(?!\p{L})/iu,
    de:
      ~r/(?<![\p{L}\p{N}.,:])(?<hour>\d{1,2})(?::(?<minute>\d\d))?\s+Uhr\s+(?<part>morgens|früh|vormittags|mittags|nachmittags|abends|nachts)(?!\p{L})/iu,
    fr:
      ~r/(?<![\p{L}\p{N}.,:])(?<hour>\d{1,2})(?:\s?h\s?|\s*heures?\s*|:)(?<minute>\d\d)?\s*(?<part>du matin|de l['’]après-midi|du soir)(?!\p{L})/iu,
    es:
      ~r/(?<![\p{L}\p{N}.,:])(?<hour>\d{1,2})(?::(?<minute>\d\d))?(?:\s*h(?:oras?)?)?\s+de la (?<part>mañana|madrugada|tarde|noche)(?!\p{L})/iu,
    ja:
      ~r/(?<!毎)(?<part>早朝|朝|昼|夕方|夜|深夜)の?(?<hour>\d{1,2})時(?!間)(?:(?<minute>\d{1,2})分|(?<half>半))?/u
  }

  # An hour with the day and the part of it before: `tonight at 8`, `tomorrow
  # evening at 7`.
  @near_parts %{
    en:
      ~r/(?<!\p{L})(?:(?<tonight>tonight)|(?<day>tomorrow|yesterday|this) (?<part>morning|afternoon|evening|night)) at (?<hour>\d{1,2})(?::(?<minute>\d\d))?(?: ?(?<said>[ap])\.?m\.?)?(?![\d:%\p{L}])/iu,
    de:
      ~r/(?<!\p{L})(?<day>heute|morgen|gestern) (?<part>früh|Morgen|Vormittag|Nachmittag|Abend) um (?<hour>\d{1,2})(?::(?<minute>\d\d))?(?: Uhr)?(?![\d:%\p{L}])/iu,
    fr:
      ~r/(?<!\p{L})(?:(?<tonight>ce soir)|(?<day>demain|hier|ce|cet) (?<part>matin|après-midi|soir)) à (?<hour>\d{1,2})(?:(?: ?h ?|:)(?<minute>\d\d)?| heures)?(?![\d:%\p{L}])/iu,
    es:
      ~r/(?<!\p{L})(?:(?<tonight>esta noche)|(?<day>mañana|ayer|hoy) por la (?<part>mañana|tarde|noche)) a las? (?<hour>\d{1,2})(?::(?<minute>\d\d))?(?![\d:%\p{L}])/iu,
    ja: ~r/(?<tonight>今夜|今晩)の?(?<hour>\d{1,2})時(?!間)(?:(?<minute>\d{1,2})分|(?<half>半))?/u
  }

  # How the same is said with the hour of a clock of 24.
  @near_days %{
    en: {"today", " at "},
    de: {"heute", " um "},
    fr: {"aujourd'hui", " à "},
    es: {"hoy", " a las "},
    ja: {"今日", ""}
  }

  @mornings ["morning", "früh", "morgen", "vormittag", "matin", "mañana"]

  # The parts whose hours are after noon.
  @afternoons [
    "afternoon",
    "evening",
    "nachmittags",
    "abends",
    "du soir",
    "de l'après-midi",
    "de l’après-midi",
    "tarde",
    "夕方"
  ]
  @late ["evening", "night", "abend", "soir", "noche"]
  @night 6
  @near_hour ~r/(?<![\p{L}\p{N}\p{Sc}.,:\/-])(?<!sur )(?<!cada )((\d{1,2})(?: ?h| Uhr| heures?)?)(?: ?[-–—] ?| (?:to|until|till|bis|à|a|and|und|et|y) (?:las )?)$/iu
  @far_hour ~r/(?:午後|夕方|夜|今晩)の?(\d{1,2})時(?:半|\d{1,2}分)?(?:から|[-〜～–—])(?=((?<!\d)\d{1,2})時(?!間))(\d{1,2}時)/u
  @month_before ~r/(?<!\p{L})(?:Jan(?:uary)?|Feb(?:ruary)?|Mar(?:ch)?|Apr(?:il)?|May|June?|July?|Aug(?:ust)?|Sept?(?:ember)?|Oct(?:ober)?|Nov(?:ember)?|Dec(?:ember)?)\.?\s+$/iu
  @nights ["at night", "nachts", "noche", "夜", "深夜", "mittags", "昼"]

  # `half past two`, `quarter to five`, `halb drei`. The minutes are what is
  # added to the hour.
  @spoken %{
    en: [
      {~r/(?<![\p{L}\p{N}])half past (?<hour>\d{1,2}|\p{L}+)(?!(?! ?[ap]\.?m)[\p{L}\p{N}:])/iu,
       30},
      # As the British say it, where something says that it is a time.
      {~r/(?<=\bat |\bby |\buntil |\btill |\bbefore |\bafter )half (?<hour>\d{1,2}|\p{L}+)(?!(?! ?[ap]\.?m)[\p{L}\p{N}:.%])/iu,
       30},
      {~r/(?<![\p{L}\p{N}])(?:a )?quarter past (?<hour>\d{1,2}|\p{L}+)(?!(?! ?[ap]\.?m)[\p{L}\p{N}:])/iu,
       15},
      {~r/(?<![\p{L}\p{N}])(?:a )?quarter to (?!(?:12|twelve) ?[ap]\.?m)(?<hour>\d{1,2}|\p{L}+)(?!(?! ?[ap]\.?m)[\p{L}\p{N}:])/iu,
       -15},
      {~r/(?<![\p{L}\p{N}\p{Sc}.,:])(?<hour>\d{1,2}|\p{L}+) o['’]clock(?!\p{L})/iu, 0}
    ],
    de: [
      {~r/(?<![\p{L}\p{N}])halb (?<hour>\d{1,2}|\p{L}+)(?![\p{L}\p{N}:.,]|\s*[%\p{Sc}])/iu, -30},
      {~r/(?<![\p{L}\p{N}])Viertel nach (?<hour>\d{1,2}|\p{L}+)(?![\p{L}\p{N}:])/iu, 15},
      {~r/(?<![\p{L}\p{N}])Viertel vor (?<hour>\d{1,2}|\p{L}+)(?![\p{L}\p{N}:])/iu, -15}
    ],
    fr: [
      {~r/(?<![\p{L}\p{N}])(?<hour>\d{1,2}|\p{L}+)(?: heures?|(?<=\d) ?h) et quart(?!\p{L})/iu,
       15},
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
    ],
    es: [
      {~r/(?:(?<=a las )|(?<=a la )|(?<= y las )|(?<=^las ))(?<hour>\d{1,2})(?= en \p{Lu})/u, 0},
      {~r/(?<=\blas |\bla )(?<hour>\d{1,2}|\p{L}+) y media(?!\p{L})/iu, 30},
      {~r/(?<=\blas |\bla )(?<hour>\d{1,2}|\p{L}+) y cuarto(?!\p{L})/iu, 15},
      {~r/(?<=\blas |\bla )(?<hour>\d{1,2}|\p{L}+) menos cuarto(?!\p{L})/iu, -15},
      {~r/(?<=antes de las |después de las )(?<hour>\d{1,2})(?![\d:,.%\p{L}])(?! (?:y|menos|horas?|de la|\d)(?!\p{L}))/iu,
       0}
    ],
    ja: []
  }

  # `half past noon`, `ten to midnight`, `midi et quart`. The middle of the day is
  # said there as an hour is.
  @beside_middles %{
    en: [
      {~r/(?<![\p{L}\p{N}])half past (?:(?<noon>noon|midday)|midnight)(?![\p{L}\p{N}-])/iu, 30},
      {~r/(?<![\p{L}\p{N}])(?:a )?quarter (?<way>past|to) (?:(?<noon>noon|midday)|midnight)(?![\p{L}\p{N}-])/iu,
       15},
      {~r/(?<![\p{L}\p{N}:.,-])(?<count>\d{1,2}|five|ten|twenty|twenty[- ]five)(?: min(?:ute)?s?)? (?<way>past|to) (?:(?<noon>noon|midday)|midnight)(?![\p{L}\p{N}-])/iu,
       0}
    ],
    de: [
      {~r/(?<![\p{L}\p{N}])Viertel (?<way>nach|vor) Mitternacht(?![\p{L}\p{N}-])/iu, 15},
      {~r/(?<![\p{L}\p{N}:.,-])(?<count>\d{1,2}|fünf|zehn|zwanzig|fünfundzwanzig)(?: Min(?:uten|\.)?)? (?<way>nach|vor) Mitternacht(?![\p{L}\p{N}-])/iu,
       0}
    ],
    fr: [
      {~r/(?<![\p{L}\p{N}-])(?:(?<noon>midi)|minuit) et demie?(?!\p{L})/iu, 30},
      {~r/(?<![\p{L}\p{N}-])(?:(?<noon>midi)|minuit) et quart(?!\p{L})/iu, 15},
      {~r/(?<![\p{L}\p{N}-])(?:(?<noon>midi)|minuit) (?<way>moins) le quart(?!\p{L})/iu, 15},
      {~r/(?<![\p{L}\p{N}-])(?:(?<noon>midi)|minuit) (?:(?<way>moins) )?(?<count>cinq|dix|vingt|vingt[- ]cinq)(?![\p{L}\p{N}-])(?! \p{L})/iu,
       0}
    ]
  }

  # `ten past three`, `cinq heures moins dix`: the minutes, whether they are after
  # the hour or before it, and the hour. `10 to 5` is two numbers, so it has to say
  # `minutes`. `ten to five` in words is a time where it is all there is or where a
  # word for a moment is before it.
  @minutes_past %{
    en: [
      ~r/(?<![\p{L}\p{N}:.,-])(?<count>\d{1,2}|five|ten|twenty|twenty[- ]five)(?: min(?:ute)?s?)? (?<way>past) (?<hour>\d{1,2}|\p{L}+)(?!(?! ?[ap]\.?m)[\p{L}\p{N}:])/iu,
      ~r/(?<![\p{L}\p{N}:.,-])(?<count>five|ten|twenty|twenty[- ]five) (?<way>to) (?!(?:12|twelve) ?[ap]\.?m)(?<hour>\d{1,2}|\p{L}+)(?= ?[ap]\.?m)/iu,
      ~r/(?<![\p{L}\p{N}:.,-])(?<count>\d{1,2}|five|ten|twenty|twenty[- ]five) min(?:ute)?s? (?<way>to) (?<hour>\d{1,2}|\p{L}+)(?=\s*(?:$|[,;.!?)]))/iu,
      ~r/(?:^|(?<=\bat |\bby |\buntil |\btill |\bbefore |\bafter |\bis |['’]s ))(?<count>five|ten|twenty|twenty[- ]five) (?<way>to) (?<hour>\p{L}+)(?=\s*(?:$|[,;.!?)]))/iu
    ],
    de: [
      ~r/(?<![\p{L}\p{N}:.,-])(?<count>5|10|20|25|fünf|zehn|zwanzig|fünfundzwanzig)(?: Min(?:uten|\.)?)? (?<way>nach|vor) (?<half>halb )?(?<hour>\d{1,2}|\p{L}+)(?: Uhr)?(?=\s*(?:$|[,;.!?)]))/iu
    ],
    fr: [
      ~r/(?<![\p{L}\p{N}-])(?<hour>\d{1,2}|\p{L}+)(?: heures?|(?<=\d) ?h) (?<way>moins) (?<count>cinq|dix|vingt|vingt[- ]cinq)(?![\p{L}\p{N}-])(?! (?:minutes?|heures?|jours?)(?!\p{L}))/iu,
      ~r/(?<=à )(?<hour>\d{1,2}|\p{L}+)(?: heures?|(?<=\d) ?h) (?<count>cinq|dix|vingt|vingt[- ]cinq)(?![\p{L}\p{N}-])(?! (?:minutes?|heures?|jours?)(?!\p{L}))/iu
    ],
    es: [
      ~r/(?<=\blas |\bla )(?<hour>\d{1,2}|\p{L}+) (?<way>y|menos) (?<count>\d{1,2}|cinco|diez|veinte|veinticinco)(?![\p{L}\p{N}:])(?! (?:minutos?|horas?|días?)(?!\p{L}))/iu
    ],
    ja: [~r/(?<!\p{N})(?<hour>\d{1,2})時(?<count>5|10|15|20|25)分(?<way>前)/u]
  }

  # The words for an hour that is still to come.
  @before_hour ["to", "vor", "moins", "menos", "前"]

  # A time whose hour is a word, `9 heures 30`, which the parser takes no minutes
  # after, or whose minutes hide the dash of a range, `8 Uhr 30-17 Uhr`.
  @before_dash %{
    de: ~r/(?<![\p{L}\p{N}.,:])(\d{1,2}) Uhr ([0-5]\d)(?=\s*[-–—−~]\s*\d)/iu,
    ja: ~r/(?<!\d)(\d{1,2})時(?:([0-5]?\d)分|半)(?=\s*[-–—−~〜～]\s*\d)/u
  }

  @before_count ~r/(?<![\p{L}\p{N}.,:])(\d{1,2}) Uhr(?=\s+\d+\s?(?:Mal|x)(?!\p{L}))/iu

  @worded [:fr, :es]

  @hour "([01]?\\d|2[0-4])"
  @today_after ~r/^ (?:ce matin|ce soir|cet après-midi|cette nuit|esta (?:mañana|tarde|noche))(?!\p{L})/iu
  @unit "(?:\\s?h(?!\\p{L})|\\s*heures?(?!\\p{L})|\\s*horas?(?!\\p{L}))"

  # An amount of minutes after an hour is part of a length: `2 heures 30
  # minutes`.
  @minutes "(?:\\s*([0-5]\\d)(?!\\d|[.,:]\\d|\\s*(?:m|min|minutes?|minutos?|h|s|%|\\p{Sc})(?!\\p{L})))?"

  @clock Regex.compile!("(?<![\\p{L}\\p{N}.,:])#{@hour}(#{@unit})#{@minutes}(?!\\d)", "iu")

  # An end of a range, written in any of the ways a time is.
  @end_after Regex.compile!(
               "^(\\s*[-–—−]\\s*|\\s+(?:à|a|et|y|jusqu['’]à|hasta)\\s+(?:las\\s+|la\\s+)?)#{@hour}(?::([0-5]\\d)|#{@unit}#{@minutes})(?!\\d)",
               "iu"
             )
  @end_before Regex.compile!(
                "(?<![\\p{N}.,:])#{@hour}(?::([0-5]\\d)(?:\\s*h)?|#{@unit}#{@minutes})(\\s*[-–—−]\\s*|\\s+(?:à|a|et|y|jusqu['’]à|hasta)\\s+(?:las\\s+|la\\s+)?)$",
                "iu"
              )
  @opening ~r/(?<!\p{L})(?:de|entre|à)\s+(?:las\s+|la\s+)?$/iu

  # `14:45 et 9h`, and `midi et 9h`, which `in_place/2` has made `12h  et 9h`.
  @clear_time ~r/(?::[0-5]\d|h\d*\s)\s+(?:et|y)\s+(?:las\s+)?$/iu

  @noon 12
  @afternoon 13

  @last_words ~r/((?:\p{L}+\s+)?\p{L}+)\s+$/u
  @word_before ~r/([\p{L}'’-]+)\s+$/u
  @word_after ~r/^\s+(?:(?:le|el)\s+)?([\p{L}'’-]+)/u
  @distance ~r/^\s+(?:de|d['’])(?!\p{L})/u
  @nothing_more ~r/^\s*(?:$|[,;.!?)]|\/\/|[-+]\s*\d)|^\s+(?!(?:par|por|à|a|en|de)\s)\p{L}/u
  @is_time ~r/(?<!\p{L})(?:il est|temps depuis|cuando son las|cuando es la)\s+$/iu
  @counted_from ~r/(?<!\p{L})(?:avant|après)\s+$/iu
  @early 7
  @at_place ~r/^\s+(?:à|en)\s+(\p{Lu}[\p{L}-]*(?:\s\p{Lu}[\p{L}-]*){0,2})\s*(?:$|[,?+−-]|(?:à|en|a|vers|et|y)\s)/u
  @place_on_day ~r/^\s+(?:à|en)\s+(\p{Lu}[\p{L}-]*(?:\s\p{Lu}[\p{L}-]*){0,2})\s+(?:(?:le|el)\s+)?([\p{L}'’-]+|\d)/u
  @place_alone ~r/^\s+(\p{Lu}[\p{L}-]*(?:\s\p{Lu}[\p{L}-]*){0,2})\s*(?:$|[,?+−-])/u
  # `9h - maintenant` and `9h à maintenant`
  @before_now ~r/^\s*(?:[-−–]|à|jusqu['’]à|a|hasta)\s*(?:maintenant|ahora)(?!\p{L})/iu
  # `+ 1 heure à Tokyo`, `dans 2 heures à Tokyo` and `hace 2 horas en Tokio` have a length.
  @a_length ~r/(?:[-+−]|(?<!\p{L})(?:dans|il y a|depuis|pendant|pour|en|hace|dentro de|desde hace|durante|por|(?:trajet|voyage|route|marche) (?:de|d['’])|(?:viaje|trayecto|camino) de))\s*$/iu
  @of_place ~r/^,?\s+(?:heure|hora) de (\p{Lu}[\p{L}-]*(?:\s\p{Lu}[\p{L}-]*){0,2})/u
  @place_after ~r/^\s+(\p{Lu}[\p{L}-]*(?:\s\p{Lu}[\p{L}-]*){0,2})\s+(?:à|en|a|vers)\s+\p{Lu}/u

  @doc false
  @spec digits(String.t(), Locales.tag()) :: {String.t(), [Plain.replacement()]}
  def digits(text, locale) do
    language = Locales.language(locale)

    said = [
      middles(text, language),
      beside_middles(text, language, locale),
      near_parts(text, language),
      parts_of_day(text, language),
      far_hours(text, language),
      near_hours(text, language),
      spoken(text, language, locale),
      minutes_past(text, language, locale),
      before_dash(text, language),
      before_count(text, language)
    ]

    said = Enum.concat(said)

    said
    |> Enum.concat(worded(in_place(text, said), language, locale))
    |> Enum.sort_by(fn {start, length, _digits} -> {start, -length} end)
    |> apart(0)
    |> Spelled.written(text)
  end

  # The line with each time in figures that take no more room than its words did, so that
  # the `9h` of `entre midi et 9h` is beside a time.
  defp in_place(text, said) do
    Enum.reduce(said, text, fn {start, length, digits}, text ->
      digits = String.replace_suffix(digits, ":00", "h")

      if byte_size(digits) <= length and digits =~ ~r/^\d/ do
        binary_part(text, 0, start) <>
          String.pad_trailing(digits, length) <> rest_after(text, start + length)
      else
        text
      end
    end)
  end

  # What was read first by one of the patterns is not read again by another.
  defp apart([{start, _length, _digits} | rest], position) when start < position do
    apart(rest, position)
  end

  defp apart([{start, length, _digits} = replacement | rest], _position) do
    [replacement | apart(rest, start + length)]
  end

  defp apart([], _position) do
    []
  end

  defp middles(text, language) do
    for {pattern, time} <- Map.get(@middles, language, []),
        [{start, length}] <- Regex.scan(pattern, text, return: :index),
        not priced?(text, start, length),
        not Regex.match?(@amount_next, rest_after(text, start + length)) do
      {start, length, time}
    end
  end

  # The `al` of `de las 9 al mediodía` is taken with what comes after it.
  defp priced?(text, start, length) do
    said = binary_part(text, start, length)
    word = List.last(String.split(said, " "))
    before = binary_part(text, 0, start) <> String.replace_suffix(said, word, "")

    Regex.match?(@priced, text) and
      not Regex.match?(@runs_on, rest_after(text, start + length)) and
      not Regex.match?(@runs_to, before)
  end

  defp beside_middles(text, language, locale) do
    for {pattern, minutes} <- Map.get(@beside_middles, language, []),
        match <- matches(pattern, text),
        not priced?(text, match.start, match.length),
        {:ok, count} <- [minutes_beside(match["count"], minutes, locale)] do
      {match.start, match.length,
       beside_middle(match["noon"], signed(match["way"], count), language)}
    end
  end

  defp minutes_beside(nil, minutes, _locale) do
    {:ok, minutes}
  end

  defp minutes_beside(count, _minutes, locale) do
    count_named(count, locale)
  end

  # Midnight has no group of its own.
  defp beside_middle(noon, minutes, language) do
    middle =
      if noon in [nil, ""] do
        0
      else
        @noon * 60
      end

    time = Integer.mod(middle + minutes, 1440)

    on_the_clock(div(time, 60), rem(time, 60), language)
  end

  defp on_the_clock(hour, minute, :en) do
    half =
      if hour < @noon do
        "am"
      else
        "pm"
      end

    "#{in_figures(Integer.mod(hour - 1, 12) + 1, minute)} #{half}"
  end

  defp on_the_clock(hour, minute, _language) do
    in_figures(hour, minute)
  end

  defp parts_of_day(text, language) do
    pattern = Map.get(@parts_of_day, language)

    for match <- matches(pattern, text),
        hour = String.to_integer(match["hour"]),
        hour in 1..12,
        not date_before?(text, match.start, language),
        not runs_on?(text, match, hour) do
      part = String.downcase(match["part"] <> (match["night"] || ""))
      hour = hour_in(part, hour)

      {match.start, match.length, in_figures(hour, minutes(match))}
    end
  end

  # The 7 of `7 to 9 in the evening` is in the evening too.
  defp near_hours(text, language) do
    for match <- matches(Map.fetch!(@parts_of_day, language), text),
        far = String.to_integer(match["hour"]),
        far in 1..12,
        [_whole, {start, length}, {from, size}] <- [near_hour_before(text, match.start)],
        hour = text |> binary_part(from, size) |> String.to_integer(),
        hour in 1..11,
        not date_before?(text, from, language),
        part = String.downcase(match["part"] <> (match["night"] || "")),
        hour_in(part, hour) < hour_in(part, far) and hour < far do
      {start, length, in_figures(hour_in(part, hour), 0)}
    end
  end

  defp near_hour_before(text, start) do
    Regex.run(@near_hour, binary_part(text, 0, start), return: :index) || []
  end

  # The 9 of `夜7時から9時` is in the evening too.
  defp far_hours(text, :ja) do
    for [_whole, {from, near}, {start, _length} = far, whole] <-
          Regex.scan(@far_hour, text, return: :index),
        first = text |> binary_part(from, near) |> String.to_integer(),
        hour = text |> binary_part(start, elem(far, 1)) |> String.to_integer(),
        first < hour and hour < @noon do
      {start, elem(whole, 1), "#{hour + @noon}時"}
    end
  end

  defp far_hours(_text, _language) do
    []
  end

  # The 7 of `June 7 in the morning` is the day.
  defp date_before?(text, start, :en) do
    text
    |> binary_part(0, start)
    |> String.match?(@month_before)
  end

  defp date_before?(_text, _start, _language) do
    false
  end

  # `金曜日の夜1時` is after the midnight that ends the Friday, which its day has to say.
  # The `夜` of `昨夜7時` is not a word of its own.
  defp runs_on?(text, %{"part" => part, start: start}, hour) do
    before = binary_part(text, 0, start)

    (part in ["夜", "深夜"] and (hour < @night or hour == @noon) and
       String.ends_with?(before, "の")) or
      (part in ["朝", "夜"] and String.ends_with?(before, ["今", "昨", "明"]))
  end

  defp near_parts(text, language) do
    for match <- matches(Map.get(@near_parts, language), text),
        hour = near_hour(match, String.to_integer(match["hour"])),
        not is_nil(hour),
        said_half?(match["said"], hour) do
      {today, at} = Map.fetch!(@near_days, language)

      {match.start, match.length,
       "#{near_day(match, today)}#{at}#{in_figures(hour, minutes(match))}"}
    end
  end

  # `tomorrow morning at 9pm` is at no time.
  defp said_half?(half, hour) do
    case String.downcase(half || "") do
      "a" -> hour < @noon
      "p" -> hour >= @noon
      "" -> true
    end
  end

  # `this morning`, `ce matin`
  defp near_day(%{"day" => day}, today) do
    if String.downcase(day) in ["", "this", "ce", "cet"] do
      today
    else
      day
    end
  end

  defp near_day(_match, today) do
    today
  end

  # `tonight at 1` is after midnight, and is left for `Reckon.Tokenizer.PartsOfDay`,
  # as are `tomorrow evening at 12` and a time that is not in the part.
  defp near_hour(%{"part" => part}, hour) when part != "" do
    part = String.downcase(part)

    cond do
      part in @mornings and hour in 1..12 -> hour
      part in @mornings -> nil
      part in @late and hour in [12 | Enum.to_list(1..4)] -> nil
      hour in 1..12 -> rem(hour, 12) + 12
      hour in 13..23 -> hour
      true -> nil
    end
  end

  defp near_hour(_tonight, hour) when hour in 5..11 do
    hour + 12
  end

  defp near_hour(_tonight, hour) when hour in 17..23 do
    hour
  end

  defp near_hour(_tonight, _hour) do
    nil
  end

  defp minutes(%{"half" => "半"}) do
    30
  end

  defp minutes(%{"minute" => ""}) do
    0
  end

  defp minutes(%{"minute" => minute}) do
    String.to_integer(minute)
  end

  # `12 at night` is midnight, and `1 at night` is after it.
  defp hour_in(part, hour) when part in @afternoons and hour < 12 do
    hour + 12
  end

  defp hour_in(part, 12) when part in ["at night", "nachts", "noche", "夜", "深夜"] do
    0
  end

  defp hour_in(part, hour) when part in ["mittags", "昼"] and hour < 5 do
    hour + 12
  end

  defp hour_in(part, hour) when part in @nights and hour in 6..11 do
    hour + 12
  end

  defp hour_in(part, 12) when part in @afternoons or part in ["mittags", "昼"] do
    12
  end

  defp hour_in(_part, hour) do
    rem(hour, 12)
  end

  defp spoken(text, language, locale) do
    for {pattern, minutes} <- Map.get(@spoken, language, []),
        match <- matches(pattern, text),
        {:ok, hour} <- [hour_named(match["hour"], locale)] do
      rest = rest_after(text, match.start + match.length)

      {match.start, match.length, from_hour(hour, minutes) <> hour_word(rest, language)}
    end
  end

  # The `morgen` of `um halb 10 morgen` is tomorrow, and that of `9:30 morgen` would be
  # taken for the morning.
  defp hour_word(rest, :de) do
    if rest =~ ~r/^ morgen(?!\p{L})/iu do
      " Uhr"
    else
      ""
    end
  end

  defp hour_word(_rest, _language) do
    ""
  end

  defp minutes_past(text, language, locale) do
    for pattern <- Map.get(@minutes_past, language, []),
        match <- matches(pattern, text),
        {:ok, hour} <- [hour_named(match["hour"], locale)],
        {:ok, count} <- [count_named(match["count"], locale)] do
      {match.start, match.length, from_hour(hour, half(match) + signed(match["way"], count))}
    end
  end

  # `fünf vor halb drei` is 2:25.
  defp half(%{"half" => half}) when half != "" do
    -30
  end

  defp half(_match) do
    0
  end

  defp signed(way, count) do
    if String.downcase(way || "") in @before_hour do
      -count
    else
      count
    end
  end

  defp count_named(word, locale) do
    case Integer.parse(word) do
      {count, ""} when count in 1..59 -> {:ok, count}
      :error -> spelled_count(Name.fold(word), locale)
      _no_count -> :error
    end
  end

  # `twenty-five` is two of the words that a locale has for numbers.
  defp spelled_count(name, locale) do
    counts =
      name
      |> String.split([" ", "-"])
      |> Enum.map(&Lexicon.number(&1, locale))

    if Enum.all?(counts, &match?({:ok, _count}, &1)) do
      {:ok, Enum.sum_by(counts, &elem(&1, 1))}
    else
      :error
    end
  end

  # Twelve is as it is said, and not nought.
  defp from_hour(hour, minutes) do
    time = Integer.mod(hour * 60 + minutes, 720)

    if time < 60 do
      in_figures(12, time)
    else
      in_figures(div(time, 60), rem(time, 60))
    end
  end

  defp hour_named(word, locale) do
    case Integer.parse(word) do
      {hour, ""} when hour in 1..12 -> {:ok, hour}
      :error -> spelled_hour(Name.fold(word), locale)
      _no_hour -> :error
    end
  end

  # `une heure et quart`.
  defp spelled_hour(name, locale) do
    if Lexicon.article?(name, locale) do
      {:ok, 1}
    else
      case Lexicon.number(name, locale) do
        {:ok, hour} when hour in 1..12 -> {:ok, hour}
        _no_hour -> :error
      end
    end
  end

  defp before_dash(text, language) do
    pattern = Map.get(@before_dash, language)

    for [{start, length}, hour | minute] <- scan(pattern, text) do
      minute =
        case minute do
          [minute] -> String.to_integer(slice(text, minute))
          [] -> 30
        end

      {start, length, in_figures(String.to_integer(slice(text, hour)), minute)}
    end
  end

  # `um 9 Uhr 3 Mal`, whose 3 is no minutes.
  defp before_count(text, :de) do
    for [{start, length}, hour] <- scan(@before_count, text) do
      {start, length, in_figures(String.to_integer(slice(text, hour)), 0)}
    end
  end

  defp before_count(_text, _language) do
    []
  end

  # ── French and Spanish hours ──

  defp worded(text, language, locale) when language in @worded do
    for [whole, hour, unit | minute] <- scan(@clock, text),
        time = time(text, {whole, hour, unit}, minute, locale),
        clock?(time) do
      {start, length} = whole

      {start, length, in_figures(div(time.time, 60), rem(time.time, 60))}
    end
  end

  defp worded(_text, _language, _locale) do
    []
  end

  defp time(text, {{start, length}, hour, unit}, minute, locale) do
    minute = minute_of(text, minute)

    %{
      hour: slice(text, hour),
      letter?: String.downcase(String.trim(slice(text, unit))) == "h",
      before: binary_part(text, 0, start),
      rest: rest_after(text, start + length),
      time: String.to_integer(slice(text, hour)) * 60 + (minute || 0),
      minute: minute,
      locale: locale
    }
  end

  defp minute_of(text, [minute]) do
    String.to_integer(slice(text, minute))
  end

  defp minute_of(_text, []) do
    nil
  end

  defp clock?(hour) do
    minutes_of_a_time?(hour) or said_when?(hour) or beside_time?(hour) or in_place?(hour) or
      beside_day?(hour) or Regex.match?(@before_now, hour.rest) or
      in_a_range?(hour) or
      place?(Regex.run(@place_after, hour.rest), hour.locale)
  end

  # `14h30`, `9h00` and `09h30`, where `2h30` alone is a length.
  defp minutes_of_a_time?(%{minute: nil}) do
    false
  end

  defp minutes_of_a_time?(%{time: time, minute: minute} = hour) do
    minute == 0 or time >= @afternoon * 60 or match?("0" <> <<_digit>>, hour.hour) or
      meeting?(hour)
  end

  # `à 2 h de Paris` is how far it is.
  defp said_when?(%{before: before, rest: rest, locale: locale}) do
    case Regex.run(@last_words, before) do
      [_whole, words] ->
        words = String.split(String.downcase(words))

        not Regex.match?(@distance, rest) and
          Enum.any?(Lexicon.at(locale), &(Enum.take(words, -length(&1)) == &1))

      nil ->
        false
    end
  end

  # `90 minutes avant 18h` and `il est 15h`. `après 2 heures` is a length.
  defp beside_time?(%{before: before, letter?: letter?, time: time}) do
    Regex.match?(@is_time, before) or
      (letter? and time >= @early * 60 and Regex.match?(@counted_from, before))
  end

  # `15h à Londres`, `15h heure de Londres`, `15h à Londres demain` and `15h Londres`.
  # `3h Londres` may be how long it takes to be there.
  defp in_place?(%{before: before} = hour) do
    not Regex.match?(@a_length, before) and there?(hour)
  end

  defp there?(%{rest: rest, time: time, locale: locale}) do
    place?(Regex.run(@at_place, rest), locale) or place?(Regex.run(@of_place, rest), locale) or
      on_day?(Regex.run(@place_on_day, rest), locale) or
      (time >= @early * 60 and place?(Regex.run(@place_alone, rest), locale))
  end

  defp on_day?([whole, name, day], locale) do
    place?([whole, name], locale) and (day =~ ~r/\d/ or day?([whole, day], locale))
  end

  defp on_day?(nil, _locale) do
    false
  end

  # `rendez-vous 9h30`
  defp meeting?(%{before: before, locale: locale}) do
    case Regex.run(@word_before, before) do
      [_whole, word] -> Lexicon.appointment?(word, locale)
      nil -> false
    end
  end

  # `lundi 9h`, `9 heures demain` and `19h ce soir`. `lundi 3 heures` and `2h ce matin` are
  # how long something took.
  defp beside_day?(%{before: before, rest: rest, locale: locale} = hour) do
    (day?(Regex.run(@word_before, before), locale) and Regex.match?(@nothing_more, rest) and
       (hour.letter? or not is_nil(hour.minute))) or
      day?(Regex.run(@word_after, rest), locale) or
      (hour.time >= @afternoon * 60 and Regex.match?(@today_after, rest))
  end

  defp day?([_whole, word], locale) do
    match?({:ok, moment} when is_atom(moment) and moment != :now, Lexicon.deictic(word, locale)) or
      match?({:ok, _weekday}, Weekdays.resolve(word, locale))
  end

  defp day?(nil, _locale) do
    false
  end

  # A range opened by a word runs into the next day where it has to. One with a
  # dash between is the difference of two lengths unless it ends later than it
  # begins, and in the afternoon or with minutes.
  defp in_a_range?(%{before: before, rest: rest, time: time, minute: minute}) do
    ends?(Regex.run(@end_after, rest), time, minute, before) or
      begins?(Regex.run(@end_before, before), time, minute, before)
  end

  defp ends?([_whole, joiner | far], time, minute, before) do
    {far, far_minute} = time_of(far)

    dashed?(joiner, {time, far}, [minute, far_minute]) or
      (worded_joiner?(joiner) and
         (time < far or Regex.match?(@opening, before)))
  end

  defp ends?(nil, _time, _minute, _before) do
    false
  end

  defp begins?([whole | parts], time, minute, before) do
    {far, [joiner]} = Enum.split(parts, -1)
    {far, far_minute} = time_of(far)
    opening = binary_part(before, 0, byte_size(before) - byte_size(whole))

    dashed?(joiner, {far, time}, [minute, far_minute]) or subtracted?(joiner, far, time) or
      Regex.match?(@clear_time, whole) or
      (worded_joiner?(joiner) and (far < time or Regex.match?(@opening, opening)))
  end

  defp begins?(nil, _time, _minute, _before) do
    false
  end

  defp dashed?(joiner, {from, to}, minutes) do
    not worded_joiner?(joiner) and from < to and
      (to >= @afternoon * 60 or Enum.any?(minutes, &(not is_nil(&1))))
  end

  # `17:30 - 12h15` is from one time to another, and `17:30 - 2h15` a length off
  # the first.
  defp subtracted?(joiner, from, to) do
    not worded_joiner?(joiner) and from > to and to >= @noon * 60
  end

  defp worded_joiner?(joiner) do
    joiner =~ ~r/\p{L}/u
  end

  defp time_of([hour | minutes]) do
    minute =
      minutes
      |> Enum.reject(&(&1 == ""))
      |> List.first()

    minute = minute && String.to_integer(minute)

    {String.to_integer(hour) * 60 + (minute || 0), minute}
  end

  # `9 heures New York à Tokyo`.
  defp place?([_whole, name], locale) do
    match?({:ok, _zone}, Zones.resolve(name, locale)) or
      not match?({:unknown, _name}, Place.city(name, locale))
  end

  defp place?(nil, _locale) do
    false
  end

  # ── Text ──

  defp in_figures(hour, minute) do
    minute =
      minute
      |> Integer.to_string()
      |> String.pad_leading(2, "0")

    "#{hour}:#{minute}"
  end

  # What a pattern with named groups finds, with where each match is.
  defp matches(nil, _text) do
    []
  end

  defp matches(pattern, text) do
    names = Regex.names(pattern)

    pattern
    |> Regex.scan(text, capture: :first, return: :index)
    |> Enum.zip(Regex.scan(pattern, text, capture: names, return: :index))
    |> Enum.map(fn {[{start, length}], groups} ->
      names
      |> Enum.zip(groups)
      |> Map.new(fn {name, group} -> {name, slice(text, group)} end)
      |> Map.merge(%{start: start, length: length})
    end)
  end

  defp scan(nil, _text) do
    []
  end

  defp scan(pattern, text) do
    Regex.scan(pattern, text, return: :index)
  end

  defp slice(_text, {-1, 0}) do
    ""
  end

  defp slice(text, {start, length}) do
    binary_part(text, start, length)
  end

  defp rest_after(text, position) do
    binary_part(text, position, byte_size(text) - position)
  end
end
