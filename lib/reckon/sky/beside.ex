defmodule Reckon.Sky.Beside do
  @moduledoc false

  # A length of time beside the sun or the moon, and a question of how far off one is:
  # `1 hour before sunset in Berlin`, `sunset in Berlin + 30 min`, `日の入りの1時間前`,
  # `how long until sunset`, `days until the next full moon`.
  #
  # Each is what `Sky` reads with something before it or after it, so the rest of the
  # line is given back to `Sky` and what it answers is a value like any other.

  alias Reckon.{Lexicon, Locales, Token}
  alias Reckon.Sky.{Phases, Side}
  alias Reckon.Temporal.Countdown

  @seconds %{"second" => 1, "minute" => 60, "hour" => 3600}
  @days ~w(day week fortnight month quarter year)
  @most_seconds 86_400
  @most_days 100_000

  # Between a length of time and the event it is beside.
  @articles %{
    en: ~w(the),
    de: ~w(dem der den zum zur),
    fr: ~w(le la l' l’ du),
    es: ~w(el la del),
    ja: []
  }

  @phases Phases.events()

  @type read :: ([Token.t()] -> {:ok, term()} | {:error, term()} | :error)

  @doc false
  # `read` is what reads a line with the length or the question taken out of it.
  @spec match([Token.t()], Locales.tag(), read()) :: {:ok, tuple()} | {:error, term()} | :error
  def match(tokens, locale, read) do
    with :error <- added(tokens, read),
         :error <- before_or_after(tokens, locale, read) do
      how_far(tokens, locale, read)
    end
  end

  # `sunset in Berlin + 1 hour`. The last is taken first, as a sum is worked out from
  # its beginning.
  defp added(tokens, read) do
    signs =
      for {%Token{value: way}, at} <- Enum.with_index(tokens), way in [:plus, :minus], do: at

    case List.last(signs) do
      nil -> :error
      0 -> :error
      at -> added_at(Enum.split(tokens, at), read)
    end
  end

  defp added_at({before, [%Token{value: sign} | rest]}, read) do
    side =
      if sign == :plus do
        :add
      else
        :sub
      end

    case length_first(rest) do
      {length, left} -> beside(side, length, read.(before ++ left))
      nil -> :error
    end
  end

  defp before_or_after(tokens, locale, read) do
    if Locales.language(locale) == :ja do
      after_event(Enum.reverse(tokens), read)
    else
      before_event(tokens, locale, read)
    end
  end

  # `東京の日の入りの1時間前`
  defp after_event([%Token{value: way} | rest], read) when way in [:before, :after] do
    {parts, event} = Enum.split_while(rest, &(&1.kind in [:number, :unit]))

    case {length_first(Enum.reverse(parts)), without_of(event)} do
      {{length, []}, [_ | _] = event} -> beside(side(way), length, read.(Enum.reverse(event)))
      _no_length -> :error
    end
  end

  defp after_event(_tokens, _read) do
    :error
  end

  defp without_of([%Token{value: :of_reversed} | rest]) do
    rest
  end

  defp without_of(tokens) do
    tokens
  end

  # `1 hour before sunset in Berlin`, after words that say what is then, and after the
  # day or the place: `tomorrow 1 hour before sunset`, `in Berlin 1 hour before sunset`.
  defp before_event(tokens, locale, read) do
    before_event(tokens, [], locale, read)
  end

  defp before_event(tokens, said, locale, read) do
    case {length_before(tokens, locale), tokens} do
      {{way, length, event}, _tokens} ->
        beside(way, length, read.(event ++ said))

      {nil, [%Token{kind: :word} | rest]} ->
        before_event(rest, said, locale, read)

      {nil, [%Token{value: :to} = to, %Token{kind: :zone} = place | rest]} ->
        before_event(rest, said ++ [to, place], locale, read)

      {nil, [%Token{kind: :temporal} = day | rest]} ->
        before_event(rest, said ++ [day], locale, read)

      _no_length ->
        :error
    end
  end

  defp length_before(tokens, locale) do
    case length_first(tokens, locale) do
      {length, [%Token{value: way} | rest]} when way in [:before, :after] ->
        event = without_articles(rest, locale)

        if Side.begins?(event, locale) do
          {side(way), length, event}
        end

      _no_length ->
        nil
    end
  end

  # `how long until sunset in Berlin`, `days until the next full moon`
  defp how_far(tokens, locale, read) do
    places = Enum.map(1..(length(tokens) - 1)//1, &Enum.split(tokens, &1))

    Enum.find_value(places, :error, fn {before, rest} ->
      how_far_at(before, rest, locale, read)
    end)
  end

  # What is asked is read with a day in the place of the event.
  defp how_far_at(before, rest, locale, read) do
    day = Token.new(:temporal, {:event}, "")

    if Locales.language(locale) == :ja do
      asked([day | rest], before, locale, read)
    else
      event = without_articles(rest, locale)

      if Side.begins?(event, locale) do
        asked(before ++ [day], event, locale, read)
      end
    end
  end

  defp asked(question, event, locale, read) do
    case Countdown.match(question, locale: locale) do
      {:ok, {:countdown, :between, %{from: from, to: to} = slots}}
      when is_nil(from) or is_nil(to) ->
        of_event(read.(event), slots)

      _no_question ->
        nil
    end
  end

  defp of_event({:ok, {:sky, _event, _slots} = sky}, slots) do
    if askable?(sky, slots.unit) do
      {:ok, {:countdown, :between, put(slots, sky)}}
    end
  end

  defp of_event({:error, _reason} = refused, _slots) do
    refused
  end

  defp of_event(_no_event, _slots) do
    nil
  end

  defp put(%{to: {:event}} = slots, sky) do
    %{slots | to: sky}
  end

  # `days since full moon` is since the last.
  defp put(slots, {:sky, event, %{date: nil} = asked}) when event in @phases do
    %{slots | from: {:sky, Phases.past(event), asked}}
  end

  defp put(slots, sky) do
    %{slots | from: sky}
  end

  # The sun sets every day, so there are no days until it does.
  defp askable?({:sky, event, _slots}, unit) do
    event in @phases or (clock?(event) and (unit == :length or is_map_key(@seconds, unit)))
  end

  defp clock?(event) do
    event in [:sunrise, :sunset, :moonrise, :moonset]
  end

  defp side(:before) do
    :sub
  end

  defp side(:after) do
    :add
  end

  defp without_articles(tokens, locale) do
    articles = Map.fetch!(@articles, Locales.language(locale))

    Enum.drop_while(tokens, &(&1.value == :of or String.downcase(&1.source) in articles))
  end

  defp beside(side, length, {:ok, node}) do
    if beside?(node, length) do
      {:ok, {:binary, side, node, length}}
    else
      :error
    end
  end

  defp beside(_side, _length, refused) do
    refused
  end

  # Three days from a full moon is a day, and from a sunset nothing.
  defp beside?({:binary, _side, node, _length}, length) do
    beside?(node, length)
  end

  defp beside?({:sky, :daylight, _slots}, {:binary, :mul, _count, {:unit, unit}}) do
    is_map_key(@seconds, unit)
  end

  defp beside?({:sky, event, _slots}, {:binary, :mul, _count, {:unit, unit}}) do
    event in @phases or (clock?(event) and is_map_key(@seconds, unit))
  end

  defp beside?(_node, _length) do
    false
  end

  # `an hour`
  defp length_first([%Token{kind: kind} = article, %Token{kind: :unit} = unit | rest], locale)
       when kind != :number do
    if Lexicon.article?(String.downcase(article.source), locale) do
      whole(1, unit.value, rest)
    end
  end

  defp length_first(tokens, _locale) do
    length_first(tokens)
  end

  # `1 hour`, `1h30`, `1 hour and 30 minutes`
  defp length_first(tokens) do
    case parts_first(tokens, []) do
      {[], _rest} -> nil
      {[{count, unit}], rest} -> whole(count, unit, rest)
      {parts, rest} -> together(parts, rest)
    end
  end

  defp parts_first(
         [%Token{kind: :number, value: count}, %Token{kind: :unit, value: unit} | rest],
         parts
       ) do
    parts_first(rest, [{count, unit} | parts])
  end

  defp parts_first(
         [%Token{value: :intersect}, %Token{kind: :number} = count | rest],
         [_ | _] = parts
       ) do
    parts_first([count | rest], parts)
  end

  defp parts_first(tokens, parts) do
    {parts, tokens}
  end

  # The parts are the smallest first, and the length is in its unit.
  defp together([{_count, smallest} | _larger] = parts, rest) do
    if Enum.all?(parts, fn {count, unit} -> is_integer(count) and is_map_key(@seconds, unit) end) do
      seconds = Enum.sum_by(parts, fn {count, unit} -> count * @seconds[unit] end)
      each = @seconds[smallest]

      if rem(seconds, each) == 0 do
        whole(div(seconds, each), smallest, rest)
      end
    end
  end

  defp whole(count, unit, rest) do
    if length?(count, unit) do
      {{:binary, :mul, {:number, count}, {:unit, unit}}, rest}
    end
  end

  # A time a day away or more would be answered with no day.
  defp length?(count, unit) when is_number(count) and is_map_key(@seconds, unit) do
    count > 0 and count * @seconds[unit] < @most_seconds
  end

  defp length?(count, unit) do
    is_integer(count) and count in 1..@most_days and unit in @days
  end
end
