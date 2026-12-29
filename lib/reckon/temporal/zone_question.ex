defmodule Reckon.Temporal.ZoneQuestion do
  @moduledoc false

  # Questions about two places. How far apart their clocks are, `time difference
  # between London and Tokyo`, and what a time in one is in the other, in a
  # sentence of any order: `when it's 3pm in London, what time is it in Tokyo`.
  #
  # The place a time is in is the one said nearest to it, and the other is the one
  # that is asked about.

  import Reckon.Language, only: [trait?: 2]

  alias Localize.Duration
  alias Reckon.{Language, Locales, Token}
  alias Reckon.Temporal.Zones
  alias Reckon.Tree.Build

  @opening_words ~r/^(?:#{Language.pattern(:zone_question_openings)}) /u

  @marks ["?", "？", "."]

  @type place :: Zones.t()

  @doc false
  @spec match([Token.t()], keyword()) ::
          {:ok, Reckon.Tree.t()} | :error
  def match(tokens, options) do
    language =
      options
      |> Keyword.fetch!(:locale)
      |> Locales.language()

    tokens = Enum.reject(tokens, &(&1.source in @marks))

    case Enum.filter(tokens, &(&1.kind == :zone)) do
      [_one, _other] = places -> between(tokens, places, language)
      [_one] -> span_there(tokens)
      _another_number -> :error
    end
  end

  defp between(tokens, places, language) do
    with :error <- difference(tokens, places, language),
         :error <- carried(tokens),
         :error <- span_there(tokens) do
      asked(tokens, places, language)
    end
  end

  # ── How far apart ──

  defp difference(tokens, [one, other], language) do
    words = Enum.reject(tokens, &(&1.kind == :zone or &1.value in [:intersect, :to]))
    joined = Enum.any?(tokens, &(&1.value in [:intersect, :to]))

    if joined and said(words, language) in Language.fetch!(:zone_question_differences, language) do
      {:ok, {:zone_difference, one.value.name, other.value.name}}
    else
      :error
    end
  end

  defp said(words, language) when trait?(language, :particles) do
    Enum.map_join(words, & &1.source)
  end

  defp said(words, _language) do
    words
    |> Enum.map_join(" ", &String.downcase(&1.source))
    |> String.replace("’", "'")
    |> String.replace(@opening_words, "")
  end

  # ── One time in two places ──

  # `9am tomorrow in Tokyo to London`, whose first `in` says where the time is.
  defp carried([
         %Token{kind: :temporal} = time,
         %Token{value: :to},
         %Token{kind: :zone} = from,
         %Token{value: :to},
         %Token{kind: :zone} = to
       ]) do
    in_other_place(time, from, to)
  end

  # `ロンドン時間の15時を東京で`
  defp carried([%Token{kind: :zone} = from, %Token{said: :hours} | rest]) do
    case Enum.reject(rest, &(&1.value == :of_reversed)) do
      [%Token{kind: :temporal} = time, %Token{value: :to}, %Token{kind: :zone} = to | more] ->
        if Enum.all?(more, &(&1.value == :to or &1.said in [:by, :at])) do
          in_other_place(time, from, to)
        else
          :error
        end

      _another ->
        :error
    end
  end

  defp carried(_tokens) do
    :error
  end

  # `ベルリン時間9時から17時`, and `をニューヨークで` after it.
  defp span_there([%Token{kind: :zone} = place, joiner | rest]) do
    if joiner.said == :hours or joiner.value == :of_reversed do
      span_there(place, Enum.reject(rest, &(&1.value == :of_reversed)))
    else
      :error
    end
  end

  defp span_there(_tokens) do
    :error
  end

  defp span_there(place, [
         %Token{kind: :temporal} = from,
         %Token{said: :from},
         %Token{kind: :temporal} = to | rest
       ]) do
    if timed?(from.value) and timed?(to.value) do
      there = {:in_zone, Build.moment(to.value), place.value.name}

      on_clock({:span, Build.moment(from.value), there}, rest)
    else
      :error
    end
  end

  defp span_there(_place, _tokens) do
    :error
  end

  defp on_clock(span, rest) do
    case Enum.reject(rest, &(&1.said in [:until, :object, :by, :at, :topic])) do
      [] -> {:ok, span}
      [%Token{kind: :zone, value: zone}] -> {:ok, {:convert, span, Build.zone(zone)}}
      _more -> :error
    end
  end

  defp asked(tokens, places, language) do
    words = Enum.reject(tokens, &(&1.kind in [:zone, :temporal]))
    times = Enum.filter(tokens, &(&1.kind == :temporal))

    if match?([_time], times) and question?(words, language) do
      [time] = times
      [from, to] = Enum.sort_by(places, &distance(&1, time, tokens, language))

      in_other_place(time, from, to)
    else
      :error
    end
  end

  # Japanese has the place of a time before it, whatever comes next.
  defp distance(place, time, tokens, language) do
    apart = Enum.find_index(tokens, &(&1 == time)) - Enum.find_index(tokens, &(&1 == place))

    if trait?(language, :particles) and apart < 0 do
      length(tokens)
    else
      abs(apart)
    end
  end

  defp question?(words, language) do
    known = Language.fetch!(:zone_question_around, language)
    words = Enum.map(words, &plain/1)
    line = Enum.join(words, " ")

    Enum.any?(Language.fetch!(:zone_question_questions, language), &String.contains?(line, &1)) and
      Enum.all?(words, &(&1 in known))
  end

  defp plain(%Token{source: source}) do
    source
    |> String.downcase()
    |> String.replace("’", "'")
  end

  defp in_other_place(%Token{value: time}, %Token{value: from}, %Token{value: to}) do
    if timed?(time) do
      {:ok, {:convert, {:in_zone, Build.moment(time), from.name}, Build.zone(to)}}
    else
      :error
    end
  end

  defp timed?({:at, _day, _time}) do
    true
  end

  defp timed?(fields) do
    is_map(fields) and is_map_key(fields, :hour) and not is_map_key(fields, :time_zone)
  end

  # ── The answer ──

  # How far apart two clocks are at a moment, whichever is ahead.
  @doc false
  @spec apart(place(), place(), DateTime.t()) :: {:ok, Duration.t()} | {:error, term()}
  def apart(%Zones{name: one}, %Zones{name: other}, moment) do
    with {:ok, one} <- DateTime.shift_zone(moment, one),
         {:ok, other} <- DateTime.shift_zone(moment, other) do
      [first, last] =
        [one, other]
        |> Enum.map(&DateTime.to_naive/1)
        |> Enum.sort(NaiveDateTime)

      Duration.new(first, last)
    end
  end
end
