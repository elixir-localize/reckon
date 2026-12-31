defmodule Reckon.Tokenizer.SeveralTimes do
  @moduledoc false

  # Two times or more on one day, `tomorrow at 9am and 5pm`, each of which is answered,
  # and the hours of a day between two of them, `Monday between 9am and 5pm`.
  #
  # The times are read as those of a repeat are, by `Reckon.Temporal.Recurrence.TimesOfDay`.
  # Each has a line of its own with the day in it and what is asked of them all, `hours
  # until tomorrow at 9am and 5pm`.
  #
  # `Monday at 9am for 2 hours` is the hours from nine to eleven, as in a repeat, and
  # `tomorrow after 5pm` is those from five to midnight.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Locales, Token}
  alias Reckon.Temporal.Recurrence.{DayParts, Lasting, TimesOfDay}
  alias Reckon.Tokenizer.SeveralDays

  @lengths ["hour", "minute"]

  # Between a time and how long it lasts.

  # What may be beside the day, and is no more than that.
  @beside ["、", ",", ""]

  # What is said of a time after it in Japanese, `9時と17時の3時間前`.
  @after_times Language.words(:several_times_after)

  @doc false
  @spec split([Token.t()], Locales.tag()) ::
          {:ok, [[Token.t()]]} | {:lasting, [{[Token.t()], minutes :: pos_integer()}]} | :error
  def split(tokens, locale) do
    if Enum.any?(tokens, &time?/1) and not SeveralDays.repeats?(tokens, locale) do
      {before, rest} = SeveralDays.lead(tokens, locale)
      {rest, asked} = asked_after(rest, Locales.language(locale))

      with :error <- paid(tokens, locale),
           {:ok, others, times} <- times(rest, locale),
           {:ok, day} <- one_day(others, locale) do
        times = Keyword.put(times, :together?, together?(rest))

        lasting_or_lines(day, times, before, asked)
      end
    else
      :error
    end
  end

  @doc false
  # The hours on one side of a time on a day, `tomorrow until 6pm`, before the two are made
  # one moment, and those in a part of it, `tomorrow morning before 9am`.
  @spec sides([Token.t()], Locales.tag()) ::
          {:lasting, [{[Token.t()], minutes :: pos_integer()}]} | :error
  def sides(tokens, locale) do
    if Enum.any?(tokens, &(time?(&1) or &1.kind == :number)) and
         not SeveralDays.repeats?(tokens, locale) do
      tokens
      |> Enum.flat_map(&DayParts.apart/1)
      |> times(locale)
      |> on_one_side(locale)
    else
      :error
    end
  end

  defp on_one_side({:ok, others, times}, locale) do
    day = Keyword.has_key?(times[:said], :sided) and one_day(others, locale)

    case day do
      {:ok, %Token{} = day} -> lasting_or_error(day, times)
      _no_side -> :error
    end
  end

  defp on_one_side(:error, _locale) do
    :error
  end

  defp lasting_or_error(day, times) do
    with nil <- lasting(day, times, []) do
      :error
    end
  end

  defp lasting_or_lines(day, times, before, asked) do
    with nil <- lasting(day || today(times), times, before ++ asked) do
      lines(day, times, before, asked)
    end
  end

  # `Monday at 9am for 8 hours at $20/hour` and `$20/hour Monday at 9am for 8 hours` are
  # what the eight hours come to, whenever they are.
  defp paid(tokens, locale) do
    if Enum.any?(tokens, &(&1.kind == :money)) do
      without_moment(tokens, [], locale)
    else
      :error
    end
  end

  defp without_moment(
         [
           %Token{kind: :temporal},
           %Token{} = pending,
           %Token{kind: :number} = count,
           %Token{kind: :unit, value: unit} = length | rest
         ] = tokens,
         before,
         locale
       )
       when unit in @lengths do
    if Language.word?(:several_times_for, word(pending), locale) do
      {:ok, [at_a_rate(Enum.drop_while(before, &joins?/1), [count, length], rest)]}
    else
      without_moment(tl(tokens), [hd(tokens) | before], locale)
    end
  end

  # `$20/hour for 8 hours from Monday at 9am`
  defp without_moment([%Token{value: :after}, %Token{} = moment], before, _locale) do
    if time?(moment) and match?([%Token{kind: :unit}, %Token{kind: :number} | _], before) do
      {:ok, [Enum.reverse(before)]}
    else
      :error
    end
  end

  defp without_moment([token | rest], before, locale) do
    without_moment(rest, [token | before], locale)
  end

  defp without_moment([], _before, _locale) do
    :error
  end

  # A word between the rate and the time, `from`, `で`.
  defp joins?(token) do
    token.kind == :word or token.value in [:after, :of]
  end

  # `8時間、時給20ユーロ`, and `8 hours at $20/hour`, whose word says it.
  defp at_a_rate([], length, [%Token{source: "、"}, %Token{kind: :word} | rate]) do
    length ++ [Token.new(:operator, :times, "") | rate]
  end

  defp at_a_rate([], length, rest) do
    length ++ rest
  end

  defp at_a_rate(before, length, rest) do
    Enum.reverse(before) ++ [Token.new(:operator, :times, "for") | length] ++ rest
  end

  defp word(%Token{source: source}) do
    String.downcase(source)
  end

  defp times(tokens, locale) do
    case said_and_lasting(tokens, locale) do
      {:ok, others, times} -> {:ok, others, times}
      {:error, _reason} -> :error
    end
  end

  defp said_and_lasting(tokens, locale) do
    with {:ok, others, said} <- TimesOfDay.split(tokens, locale, :one_day),
         {:ok, others, times} <- Lasting.hours(others, said, locale) do
      times = TimesOfDay.until_midnight(times)

      {:ok, others, Keyword.put(times, :said, said)}
    end
  end

  # Whether times with no day are said to be two, `6pm and 7pm`.
  defp together?(tokens) do
    Enum.any?(tokens, &(&1.value == :intersect)) and not Enum.any?(tokens, &(&1.kind == :number))
  end

  # The hours that are said as a length, each of which has a time that is said.
  defp lasting(%Token{} = day, times, []) do
    {said, times} = Keyword.pop!(times, :said)
    zone = Keyword.get(times, :zone)

    if said[:sided] || (said[:at] && times[:during]) do
      {:lasting,
       Enum.map(times[:during], fn {from, to} -> {[at(day, from, zone)], minutes(from, to)} end)}
    end
  end

  defp lasting(_day, _times, _others) do
    nil
  end

  # `2pm for 90 minutes` is today, and `9am to 5pm` alone is a length.
  defp today(times) do
    if times[:said][:at] && times[:during] do
      Token.new(:temporal, {:deictic, :today}, "")
    end
  end

  defp minutes({from, start, _}, {to, finish, _}) do
    Integer.mod((to - from) * 60 + finish - start - 1, 24 * 60) + 1
  end

  # Japanese has what is asked of the times after the last of them.
  defp asked_after(tokens, language) when trait?(language, :particles) do
    {after_last, before} =
      tokens
      |> Enum.reverse()
      |> Enum.split_while(&(not time?(&1)))

    asked = Enum.reverse(after_last)

    if match?(
         [%Token{source: word}, %Token{said: next} | _]
         when word in @after_times and next != :between,
         asked
       ) and
         not Enum.any?(asked, &(&1.kind == :money)) do
      {Enum.reverse(before), asked}
    else
      {tokens, []}
    end
  end

  defp asked_after(tokens, _language) do
    {tokens, []}
  end

  # The day of the times, or none, where nothing else is said.
  defp one_day(tokens, locale) do
    case Enum.reject(tokens, &beside?(&1, locale)) do
      [] -> {:ok, nil}
      [day] -> only_day(day)
      _more -> :error
    end
  end

  defp only_day(day) do
    if SeveralDays.day?(day) do
      {:ok, day}
    else
      :error
    end
  end

  defp beside?(%Token{source: source}, locale) do
    source in @beside or Language.word?(:several_times_beside, String.downcase(source), locale)
  end

  defp lines(day, times, before, asked) do
    {said, times} = Keyword.pop!(times, :said)
    {together?, times} = Keyword.pop!(times, :together?)
    zone = Keyword.get(times, :zone)
    length? = Keyword.has_key?(said, :at) and Keyword.has_key?(times, :during)

    case Keyword.delete(times, :zone) do
      _hours when length? ->
        :error

      [at: [_, _ | _]] when is_nil(day) and not together? ->
        # `5pm, 6pm` and `20 and 7pm` say nothing of a day.
        :error

      [at: [_, _ | _] = times] ->
        {:ok, Enum.map(times, &(before ++ [at(day, &1, zone) | asked]))}

      [during: [{from, to}]] when not is_nil(day) and is_nil(zone) ->
        {:ok, [before ++ [at(day, from, nil), to(), at(nil, to, nil) | asked]]}

      _another ->
        :error
    end
  end

  defp to do
    Token.new(:keyword, :to, "to")
  end

  defp at(nil, time, zone) do
    Token.new(:temporal, clock(time, zone), written(time))
  end

  defp at(%Token{} = day, time, zone) do
    %{day | value: SeveralDays.with_time(day.value, {:clock, clock(time, zone)})}
  end

  defp clock({24, 0, 0}, zone) do
    in_zone(%{hour: 0, end_of_day: true}, zone)
  end

  defp clock({hour, minute, 0}, zone) do
    in_zone(%{hour: hour, minute: minute}, zone)
  end

  defp clock({hour, minute, second}, zone) do
    in_zone(%{hour: hour, minute: minute, second: second}, zone)
  end

  defp in_zone(time, nil) do
    time
  end

  defp in_zone(time, zone) do
    Map.put(time, :time_zone, zone)
  end

  defp written({hour, minute, _second}) do
    "#{hour}:#{String.pad_leading(Integer.to_string(minute), 2, "0")}"
  end

  defp time?(%Token{kind: :temporal, value: {:at, _day, _time}}) do
    true
  end

  defp time?(%Token{kind: :temporal, value: value}) do
    is_map(value) and is_map_key(value, :hour)
  end

  defp time?(_token) do
    false
  end
end
