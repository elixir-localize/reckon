defmodule Reckon.Language.Japanese do
  @moduledoc false

  use Reckon.Language, code: :ja

  traits(
    so: [:particles, :unspaced, :kanji, :metric_horsepower],
    not_so: [
      :weekdays_alike_in_plural,
      :day_before_number,
      :for_is_times,
      :hour_of_a_place,
      :capital_nouns,
      :bare_day_numbers,
      :ordinal_days,
      :morning_is_tomorrow,
      :weeks_of_eight_days,
      :article_for_every,
      :opened_plurals,
      :hours_in_words,
      :hours_set_apart,
      :half_day_clock,
      :marked_ordinals,
      :millions_of,
      :english_units,
      :from_and_to_with_articles,
      :plural_in_s,
      :one_word_for_to_and_at,
      :decade_after_years,
      :quarter_in_t,
      :month_before_day,
      :a_begins_a_sentence,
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

  none(:link_between)
  none(:link_and)
  none(:link_and_or)
  none(:plural_articles_after_every)
  none(:plural_articles)
  none(:day_numbers_articles)
  table(:distance_joining, ~w(と))
  none(:hourly_at)
  table(:link_any, ~w(と や か))
  none(:left_out_articles)
  table(:span_to, ~w(から))
  table(:compared_around, ~w(から へ への の は に まで))
  none(:listed_of)
  table(:span_both, ~w(と))
  none(:span_articles)
  table(:clock_words_before_hour, ~w(前))
  none(:countdown_there_are)
  none(:nested_weekday_articles)
  none(:nested_weekday_contracted)
  none(:bounds_links)
  none(:day_numbers_links)
  none(:day_numbers_articles_of_day)
  none(:day_numbers_plurals_and_articles)
  none(:day_numbers_of_the)
  none(:day_numbers_to)
  table(:day_parts_links, ~w(と))
  none(:day_parts_between_days)
  table(:day_parts_whole_days, ~w(週末 末 毎日 平日))
  none(:day_parts_working_week)
  none(:day_parts_bounding)
  none(:days_away_articles)
  none(:days_away_lengths)
  none(:days_away_the)
  none(:habits_at)
  none(:habits_articles)
  none(:habits_on)
  none(:habits_around)
  none(:hourly_half_hours)
  none(:hourly_articles)
  none(:kinds_before_a_day)
  none(:kinds_of)
  none(:left_out_opening)
  table(:left_out_links, ~w(と や))
  none(:left_out_until)
  none(:left_out_from)
  none(:left_out_of)
  none(:left_out_edges)
  none(:left_out_both)
  none(:left_out_several)
  none(:left_out_times)
  table(:shared_month_links, ~w(と や から))
  table(:times_of_day_at, ~w(に))
  none(:times_of_day_from)
  table(:times_of_day_to, ~w(から))
  none(:times_of_day_at_or_to)
  none(:times_of_day_one_end)
  table(:times_of_day_sides, %{before: [], after: []})
  table(:sky_times_at, ~w(の に は))
  table(:times_of_day_sides_after, %{before: ~w(前 以前 まで), after: ~w(後 以降 以後), open: ~w(から)})
  none(:day_hours_until)
  table(:times_of_day_open, [])
  none(:times_of_day_side_of)
  none(:times_of_day_nearly)
  none(:times_of_day_of_place)
  none(:unread_articles)
  table(:year_days_links, ~w(と や))
  table(:year_days_opening, ~w(の))
  table(:relative_at, ~w(の))
  table(:relative_not_on_a_day, ~w(は))
  none(:tokenizer_not_inches)
  none(:tokenizer_time_of_city)
  none(:around_amounts_of_things)
  none(:around_amounts_linking)
  none(:bare_days_another_article)
  table(:everyday_units_converting, ~w(へ に まで は))
  none(:factorials_articles)
  table(:moments_until, ~w(から))
  none(:moments_only_until)
  none(:moments_from)
  none(:moments_articles)
  none(:operator_words_no_sign)
  none(:parts_of_day_until)
  none(:per_thing_signs)
  none(:places_articles)
  none(:said_with_heads)
  none(:said_with_no_thing)
  none(:said_with_less)
  none(:said_with_with)
  none(:said_with_linking)
  none(:several_days_articles)
  table(:several_places_beside, ~w(の に を))
  table(:several_times_for, ~w(から))
  table(:several_times_beside, ~w(の に を から))
  none(:small_change_bare)
  none(:small_change_joining)
  none(:span_years_articles)
  table(:span_years_links, ~w(と や か))
  none(:spoken_sums_until)
  table(:spoken_sums_no_span, ~w(を は 前 後))
  none(:stated_tax_plus)
  none(:taken_numbers_people)
  none(:unknown_targets_working)
  table(:unknown_targets_working_days, ~w(営業日 平日))
  none(:times_each_each)
  table(:city_names_differences, ~w(時差))
  none(:scanner_era)
  none(:stated_tax_linking)
  none(:times_there_on)
  none(:told_sums_onto)
  none(:way_there_counted_from_now)

  # Reckon.Compared

  table(:compared_targets, ["をパーセントで", "をパーセントに", "を%で", "を%に", "は何%", "は何パーセント"])

  table(:compared_questions, [])

  table(:compared_parts, ["/", "÷"])

  table(:compared_rises, ~w(変化率 増加率 増減率 上昇率))

  table(:compared_falls, ~w(減少率 下落率))

  table(:compared_differences, ["の差", "の差は", "の違い"])

  # Reckon.HowMany

  table(:how_many_holding, ["は"])

  none(:how_many_equal)

  none(:how_many_one)

  table(:how_many_trailing, ["は", "です", "か", "ありますか"])

  # Reckon.Inversion

  none(:inversion_proportions)

  # Reckon.Lexicon

  table(:lexicons, %{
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
  })

  none(:never_ordinals)

  table(:recurrence, %{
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
  })

  table(:aggregates, %{
    sum: ["合計", "小計", "計"],
    average: ["平均", "平均値"],
    median: ["中央値", "メジアン"],
    count: ["件数", "個数", "カウント"],
    minimum: ["最小", "最小値"],
    maximum: ["最大", "最大値"]
  })

  table(:subtotals, ["小計"])

  table(:sky, %{
    sunrise: ["日の出", "日出"],
    sunset: ["日の入り", "日の入", "日没"],
    moonrise: ["月の出"],
    moonset: ["月の入り", "月の入", "月没"],
    solar_noon: ["南中", "太陽の南中"],
    moon_phase: ["月相", "月の満ち欠け"],
    golden_hour: ["夕方のゴールデンアワー", "ゴールデンアワー"],
    morning_golden_hour: ["朝のゴールデンアワー"],
    daylight: ["昼の長さ", "日の長さ"]
  })

  table(:trip, %{
    opens: ["旅程", "旅行"],
    ends: ["終了", "まで"],
    stays: ["泊", "日"],
    at: ["に", "で"]
  })

  table(:taxes, ["消費税", "vat"])

  table(:uncertainty, %{
    within: [],
    approximate: ["約", "頃", "ごろ", "年頃", "年ごろ", "circa"],
    before_era: ["紀元前", "bce", "bc"]
  })

  table(:finance, %{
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
  })

  table(:preferences, ["優先", "現地", "ローカル"])

  table(:at, ["の"])

  table(:operator_words, %{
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
  })

  table(:questions, %{
    holes: ["何", "いくつ", "いくら", "はい くつ"],
    comparisons: %{},
    expressed: [],
    compared: :before
  })

  table(:counting, %{until: [], since: [], before: [], between: [], joining: [], article: []})

  # A question comes last, and its words are apart as they are read.
  table(:ages, ["生まれ の 年齢", "生まれ は 何 歳", "生まれ の 人 は 何 歳"])

  table(:how_long, %{
    until: [
      "まで あと どれ くらい",
      "まで あと どれ ぐらい",
      "まで あと どの くらい",
      "まで あと どの 位",
      "まで どれ くらい",
      "まで どれ ぐらい",
      "まで どの くらい"
    ],
    since: ["から どれ くらい", "から どれ ぐらい", "から どの くらい"]
  })

  none(:appointments)

  table(:on_day, [])

  table(:range_openings, [])

  table(:relative_months, %{before: %{"前" => :last, "この" => :this, "今度" => :next, "次" => :next}})

  table(:more_deictics, %{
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
  })

  none(:articles)

  none(:halves)

  none(:parts)

  none(:number_compounds)
  none(:more_numbers)

  none(:alone)

  table(:percents, ["パーセント"])

  table(:unit_words, %{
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
  })

  table(:kilos_of, %{
    "kilometer" => ~w(時速 距離 走 歩 徒歩 先 道 マラソン ジョギング ランニング ドライブ 移動),
    "kilogram" => ~w(体重 重さ 重量 重 米 肉 野菜 荷物 痩せ 太 減量 ダンベル)
  })

  table(:speeds, %{"時速" => "hour", "分速" => "minute", "秒速" => "second"})

  none(:never_zones)

  table(:weekends, ["週末"])

  none(:half_years)

  none(:before_year)

  none(:plural_units)

  table(:date_articles, [])

  none(:rate_articles)

  table(:at_rate, ["@"])

  table(:wages, %{
    "時給" => "hour",
    "日給" => "day",
    "週給" => "week",
    "月給" => "month",
    "年収" => "year",
    "月" => "month",
    "週" => "week"
  })

  table(:rate_first, ["で"])

  table(:scales, %{
    100 => ~w(百),
    1_000 => ~w(千),
    10_000 => ~w(万),
    100_000_000 => ~w(億),
    1_000_000_000_000 => ~w(兆),
    12 => ~w(ダース)
  })

  table(:shares, %{2 => ~w(半分)})

  none(:counts)

  none(:genitives)

  none(:never_units)

  none(:unit_prepositions)

  none(:amounts)

  table(:until, [])

  table(:calendar_openings, [])

  table(:currency_nouns, %{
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
  })

  table(:shared_currency_nouns, %{
    CHF: ["フラン"],
    MXN: ["ペソ"],
    NOK: ["クローネ"],
    SEK: ["クローナ"],
    KWD: ["ディナール"],
    AED: ["ディルハム"],
    SAR: ["リヤル", "リアル"],
    KES: ["シリング"]
  })

  table(:money_forms, ~w(現金 合計))

  none(:ambiguous_currency_nouns)

  table(:usages, %{
    "通貨" => :currency,
    "身長" => :person_height,
    "体重" => :person,
    "液体" => :fluid,
    "道路" => :road,
    "土地" => :land
  })

  # Reckon.Listed

  table(:listed_openings, [])

  table(:listed_numbers, [])

  table(:listed_products, "積")

  # Reckon.RunningTotal

  table(:running_total_before, "")

  table(:running_total_following, "の|を|から|に|×")

  # Reckon.Sky.Beside

  table(:beside_articles, [])

  # Reckon.Sky.Phases

  table(:phases_names, %{
    new_moon: ["新月"],
    first_quarter: ["上弦の月"],
    full_moon: ["満月"],
    last_quarter: ["下弦の月"],
    equinox: ["分点"],
    solstice: ["至点"],
    winter_solstice: ["冬至"],
    summer_solstice: ["夏至"],
    spring_equinox: ["春分点", "春分"],
    autumn_equinox: ["秋分点", "秋分"],
    waxing_crescent: ["みかづき"],
    waxing_gibbous: ["十三夜月"],
    waning_gibbous: ["十六夜月"],
    waning_crescent: ["有明月"]
  })

  table(:phases_plurals, %{})

  # What says that one comes round.
  table(:phases_every, %{moon: "毎月", sun: "毎年"})

  table(:phases_last, ~w(前 前回 先 最後))

  table(:phases_around, ~w(次 次回 最初 の は いつ が です か ですか いつですか ？ ? 後))

  # `full moon after June 5`, and `last full moon before June 5`.
  table(:phases_from, ~w(後 以降 から))
  table(:phases_before, ~w(前 以前))

  # Reckon.Sky.Side

  table(:side_sides, %{next: ~w(次 次回 今度), last: ~w(前回)})

  # Reckon.Sky.Span

  table(:span_words, %{open: [], join: ~w(から と), close: ~w(まで の 間 時間 長さ)})

  table(:span_asked, [])

  # Reckon.Temporal.CalendarFact

  table(:calendar_fact_week, [
    {"", "は何週目"},
    {"", "は第何週"},
    {"", "は年の何週目"},
    {"", "は年の第何週"},
    {"", "の週番号"}
  ])

  none(:calendar_fact_before_week)

  table(:calendar_fact_week_now, ["何週目", "第何週", "週番号"])

  table(:calendar_fact_day, [{"", "は年の何日目"}, {"", "は一年の何日目"}, {"", "は1年の何日目"}])

  table(:calendar_fact_day_now, [])

  table(:calendar_fact_leap, [
    {"", "年はうるう年"},
    {"", "年は閏年"},
    {"", "年はうるう年ですか"},
    {"", "年は閏年ですか"}
  ])

  table(:calendar_fact_articles, [])

  # Reckon.Temporal.ClockWords

  table(:clock_words_middles, [{~r/正午/u, "12:00"}, {~r/零時(?!間)/u, "0時"}])

  table(
    :clock_words_parts_of_day,
    ~r/(?<!毎)(?<part>早朝|朝|昼|夕方|夜|深夜)の?(?<hour>\d{1,2})時(?!間)(?:(?<minute>\d{1,2})分|(?<half>半))?/u
  )

  table(
    :clock_words_near_parts,
    ~r/(?<tonight>今夜|今晩)の?(?<hour>\d{1,2})時(?!間)(?:(?<minute>\d{1,2})分|(?<half>半))?/u
  )

  table(:clock_words_near_days, {"今日", ""})

  table(:clock_words_spoken, [])

  none(:clock_words_beside_middles)

  table(:clock_words_minutes_past, [
    ~r/(?<!\p{N})(?<hour>\d{1,2})時(?<count>5|10|15|20|25)分(?<way>前)/u
  ])

  none(:clock_words_late_minutes)

  table(:clock_words_before_dash, ~r/(?<!\d)(\d{1,2})時(?:([0-5]?\d)分|半)(?=\s*[-–—−~〜～]\s*\d)/u)
  none(:clock_words_before_count)
  none(:clock_words_before_tomorrow)

  none(:clock_words_bare_hours)
  none(:clock_words_mornings)
  table(:clock_words_afternoons, ["夕方"])
  none(:clock_words_late)
  table(:clock_words_midday, ["昼"])
  table(:clock_words_at_night, ["夜", "深夜"])

  # Reckon.Temporal.DayQuestion

  none(:day_question_questions)

  table(:day_question_weekdays, ["は何曜日", "は何曜日ですか"])

  # Reckon.Temporal.Holidays

  table(:holidays_everywhere, %{
    "New Year’s Day" => ["元日", "元旦"],
    "Valentine’s Day" => ["バレンタインデー", "バレンタイン"],
    "Easter Sunday" => ["イースター", "復活祭"],
    "Halloween" => ["ハロウィン"],
    "Christmas Eve" => ["クリスマスイブ", "クリスマス・イブ"],
    "Christmas Day" => ["クリスマス"],
    "New Year’s Eve" => ["大晦日"]
  })

  table(:holidays_called, %{})

  # Reckon.Temporal.Recurrence.Counted

  none(:counted_after_day)

  table(:counted_every, "毎")

  none(:counted_articles)

  # Reckon.Temporal.Recurrence.CountedDay

  none(:counted_day_in_words)

  none(:counted_day_one)

  # Reckon.Temporal.Recurrence.DayNumbers

  none(:day_numbers_follows)

  # Reckon.Temporal.Recurrence.DayParts

  table(:day_parts_parts, [
    {:morning, :morning1, ~w(朝)},
    {:forenoon, {0, 720}, ~w(午前)},
    {:midday, :afternoon1, ~w(昼)},
    {:afternoon, {720, 1440}, ~w(午後)},
    {:evening, :evening1, ~w(夕方 夕)},
    {:night, :night1, ~w(夜 晩)},
    {:late_night, :night2, ~w(深夜 夜中)}
  ])

  table(:day_parts_before, [~w(の)])

  table(:day_parts_day, "日")

  none(:day_parts_every_before_article)
  none(:day_parts_plural)

  none(:day_parts_every)
  none(:day_parts_day_and_part)

  # Reckon.Temporal.Recurrence.Distance

  none(:days_away_contracted)
  table(:distance_one, [])

  # Reckon.Temporal.Recurrence.Habits

  none(:habits_every)

  none(:habits_day_before_number)
  none(:habits_on_day)

  none(:habits_adjectives)
  none(:habits_closed)
  none(:negated_before)
  table(:negated_after, ["ではない", "ではありません", "じゃない", "ではなく"])

  none(:habits_adverbs)

  none(:habits_counted_workdays)
  none(:habits_workdays)

  none(:habits_days)
  none(:habits_every_workday)

  none(:habits_opening)

  none(:habits_coming)

  none(:habits_over)

  none(:habits_times)

  none(:habits_invariable)
  none(:habits_plural)

  none(:habits_weekends)

  none(:habits_weekend_days)
  none(:habits_daily)

  # Reckon.Temporal.Recurrence.Hourly

  table(:hourly_in_a_word, %{"毎時" => {1, "hour"}, "毎分" => {1, "minute"}})

  # Reckon.Temporal.Recurrence.Lasting

  table(:lasting_ahead, [])

  table(:lasting_behind, ["間"])

  table(:lasting_one, [])

  table(:lasting_times, ~w(回))

  none(:lasting_in_a_word)
  none(:lasting_times_ending)

  # Reckon.Temporal.Recurrence.PeriodEnds

  none(:positions_in_month)
  table(:period_ends_first_and_last, %{1 => "最初", -1 => "最後"})

  none(:period_ends_day)

  none(:period_ends_edges)

  table(:period_ends_stretches, ~w(初め 始め はじめ 上旬 中旬 半ば 下旬))

  none(:placed_in_period_opens)
  none(:period_ends_contracted)
  none(:period_ends_of)

  table(:period_ends_bridges, ~w(の))

  table(:period_ends_weekend_days, ["土曜日", "と", "日曜日"])
  none(:period_ends_one_word)

  # Reckon.Temporal.Recurrence.YearDays

  table(:year_days_until, "から")
  none(:year_days_until_a_year)

  # Reckon.Temporal.Remaining

  table(:remaining_left, ["残り"])

  none(:remaining_around)

  # Reckon.Temporal.Scanner

  none(:scanner_is)

  # Reckon.Temporal.TimeRange

  none(:time_range_day_article)

  # Reckon.Temporal.Within

  table(:within_around, ~w(に の は が 何 回 数 あります か です 何回))

  none(:within_number_of)

  none(:within_between)

  # Reckon.Temporal.ZoneQuestion

  table(:zone_question_differences, ["の時差", "の時差は", "の時差は何時間", "の時差何時間"])

  table(:zone_question_questions, ["何時"])

  table(:zone_question_around, ~w(が の は で とき 時 時間 何時 なら だと です ですか 、 か に と))

  # Reckon.Tokenizer.AroundAmounts

  table(:around_amounts_between, [
    {["を"], :divide, :number, ["人で割り勘", "人で分ける", "人で分けると", "人で割ると", "人で山分け", "等分", "等分する"]},
    {["から", "より"], :minus, :percentage, ["割引", "引き", "オフ", "off", "値引き"]},
    {["から", "に"], :plus, :percentage, ["増し", "増", "上乗せ"]}
  ])

  table(:around_amounts_shared, [])

  table(:around_amounts_before, %{"半額" => {1, 2}})

  table(:around_amounts_after_amount, %{
    "の半額" => {1, 2},
    "半額" => {1, 2},
    "を半分に" => {1, 2},
    "を半分" => {1, 2},
    "の倍" => {2, 1},
    "を倍" => {2, 1},
    "を倍に" => {2, 1}
  })

  table(:around_amounts_portions, [])

  table(:around_amounts_unclear, [])
  none(:around_amounts_each_for)

  # Reckon.Tokenizer.BareDays

  none(:bare_days_articles)

  none(:bare_days_sides)

  none(:bare_days_joins)

  none(:bare_days_hours)

  none(:bare_days_asked)

  none(:bare_days_workdays)

  # Reckon.Tokenizer.BesideDays

  none(:beside_days_beside)

  table(:beside_days_sides, %{before: ["前"], after: ["後"]})

  none(:beside_days_counted_from)

  none(:beside_days_articles)

  # Reckon.Tokenizer.Bookings

  none(:bookings_for)

  none(:bookings_on)

  # Reckon.Tokenizer.DayRanges

  table(
    :day_ranges_month_first,
    ~r/(?<month>\d{1,2}月)(?<first>\d{1,2})日(?:(?:から)(?=\d{1,2}日(?:まで|の|\s*$))|[-–—~〜～])(?<last>\d{1,2})(?=日(?!間|後|前|目))/u
  )

  none(:day_ranges_between_month_first)

  none(:day_ranges_month_last)

  none(:decade_years)
  none(:decade_ending)
  none(:decade_links)
  table(:day_ranges_to, "から")

  # What stands between a day and its month.
  table(:day_ranges_written, " ")
  none(:day_ranges_ending)

  # Reckon.Tokenizer.EverydayUnits

  none(:every_other)
  table(:everyday_units_for, ~w(で))

  table(:everyday_units_asking, [["=", "?"]])

  table(:everyday_units_unknown, ~w(畳))
  none(:everyday_units_metric)
  none(:everyday_units_stones)
  none(:everyday_units_at_speed)

  # Reckon.Tokenizer.WeekHours

  none(:week_hours_of)

  table(:week_hours, %{
    days: ~r/(?:毎日|毎週)?(?<!\d)([月火水木金土日])(?:曜日?)?(?:から|[-–—〜～~])([月火水木金土日])(?:曜日?)?(?:まで)?は?/u,
    hours: ~r/^[、\s]*の?(?:午前|午後)?\d{1,2}(?:時|:\d\d|(?:[-–—〜～~]|から)\d)|^[、\s]*の?正午/u,
    # `Tuesday and Thursday 6-7pm`
    list:
      ~r/(?<![\p{N}週毎])(?<![\p{Han}])(?>[月火水木金土日](?:曜日?)?)(?:[・と、や\/]?(?>[月火水木金土日](?:曜日?)?))+(?=[、\s]*の?(?:午前|午後)?\d{1,2}(?:時(?:半|\d{1,2}分)?|:\d\d)(?:から|[-–—〜～~])(?:午前|午後)?\d{1,2}(?:時|:\d\d))/u,
    name: ~r/[月火水木金土日](?:曜日?)?/u,
    also: "と",
    names: ~w(月曜日 火曜日 水曜日 木曜日 金曜日 土曜日 日曜日),
    every: "毎週",
    to: "から",
    until: "から"
  })

  # Reckon.Tokenizer.LeadingWords

  none(:genitive_periods)

  table(:leading_subjects, ~w(会議 打ち合わせ 予定))

  # Reckon.Tokenizer.ShortNames

  none(:short_names)

  # Reckon.Tokenizer.Rephrased

  table(:rephrased, [
    # `6月5日・6日`
    {~r/日\K ?[・&＆] ?(?=\d{1,2}(?:月\d{1,2})?日)/u, "と"},
    # `3週間前の金曜日`
    {~r/(\d+週間)前の([月火水木金土日]曜日)/u, "\\2の\\1前"},
    # `土日以外毎日9時`, whose days left out are read at the end of the line
    {~r/^\s*((?:[月火水木金土日]曜日?[と、・]?)+|[月火水木金土日]{2}|週末)(?:以外|を除く|を除き|を除いて)[はのに、]*(毎[日朝晩夕].*\d時(?:\d+分|半)?)\s*$/u,
     "\\2 \\1以外"},
    # `週末9時-17時`
    {~r/^\s*\K週末の?(?=\d{1,2}時)/u, "毎週末"},
    # `500mgを1日3回`
    {~r/^\s*[￥¥]?\d[\d.,]*[\p{L}㎎㎖]{0,4}?\Kを?(?:1日に?|毎日)(\d{1,2})回(?!目)/u, " * \\1 / 日"},
    {~r/^\s*[￥¥]?\d[\d.,]*[\p{L}㎎㎖]{0,4}?\Kを?(?:1週間に?|毎週|週に?)(\d{1,2})回(?!目)/u, " * \\1 / 週"},
    # `300 rpm` and `24 fps`
    {~r/(?<=\d) ?(?:bpm|rpm)(?![\p{L}\d])/iu, "/min"},
    {~r/(?<=\d) ?fps(?![\p{L}\d])/iu, "/s"},
    # `2人で金曜日`
    {~r/^\s*(?:\d{1,2}|[二三四五六七八九十]{1,3})人で(?=今日|明日|明後日|今夜|来週|[月火水木金土日]曜|\d{1,2}月)/u, ""},
    # `ヨガ 平日9時`, whose days have something before them that is done then.
    {~r/(?<=[\p{Katakana}ー\p{Han}は])(?<![月日年回時分週毎前後])(?:時間[:：は]?)?[\s　]*\K平日の?(?=(?:午前|午後)?\d{1,2}(?:時|:\d\d))/u,
     "毎週月曜日から金曜日"},
    # `営業時間 9時〜17時`, which is no length.
    {~r/(?:営業|受付|診療|開館|勤務)\K時間[:：は]?(?=[\s　]*(?:毎|平日|週末|午前|午後|[月火水木金土日]|\d{1,2}[時:：]))/u, " "},
    # `火・木 7時`, `火と木の7時` and `月水金 9時`
    {~r/(?:(?<![\p{L}\p{N}])|(?<=[月火水木金土日][・と、\/]))([月火水木金土日])[・と、\/](?=(?:[月火水木金土日][・と、\/])*[月火水木金土日]の?[\s　]*(?:午前|午後)?\d{1,2}[時:：])/u,
     "\\1曜日と"},
    {~r/(?<=[月火水木金土日][・と、\/])([月火水木金土日])(?=の?[\s　]*(?:午前|午後)?\d{1,2}[時:：])/u, "\\1曜日"},
    {~r/(?<![\p{L}\p{N}])([月火水木金土日])([月火水木金土日])(?=の?[\s　]*(?:午前|午後)?\d{1,2}[時:：])/u,
     "\\1曜日と\\2曜日"},
    {~r/(?<![\p{L}\p{N}])([月火水木金土日])([月火水木金土日])([月火水木金土日])(?=の?[\s　]*(?:午前|午後)?\d{1,2}[時:：])/u,
     "\\1曜日と\\2曜日と\\3曜日"},
    # `誕生日 毎年5月4日`, whose `日` is no length.
    {~r/(?<=誕生|記念|給料|支払|締切)日(?=[\s　はの、]*毎)/u, " "},
    # `7時から8時間ごと`
    {~r/((?:午前|午後)?\d{1,2}時(?:半|\d{1,2}分)?から(?:(?:午前|午後)?\d{1,2}時(?:半|\d{1,2}分)?まで)?)、?(\d+(?:時間|分)(?:ごと|毎|おき))に?/u,
     "\\2に\\1"},
    # `東京の現在時刻`, `東京の今の時間`
    {~r/の(?:今の時[刻間]|現在の?時刻)(?=[?？]?\s*$)/u, "は今何時"},
    {~r/^(?:今|現在)の(\p{L}+)の時[刻間](?=[?？]?\s*$)/u, "\\1は今何時"},
    # A length after `から` is one of minutes and not a minute.
    {~r/時(?:\d{1,2}分|半)?から\d{1,3}分\K(?=\s*$)/u, "間"},
    {~r/生まれは\K今(?=何歳)/u, ""},
    {~r/まで(?:の)?残り時間(?=\s*$)/u, "まであとどれくらい"},
    # `週の最終営業日` is that of the week.
    {~r/(?<!\p{L})週の(?=(?:最終|第\d)営業日)/u, "毎週"},
    # `毎週月曜日、12月24日まで` has its end after the comma.
    {~r/^\s*(?:毎[^、]*|[^、]*(?:定休日?|休業|休み))\K、(?=[^、]+(?:から|まで)\s*$)/u, ""},
    # `早朝` is a part of the morning.
    {~r/早朝/u, "朝"},
    # The noon of `毎日正午3回`, apart from what is counted.
    {~r/正午(?=\d)/u, "正午に"},
    # The hour of `毎月5日9時12月24日まで`, apart from what ends the repeat.
    {~r/(?:(?:\d{1,2}|[一二三四五六七八九十]{1,3})時(?:半|(?:\d{1,2}|[一二三四五六七八九十]{1,3})分)?|\d:\d\d)前?\K(?=\d{1,2}月\d{1,2}日(?:まで|から|以降))/u,
     "、"},
    # `9:003回` is nine o'clock, three times.
    {~r/(?<!\d)\d{1,2}:\d\d\K(?=\d{1,2}(?:回|週間|日間|か月))/u, " "},
    # The 13th of `6月5日から13日の金曜日` is of no June.
    {~r/(?<![時分半午])(?:から|まで)\K(?=13日の金曜日)/u, "、"},
    # `各月の15日` is of every month.
    {~r/(?:(?<![\p{L}\p{N}])|(?<=から|まで))各(?=四半期|月|週|年)/u, "毎"},
    # `(月)9時`, and not that of `6月5日(土)9時`.
    {~r/(?<![\p{L}\p{N}])[(（]([月火水木金土日])[)）](?=\s*(?:午前|午後)?\d{1,2}[時:])/u, "\\1曜日"},
    # `平日の9時` is a weekday at nine.
    {~r/(?<=平日)の(?=(?:午前|午後)?\d{1,2}[時:]|正午)/u, ""},
    # `月曜の昼前`
    {~r/(?<!\p{L})お?昼(?=前(?!\p{L}))|(?<=[のは])お?昼(?=前)/u, "12時"},
    # `毎週月曜日9〜17`
    {~r/曜日? ?\d{1,2}\K[-–—〜～~](?=\d{1,2}(?![\d:時]))/u, "から"},
    # The moon three days old, and no 3rd of a month.
    {~r/三日月/u, "みかづき"},
    # `月ごとの15日` is each month, and `3か月ごと` says its own.
    {~r/(?<![\p{L}\p{N}])月(?=ごと)/u, "1か月"},
    {~r/(?<![\p{L}\p{N}])週(?=ごと)/u, "1週間"},
    # `満月のたびに` is every full moon.
    {~r/(?<phase>満月|新月|夏至|冬至|春分|秋分)のたびに?/u, "\\1ごと"},
    # `月曜定休` is every Monday.
    {~r/(?:(?<![\p{L}\p{N}])|(?<=から|まで))(?:土日|週末)は?(?:定休日?|休業|お?休み)(?=$|[\s、\d])/u, "毎週末"},
    {~r/(?:(?<![\p{L}\p{N}])|(?<=から|まで))([月火水木金土日])曜日?は?(?:定休日?|休業|お?休み)(?=$|[\s、\d])/u,
     "毎週\\1曜日"},
    {~r/^\s*\K(?:今)?何時(?:です)?か?(?=\s*[?？]?\s*$)/u, "今"},
    # `90ユーロを2人で`
    {~r/(?<=ユーロ|[円€]|ドル)を(\d{1,2})人で(?=\s*$)/u, "÷\\1"},
    {~r/(?<=\d)、(?=[\d、.]+の(?:合計|平均|最大|最小))/u, "と"},
    {~r/(?<![\d一-龠か])月の最終営業日/u, "毎月の最後の営業日"},
    {~r/最終営業日/u, "最後の営業日"},
    {~r/\d年\K(?=イースター|復活祭|クリスマス|元日|元旦|大晦日|ハロウィン|バレンタイン)/u, "の"}
  ])

  # Reckon.Tokenizer.HourOrNow

  none(:hour_or_now)

  # Reckon.Tokenizer.Factorials

  table(:factorials_names, "階乗")

  # Reckon.Tokenizer.FromDay

  none(:from_day_in)
  none(:from_day_in_year)
  none(:from_day_from_now)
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

  none(:halved_months_parts)

  none(:halved_months_positions)

  # Reckon.Tokenizer.HolidayNames

  table(:holiday_names_in_year, [])

  table(:holiday_names_follows, [])

  # Reckon.Tokenizer.Moments

  table(:moments_at, ~w(の))

  none(:moments_hour_articles)
  none(:moments_hour_of_day)
  table(:moments_on, [])
  none(:moments_middle_articles)
  none(:moments_tomorrow)

  # Reckon.Tokenizer.MoneyPeriods

  none(:money_periods_each)

  none(:money_periods_times)

  none(:money_periods_articles)

  # Reckon.Tokenizer.MonthDaySpans

  table(
    :month_day_spans_spans,
    ~r/毎月(?<span>(?<first>\d{1,2})日(?:から|[-–—~〜～])(?<last>\d{1,2})日(?:まで)?)/u
  )

  # Reckon.Tokenizer.OperatorWords

  table(:operator_words_signs, [])

  table(:operator_words_articles, [])

  # Reckon.Tokenizer.OutOf

  table(:out_of_words, [["中"], ["のう", "ち"], ["の", "うち"]])
  none(:out_of_by)

  # Reckon.Tokenizer.PartsOfDay

  table(:parts_of_day_named, %{
    "今朝" => {0, :morning},
    "今晩" => {0, :night},
    "今夜" => {0, :night},
    "昨夜" => {-1, :night},
    "昨晩" => {-1, :night},
    "明朝" => {1, :morning},
    "明晩" => {1, :night}
  })

  table(:parts_of_day_this, [])

  table(:parts_of_day_last_night, [])

  table(:parts_of_day_of, [])

  table(:parts_of_day_articles, [])

  table(:parts_of_day_beside, [])
  none(:parts_of_day_compound)
  none(:parts_of_day_up_to)

  # Reckon.Tokenizer.PerThing

  table(:per_thing_joining, [])

  # Reckon.Tokenizer.PeriodEdges

  table(:period_edges_edges, %{"初日" => 1, "末日" => -1, "末" => -1})

  table(:period_edges_stretches, %{
    "初め" => :early,
    "始め" => :early,
    "はじめ" => :early,
    "上旬" => :early,
    "中旬" => :middle,
    "半ば" => :middle,
    "下旬" => :late
  })

  table(:period_edges_one_word, %{
    "月初" => {:month, 1},
    "月末" => {:month, -1},
    "年初" => {:year, 1},
    "年末" => {:year, -1}
  })

  none(:period_edges_after_words)
  none(:period_edges_after_unit)

  # Reckon.Tokenizer.PeriodParts

  table(:period_parts_bridges, ~w(の))

  table(:period_parts_quarters, ["Q"])
  none(:period_parts_week_of_month)
  none(:period_parts_calendar_weeks)

  # Reckon.Tokenizer.Places

  table(:places_questions, {[], []})
  none(:places_time)

  # Reckon.Tokenizer.Remainders

  table(:remainders_before, nil)

  # Reckon.Tokenizer.SaidLengths

  none(:said_lengths_plus)
  none(:said_lengths_times)
  none(:said_lengths_divided)
  none(:said_lengths_into)
  none(:said_lengths_units)
  none(:said_lengths_per)
  none(:said_lengths_distances)
  none(:said_lengths_lengths)

  # Reckon.Tokenizer.SaidWith

  table(:said_with_each_of, [])

  table(:said_with_for, nil)

  table(:said_with_off, ~w(引き オフ 割引 off))

  table(:said_with_breaks, ~w(休憩))

  # Reckon.Tokenizer.Sentence

  none(:sentence_numbered)
  none(:sentence_small_a)

  # Reckon.Tokenizer.SeveralPlaces

  none(:several_places_asks_time)

  # Reckon.Tokenizer.SeveralPrices

  table(:several_prices_together, "で")

  table(:several_prices_each, ~w(ずつ))

  table(:several_prices_apart, ~w(
      または あるいは か ずつ それぞれ 今 元 前 後 予算 おつり お釣り 返金 残高 給料 収入 割引
      差 違い
    ))

  table(:several_prices_more, ~w(チップ サービス料))

  table(:several_prices_less, ~w(割引 値引き))

  table(:several_prices_with, ~w(に))

  # Reckon.Tokenizer.ShortDates

  none(:short_dates_months)

  none(:short_dates_after_day)
  none(:short_dates_month_names)
  none(:short_dates_weekdays)

  # Reckon.Tokenizer.SmallChange

  table(:small_change_hundredths, %{"セント" => [:USD]})
  none(:small_change_thousands)
  none(:small_change_everyday)

  # Reckon.Tokenizer.Spelled

  none(:spelled_shared_by)

  none(:spelled_ways_next)

  none(:spelled_between)
  none(:spelled_clock_before)
  none(:spelled_half_to)
  none(:spelled_hundreds)

  # Reckon.Tokenizer.SpokenSums

  table(:spoken_sums_before, %{"sqrt" => :root, "√" => :root})

  table(:spoken_sums_after_number, %{"の平方根" => {:power, 0.5}, "の倍" => {:times, 2}})

  table(:spoken_sums_verbs, [])

  table(:spoken_sums_unanswered, [
    "うるう年",
    "閏年",
    "何日目",
    "何週目",
    "週番号",
    "sin",
    "cos",
    "tan",
    "立方根",
    "対数",
    "絶対値",
    "小数",
    "分数"
  ])

  table(:spoken_sums_unasked, [])

  table(:spoken_sums_holidays, ~w(クリスマス 復活祭 正月 お盆))

  none(:spoken_sums_left_over)

  # Reckon.Tokenizer.TimesThere

  table(:times_there_there, [])

  # Reckon.Tokenizer.ToldSums

  none(:told_sums_told)

  none(:spoken_sums_plus_minus)
  none(:spoken_sums_decade_articles)
  none(:spoken_sums_there_is_left)
  table(:told_sums_compared, %{})

  # Reckon.Trip

  none(:trip_counted_from)

  # Reckon.Tokenizer.UnreadSums

  table(:unread_sums_rounding, ~w(四捨五入 切り上げ 切り捨て))

  table(:unread_sums_halves, ~w(半分))

  table(:unread_sums_over, [])

  table(:unread_periods_yearly, ~w(毎年))
  table(:unread_sums_added, [])

  table(:unread_sums_in_price, ~w(税込 税込み 税抜 税抜き 抜き 込み))

  table(:unread_sums_growing, ~w(2倍 倍増))

  # Reckon.Tokenizer.WayThere

  table(:way_there_to, ["まで", "へ"])

  # Reckon.Tokenizer.WrittenOrdinals

  none(:written_ordinals_suffixes)
  none(:written_ordinals_tens)

  none(:written_ordinals_of_a_date)
  none(:written_ordinals_of_number)
  none(:occasions_plural_ending)

  # Days of a month one after another: what opens them, how each ends, by its number or
  # as the rest do, and what joins them.
  table(:month_day_spans_written, {"", %{}, "日", "と"})

  none(:weekday_on_day_at)
  none(:weekday_on_day_articles)

  # The units that Reckon has and CLDR has not, as an amount of each is written.
  table(:own_units_written, %{
    "metric-horsepower" => %{other: "{0} PS"},
    "tsubo" => %{other: "{0} 坪"},
    "sho-jp" => %{other: "{0} 升"},
    "go-jp" => %{other: "{0} 合"}
  })

  # The particles, and the other words that a phrase is told by.
  table(:said_as, %{
    after: ["後"],
    and: ["と"],
    and_gold: ["と金"],
    apart: ["おき"],
    at: ["に"],
    before: ["前"],
    between: ["間"],
    business_day: ["営業日"],
    by: ["で"],
    day: ["日"],
    decade: ["年代"],
    degree: ["度"],
    each: ["ごと"],
    end: ["末"],
    end_of: ["終"],
    ending: ["わり"],
    every: ["毎"],
    every_day: ["毎日"],
    every_month: ["毎月"],
    every_other_month: ["隔月"],
    every_other_week: ["隔週"],
    every_other_year: ["隔年"],
    every_week: ["毎週"],
    every_year: ["毎年"],
    final: ["最終"],
    final_day: ["最終日"],
    first: ["最初"],
    first_day: ["初日"],
    fold: ["倍"],
    from: ["から"],
    from_now: ["今後"],
    hours: ["時間"],
    how_much: ["いくら"],
    last: ["最後"],
    last_day: ["末日"],
    last_month: ["先月"],
    left: ["あと"],
    less: ["引く"],
    month: ["月"],
    month_end: ["月末"],
    next: ["次"],
    next_month: ["来月"],
    number_of_days: ["日数"],
    object: ["を"],
    of: ["の"],
    ordinal: ["第"],
    ordinal_after: ["め"],
    person: ["人"],
    power: ["乗"],
    question: ["か"],
    story: ["階"],
    subject: ["が"],
    than: ["より"],
    this_month: ["今月"],
    times: ["回"],
    topic: ["は"],
    toward: ["へ"],
    until: ["まで"],
    week: ["週"],
    week_counted: ["週目"],
    within: ["以内"],
    weekday: ["曜日"],
    weekend: ["週末"],
    what: ["何"],
    which_weekday: ["何曜日"],
    workday: ["平日"],
    working: ["営業"],
    year: ["年"],
    year_end: ["年末"],
    year_start: ["年初"]
  })

  table(:compared_of_whole, ["のうち", "の中の"])

  table(:how_many_numbers_of, %{"日数" => "day", "週数" => "week"})

  table(:countdown_numbers_of, %{
    "日数" => "day",
    "週数" => "week",
    "月数" => "month",
    "年数" => "year",
    "時間数" => "hour"
  })

  table(:nested_weekday_ends, ["以降", "以前", "から", "まで", "何", "曜日", "何曜日"])

  table(:hourly_apart_after, ~w(ごと ごとに 毎 毎に おき おきに))

  table(:hourly_after_apart, ~w(に))

  table(:kinds_every_other_in_one_word, %{
    "隔週" => {:week, 2},
    "隔月" => {:month, 2},
    "隔年" => {:year, 2}
  })

  table(:kinds_last, ~w(最終 最後))

  table(:lasting_apart, ~w(ごと 毎 おき))

  table(:year_days_until_after, ~w(まで))

  table(:times_of_day_until_after, ~w(まで))

  table(:unread_ends, ~w(末 末日))

  table(:unread_period_ends, ~w(月末 年末))

  table(:beside_days_in_one_word, %{
    "翌日" => {1, "day", :after},
    "翌々日" => {2, "day", :after},
    "前日" => {1, "day", :before},
    "前々日" => {2, "day", :before},
    "翌週" => {1, "week", :after},
    "前週" => {1, "week", :before},
    "翌月" => {1, "month", :after},
    "翌年" => {1, "year", :after}
  })

  table(:bare_days_links, ~w(と 、 または か))

  table(:city_names_now, ~w(時刻 時間 現在 現在時刻 今 何時))

  table(:every_period_in_one_word, %{
    "毎日" => {"day", "日"},
    "毎週" => {"week", "週"},
    "毎月" => {"month", "月"},
    "毎年" => {"year", "年"},
    "毎時" => {"hour", "時"}
  })

  table(:everyday_units_spoons, ~w(大さじ 小さじ))

  table(:halved_months_in_one_word, ~w(前半 後半))

  table(:holiday_names_beside_a_day, ~w(前 後 次 翌 翌日 前日 翌朝 翌晩 前夜))

  table(:moments_until_after, ~w(まで))

  table(:moved_dates_from, ["から", "より"])

  table(:moved_dates_every, ~w(毎年 毎月 毎週))

  table(:operator_words_sources, ["に", "から", "を", "より"])

  table(:operator_words_objects, ["を", "で", "に"])

  table(:operator_words_people, ["人", "名"])

  table(:operator_words_counters, ~w(個 コ こ つ 枚 本 冊 杯 台 皿 袋 箱 着 足 匹 泊 回 人 名 人分 缶 玉 切れ セット))

  table(:period_days_in_one_word, %{"初日" => 1, "末日" => -1, "末" => -1})

  table(:period_days_ends, %{"月末" => :month, "年末" => :year})

  table(:period_parts_weeks_counted, ["週", "週目"])

  table(:places_now, ~w(何 何時 今 現在 時刻 時間 現在時刻 現在の時刻 今何時))

  table(:places_asking, ~w(は 今 現在 何 何時 時 です か ですか ? ？))

  table(:several_prices_counters, ~w(個 杯 本 枚 冊 つ 皿 缶 袋 箱 匹 台 切れ 人 泊 パック 点 玉 丁))

  table(:several_times_after, ~w(の まで))

  table(:stated_tax_added, ~w(足す 加える 加算 プラス))

  table(:times_each_speeds, ~w(時速 分速 秒速))

  table(:times_there_joiners, ~w(の で 時間 は))

  table(:times_there_from, ~w(から より))

  table(:unread_periods_days, ~w(祝日 休日))
  table(:unread_periods_every_day, ["毎日"])

  table(:wages_every, %{"週" => "week", "月" => "month"})

  table(:left_out_until_after, ~w(まで))

  table(:told_sums_verbs, %{
    "足す" => :plus,
    "たす" => :plus,
    "足した" => :plus,
    "掛ける" => :times,
    "かける" => :times
  })

  table(:told_sums_compared_with, %{
    "多い" => :plus,
    "大きい" => :plus,
    "少ない" => :minus,
    "小さい" => :minus
  })

  table(:period_parts_halves_in_one_word, %{
    "年上半期" => 1,
    "年前半" => 1,
    "年下半期" => 2,
    "年後半" => 2
  })

  table(:period_ends_after, %{
    "week" => [
      {["初日"], 1},
      {["最初", "の", "日"], 1},
      {["終", "わり"], -1},
      {["最終", "日"], -1},
      {["最終日"], -1},
      {["最後", "の", "日"], -1}
    ],
    "month" => [
      {["初日"], 1},
      {["最初", "の", "日"], 1},
      {["末日"], -1},
      {["月末"], -1},
      {["最終日"], -1},
      {["最後", "の", "日"], -1}
    ],
    "year" => [
      {["初日"], 1},
      {["最初", "の", "日"], 1},
      {["末日"], -1},
      {["年末"], -1},
      {["最終日"], -1},
      {["最後", "の", "日"], -1}
    ]
  })

  table(:period_ends_every, %{
    "毎週" => "week",
    "隔週" => "week",
    "毎月" => "month",
    "隔月" => "month",
    "毎年" => "year",
    "隔年" => "year"
  })

  table(:remaining_asked, %{
    "はあと何日" => "day",
    "あと何日" => "day",
    "の残り日数" => "day",
    "の残りの日数" => "day",
    "は残り何日" => "day",
    "はあと何週間" => "week",
    "はあと何か月" => "month",
    "はあと何ヶ月" => "month",
    "はあと何時間" => "hour",
    "の残り時間" => "hour",
    "はあと何分" => "minute"
  })

  table(:day_question_after, ["は何日", "は何日ですか", "は何月何日", "は何月何日ですか", "の日付"])

  table(:phases_parted, ~r/(?=の|は|が)|(?<=の|は|が)/u)

  table(:calendar_fact_polite, ["ですか"])

  table(:countdown_marks, ["ですか", "です", "か"])

  table(:occasions_asked, ["何回", "の数"])

  none(:week_last_in_a_word)

  table(:counted_unit_and_every, %{
    "日毎" => {"day", "日"},
    "週毎" => {"week", "週"},
    "月毎" => {"month", "月"},
    "年毎" => {"year", "年"}
  })

  table(:year_days_month_mark, ["月"])

  table(:remaining_question, ~r/(ですか|です|ありますか|か)$/u)

  table(:scanner_day_mark, ["日"])

  table(:time_range_halves, %{"午前" => :am, "午後" => :pm})

  table(:nested_weekday_before_time, [" の "])

  table(:segments_repaired, [
    # `5000円から` comes back as `円か` and `ら`, since `円か` is a word.
    {~r/(?<=[^\s])か ら(?!\S)/u, " から"},
    # `今まで` is a word, and in `9時から今まで` the end of a span.
    {~r/(?<!\S)から 今まで(?!\S)/u, "から 今 まで"},
    # `5日毎週月曜日` comes back as `日毎`, `週` and `月曜日`.
    {~r/(?<!\S)([日週月年])毎 ([日週月年])(?!\S)/u, "\\1 毎\\2"},
    # `3か月間` comes back as `か月` and `間`, which is also an old unit of length.
    {~r/(月|四半期) 間(?!\S)/u, "\\1間"}
  ])

  table(:asked_units_counters, %{
    "何秒" => "second",
    "何分" => "minute",
    "何時間" => "hour",
    "何日間" => "day",
    "何週間" => "week",
    "何年" => "year",
    "何年間" => "year"
  })

  table(:asked_units_hours, ["何時", "間"])

  table(
    :holiday_names_traditions,
    ~r/^(?:中国|中華|ユダヤ|イスラム|イスラーム|ペルシャ|イラン|ヒンドゥー|タイ|チベット|ベトナム|韓国|エチオピア|正教会|東方正教会|ギリシャ|ロシア|セルビア|ウクライナ|コプト|アルメニア|アメリカ|米国|カナダ|イギリス|英国)$/u
  )

  table(:holiday_names_no_noun, ~r/^(?:\p{Hiragana}.*|[前後何毎今来昨].*)$/u)

  table(:kilo_word, ["キロ"])

  table(:moved_dates_lasting, ["間"])

  table(:operator_words_no_dash, ["引く", "ひく"])

  table(:operator_words_of_joined, ["の"])

  table(:out_of_in_a_word, ~r/^\p{Han}(中)$/u)

  table(:parts_of_day_short_weekday, {~r/[月火水木金土日]曜(?!日)/u, "日"})

  table(:parts_of_day_beside_days, [
    {~w(翌朝), {:after, :morning}},
    {~w(翌晩), {:after, :night}},
    {~w(前夜), {:before, :night}},
    {~w(翌日 の), :after},
    {~w(翌日), :after},
    {~w(次 の 日 の), :after},
    {~w(次 の), :after},
    {~w(翌), :after},
    {~w(前日 の), :before},
    {~w(前日), :before},
    {~w(前 の 日 の), :before},
    {~w(前 の), :before}
  ])

  table(:remainders_after, ["余り"])

  table(:said_lengths_asked, ["(?:は|を)何?(?:分|秒|時間)(?:に|で)?"])

  table(:several_days_another, ~r/(と|や|か)([月火水木金土日])曜日?/u)

  table(:several_days_more, ~r/^(?:(?:と|や|か)[月火水木金土日]曜日?)+$/u)

  table(:several_days_weekdays, ~w(月 火 水 木 金 土 日))

  table(:several_places_asked, ~r/^は(?:今|現在)?何時/u)

  table(:shares_between, %{"分の" => {"分", "の"}})

  table(:time_of_day_clock_hours, ["時"])

  table(:time_of_day_no_hour, [["の"]])

  table(:times_each_degrees, ["何度", "何度？", "何度ですか"])

  table(:unread_sums_until, ["まで"])

  table(:weekday_on_day_last, ["[月火水木金土日](?:曜日?)?"])

  table(:clock_marks, {"時", "分"})

  table(:named_values_beside, "(?=[後前以お])")

  table(:holidays_unlisted, %{"Mother’s Day" => "母の日", "Father’s Day" => "父の日"})

  none(:clock_words_times)

  table(:clock_words_runs_on, ["から"])

  none(:clock_words_runs_to)

  none(:clock_words_runs_to_after_time)

  table(:clock_words_runs_to_joined, ["から"])

  none(:clock_words_no_hour_after)

  none(:clock_words_hour_written)

  none(:clock_words_joining_hours)

  none(:clock_words_month_before)

  table(
    :clock_words_far_hour,
    ~r/(?:午後|夕方|夜|今晩)の?(\d{1,2})時(?:半|\d{1,2}分)?(?:から|[-〜～–—])(?=((?<!\d)\d{1,2})時(?!間))(\d{1,2}時)/u
  )

  none(:clock_words_today_after)

  table(:clock_words_past_midnight, ["夜", "深夜"])

  table(:clock_words_part_of, ["の"])

  table(:clock_words_ends_in_a_word, ["朝", "夜"])

  table(:clock_words_begins_a_word, ["今", "昨", "明"])

  none(:clock_words_hours_after)

  none(:clock_words_range_joining)

  none(:clock_words_range_opening)

  none(:clock_words_and_hour)

  table(:scanner_year_mark, ["年"])

  table(:scanner_month_mark, ["月"])

  table(:time_range_hour, ["時(?![\\d間半])"])

  table(:time_range_no_measure, ["時"])

  none(:several_days_time_before)

  table(:several_days_time_marks, ["時"])

  table(:scanner_after_month, [
    "の",
    "に",
    "末",
    "最終",
    "最後",
    "最初",
    "から",
    "まで",
    "以降",
    "以外",
    "を除",
    "は",
    "と",
    "、",
    "・",
    "第",
    "[上中下初]旬",
    "初め",
    "半ば",
    "頭"
  ])

  table(:scanner_before_month, ["から", "と", "、", "・", "次の", "前の", "今度の", "この"])

  table(:scanner_after_year, ["の", "に", "末", "最終", "最初", "最後", "から", "まで", "以降", "以外", "を除", "第"])

  table(:scanner_time_in_a_run, [
    "(?:午[前後]\\s*)?\\d+\\s*時(?:\\s*半|\\s*\\d+\\s*分)?(?![間半]|\\d(?!\\d*\\s*回))"
  ])

  none(:compared_percent)

  none(:span_many)

  none(:span_long)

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

  none(:left_out_in)
  none(:ago)

  # Reckon.Tokenizer.ClockDays

  table(:clock_days, %{
    at: "",
    amounts: %{},
    bare?: false,
    turned: nil,
    ends: nil,
    ranges: [],
    patterns: [
      ~r/(?<day>(?:(?:今日|明日|昨日|明後日|[月火水木金土日]曜日|\d{1,2}月\d{1,2}日)の?(?:朝|昼|夕方|夜|晩)|今夜|今朝|今晩|明朝|昨夜))(?<hour>\d{1,2})時(?<amount>\d{1,2})分(?<way>前)/u
    ]
  })

  none(:times_of_day_from_hour)

  none(:unread_day_articles)

  none(:time_range_of_month)

  none(:zone_question_openings)

  none(:day_before_yesterday)

  none(:about_portion)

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

  none(:remainders_between)

  none(:scales_before_symbol)

  none(:sentence_before_time)

  none(:sentence_at_time)

  none(:several_days_this)

  none(:spelled_sign)

  none(:spelled_before_also_words)
  none(:spelled_also_words)

  none(:spelled_into)

  none(:spelled_hundred_alone)

  none(:time_of_day_hours_after_at)

  none(:times_each_every)

  none(:uncounted_one_or_more)

  none(:unread_sums_bases)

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

  none(:city_words)

  none(:city_names_clock)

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

  # Its letters say it.
  none(:telling_words)
end
