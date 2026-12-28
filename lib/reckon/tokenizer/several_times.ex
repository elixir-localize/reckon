defmodule Reckon.Tokenizer.SeveralTimes do
  @moduledoc false

  # Two times or more on one day, `tomorrow at 9am and 5pm`, each of which is answered,
  # and the hours of a day between two of them, `Monday between 9am and 5pm`.
  #
  # The times are read as those of a repeat are, by `Reckon.Temporal.Recurrence.TimesOfDay`.
  # Each has a line of its own with the day in it and what is asked of them all, `hours
  # until tomorrow at 9am and 5pm`.
  #
  # `Monday at 9am for 2 hours` is the hours from nine to eleven, as in a repeat, and `9am
  # in Berlin and 5pm in Tokyo` is a time on each clock.

  alias Reckon.{Locales, Token}
  alias Reckon.Temporal.Recurrence.{Lasting, TimesOfDay}
  alias Reckon.Tokenizer.SeveralDays

  # What may be beside the day, and is no more than that.
  @beside ~w(on am an at the der die das dem den le la las el de del à en il の に を から 、 ,) ++ [""]

  # What is said of a time after it in Japanese, `9時と17時の3時間前`.
  @after_times ~w(の まで)

  @doc false
  @spec split([Token.t()], Locales.tag()) ::
          {:ok, [[Token.t()]]} | {:lasting, [[Token.t()]], pos_integer()} | :error
  def split(tokens, locale) do
    if Enum.any?(tokens, &time?/1) and not SeveralDays.repeats?(tokens, locale) do
      {before, rest} = SeveralDays.lead(tokens, locale)
      {rest, asked} = asked_after(rest, Locales.language(locale))

      with :error <- in_places(rest, before, asked),
           {:ok, others, times} <- times(rest, locale),
           {:ok, day} <- one_day(others) do
        times = Keyword.put(times, :together?, together?(rest))

        lasting_or_lines(day, times, before, asked)
      end
    else
      :error
    end
  end

  defp lasting_or_lines(day, times, before, asked) do
    with nil <- lasting(day, times, before ++ asked) do
      lines(day, times, before, asked)
    end
  end

  # `9am in Berlin and 5pm in Tokyo`, where every time has a place.
  defp in_places(tokens, before, asked) do
    lines =
      tokens
      |> Enum.chunk_by(&and?/1)
      |> Enum.reject(&and?(hd(&1)))

    if match?([_, _ | _], lines) and Enum.all?(lines, &there?/1) do
      {:ok, Enum.map(lines, &(before ++ &1 ++ asked))}
    else
      :error
    end
  end

  defp and?(%Token{value: value}) do
    value in [:intersect, :comma]
  end

  defp there?(tokens) do
    {places, others} = Enum.split_with(tokens, &(&1.kind == :zone))
    {times, words} = Enum.split_with(others, &time?/1)

    match?({[_place], [_time]}, {places, times}) and Enum.all?(words, &at_place?/1)
  end

  defp at_place?(%Token{value: value} = token) do
    value in [:to, :of_reversed] or beside?(token)
  end

  defp times(tokens, locale) do
    case said_and_lasting(tokens, locale) do
      {:ok, others, times} -> {:ok, others, times}
      {:error, _reason} -> :error
    end
  end

  defp said_and_lasting(tokens, locale) do
    with {:ok, others, said} <- TimesOfDay.split(tokens, locale),
         {:ok, others, times} <- Lasting.hours(others, said, locale) do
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

    case {said[:at], times[:during]} do
      {[_ | _] = at, [{from, to} | _]} ->
        {:lasting, Enum.map(at, &[at(day, &1, zone)]), minutes(from, to)}

      _no_length ->
        nil
    end
  end

  defp lasting(_day, _times, _others) do
    nil
  end

  defp minutes({from, start, _}, {to, finish, _}) do
    Integer.mod((to - from) * 60 + finish - start - 1, 24 * 60) + 1
  end

  # Japanese has what is asked of the times after the last of them.
  defp asked_after(tokens, :ja) do
    {after_last, before} =
      tokens
      |> Enum.reverse()
      |> Enum.split_while(&(not time?(&1)))

    asked = Enum.reverse(after_last)

    if match?(
         [%Token{source: word}, %Token{source: next} | _]
         when word in @after_times and next != "間",
         asked
       ) do
      {Enum.reverse(before), asked}
    else
      {tokens, []}
    end
  end

  defp asked_after(tokens, _language) do
    {tokens, []}
  end

  # The day of the times, or none, where nothing else is said.
  defp one_day(tokens) do
    case Enum.reject(tokens, &beside?/1) do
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

  defp beside?(%Token{source: source}) do
    String.downcase(source) in @beside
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
