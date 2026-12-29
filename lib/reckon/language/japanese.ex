defmodule Reckon.Language.Japanese do
  @moduledoc false

  use Reckon.Language, code: :ja

  traits(
    so: [:particles, :unspaced, :kanji, :metric_horsepower],
    not_so: [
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
  none(:left_out_several)
  none(:left_out_times)
  table(:shared_month_links, ~w(と や から))
  table(:times_of_day_at, ~w(に))
  none(:times_of_day_from)
  table(:times_of_day_to, ~w(から))
  none(:times_of_day_at_or_to)
  none(:times_of_day_one_end)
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
    moon_phase: ["月相", "月の満ち欠け"],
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

  none(:ages)

  table(:how_long, %{until: [], since: []})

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
    last_quarter: ["下弦の月"]
  })

  table(:phases_last, ~w(前 前回 先))

  table(:phases_around, ~w(次 次回 の は いつ が です か ですか いつですか ？ ? 後))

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

  none(:period_ends_contracted)
  none(:period_ends_of)

  table(:period_ends_bridges, ~w(の))

  table(:period_ends_weekend_days, ["土曜日", "と", "日曜日"])
  none(:period_ends_one_word)

  # Reckon.Temporal.Recurrence.YearDays

  table(:year_days_until, "から")
  none(:year_days_until_a_year)

  # Reckon.Temporal.Remaining

  none(:remaining_left)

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

  # Reckon.Tokenizer.Elisions

  none(:elisions)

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
    ~r/^\s*毎月(?<span>(?<first>\d{1,2})日(?:から|[-–—~〜～])(?<last>\d{1,2})日(?:まで)?)(?=[\s。.?!？！]*$)/u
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
end
