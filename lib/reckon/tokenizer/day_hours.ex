defmodule Reckon.Tokenizer.DayHours do
  @moduledoc false

  # Two numbers beside a day are the hours from one to the other: `every 15th 9-5`,
  # `Christmas 9 to 5`, `de 9 à 17 le 5 juin`. The rest of the line says that it is a day,
  # read by itself, so whatever is read as one may have hours: the numbers are written as
  # times, and nothing after this has to tell `June 5 9` from `June 5, 9`.
  #
  # `every month from 5 to 10` is days of it, and `every day 10-12 people` is a count. Those
  # beside a part of a day, `every evening 7-9`, are read with it by `BareHours`.

  import Reckon.Language, only: [trait?: 2]

  alias Almanac.Weekdays
  alias Reckon.{Language, Lexicon, Locales, Parser, Plain, Tokenizer}
  alias Reckon.Temporal.Recurrence.DayParts
  alias Reckon.Tokenizer.{BareHours, DayRanges}

  @days ~w(date holiday weekday weekday_in named_day day nth)a

  # What has one hour, `at 7 on June 5`.
  @one_day ~w(date day holiday weekday together)a

  # The `à` of `vendredi 13 à 9h`.
  @at Language.words(:weekday_on_day_at)

  # What the first number belongs to, `un lundi sur 3 à 9h`, `et chaque 15 à 18h`.
  @counts Language.words(:clock_words_no_hour_after) ++ Language.words(:link_and_or)

  # Words that say an end and are no part of a range.
  @until Language.words(:day_hours_until)

  @any_day [reference_date: ~D[2026-01-01], reference_datetime: ~U[2026-01-01 12:00:00Z]]

  @timed ~w(at during part)a

  # The most words a remark before the hours has.
  @remark 2

  @no_number "(?<![\\p{L}\\p{N}:.,\\/$€£¥-])"
  @number "#{@no_number}(\\d{1,2})"
  @dash "( ?[-–—] ?)"

  @doc false
  @spec replacements(String.t(), Locales.tag()) :: [Plain.replacement()]
  def replacements(text, locale) do
    language = Locales.language(locale)

    # Japanese says which numbers are hours.
    if text =~ ~r/\d/ and not trait?(language, :particles) and not days?(text, locale) do
      with [] <- written(text, pairs(language), locale),
           [] <- in_a_part(text, language, locale) do
        one_hour(text, locale)
      end
    else
      []
    end
  end

  # `every Monday except June 7 to 21` has days of a month and no hours.
  defp days?(text, locale) do
    said = String.downcase(text)

    except? =
      Enum.any?(Lexicon.exceptions(locale), fn {words, _kind} ->
        String.contains?(said, Enum.join(words, " "))
      end)

    except? and match?({_ranged, [_ | _]}, DayRanges.digits(text, locale))
  end

  # `um 9 am Montag`, whose hour has nothing else to say that it is one, and `9 Uhr Montag
  # abends`, whose nine is in the evening.
  defp one_hour(text, locale) do
    language = Locales.language(locale)
    at = words(:times_of_day_at, language)

    case Regex.run(~r/^\s*((?:#{at}) )?#{clock(language)}(?= )/iu, text, return: :index) do
      [whole, {_start, at}, hour] ->
        bare? = slice(text, hour) =~ ~r/^\d+$/

        # The 20 of `20 km / 3 hours` is no hour, whatever the rest of the line is.
        if at > 0 or not bare? do
          text
          |> after_it(whole)
          |> one_day(locale)
          |> written_hour(text, hour, {at > 0, bare?}, locale)
        else
          []
        end

      nil ->
        after_a_remark(text, at, locale)
    end
  end

  # `meet Bob at 3 on March 4`, whose words before the hour have no number in them.
  defp after_a_remark(text, at, locale) do
    remark = ~r/^[^\d\p{Sc}]*(?<!\p{L})(?:#{at}) (\d{1,2})(?= )(?! ?[ap]\.?m)/iu

    case Regex.run(remark, text, return: :index) do
      [whole, hour] ->
        if one_day(after_it(text, whole), locale) == :day do
          [{elem(hour, 0), elem(hour, 1), hour_of(slice(text, hour), locale)}]
        else
          []
        end

      nil ->
        []
    end
  end

  defp written_hour(:day, text, {start, length} = hour, {true, true}, locale) do
    [{start, length, hour_of(slice(text, hour), locale)}]
  end

  defp written_hour({:part, part}, text, hour, {at?, bare?}, _locale) when at? or not bare? do
    in_part([hour], text, part) || []
  end

  defp written_hour(_day, _text, _hour, _said, _locale) do
    []
  end

  defp after_it(text, {start, length}) do
    binary_part(text, start + length, byte_size(text) - start - length)
  end

  # What repeats is read with its hour as it stands.
  defp one_day(text, locale) do
    {:ok, tokens} = Tokenizer.tokenize(text, options(locale))

    # Not `at 5 to June 5`. The `e mezza` of `alle 9 e mezza di lunedì` is the hour's.
    if not match?([%{value: value} | _] when value in [:to, :intersect, :minus, :plus], tokens) and
         not its_part?(tokens, locale) do
      weekday(Parser.parse(tokens, options(locale)))
    end
  end

  # The evening of `um 6 Uhr abends jeden Montag` is the hour's.
  defp its_part?(tokens, locale) do
    parts =
      for {_part, _name, words} <-
            Language.get(:day_parts_parts, Locales.language(locale), []),
          word <- words do
        String.downcase(word)
      end

    tokens
    |> Enum.take_while(&(&1.kind != :temporal))
    |> Enum.any?(&(String.downcase(&1.source) in parts))
  end

  defp weekday({:ok, tree}) when elem(tree, 0) in @one_day do
    :day
  end

  defp weekday({:ok, {:relative, :day, _count}}) do
    :day
  end

  # `um 9 am Montag abends`
  defp weekday({:ok, {:repeat, {1, "week"}, _days, [part: {part, _from, _to}]}}) do
    {:part, part}
  end

  defp weekday(_another) do
    nil
  end

  defp hour_of(digits, locale) do
    hour = String.to_integer(digits)

    if hour in 1..6 and trait?(Locales.language(locale), :am_and_pm) do
      "#{hour + 12}:00"
    else
      "#{hour}:00"
    end
  end

  defp pairs(language) do
    from = words(:times_of_day_from, language)
    to = words(:times_of_day_to, language)
    between = words(:link_between, language)
    and_words = words(:link_and, language)

    # `9-17 Uhr`. An hour with AM or PM needs none of this.
    marks = Enum.join(Language.get(:several_days_time_marks, language, []), "|")
    last = "(\\d{1,2}(?: ?(?:#{marks})(?!\\p{L}))?)(?![\\p{L}\\p{N}:.,\\/%-])"

    [
      ~r/(?:(?<!\p{L})(?:#{from}) )?#{@number}#{@dash}#{last}/iu,
      ~r/(?:(?<!\p{L})(?:#{from}) )?#{@number}( (?:#{to}) )#{last}/iu,
      ~r/(?<!\p{L})(?:#{between}) #{@number}( (?:#{and_words}) )#{last}/iu
    ]
  end

  # Hours with their minutes as well.
  defp clock_pairs(language) do
    from = words(:times_of_day_from, language)
    to = words(:times_of_day_to, language)
    clock = clock(language)
    last = "#{clock}(?![\\p{L}\\p{N}:.,\\/%-])"

    [
      ~r/(?:(?<!\p{L})(?:#{from}) )?#{@no_number}#{clock}#{@dash}#{last}/iu,
      ~r/(?:(?<!\p{L})(?:#{from}) )?#{@no_number}#{clock}( (?:#{to}) )#{last}/iu
    ]
  end

  # `9`, `9:30` and `9 Uhr`. An hour with AM or PM says which it is.
  defp clock(language) do
    if trait?(language, :am_and_pm) do
      "(\\d{1,2}(?:[:.]\\d\\d)?)(?! ?[ap]\\.?m)"
    else
      marks = Enum.join(Language.get(:several_days_time_marks, language, []), "|")

      "(\\d{1,2}(?:[:.h]\\d\\d)?(?: ?(?:#{marks})(?!\\p{L}))?)"
    end
  end

  defp words(table, language) do
    table
    |> Language.get(language, [])
    |> Enum.map_join("|", &Regex.escape/1)
  end

  defp written(text, pairs, locale) do
    Enum.find_value(pairs, [], fn pair ->
      case Regex.run(pair, text, return: :index) do
        [whole, from, to, until] -> times(text, whole, {from, to, until}, locale)
        nil -> nil
      end
    end)
  end

  defp times(text, whole, {from, to, until}, locale) do
    case hours(slice(text, from), slice(text, until), locale) do
      {:ok, hours} ->
        if not a_day_at?(text, from, slice(text, to), locale) and
             beside_a_day?(text, whole, locale) do
          Enum.zip_with([from, until], hours, &on_the_hour/2)
        end

      :error ->
        nil
    end
  end

  defp on_the_hour({start, length}, hour) do
    {start, length, "#{hour}:00"}
  end

  # `7-9 Monday evening`, `de 7h à 9h lundi soir`: both hours are in the evening.
  defp in_a_part(text, language, locale) do
    Enum.find_value(clock_pairs(language), [], fn pair ->
      case Regex.run(pair, text, return: :index) do
        [whole, from, _to, until] ->
          in_part([from, until], text, part_beside(text, whole, locale))

        nil ->
          nil
      end
    end)
  end

  defp in_part(_places, _text, nil) do
    nil
  end

  defp in_part(places, text, part) do
    times = Enum.map(places, &in_that_part(slice(text, &1), part))

    if Enum.all?(times) and in_order?(times) do
      Enum.zip_with(places, times, fn {start, length}, {hour, minute} ->
        {start, length, "#{Integer.mod(hour, 24)}:#{minute}"}
      end)
    end
  end

  # `9 to 5 Monday morning` is no twenty hours.
  defp in_order?([from, until]) do
    from < until
  end

  defp in_order?([_hour]) do
    true
  end

  defp in_that_part(written, part) do
    [hour | minutes] =
      Regex.run(~r/^(\d{1,2})(?:[:.h](\d\d))?/u, written, capture: :all_but_first)

    hour = DayParts.hour(part, String.to_integer(hour), false)

    if DayParts.fits?(part, hour) do
      {hour, List.first(minutes, "00")}
    end
  end

  defp part_beside(text, {start, length}, locale) do
    before = String.trim(binary_part(text, 0, start))
    finish = start + length
    rest = String.trim(binary_part(text, finish, byte_size(text) - finish))

    cond do
      rest == "" -> part_of(before, locale)
      before == "" or remark?(before, locale) -> part_of(rest, locale)
      true -> nil
    end
  end

  defp part_of(text, locale) do
    {:ok, tokens} = Tokenizer.tokenize(text, options(locale))

    case Parser.parse(tokens, options(locale)) do
      {:ok, {:day_part, {part, _from, _to}, _day}} -> part
      _another -> nil
    end
  end

  # `vendredi 13 jusqu'à 22h`, where `Freitag 13 bis 17 Uhr` is the hours from one, and
  # `il 15 alle 9`, whose `alle` goes to an hour and is said of one.
  defp a_day_at?(text, {start, _length} = from, to, locale) do
    before = binary_part(text, 0, start)
    to = String.trim(String.downcase(to))
    at? = to in @at or to in Language.get(:times_of_day_at, Locales.language(locale), [])

    (at? and the?(before, locale)) or
      ((at? or to in @until) and slice(text, from) == "13" and friday?(before, locale))
  end

  defp the?(before, locale) do
    before
    |> last_word()
    |> String.downcase()
    |> then(&(&1 in Lexicon.date_articles(locale)))
  end

  defp friday?(before, locale) do
    before
    |> last_word()
    |> Weekdays.resolve(locale)
    |> Kernel.==({:ok, 5})
  end

  defp last_word(text) do
    text
    |> String.split()
    |> List.last("")
  end

  defp beside_a_day?(text, {start, length}, locale) do
    before = String.trim(binary_part(text, 0, start))
    finish = start + length
    rest = String.trim(binary_part(text, finish, byte_size(text) - finish))

    if before == "" do
      rest != "" and day?(rest, locale)
    else
      {:ok, tokens} = Tokenizer.tokenize(rest, options(locale))

      (BareHours.after_hours?(tokens, locale) and not counted?(before, locale) and
         day?(before, locale)) or
        (rest != "" and remark?(before, locale) and
           not counted?(before, locale) and day?(rest, locale))
    end
  end

  # `geöffnet von 9 bis 5 am 5. Juni`
  defp remark?(text, locale) do
    {:ok, tokens} = Tokenizer.tokenize(text, options(locale))

    length(tokens) <= @remark and Enum.all?(tokens, &(&1.kind == :word and is_nil(&1.said)))
  end

  defp counted?(before, locale) do
    word = String.downcase(List.last(String.split(before)))

    word in @counts or Lexicon.every?(word, locale)
  end

  defp day?(text, locale) do
    {:ok, tokens} = Tokenizer.tokenize(text, options(locale))

    case Parser.parse(tokens, options(locale)) do
      {:ok, {:repeat, {_count, unit}, which, bounds}} ->
        (unit == "day" or match?([_ | _], which)) and
          not Enum.any?(@timed, &Keyword.has_key?(bounds, &1))

      # The hours of two days, `this weekend 9-17`, are no number and are refused.
      {:ok, {:relative, period, _count}} ->
        period in [:day, :weekend]

      # `what time is it` is `:now`.
      {:ok, tree} ->
        is_tuple(tree) and elem(tree, 0) in @days

      {:error, _reason} ->
        false
    end
  end

  # What is a day is one whenever it is asked, so the clock is not.
  defp options(locale) do
    [{:locale, locale} | @any_day]
  end

  # Whoever says `9 to 5` of a day means five in the afternoon, and `22 to 6` is the night.
  # Where an hour has AM and PM, `5 to 7` is after noon at both ends, and the 3-2 of `won
  # 3-2 on Monday` is no hours.
  defp hours(from, until, locale) do
    {from, _marks} = Integer.parse(from)
    {until, marks} = Integer.parse(until)

    cond do
      Enum.max([from, until]) > 24 or from == until -> :error
      trait?(Locales.language(locale), :am_and_pm) -> with_halves(from, until, marks)
      true -> {:ok, [from, after_noon(until, until < from and from < 12)]}
    end
  end

  defp with_halves(from, until, "") when from in 1..6 do
    from_the_afternoon(from, until)
  end

  defp with_halves(from, until, "") do
    {:ok, [from, after_noon(until, until < from and from <= 12)]}
  end

  defp with_halves(_from, _until, _marks) do
    :error
  end

  defp from_the_afternoon(from, until) do
    cond do
      until < from -> :error
      until < 12 -> {:ok, [from + 12, until + 12]}
      until > from + 12 -> {:ok, [from + 12, until]}
      true -> {:ok, [from, until]}
    end
  end

  defp after_noon(hour, true) do
    hour + 12
  end

  defp after_noon(hour, false) do
    hour
  end

  defp slice(text, {start, length}) do
    binary_part(text, start, length)
  end
end
