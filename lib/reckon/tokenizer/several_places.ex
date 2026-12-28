defmodule Reckon.Tokenizer.SeveralPlaces do
  @moduledoc false

  # A time on the clock of each of several places, one line for each. The places may share
  # a time, `9am in Berlin and Tokyo`, or have one each, `9am in Berlin and 5pm in Tokyo`,
  # and a time with no day is on the day of the first, `every Monday at 9am in Berlin and
  # 5pm in Tokyo`.
  #
  # A line that says more than that, `the difference between 9am in Berlin and 5pm in
  # Tokyo`, is not split.

  alias Reckon.{Locales, Token}
  alias Reckon.Temporal.Zones
  alias Reckon.Tokenizer.SeveralDays

  @links [:intersect, :comma]

  # What may be beside a time and its place.
  @beside ~w(the on am an at um à a en der die das dem den le la las el de del il の に を 、) ++ [""]

  # What asks for the time there, and needs none.
  @asks_time %{
    en: ~r/^(?:what time is it|what(?:'s| is) the time|(?:current |local )?time|now) in$/iu,
    de: ~r/^(?:wie spät ist es|wie viel uhr ist es|uhrzeit|jetzt) in$/iu,
    fr: ~r/^(?:quelle heure est-il|quelle heure est il|heure|maintenant) à$/iu,
    es: ~r/^¿? ?(?:qué hora es|hora|ahora) en$/iu
  }

  @doc false
  @spec split([Token.t()], Locales.tag()) :: {:ok, [[Token.t()]]} | :error
  def split(tokens, locale) do
    tokens = Enum.flat_map(tokens, &with_its_place/1)

    if Enum.count(tokens, &zone?/1) > 1 do
      {before, rest} = SeveralDays.lead(tokens, locale)
      language = Locales.language(locale)
      {rest, asked} = asked_after(rest, language)
      repeats? = SeveralDays.repeats?(tokens, locale)

      with {:ok, lines} <- lines(rest, language, repeats?) do
        {:ok, Enum.map(lines, &(before ++ &1 ++ asked))}
      end
    else
      :error
    end
  end

  # `6pm Sydney`, which is one token, as `6pm in Sydney`.
  defp with_its_place(%Token{kind: :temporal, value: %{hour: _, time_zone: zone} = time} = token)
       when is_binary(zone) do
    [
      %{token | value: Map.delete(time, :time_zone)},
      Token.new(:keyword, :to, "in"),
      Token.new(:zone, %Zones{name: zone}, zone)
    ]
  end

  defp with_its_place(token) do
    [token]
  end

  # `ベルリンと東京の9時まで何時間`
  defp asked_after(tokens, :ja) do
    case Enum.split_while(tokens, &(&1.source not in ["まで", "から"])) do
      {before, [_until, _what | _] = asked} -> {before, asked}
      {_before, _nothing_asked} -> {tokens, []}
    end
  end

  defp asked_after(tokens, _language) do
    {tokens, []}
  end

  defp lines(tokens, language, repeats?) do
    with :error <- with_a_time_each(tokens, repeats?) do
      with_one_time(tokens, language, repeats?)
    end
  end

  # ── A time for each ──

  defp with_a_time_each(tokens, repeats?) do
    [first | rest] = lines = apart(tokens)

    if match?([_ | _], rest) and Enum.all?(lines, &one_of_each?/1) and
         said?(first, repeats?) and Enum.all?(rest, &said?(&1, false)) do
      {:ok, [first | Enum.map(rest, &on_the_day(&1, first))]}
    else
      :error
    end
  end

  defp apart(tokens) do
    parts =
      tokens
      |> Enum.chunk_by(&link?/1)
      |> Enum.reject(&link?(hd(&1)))

    if Enum.empty?(parts) do
      [[]]
    else
      parts
    end
  end

  defp one_of_each?(tokens) do
    Enum.count(tokens, &zone?/1) == 1 and Enum.count(tokens, &timed?/1) == 1
  end

  # The 5pm of `Monday at 9am in Berlin and 5pm in Tokyo` is of Monday.
  defp on_the_day(line, first) do
    {before, [timed | _]} = Enum.split_while(first, &(not timed?(&1)))
    before = without_place(before)

    if Enum.any?(line, &(timed?(&1) and not time?(&1))) or
         (time?(timed) and not Enum.any?(before, &day_or_word?/1)) do
      line
    else
      before ++ Enum.map(line, &same_day(&1, timed))
    end
  end

  # `毎週月曜日のベルリンの9時`, whose place comes before the time.
  defp without_place([%Token{kind: :zone} | rest]) do
    Enum.drop_while(rest, &(&1.value == :of_reversed))
  end

  defp without_place([token | rest]) do
    [token | without_place(rest)]
  end

  defp without_place([]) do
    []
  end

  defp day_or_word?(token) do
    SeveralDays.day?(token) or not beside?(token)
  end

  defp same_day(token, timed) do
    if time?(token) and not time?(timed) do
      %{
        token
        | source: timed.source,
          value: SeveralDays.with_time(day_of(timed.value), {:clock, token.value})
      }
    else
      token
    end
  end

  defp day_of({:at, day, _time}) do
    day
  end

  defp day_of(fields) do
    Map.drop(fields, [:hour, :minute, :second, :end_of_day])
  end

  # ── One time for all ──

  defp with_one_time(tokens, language, repeats?) do
    {before, places, rest} = before_places(tokens, [])
    others = before ++ rest

    asks? = asks_time?(before, rest, language)

    if match?([_, _ | _], places) and one_time?(others, asks?) and
         said?(others, repeats? or asks?) do
      {:ok, Enum.map(places, &(before ++ [&1 | rest]))}
    else
      :error
    end
  end

  # The places with a link between them, where `6pm in Sydney to Berlin and Tokyo` has
  # another before those.
  defp before_places([token | rest] = tokens, before) do
    case places(tokens) do
      {[_, _ | _] = places, rest} -> {Enum.reverse(before), places, rest}
      _one_or_none -> before_places(rest, [token | before])
    end
  end

  defp before_places([], before) do
    {Enum.reverse(before), [], []}
  end

  # The second `in` of `9am in Berlin and in Tokyo`.
  defp places([
         %Token{kind: :zone} = place,
         %Token{} = link,
         %Token{value: :to},
         %Token{kind: :zone} = next | rest
       ]) do
    places([place, link, next | rest])
  end

  defp places([%Token{kind: :zone} = place, %Token{} = link | rest]) do
    if link?(link) and match?([%Token{kind: :zone} | _], rest) do
      {places, rest} = places(rest)

      {[place | places], rest}
    else
      {[place], [link | rest]}
    end
  end

  defp places([%Token{kind: :zone} = place]) do
    {[place], []}
  end

  defp places(rest) do
    {[], rest}
  end

  defp one_time?(others, asks?) do
    case Enum.count(others, &timed?/1) do
      1 -> true
      0 -> asks?
      _more -> false
    end
  end

  # `ベルリンと東京は今何時`
  defp asks_time?([], rest, :ja) do
    Enum.map_join(rest, "", & &1.source) =~ ~r/^は(?:今|現在)?何時/u
  end

  defp asks_time?(before, _rest, language) do
    question = Enum.map_join(before, " ", & &1.source)

    is_map_key(@asks_time, language) and question =~ Map.fetch!(@asks_time, language)
  end

  # ── What the words are ──

  # Whether a line has nothing but its day, its time and its place. What else a repeat says
  # is read with it.
  defp said?(tokens, anything?) do
    anything? or
      Enum.all?(tokens, &(zone?(&1) or timed?(&1) or SeveralDays.day?(&1) or beside?(&1)))
  end

  defp beside?(%Token{value: value, source: source}) do
    value in [:to, :of_reversed] or String.downcase(source) in @beside
  end

  defp link?(%Token{value: value}) do
    value in @links
  end

  defp zone?(%Token{kind: kind}) do
    kind == :zone
  end

  defp timed?(%Token{kind: :temporal, value: {:at, _day, _time}}) do
    true
  end

  defp timed?(token) do
    match?(%Token{kind: :temporal, value: %{hour: _hour}}, token)
  end

  defp time?(%Token{value: value} = token) do
    timed?(token) and is_map(value) and not is_map_key(value, :day) and
      not is_map_key(value, :day_of_week)
  end
end
