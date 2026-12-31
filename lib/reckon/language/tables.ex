defmodule Reckon.Language.Tables do
  @moduledoc false

  # What every language has to say. Each is a table of its own in the module of the
  # language, or `none` where the language has no use for it.

  @names [
    # What a word does in its sentence, with the words that do it. `Reckon.Said` marks
    # them, and a clause that reads a phrase asks for what is done.
    :said_as,
    # After a number of days that are counted back from today.
    :sky_day_ago,
    # Between a day of no month and its time.
    :scanner_at,
    # More than one of a weekday.
    :spoken_sums_weekdays,
    # `twenty to 7pm` is a time.
    :spelled_to_hour,
    # What is a working day only with a word for a day after it.
    :spelled_qualifiers,
    # A month that is shortened before its day.
    :short_dates_before_day,
    # The middle of a period, joined to it with a hyphen.
    :period_parts_middle,
    # What may be said before the first of two amounts.
    :out_of_plainly,
    # How often an amount is paid, in one word.
    :money_periods_adverbs,
    # Now, with a time after it.
    :moments_now,
    # After a city whose clock is meant.
    :city_names_clock,
    :city_words,
    # Before the number of a thing.
    :number_signs,
    # A noun whose plural is another word.
    :one_and_people,
    # After what something is split into, `split 3 ways`.
    :split_ways,
    # Before what something is split into, `split 3 ways`.
    :split_words,
    # `9am until 5pm`, where the word counts from nothing else.
    :spans_until,
    # An era whose points end no sentence.
    :sentence_era,
    # An era after a year.
    :scanner_eras_last,
    # An era that may stand before its year.
    :scanner_eras,
    # An era after a year, in more words than one.
    :scanner_era_next,
    # Between a day and its month.
    :scanner_of_a_month,
    # The article.
    :the,
    # A weekend that is one word of the line.
    :counted_weekends,
    # After the first day of a month alone, `1er`.
    :ordinal_suffixes_of_a_day,
    # After a number that is an ordinal.
    :ordinal_suffixes,
    # Nights where they are a word and no unit.
    :countdown_nights,
    # The first word of `out of`.
    :notes_out,
    # An article joined to its noun, `d’augmentation`.
    :compared_elided_article,
    # `die prozentuale Änderung`.
    :compared_adjectives,
    # Between a day of the month and its month: `15. des Monats`.
    :written_ordinals_genitives,
    # `20 € de l’heure`: the word before a unit, and what the unit with its article opens with.
    :wages_of_each,
    # `8 horas al día`.
    :wages_per,
    # What a number may be asked for in, and is not answered in.
    :unread_sums_bases,
    # A unit whose name is the same for one and for more.
    :uncounted_one_or_more,
    # `cada uno`, before what a price is each of.
    :times_each_every,
    # After a number that is an hour behind a word for `at`, and a length of time without one.
    :time_of_day_hours_after_at,
    # A hundred with nothing smaller after it: `cien`, where `ciento veinte` is more.
    :spelled_hundred_alone,
    # Before a number that something is divided into.
    :spelled_into,
    # What is as often no number: `un vélo neuf`.
    :spelled_also_words,
    # What makes a number of one of them, the `à` of `à neuf heures`.
    :spelled_before_also_words,
    # A sign in words before a number in words.
    :spelled_sign,
    # Before a day of this week.
    :several_days_this,
    # Before a time with a point in it, where no date can follow the word.
    :sentence_at_time,
    # Before a time with a point in it.
    :sentence_before_time,
    # A scale written against the sign of a currency, `3 Mrd€`.
    :scales_before_symbol,
    # Between a number and what it is divided by, for what is left.
    :remainders_between,
    # `el junio que viene`.
    :relative_months_coming,
    # Before a country with its article in it.
    :places_into,
    # The year with its article, in one word.
    :placed_weekdays_year,
    # The articles of an edge that no other list has.
    :period_edges_articles,
    # `hasta finales de marzo` has all of March in it.
    :period_edges_to_the_end,
    # Before an hour with its day after it.
    :parts_of_day_at,
    # Between an hour and its day.
    :moments_of_the_day,
    # Between the two sides of an area.
    :everyday_units_by,
    # What joins two days and is no word for `to`.
    :day_ranges_unlike_to,
    # An article that is `to` between two days.
    :bare_days_to,
    # What a portion is taken on.
    :about_portion,
    # `antes de ayer` as two words, the side and the day.
    :day_before_yesterday,
    # What a question about a zone opens with.
    :zone_question_openings,
    # Between a range of hours and the month of its day.
    :time_range_of_month,
    # Before a day of the month beside a repeat.
    :unread_day_articles,
    # Before an hour written `9h`, which is of the clock there.
    :times_of_day_from_hour,
    # Before a period that a day is left out in.
    :left_out_in,
    # The word of a length that is over, `3 weeks ago`, where it is not that of `before`.
    :ago,
    # A time in words beside its day, `halb 8 morgen Abend`. Reckon.Tokenizer.ClockDays
    :clock_days,
    # The articles of a weekday among other days.
    :kinds_weekday_articles,
    # Half a unit in one word.
    :distance_in_a_word,
    # Before a working day that a position does not count, `the 15th or the next business day`.
    :recurrence_next_workday,
    # Between a side of a date and the date.
    :nested_weekday_date_articles,
    # What is said of today before a part of it.
    :clock_words_this_day,
    # After a time, before the place it is in.
    :clock_words_hour_of_place,
    # Before hours that are a length of time.
    :clock_words_before_a_length,
    # Now.
    :clock_words_now,
    # Between an hour and now.
    :clock_words_to_now,
    # Between two places.
    :clock_words_to_place,
    # What may be after the place of a time.
    :clock_words_after_place,
    # Between a time and its place.
    :clock_words_at_place,
    # Before an hour that is counted from.
    :clock_words_counted_from,
    # Before an hour of the clock.
    :clock_words_is_time,
    # A word after which an hour is not the whole of what is said.
    :clock_words_not_alone,
    # After hours that are a distance, `2 heures de Paris`.
    :clock_words_distance_from,
    # Between a time and its day.
    :clock_words_day_articles,
    # After a number of minutes.
    :clock_words_minutes_after,
    # A short word for `to`, which counts after a word of time alone.
    :clock_words_runs_to_short,
    # The article of an hour in a range.
    :clock_words_range_articles,
    # The article after what joins two hours.
    :clock_words_hour_articles,
    # `du lever au coucher du soleil` names the sun once: the rise, and the words it lacks.
    :span_shared_rise,
    # The word after a place that its clock is asked for by, `Tokyo time`.
    :span_time,
    # Which asks for the length between two events of the sky.
    :span_long,
    # Which asks for a number of units between two events of the sky.
    :span_many,
    # A percentage in a comparison.
    :compared_percent,
    # A time in a run of text.
    :scanner_time_in_a_run,
    # After a year in a run of text.
    :scanner_after_year,
    # Before a month in a run of text.
    :scanner_before_month,
    # After a month in a run of text, for it to be one.
    :scanner_after_month,
    # After the hour that a line begins with.
    :several_days_time_marks,
    # Before the hour that a line begins with.
    :several_days_time_before,
    # After a number that is no amount.
    :time_range_no_measure,
    # After an hour. `時間` is a length of time and `時半` is half past.
    :time_range_hour,
    # What is written after the number of a month.
    :scanner_month_mark,
    # What is written after a year.
    :scanner_year_mark,
    # Between two hours that are not a range.
    :clock_words_and_hour,
    # Before the first hour of a range.
    :clock_words_range_opening,
    # Between the two ends of a range of hours.
    :clock_words_range_joining,
    # After an hour of the clock or a number of hours, as patterns.
    :clock_words_hours_after,
    # The days that may be in one word with their part, `昨夜`.
    :clock_words_begins_a_word,
    # The parts that a day may be in one word with, `昨夜`.
    :clock_words_ends_in_a_word,
    # Between a day and its part.
    :clock_words_part_of,
    # The parts of a day that run on past its midnight.
    :clock_words_past_midnight,
    # After an hour, the part of today that it is in.
    :clock_words_today_after,
    # Two hours after a part of a day, `夜7時から9時`.
    :clock_words_far_hour,
    # A month before its day, which is no hour.
    :clock_words_month_before,
    # Between two hours.
    :clock_words_joining_hours,
    # What may be written after an hour, as patterns.
    :clock_words_hour_written,
    # A number after one of these is no hour.
    :clock_words_no_hour_after,
    # What a time is run to with, joined to it.
    :clock_words_runs_to_joined,
    # The words of a time that `à` and `a` run on from.
    :clock_words_runs_to_after_time,
    # What a time is run to with, after a word or a digit.
    :clock_words_runs_to,
    # What a time runs on with, as patterns.
    :clock_words_runs_on,
    # How many times, after a number.
    :clock_words_times,
    # Days that a territory has and its data does not, as they are called there.
    :holidays_unlisted,
    # What a length stands straight before, `90分後`.
    :named_values_beside,
    # The hour and the minute of `9時30分`.
    :clock_marks,
    # A weekday at the end of its token, `13日金曜日`.
    :weekday_on_day_last,
    # `9から5まで`, which is no sum.
    :unread_sums_until,
    # How many degrees, after a unit of temperature.
    :times_each_degrees,
    # A phrase after which a number is no hour.
    :time_of_day_no_hour,
    # After an hour of the clock, `24 Uhr`.
    :time_of_day_clock_hours,
    # Between the parts of a share, `3分の1`, and the two words that it is elsewhere.
    :shares_between,
    # What asks for the time after the places.
    :several_places_asked,
    # The weekdays by their first letter, from Monday.
    :several_days_weekdays,
    # More weekdays in one run of text.
    :several_days_more,
    # A weekday joined to the one before it.
    :several_days_another,
    # What a clock time is asked in where it is a length, `1:30は何分`.
    :said_lengths_asked,
    # What is left over, after the sum.
    :remainders_after,
    # The words between a day and its part, with the part where it is one word with them.
    :parts_of_day_beside_days,
    # A weekday without its last letter, `月曜の夜`, and the letter.
    :parts_of_day_short_weekday,
    # `120人中30人`, whose counter is one word with what follows it.
    :out_of_in_a_word,
    # A word for `of` that the next word may have been joined to.
    :operator_words_of_joined,
    # Words for minus that a dash is not written for.
    :operator_words_no_dash,
    # The end of a unit that something lasts, `3日間`.
    :moved_dates_lasting,
    # A word for a thousand meters or grams, whichever the line is about.
    :kilo_word,
    # What is written after a noun and is none, `クリスマスまであと何日`.
    :holiday_names_no_noun,
    # Whose holiday it is, where that is another day: `Chinese New Year`.
    :holiday_names_traditions,
    :asked_units_hours,
    :asked_units_counters,
    # Where the dictionary cuts words in the wrong place.
    :segments_repaired,
    # Between a weekday and its time in one token.
    :nested_weekday_before_time,
    # The halves of a day, before the hour.
    :time_range_halves,
    # What is written after a day that is a number.
    :scanner_day_mark,
    # The end of a question about what is left.
    :remaining_question,
    # What is written after a month that is a number.
    :year_days_month_mark,
    :counted_unit_and_every,
    # The end of a word for a week, `Märzwoche`.
    :week_last_in_a_word,
    # How many of a day there are, `6月の月曜日の数`.
    :occasions_asked,
    # What ends a question.
    :countdown_marks,
    # What makes a question polite.
    :calendar_fact_polite,
    # Where a line about the moon is cut, for a language with no spaces.
    :phases_parted,
    :day_question_after,
    :remaining_asked,
    :period_ends_every,
    :period_ends_after,
    :period_parts_halves_in_one_word,
    :told_sums_compared_with,
    :told_sums_verbs,
    :left_out_until_after,
    :wages_every,
    :unread_periods_days,
    :unread_periods_every_day,
    :times_there_from,
    :times_there_joiners,
    :times_each_speeds,
    :stated_tax_added,
    :several_times_after,
    :several_prices_counters,
    :places_asking,
    :places_now,
    :period_parts_weeks_counted,
    :period_days_ends,
    :period_days_in_one_word,
    :operator_words_counters,
    :operator_words_people,
    :operator_words_objects,
    :operator_words_sources,
    :moved_dates_every,
    :moved_dates_from,
    :moments_until_after,
    :holiday_names_beside_a_day,
    :halved_months_in_one_word,
    :everyday_units_spoons,
    :every_period_in_one_word,
    :city_names_now,
    :bare_days_links,
    :beside_days_in_one_word,
    :unread_period_ends,
    :unread_ends,
    :times_of_day_until_after,
    :year_days_until_after,
    :lasting_apart,
    :kinds_last,
    :kinds_every_other_in_one_word,
    :hourly_after_apart,
    :hourly_apart_after,
    :nested_weekday_ends,
    :countdown_numbers_of,
    :how_many_numbers_of,
    :compared_of_whole,
    # The small words that phrases are held together with, which more than one module
    # looks for whatever the language of the line is.
    :link_between,
    :link_and,
    :link_and_or,
    :plural_articles,
    # The articles of `tous les` and `todos los`.
    :plural_articles_after_every,
    :day_numbers_articles,
    :distance_joining,
    :hourly_at,
    :link_any,
    :left_out_articles,
    :span_to,
    :compared_around,
    :listed_of,
    :span_both,
    :span_articles,
    :clock_words_before_hour,
    :countdown_there_are,
    :nested_weekday_articles,
    :nested_weekday_contracted,
    :bounds_links,
    :day_numbers_links,
    :day_numbers_articles_of_day,
    :day_numbers_plurals_and_articles,
    :day_numbers_of_the,
    :day_numbers_to,
    :day_parts_links,
    :day_parts_between_days,
    :day_parts_bounding,
    # The week of `en semaine` and `entre semana`.
    :day_parts_working_week,
    # What a part of the day may come after, besides the name of a day.
    :day_parts_whole_days,
    :days_away_articles,
    :days_away_lengths,
    :days_away_the,
    :habits_at,
    :habits_articles,
    :habits_on,
    :habits_around,
    :hourly_half_hours,
    :hourly_articles,
    :kinds_before_a_day,
    :kinds_of,
    :left_out_opening,
    :left_out_links,
    :left_out_until,
    :left_out_from,
    :left_out_of,
    :left_out_times,
    # `except the first two`
    # The first and the last where there are several, `les deux premiers`.
    :left_out_edges,
    # `except the first two` with a word for the count.
    :left_out_both,
    :left_out_several,
    :shared_month_links,
    :times_of_day_at,
    :times_of_day_from,
    :times_of_day_to,
    :times_of_day_at_or_to,
    :times_of_day_one_end,
    :times_of_day_open,
    # What says the end of the hours of a day and is no part of `from … to`.
    :day_hours_until,
    # The two sides of a time, before it and after it, and what is between.
    :times_of_day_sides,
    :sky_times_at,
    :times_of_day_sides_after,
    :times_of_day_side_of,
    # `shortly before noon`, which is not from midnight, and `not before noon`.
    :times_of_day_nearly,
    :times_of_day_of_place,
    :unread_articles,
    :year_days_links,
    :year_days_opening,
    :relative_at,
    :relative_not_on_a_day,
    :tokenizer_not_inches,
    # The word for the time of a city, and the ending that the city has before it,
    # `Londoner Zeit`.
    :tokenizer_time_of_city,
    :around_amounts_linking,
    # Between a dozen and what it is a dozen of, `una docena de huevos`.
    :around_amounts_of_things,
    :bare_days_another_article,
    :everyday_units_converting,
    :factorials_articles,
    :moments_until,
    :moments_only_until,
    :moments_from,
    :moments_articles,
    :operator_words_no_sign,
    :parts_of_day_until,
    :per_thing_signs,
    :places_articles,
    :said_with_with,
    # `€120, less 25%`.
    :said_with_less,
    # `20 out of 30 km` and `20 più di 30 km` count nothing.
    :said_with_no_thing,
    # `€35 a head`.
    :said_with_heads,
    :said_with_linking,
    :several_days_articles,
    :several_places_beside,
    :several_times_for,
    :several_times_beside,
    :small_change_joining,
    # Between an amount and its hundredths where they are not named, `5 euros con 50`.
    :small_change_bare,
    :span_years_articles,
    :span_years_links,
    :spoken_sums_until,
    :spoken_sums_no_span,
    :stated_tax_linking,
    # How the era after a year is written where CLDR has it otherwise, `44 a.C.` and
    # `44 a. C.`.
    :scanner_era,
    # What makes a line one about two clocks.
    :city_names_differences,
    # `5 boxes at 3 kg each`.
    :times_each_each,
    # The days of work in one word.
    :unknown_targets_working_days,
    # The words that make a day a working one, on either side of it.
    :unknown_targets_working,
    # Who a number after a day may count, `Friday at 20 people`.
    :taken_numbers_people,
    # `£100 plus VAT 20%`.
    :stated_tax_plus,
    :times_there_on,
    :told_sums_onto,
    :way_there_counted_from_now,

    # Reckon.Compared
    :compared_targets,
    # Before a part and its whole, `what percent is 50 of 200`.
    :compared_questions,
    # Between a part and its whole. Japanese has the whole first.
    :compared_parts,
    :compared_rises,
    :compared_falls,
    # Before two values with `and` between them, and what may come before that.
    :compared_differences,

    # Reckon.HowMany
    # What stands between the two, after the articles are taken out.
    :how_many_holding,
    # The same quantity in another unit, `how many miles is 5 km`. Only before a
    # number, since `how many days are left` asks something else.
    :how_many_equal,
    :how_many_one,
    :how_many_trailing,

    # Reckon.Inversion
    # The word between the two halves of a proportion.
    :inversion_proportions,

    # Reckon.Lexicon
    # The periods a locale names relatively, and the offsets it names them at.
    # CLDR carries -2 to 2 for each, and the forms at -2 and 2 are absent for
    # every period but the day — no locale has a word for the month before last
    # — so reading past -1 and 1 gathers nothing.
    #
    :lexicons,
    :recurrence,
    # A word that CLDR spells an ordinal with and that says something else more often:
    # `prima di Natale` is before it.
    :never_ordinals,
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
    :aggregates,
    # The words of `sum` above that say there is more to come.
    :subtotals,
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
    :sky,
    # The words `Reckon.Trip` is built from: the noun that opens an
    # itinerary, the words that close one, the units a stay is counted in, and
    # the preposition that puts a stay somewhere.
    #
    # `at` is its own list rather than the `:to` role because the two disagree.
    # French says `3 nuits à Paris` and converts with `en`, so adding `à` to the
    # conversion role to serve trips would change what `3 mètres à pieds` means.
    # Japanese marks the place with `に`, which sits *after* it — see
    # `Reckon.Trip` on why that order is read only inside a trip.
    :trip,
    # The taxes a sheet can name. Every territory calls its own something else,
    # and the abbreviation is what people write: `VAT` in Britain, `MwSt` in
    # Germany, `TVA` in France, `IVA` in Spain, `消費税` in Japan.
    #
    # The English list travels with each of them. A tax is written on invoices
    # that cross borders, and somebody reading a German sheet with a British
    # invoice beside it types what the invoice says.
    :taxes,
    # `circa 1955`. The qualifier that says a year is approximate, and the marker
    # that puts it before the common era.
    :uncertainty,
    # The financial phrases. Only the nouns and qualifiers are here, because only
    # they are words: the amount, the rate and the term are recognised by *type*
    # — one money token, one percentage, one duration — and a type is the same in
    # every language. That is why a page of vocabulary buys the whole feature.
    #
    # `present value` is two words in English and French and one in German, so
    # the forms are matched as written rather than assembled from a pair.
    :finance,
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
    :preferences,
    # What stands between a day and the time on it: `tomorrow at 6 PM`, `morgen um
    # 18 Uhr`, `mañana a las 18:00`.
    :at,
    # The words of a sum between two values, and those that say a percentage is
    # taken off an amount or put on it. `:times_number` multiplies only by a bare
    # number, and `:divide_apart` is no operator before `y`. See
    # `Reckon.Tokenizer.OperatorWords`.
    :operator_words,
    # What asks for a value, `20 is 10% of what`, the words that say what a
    # percentage compares, and the questions with no such word: `20 as a % of 200`.
    # `compared` is where the whole stands from its word. See `Reckon.Inversion`.
    :questions,
    # The words of a question about how far off a day is, and the articles that may
    # stand before the day.
    :counting,
    # What asks how far off a day or a time is, with no unit to say it in, and how
    # long ago one was.
    :ages,
    :how_long,
    # What is at a time of day, before a time that could be a length: `rendez-vous
    # 9h30`. A meeting, a flight or a lesson may be `2h30` long, so none is here.
    :appointments,
    # What stands between a time and the day it is on: `6 PM on June 15`, `18 Uhr
    # am 15. Juni`.
    :on_day,
    # What a range of time begins with, after the day it is on: `tomorrow from
    # 9:00 to 17:00`.
    :range_openings,
    # Which June `last June` and `juin prochain` are, by whether the word stands
    # before the month or after it.
    :relative_months,
    # The periods CLDR names in one form, in the others they are written in: the
    # genitive of `1. Juni nächsten Jahres` and the bare noun of `del año pasado`.
    :more_deictics,
    # The articles that count one: `a million`, `an hour and a half`. The
    # languages that say `one` with them have them among their numbers.
    :articles,
    # Half of what comes next: `half an hour`, `eine halbe Stunde`.
    :halves,
    # The part that comes after a whole number, or after its unit: `2 and a half
    # hours`, `deux heures et demie`.
    :parts,
    # Numbers that CLDR does not spell, or spells only inside another.
    :more_numbers,
    # Numbers written as one word, `zweihundertfünfzig`: what each scale is said with, the
    # largest first, what may join it to the rest, the half that may end one, and what is no sum.
    :number_compounds,
    # A scale that is a number with nothing before it: `mille euros`.
    :alone,
    # Percent as it is written beside CLDR's name for it. `per cent` begins with
    # a word that divides, so it cannot be found as a unit is.
    :percents,
    # Names of units that neither CLDR nor Unity has. A German or a French reader
    # writes the point of an abbreviation.
    :unit_words,
    # What says whether a Japanese `キロ` is a length or a weight.
    :kilos_of,
    # A speed whose time comes first, as a wage's does: `時速80キロ`.
    :speeds,
    :never_zones,
    :weekends,
    :half_years,
    :before_year,
    :plural_units,
    :date_articles,
    # The article between a price and what it is for: `5 € das Kilo`, `20 € la hora`.
    :rate_articles,
    # What stands between a quantity and its rate: `8 hours at $20/hour`, `8
    # Stunden zu 20 €/Stunde`. Most of them also convert.
    :at_rate,
    # Words that say how often an amount is paid, and so make a rate of it:
    # `時給2500円` is 2,500 yen an hour.
    :wages,
    # The particle between such a rate and how long it is paid for: `時給2500円で
    # 8時間`.
    :rate_first,
    # Words that make a number larger, and by how much. German, French and
    # Spanish count a billion as a million million. French `cent` is left out,
    # since `5 cents` are coins, and Spanish `miles`, which are a distance. A
    # `quinzaine` and a `quincena` are two weeks.
    :scales,
    # The nouns for one of so many equal parts. Japanese writes any other than a
    # half with its numbers, `3分の1`.
    :shares,
    # How many of them there are: `two thirds`.
    :counts,
    # The articles that have `of` in them, `die Hälfte der Kosten` and `la moitié
    # du prix`. They mean it after a share and are ordinary words elsewhere.
    :genitives,
    # Words that an abbreviation with an `s` after it spells: `3 aus dem Haus` is
    # not three astronomical units, nor `Team 5 has` five hectares. Spanish `has`
    # is not here, since hectares are written so.
    :never_units,
    # Prepositions that are an abbreviation too, `um` as µm is typed and `au` the
    # astronomical unit. What follows says which: `3 um den Tisch`, `5 um in mm`.
    :unit_prepositions,
    # What makes the number before it an amount and is no unit: how one thing
    # differs from another, `um 2.50 teurer`, and money that several countries
    # have. Only German asks, whose `um` says when and by how much.
    :amounts,
    # What stands between the two ends of a range of time: `9 to 5pm`, `9 bis 17
    # Uhr`. Each is one of the conversion words, and the others ask for a zone.
    :until,
    # What may stand between a date and the calendar it is asked for in, where a
    # conversion word does not: `im jüdischen Kalender`, `au calendrier hébreu`.
    # An article after a conversion word is here too. A calendar's name has to
    # follow, so none of these words means anything on its own.
    :calendar_openings,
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
    :currency_nouns,
    # The nouns that several countries have one of, each under the currency to
    # offer as an example. They are money where the reader's own currency is
    # called that, and otherwise there is no telling which is meant.
    :shared_currency_nouns,
    # What money is in without being converted, `100 EUR in cash`, or is spent on,
    # `200 EUR in breakfast`.
    :money_forms,
    # Nouns that are as likely to be another word after a number: `3 won games`,
    # `5 sterling silver rings`. They are read as what to convert to.
    :ambiguous_currency_nouns,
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
    :usages,

    # Reckon.Listed
    # Before the word for what is wanted.
    :listed_openings,
    # Before the first of the numbers from one to another.
    :listed_numbers,
    :listed_products,

    # Reckon.RunningTotal
    # What goes before a value that a sum is done with.
    :running_total_before,
    # What goes after one.
    :running_total_following,

    # Reckon.Sky.Beside
    # Between a length of time and the event it is beside.
    :beside_articles,

    # Reckon.Sky.Phases
    :phases_names,
    :phases_last,
    :phases_plurals,
    :phases_every,
    :phases_around,
    :phases_before,
    :phases_from,

    # Reckon.Sky.Side
    :side_sides,

    # Reckon.Sky.Span
    # What opens a span, what is between its two ends, and what may close it.
    :span_words,
    # What a span may be of, before it is opened.
    :span_asked,

    # Reckon.Temporal.CalendarFact
    # Before the day, and after it.
    :calendar_fact_week,
    # Before `semana del 5 de junio`, which is read as one token. `número de lunes en
    # 2027` counts them.
    :calendar_fact_before_week,
    :calendar_fact_week_now,
    :calendar_fact_day,
    :calendar_fact_day_now,
    :calendar_fact_leap,
    :calendar_fact_articles,

    # Reckon.Temporal.ClockWords
    # The middle of the day and of the night. English has the half of the day with
    # it, so that `noon to 5` ends in the afternoon.
    :clock_words_middles,
    # An hour with the part of the day it is in: `9 in the evening`. The groups are
    # the hour, its minutes and the part.
    :clock_words_parts_of_day,
    # An hour with the day and the part of it before: `tonight at 8`, `tomorrow
    # evening at 7`.
    :clock_words_near_parts,
    # How the same is said with the hour of a clock of 24.
    :clock_words_near_days,
    # `half past two`, `quarter to five`, `halb drei`. The minutes are what is
    # added to the hour.
    :clock_words_spoken,
    # `half past noon`, `ten to midnight`, `midi et quart`. The middle of the day is
    # said there as an hour is.
    :clock_words_beside_middles,
    # `ten past three`, `cinq heures moins dix`: the minutes, whether they are after
    # the hour or before it, and the hour. `10 to 5` is two numbers, so it has to say
    # `minutes`. `ten to five` in words is a time where it is all there is or where a
    # word for a moment is before it.
    :clock_words_minutes_past,
    # The same for an hour of the afternoon, `at twenty one thirty`, whose half and quarter
    # may be said as well.
    :clock_words_late_minutes,
    # A time whose hour is a word, `9 heures 30`, which the parser takes no minutes
    # after, or whose minutes hide the dash of a range, `8 Uhr 30-17 Uhr`.
    :clock_words_before_dash,
    # `um 9 Uhr 3 Mal`, whose 3 is no minutes.
    :clock_words_before_count,
    # What follows an hour before a word for tomorrow that is the morning too, and the
    # word that keeps the two apart.
    :clock_words_before_tomorrow,

    # An hour with nothing but its article to say that it is one, `dalle 9 alle 17.30`.
    :clock_words_bare_hours,
    # The parts of a day by the half of it that their hours are in: before noon, after
    # it, late enough to run past midnight, around noon, and at night.
    :clock_words_mornings,
    :clock_words_afternoons,
    :clock_words_late,
    :clock_words_midday,
    :clock_words_at_night,
    # Reckon.Temporal.DayQuestion
    :day_question_questions,
    :day_question_weekdays,

    # Reckon.Temporal.Holidays
    # What the days of a territory are called for short, or by another name than the
    # data has.
    # What the days that are known everywhere are called, by the English name of each.
    :holidays_everywhere,
    :holidays_called,

    # Reckon.Temporal.Recurrence.Counted
    :counted_after_day,
    :counted_every,
    # `un week-end` is one weekend by the time it is read here.
    :counted_articles,

    # Reckon.Temporal.Recurrence.CountedDay
    # `in 10 days`, where nothing after it says what it is counted from.
    :counted_day_in_words,
    :counted_day_one,

    # Reckon.Temporal.Recurrence.DayNumbers
    # What may follow the day.
    :day_numbers_follows,

    # Reckon.Temporal.Recurrence.DayParts
    # Each part with the name CLDR has for its hours and the words for it, of which
    # the first is what an answer says. `午前` and `午後` are the halves of a day, whose
    # hours CLDR does not give.
    :day_parts_parts,
    # What may stand between the days and the part, longest first.
    :day_parts_before,
    :day_parts_day,
    # `Monday mornings` and `montagabends` are every one of them.
    :day_parts_plural,
    # The words that mean `every` with an article after them, `tous les` and `todas las`.
    :day_parts_every_before_article,
    :day_parts_every,
    # A weekday and a part of it in one word.
    :day_parts_day_and_part,

    # Reckon.Temporal.Recurrence.Distance
    :distance_one,
    # The article in a word that has `of` in it, `antes del 15`.
    :days_away_contracted,

    # Reckon.Tokenizer.Negated
    # What says that a time is not meant, before it and after it.
    :negated_before,
    :negated_after,

    # Reckon.Temporal.Recurrence.Habits
    :habits_every,
    # `quarterly from June 1` is every three months from it. `monthly rent` is prose.
    :habits_on_day,
    # The word for a day before its number, and what comes before that: `el día 1`.
    :habits_day_before_number,
    :habits_adverbs,
    # The same as they are beside a noun, `réunion quotidienne`.
    :habits_adjectives,
    # What a place is on those days, where it is said after them: `Mondays closed`.
    :habits_closed,
    # The days of work, and how a repeat of them is written.
    :habits_workdays,
    # Those of them that may be counted as well as repeated, `weekdays until June`.
    :habits_counted_workdays,
    :habits_every_workday,
    # The word for a day in what `:habits_every_workday` writes, where it is a unit.
    :habits_days,
    # What may come before the days, and what has to where the days are the same in
    # the plural.
    :habits_opening,
    :habits_coming,
    :habits_over,
    :habits_times,
    :habits_plural,
    # The weekdays that are the same in the plural, `los lunes` and `i lunedì`.
    :habits_invariable,
    :habits_weekends,
    :habits_weekend_days,
    # Words that together are every day.
    :habits_daily,

    # Reckon.Temporal.Recurrence.Hourly
    # One word for the whole of it, with how often it is.
    :hourly_in_a_word,

    # Reckon.Temporal.Recurrence.Lasting
    # What comes before a length, longest first.
    :lasting_ahead,
    # What comes after one.
    :lasting_behind,
    :lasting_one,
    :lasting_times,
    # How often in one word. `once every Monday` is every Monday.
    :lasting_in_a_word,
    # The end of a word that says how often, `viermal`.
    :lasting_times_ending,

    # Reckon.Temporal.Recurrence.PeriodEnds
    :period_ends_first_and_last,
    # A word between two months that also says which one, `ogni lunedì a giugno`.
    :positions_in_month,
    :period_ends_day,
    :period_ends_edges,
    # A stretch of a period is no one day of it.
    :period_ends_stretches,
    # The words for the first and the last day of a period that is named.
    :period_ends_of,
    # `in the` in one word, `jeden ersten Montag im Quartal`.
    :placed_in_period_opens,
    # `of the` in one word, `fin du mois`.
    :period_ends_contracted,
    :period_ends_bridges,
    :period_ends_weekend_days,
    # An edge of a period in one word.
    :period_ends_one_word,

    # Reckon.Temporal.Recurrence.YearDays
    :year_days_until,
    # The word that leads to a day of one year, and that which leads to a day of any.
    :year_days_until_a_year,

    # Reckon.Temporal.Remaining
    :remaining_left,
    :remaining_around,

    # Reckon.Temporal.Scanner
    # `June 15 a workday`, whose article is no era of the year 15.
    # A word for `is` that is a time zone in capitals.
    :scanner_is,

    # Reckon.Temporal.TimeRange
    # `le 15 à 15h` is a day and its time, and `table pour 5 à 18h` a table for five.
    :time_range_day_article,

    # Reckon.Temporal.Within
    # What is in such a question and says nothing about the days.
    :within_around,
    # `number of Mondays`, where `how many` is in the lexicon.
    :within_number_of,
    :within_between,

    # Reckon.Temporal.ZoneQuestion
    # What stands before two places with `and` between them, and after them in
    # Japanese.
    :zone_question_differences,
    :zone_question_questions,
    # The other words that such a sentence has.
    :zone_question_around,

    # Reckon.Tokenizer.AroundAmounts
    # Between two values: the words there, what they do, what the second value is,
    # and the words that have to follow it, or `:last` where nothing does.
    :around_amounts_between,
    # What the whole of a sum before it is shared by: `$50 plus 20% tip split 4
    # ways`. The words after the number are a remark, or are in `@between`.
    :around_amounts_shared,
    # Before an amount, and how much of it is left.
    :around_amounts_before,
    # After an amount.
    :around_amounts_after_amount,
    # `tip 20% on $50` is the tip and not the two together.
    :around_amounts_portions,
    # `save 20% on $50` may ask for what is saved or for what is left to pay.
    :around_amounts_unclear,
    # The words around a price for each of some people, `je 240 € für 4 Personen`.
    :around_amounts_each_for,

    # Reckon.Tokenizer.BareDays
    # What a day follows. One of `:after` follows anything, and one of `:opens` has
    # to begin the line or come after one of `:leads`: `Henry the 8th` is no day.
    :bare_days_articles,
    # `le dernier 13`, where a month has the word after it.
    :bare_days_sides,
    # What joins two of them, `du 15 au 20`, `vom 15. bis 20.`
    :bare_days_joins,
    # What may be between a day and its hours, `the 13th from 9am to 5pm`.
    :bare_days_hours,
    # `is the 15th a workday`
    :bare_days_asked,
    :bare_days_workdays,

    # Reckon.Tokenizer.BesideDays
    :beside_days_beside,
    :beside_days_sides,
    # After a length of time.
    :beside_days_counted_from,
    # Of a day, in the languages whose `18h` is a time or a length.
    :beside_days_articles,

    # Reckon.Tokenizer.Bookings
    :bookings_for,
    :bookings_on,

    # Reckon.Tokenizer.DayRanges
    # `June 1-5`: a month, a day, what joins them and the other day.
    :day_ranges_month_first,
    # `between June 1 and 5`
    :day_ranges_between_month_first,
    # `1. bis 5. Juni`, where the month comes last.
    :day_ranges_month_last,
    :day_ranges_to,
    # What stands between a day and its month.
    :day_ranges_written,
    # What is written with the first day, `1st`, `1.` and `1er`.
    :day_ranges_ending,
    # The word for years before a decade, `les années 1990`.
    :decade_years,
    # What follows the year of a decade, `die 1990er`.
    :decade_ending,
    # The words between a decade and its year, `la década de los 1990`.
    :decade_links,

    # Reckon.Tokenizer.Rephrased
    # A way of saying something, and what is read in its place.
    :rephrased,
    :leading_subjects,
    :genitive_periods,
    :short_names,

    # Reckon.Tokenizer.WeekHours
    # Two weekdays, the hours that make a repeat of them, and how that is written.
    :week_hours,
    :week_hours_of,

    # Reckon.Detection
    # Words that say which language a line is in and are read as no part of a calculation.
    :telling_words,

    # Reckon.Tokenizer.EverydayUnits
    :everyday_units_for,
    # `un lundi sur deux` and `un lunes de cada dos`: what is before the day, what is
    # between it and the count, and the word that the line is given for `every`.
    :every_other,
    # `5 km = ? miles`, `5 km sind wie viele Meilen`.
    :everyday_units_asking,
    # Units whose size is not one, which a line that converts to or from them is
    # refused for: the fiscal `CV`, and the mat of a Japanese room, which differs by
    # region.
    :everyday_units_unknown,
    # What makes the horsepower the metric one.
    :everyday_units_metric,
    # The unit whose second number is of a smaller one, `11 stone 4`.
    :everyday_units_stones,
    # The word between a distance and a speed, `100 km mit 50 km/h`.
    :everyday_units_at_speed,

    # Reckon.Tokenizer.Factorials
    :factorials_names,

    # Reckon.Tokenizer.FromDay
    # What stands between a length of time and `now` where the word for `after` does
    # not: `2 Stunden ab jetzt`.
    :from_day_from_now,
    # What stands between a day and a length counted on from it, `venerdì tra 2
    # settimane`.
    :from_day_in,
    # Before a year on its own, where the word converts nothing: `nel 1999`.
    :from_day_in_year,
    # What may open the line before a weekday that is a week further.
    :from_day_openings,
    # The words after a weekday that is a week further, `Monday after next`.
    :from_day_week_further,
    # How a word begins that places a weekday a week further, `übernächster Montag`.
    :from_day_week_prefixes,
    # The words for the last but one, and the one word for it.
    :from_day_next_to_last,
    # The word between a day and the weeks after it, `Friday in 2 weeks`.
    :from_day_weeks_in,
    # The articles of a day that a length follows.
    :from_day_articles,
    # The first of two words between a day and a length, `el viernes dentro de 2 semanas`.
    :from_day_inside,
    # The word between a day and a length before it, `heute vor drei Wochen`.
    :from_day_ago,
    # Numbers of days after a weekday that are weeks, `vendredi en huit`.
    :from_day_weeks,

    # Reckon.Tokenizer.HalvedMonths
    :halved_months_parts,
    # What says which part it is. Spanish `a mitad de junio` is the middle of it.
    :halved_months_positions,

    # Reckon.Tokenizer.HolidayNames
    # `Easter in 2027`
    :holiday_names_in_year,
    # The words that may come after a day that is meant as one.
    :holiday_names_follows,

    # Reckon.Tokenizer.Moments
    # Between a day and its time.
    :moments_at,
    # Between a time and its day.
    :moments_on,
    # Between `until` or `at` and an hour, `hasta las 17:00`.
    :moments_hour_articles,
    # The words around an hour that is a bare number, `las 9 del lunes`.
    :moments_hour_of_day,
    # The articles of noon and midnight: the one that says nothing, and the one that is
    # `at` with an article.
    :moments_middle_articles,
    # A time with the word for tomorrow, which the date parser takes for the morning.
    :moments_tomorrow,

    # Reckon.Tokenizer.HourOrNow
    # The word that is both, what it is now after, and what makes it a place's hour.
    :hour_or_now,

    # Reckon.Tokenizer.MoneyPeriods
    # What stands for `per` between an amount and a length of time.
    :money_periods_each,
    :money_periods_times,
    :money_periods_articles,

    # Reckon.Tokenizer.MonthDaySpans
    :month_day_spans_spans,
    # Days of a month one after another: what opens them, how each ends, by its number or
    # as the rest do, and what joins them.
    :month_day_spans_written,

    # Reckon.Tokenizer.OperatorWords
    # `negative 5` is a sign and never a sum.
    :operator_words_signs,
    # `€80 less a €15 voucher`, `€90 divided by about 3`.
    :operator_words_articles,

    # Reckon.Tokenizer.OutOf
    :out_of_words,
    # The words that are `by` between two lengths, `10 m sur 12 m`.
    :out_of_by,

    # Reckon.Tokenizer.PartsOfDay
    # The words that are a day and a part of it, with how far the day is from today.
    :parts_of_day_named,
    # `this morning`, `ce soir`, and `last night`, whose word is not said of others.
    :parts_of_day_this,
    :parts_of_day_last_night,
    # `the morning of June 7`, `am Abend des 7. Juni`, `le soir du 7 juin`.
    :parts_of_day_of,
    :parts_of_day_articles,
    # `the morning after`, `la mañana después de`, `クリスマスの翌朝`
    :parts_of_day_beside,
    # A weekday and a part of it in one word, and the parts that have no capital apart from
    # it.
    :parts_of_day_compound,
    # The words for before that lead from one part of a day to another.
    :parts_of_day_up_to,

    # Reckon.Tokenizer.PerThing
    # What stands between the thing and how many there are of it.
    :per_thing_joining,

    # Reckon.Tokenizer.PeriodEdges
    :period_edges_edges,
    :period_edges_stretches,
    # One word with the period in it, which is the one the line is read in.
    :period_edges_one_word,
    # `nach`, and not the `ab` that counts from the first day.
    :period_edges_after_words,
    # The word for the end of a period that comes after it, `month end`.
    :period_edges_after_unit,

    # Reckon.Tokenizer.PeriodParts
    # What stands between the week and its period. Any other word makes it a remark.
    :period_parts_bridges,
    :period_parts_quarters,
    # A week of a month in one word with it, `erste Juniwoche`.
    :period_parts_week_of_month,
    # The words for a week that is numbered, `KW 10`.
    :period_parts_calendar_weeks,

    # Reckon.Tokenizer.Places
    # Every word that may be in the question, and those that have to be.
    :places_questions,
    # The time of a place, after its name.
    :places_time,

    # Reckon.Tokenizer.Remainders
    :remainders_before,

    # Reckon.Tokenizer.SaidLengths
    :said_lengths_lengths,
    :said_lengths_distances,
    :said_lengths_per,
    :said_lengths_units,
    :said_lengths_into,
    :said_lengths_divided,
    :said_lengths_times,
    # The words of a sum of lengths written as clocks, `1:30 plus 0:45`.
    :said_lengths_plus,

    # Reckon.Tokenizer.SaidWith
    # What stands between how many there are and how much each is.
    :said_with_each_of,
    :said_with_for,
    :said_with_off,
    :said_with_breaks,

    # Reckon.Tokenizer.Sentence
    # The languages whose `1.` begins an item of a list.
    :sentence_numbered,
    # What a capital A stands for as the first word of a sentence.
    :sentence_small_a,

    # Reckon.Tokenizer.SeveralPlaces
    # What asks for the time there, and needs none.
    :several_places_asks_time,

    # Reckon.Tokenizer.SeveralPrices
    # Before the price that so many have together.
    :several_prices_together,
    :several_prices_each,
    # Prices with one of these in the line are not added up.
    :several_prices_apart,
    # A portion of all that is before it, and whether it is more or less.
    :several_prices_more,
    :several_prices_less,
    # Before such a portion, with a comma, a plus sign and the word for `and`.
    :several_prices_with,

    # Reckon.Tokenizer.ShortDates
    :short_dates_months,
    # The word with the point that it may have. In German the day has one too.
    :short_dates_after_day,
    # The months, for a date in figures that has no year.
    :short_dates_month_names,
    # A weekday cut short, and what it needs after it to be read as one.
    :short_dates_weekdays,

    # Reckon.Tokenizer.SmallChange
    :small_change_hundredths,
    # A thousand of money, `$5 grand`.
    :small_change_thousands,
    # Everyday names of money, and the currencies that each may be.
    :small_change_everyday,

    # Reckon.Tokenizer.Spelled
    # `€90 split into three`, `90 € partagés en quatre`
    :spelled_shared_by,
    # `split four ways`, `auf vier aufteilen`
    :spelled_ways_next,
    # The words that stand between two values. `30 at twenty` and `twenty of 30` say
    # what `30 at 20` and `20 of 30` do.
    :spelled_between,
    # The word before an hour of the clock that is written out, `à trois heures et demie`.
    :spelled_clock_before,
    # Half an hour before the one that follows, `halb 10`.
    :spelled_half_to,
    # A hundred that is no scale, since it is a coin as well.
    :spelled_hundreds,

    # Reckon.Tokenizer.SpokenSums
    # Before a value: how many times it is wanted, its root or a power of it.
    :spoken_sums_before,
    # After a number: the power it is raised to, or how many times it is wanted.
    :spoken_sums_after_number,
    # A verb, and the word further on that says what is done.
    :spoken_sums_verbs,
    :spoken_sums_unanswered,
    # Questions for the number of a week, which is not worked out here: the day in
    # them is no answer.
    :spoken_sums_unasked,
    # A holiday and its year are a day that is not worked out here, and the year is
    # no answer.
    :spoken_sums_holidays,
    :spoken_sums_left_over,

    # Reckon.Tokenizer.TimesThere
    # What says where a time is, and not what it is converted to.
    :times_there_there,

    # Reckon.Tokenizer.ToldSums
    # The verbs of each sum with the words between its two amounts. A sum that is
    # turned has its second amount first.
    :told_sums_told,
    # `3 more than 10`, whose second amount is the one that is changed.
    :told_sums_compared,
    # `plus minus 5` is two numbers, and `8 plus minus 5` one.
    :spoken_sums_plus_minus,
    # The article of a decade in two digits, `the 80s`.
    :spoken_sums_decade_articles,
    # What opens a line that says how much is left, `il reste 5 jours avant juin`.
    :spoken_sums_there_is_left,

    # Reckon.Trip
    # Before a day that a length is counted from, which is no place: `90 jours à
    # partir du 1er juin`.
    :trip_counted_from,
    # Reckon.Tokenizer.UnreadSums
    # After a number, and before one that is not whole.
    :unread_sums_rounding,
    # `half of 9` and `half a kilo` are read.
    :unread_sums_halves,
    # A mark out of twenty, a pressure, the sides of a board, or a quotient. And how
    # far something goes, `9 hasta 5`.
    :unread_sums_over,
    # `$100 plus tax`, where nobody has said how much the tax is.
    :unread_sums_added,
    # The words of a repeat that name no day.
    :unread_periods_yearly,
    # `1100円の10%税抜き`, the price without a tax that is in it.
    :unread_sums_in_price,
    # `how long to double at 7%`
    :unread_sums_growing,

    # Reckon.Tokenizer.WayThere
    :way_there_to,

    # Reckon.Tokenizer.WrittenOrdinals
    :written_ordinals_suffixes,
    # An ordinal in two words, `vigésimo primero`.
    :written_ordinals_tens,
    # The day of a date in a word where the scanner reads digits alone, `June first`: what
    # it stands in, with the names `day` and `ordinal`, and what ends its number.
    :written_ordinals_of_a_date,
    # The suffixes of a number that has its own.
    :written_ordinals_of_number,
    # The ending of a weekday in the plural, `Montage` and `Montagen`.
    :occasions_plural_ending,
    # The word before an hour that follows a day, `vendredi 13 à 9h`.
    :weekday_on_day_at,
    # The articles between a weekday and its date, which has a comma whatever it is of.
    :weekday_on_day_articles,

    # Reckon.OwnUnits
    # How an amount of a unit that CLDR does not have is written.
    :own_units_written
  ]

  # What may be so of a language, which the engine asks in place of its name.
  @traits [
    # What joins or places a word comes after it, `10日後`, and what counts it as well.
    :particles,
    # Words are written with no space between them, so a word may be any part of a text.
    :unspaced,
    # Numbers are written in kanji, and in powers of ten thousand.
    :kanji,
    # Every noun has a capital, which says nothing of a name.
    :capital_nouns,
    # A number alone is a day of the month after an article, `el 15`.
    :bare_day_numbers,
    # A day of the month is an ordinal, `the 15th`.
    :ordinal_days,
    # One word is the morning and tomorrow, `mañana`.
    :morning_is_tomorrow,
    # A week is eight days and two are fifteen, `tous les quinze jours`.
    :weeks_of_eight_days,
    # One word is `for` and `times`, so `12 por 4 €` may be either.
    :for_is_times,
    # The hour of a place is its time, `15:00 heure de Londres`.
    :hour_of_a_place,
    # A repeat may have an article for its every, `le lundi`.
    :article_for_every,
    # Weekdays in the plural repeat only after an article, `les lundis`.
    :opened_plurals,
    # An hour of the clock has a word after it or before it, `9 heures et demie`.
    :hours_in_words,
    # The letter of an hour stands apart from its numbers, `1 h 30`.
    :hours_set_apart,
    # An hour is said of a half of the day, `2:30 p. m.`
    :half_day_clock,
    # An ordinal has a suffix of its own, `21.º`.
    :marked_ordinals,
    # Millions are of a thing, `2 millones de euros`.
    :millions_of,
    # `PS` is horsepower and no word.
    :metric_horsepower,
    # Units are named by Unity, whose names are English ones, and not by CLDR.
    :english_units,
    # Both ends of a span may have an article, `desde el viernes hasta el domingo`.
    :from_and_to_with_articles,
    # A plural ends in an s.
    :plural_in_s,
    # One word leads to a value and to a price, `à`.
    :one_word_for_to_and_at,
    # A day of the month may have the word for a day, `el día 15`.
    :day_before_number,
    # A decade is years and a number, `les années 1990`.
    :decade_after_years,
    # A quarter is written with a T, `T1 1999`.
    :quarter_in_t,
    # A month is written before its day, `June 5`.
    :month_before_day,
    # A capital A may be the first word of a sentence.
    :a_begins_a_sentence,
    # `last` and `next` come before a list of weekdays, and are of each.
    :side_before_day,
    # An hour is written with am and pm, `9:30 am`.
    :am_and_pm,
    # An hour of the clock has an h, `9h`.
    :hour_in_h,
    # A number with a point is an ordinal, `am 15.`
    :ordinals_with_point,
    # The word before a day is that of a morning hour as well, `12.50 am Montag`.
    :on_is_am,
    # An hour with a point for its colon needs no more than the word for at, `um 14.30`.
    :point_after_at,
    # How often is one word, `viermal` and `4-mal`.
    :times_in_one_word,
    # The end of a period may be said after it, `month end`.
    :edge_after_period,
    # The end of a year has a word before the year, since `end 2027 units` is no year.
    :edge_has_of,
    # A day and a length with nothing between are the later day, `Friday week`.
    :day_and_length,
    # A day and a number of days are weeks after it, `vendredi en huit`.
    :day_and_weeks,
    # A day and the word of a conversion count from the day, `Freitag in 2 Wochen`.
    :day_in_a_length,
    # A period needs no word before it to be of another, `erste Woche nächsten Monats`.
    :genitive_periods,
    # An article is one word with what follows it, `l'heure`.
    # `tre venerdì` and `tres viernes` are written as one of them is.
    :weekdays_alike_in_plural,
    :elided_articles
  ]

  @doc false
  @spec names() :: [atom(), ...]
  def names do
    @names
  end

  @doc false
  @spec traits() :: [atom(), ...]
  def traits do
    @traits
  end
end
