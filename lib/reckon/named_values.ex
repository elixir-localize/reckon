defmodule Reckon.NamedValues do
  @moduledoc false

  # A name a sheet has declared reads as its value does: `rent split 3 ways` is
  # what `€1,200 split 3 ways` is, and `days until launch` what `days until June
  # 5` is. The phrases look for an amount or a date and would pass over a word,
  # so the name is given the token of its value.

  import Reckon.Language, only: [trait?: 2]

  alias Localize.Unit
  alias Reckon.{Language, Locales, Said, Temporal, Token}
  alias Reckon.Tree.Build

  @lengths ["minute", "hour", "day", "week"]

  @type tokens :: %{String.t() => {atom(), term()}}

  @doc false
  # The token each name has, for the values that one token holds.
  @spec tokens(map()) :: tokens()
  def tokens(variables) do
    for {name, value} <- variables, {:ok, token} <- [token(value)], into: %{} do
      {name, token}
    end
  end

  @doc false
  # What each name is in the expression of a line that was read by its value.
  @spec nodes(map()) :: %{String.t() => Reckon.Tree.t()}
  def nodes(variables) do
    values = for {name, {_kind, value}} <- tokens(variables), into: %{}, do: {name, value(value)}

    for {name, %Unit{name: unit, value: value}} when unit in @lengths <- variables,
        into: values do
      {name, Build.quantity(value, unit)}
    end
  end

  defp value(%{} = fields) when not is_struct(fields) do
    Build.moment(fields)
  end

  defp value(value) do
    Build.amount(value)
  end

  defp token(%Money{} = money) do
    {:ok, {:money, money}}
  end

  defp token(number) when is_number(number) do
    {:ok, {:number, number}}
  end

  defp token(%Tempo{} = value) do
    case Tempo.to_date(value) do
      {:ok, %Date{} = date} ->
        day = %{calendar: Calendar.ISO, year: date.year, month: date.month, day: date.day}
        {:ok, {:temporal, day |> with_time(value) |> of_now(value)}}

      _no_day ->
        time_of_day(Temporal.to_time(value))
    end
  end

  defp token(_value) do
    :error
  end

  # `start = 6pm`
  defp time_of_day({:ok, %Time{second: 0} = time}) do
    {:ok, {:temporal, %{hour: time.hour, minute: time.minute}}}
  end

  defp time_of_day({:ok, time}) do
    {:ok, {:temporal, %{hour: time.hour, minute: time.minute, second: time.second}}}
  end

  defp time_of_day(:error) do
    :error
  end

  defp with_time(day, value) do
    hour = Tempo.hour(value)

    if is_nil(hour) do
      day
    else
      Map.merge(day, %{hour: hour, minute: Tempo.minute(value) || 0})
    end
  end

  # `start = now + 2 hours`, which is a moment on the reader's clock.
  defp of_now(fields, value) do
    if Temporal.of_now?(value) do
      Map.put(fields, :of_now, true)
    else
      fields
    end
  end

  @doc false
  # A line with the names of its times written as the times, `every Monday at 6:00 PM`
  # for `every Monday at start`. A time is read with the words around it before there are
  # tokens. `18h` is hours in French until it has an `à`, and is written as it is said.
  @spec with_times(String.t(), [Token.t()], map(), Locales.tag()) :: String.t()
  def with_times(text, tokens, variables, locale) do
    if Enum.any?(tokens, &(&1.kind != :word and is_map_key(variables, &1.source))) do
      text
    else
      language = Locales.language(locale)

      variables
      |> Enum.flat_map(fn {name, value} -> written_time(name, value, language) end)
      |> Enum.sort_by(fn {name, _time} -> -String.length(name) end)
      |> Enum.reduce(text, fn {name, time}, text -> String.replace(text, whole(name), time) end)
    end
  end

  @doc false
  # A line with the names of its days written as the days, `until 2030-03-01`.
  @spec with_dates(String.t(), map()) :: String.t()
  def with_dates(text, variables) do
    for {name, {:temporal, %{year: _, month: _, day: _} = day}} <- tokens(variables),
        not is_map_key(day, :hour),
        reduce: text do
      text -> String.replace(text, whole(name), date_written(day))
    end
  end

  defp date_written(%{year: year, month: month, day: day}) do
    [{year, 4}, {month, 2}, {day, 2}]
    |> Enum.map_join("-", fn {part, digits} ->
      String.pad_leading("#{part}", digits, "0")
    end)
  end

  @doc false
  # A line with the names of its lengths written as the lengths, `for 8 hours`.
  @spec with_lengths(String.t(), map(), keyword()) :: String.t()
  def with_lengths(text, variables, options) do
    locale = Keyword.fetch!(options, :locale)

    for {name, %Unit{name: unit, value: value} = length} when unit in @lengths <- variables,
        written_whole?(value),
        mentions?(text, name),
        {:ok, written} <- [Unit.to_string(length, locale: locale)],
        reduce: text do
      text -> length_written(text, name, written, Locales.language(locale))
    end
  end

  # `90分間の会議` and `90分後`. `90分の` begins a fraction.
  defp length_written(text, name, written, language) when trait?(language, :kanji) do
    length = String.replace(written, ~r/\s/u, "")
    lasting = Said.without_last(length, :between, language) <> Said.word(:between, language)

    beside =
      Regex.compile!(Regex.escape(name) <> Language.fetch!(:named_values_beside, language), "u")

    text
    |> String.replace(beside, length)
    |> String.replace(whole(name), lasting)
  end

  defp length_written(text, name, written, _language) do
    String.replace(text, whole(name), written)
  end

  # `1/3 hour` is written as less than it is.
  defp written_whole?(value) when is_integer(value) do
    true
  end

  defp written_whole?(value) when is_float(value) do
    Float.round(value, 2) == value
  end

  defp written_whole?(%Decimal{} = value) do
    Decimal.equal?(value, Decimal.round(value, 2))
  end

  defp written_whole?(_value) do
    false
  end

  defp written_time(name, %Tempo{} = value, language) do
    case Temporal.to_time(value) do
      {:ok, time} -> [{name, written(time, Temporal.end_of_day?(value), language)}]
      :error -> []
    end
  end

  defp written_time(name, %Unit{name: "hour", value: hours}, language)
       when hours in 0..24 and trait?(language, :hour_in_h) do
    [{name, "#{hours}h"}]
  end

  defp written_time(_name, _value, _language) do
    []
  end

  defp written(_midnight, true, language) when trait?(language, :kanji) do
    {hour, _minute} = Language.fetch!(:clock_marks, language)

    "24#{hour}"
  end

  defp written(_midnight, true, _language) do
    "24:00"
  end

  defp written(time, false, language) when trait?(language, :am_and_pm) do
    Calendar.strftime(time, "%-I:%M#{seconds(time)} %p")
  end

  # Digits may come straight after it.
  defp written(%Time{second: 0} = time, false, language) when trait?(language, :kanji) do
    {hour, minute} = Language.fetch!(:clock_marks, language)

    "#{time.hour}#{hour}#{time.minute}#{minute}"
  end

  defp written(time, false, _language) do
    Calendar.strftime(time, "%H:%M#{seconds(time)}")
  end

  defp seconds(%Time{second: 0}) do
    ""
  end

  defp seconds(_time) do
    ":%S"
  end

  @doc false
  # Whether a line has a name in it. Japanese has no spaces between its words.
  @spec mentions?(String.t(), String.t()) :: boolean()
  def mentions?(text, name) do
    Regex.match?(whole(name), text)
  end

  defp whole(name) do
    if name =~ ~r/[\p{Han}\p{Hiragana}\p{Katakana}ー]/u do
      Regex.compile!(Regex.escape(name), "u")
    else
      Regex.compile!("(?<![\\p{L}\\p{N}_])#{Regex.escape(name)}(?![\\p{L}\\p{N}_])", "u")
    end
  end

  @doc false
  # The tokens with the names in them read as their values. A name that is a word
  # of the calculation language as well is left, since only the parser can tell
  # which it is.
  @spec put([Token.t()], tokens()) :: [Token.t()]
  def put(tokens, values) when map_size(values) == 0 do
    tokens
  end

  def put(tokens, values) do
    if Enum.any?(tokens, &(&1.kind != :word and is_map_key(values, &1.source))) do
      tokens
    else
      put(tokens, values, values |> Map.keys() |> MapSet.new())
    end
  end

  defp put([], _values, _names) do
    []
  end

  defp put([token | rest] = tokens, values, names) do
    case Token.take_name(tokens, names) do
      {:ok, name, after_name} ->
        {kind, value} = Map.fetch!(values, name)
        covered = Enum.take(tokens, length(tokens) - length(after_name))
        named = Token.covering(Token.new(kind, value, name), covered)

        [named | put(after_name, values, names)]

      :error ->
        [token | put(rest, values, names)]
    end
  end
end
