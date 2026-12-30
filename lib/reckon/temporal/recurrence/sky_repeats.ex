defmodule Reckon.Temporal.Recurrence.SkyRepeats do
  @moduledoc false

  # `every full moon`, `summer solstice every year`, `full moons in 2027`: a day that no
  # calendar has, and that comes round with the moon or the sun.
  #
  # It is a day with a name, as Christmas is, so its token is that of a holiday, and what is
  # said beside it is read as beside any other: `every full moon at 8pm until June`. In the
  # place of the territory it has `{:sky, zone}`, the zone in which it is on a day.

  alias Reckon.{Language, Lexicon, Locales, Token}
  alias Reckon.Sky.Phases
  alias Reckon.Temporal.Window

  @type day :: {atom(), {:sky, String.t()}}
  @type limit :: {:count, pos_integer()} | {:until, Date.t()}

  # The moment is looked for from the day after the last.
  @most 1_000

  @doc false
  # The line with the phase that comes round as a day. One beside another kind of day, `every
  # Monday until the full moon`, is left as it is.
  @spec mark([Token.t()], Keyword.t()) :: [Token.t()]
  def mark(tokens, options) do
    locale = Keyword.fetch!(options, :locale)

    case Phases.name_in(tokens, options) do
      {before, event, plural?, rest} ->
        marked(coming_round({before, rest}, event, plural?, locale), event, tokens, locale)

      nil ->
        tokens
    end
  end

  defp marked({:ok, before, rest}, event, tokens, locale) do
    if Phases.named?(sources(before ++ rest), locale) do
      tokens
    else
      before ++ [day(event) | rest]
    end
  end

  defp marked(:error, _event, tokens, _locale) do
    tokens
  end

  defp day(event) do
    # It has no month, and one is here for what tells a day by that.
    Token.new(
      :temporal,
      %{calendar: Calendar.ISO, month: 1, day: 1, holiday: {event, {:sky, "Etc/UTC"}}},
      ""
    )
  end

  defp coming_round({before, rest}, event, plural?, locale) do
    cond do
      after_every?(without_of(before), locale) ->
        {:ok, without_of(before), rest}

      match?([%Token{said: :each} | _], rest) ->
        {:ok, before ++ [every(event, locale)], tl(rest)}

      Enum.empty?(before) and every?(List.first(rest), locale) ->
        {:ok, before, rest}

      plural? and Enum.empty?(before) and Enum.all?(rest, &around?(&1, locale)) ->
        {:ok, [every(event, locale)], rest}

      true ->
        :error
    end
  end

  # `full moons in 2027`, and not `full moons and tides`.
  defp around?(%Token{kind: kind, source: source}, locale) do
    kind != :word or
      String.downcase(source) in Language.fetch!(:phases_around, Locales.language(locale))
  end

  # `毎年の夏至`
  defp without_of(tokens) do
    case List.last(tokens) do
      %Token{value: :of_reversed} -> Enum.drop(tokens, -1)
      _another -> tokens
    end
  end

  # `every full moon`, `toutes les pleines lunes`, `every other full moon`
  defp after_every?(tokens, locale) do
    case Enum.reverse(tokens) do
      [] ->
        false

      [last | before] ->
        marked?([last | before], locale) or (spaced?(last, locale) and marked?(before, locale))
    end
  end

  # The last token first, since `tutte le` is two.
  defp marked?([last, first | _], locale) do
    every?(last, locale) or both_every?(first, last, locale)
  end

  defp marked?([last], locale) do
    every?(last, locale)
  end

  defp marked?([], _locale) do
    false
  end

  defp every?(nil, _locale) do
    false
  end

  defp every?(%Token{source: source}, locale) do
    Lexicon.every?(String.downcase(source), locale)
  end

  defp both_every?(first, last, locale) do
    Lexicon.every?(String.downcase("#{first.source} #{last.source}"), locale)
  end

  defp spaced?(%Token{kind: kind, value: count}, _locale) when kind in [:number, :ordinal] do
    is_integer(count) and count in 2..100
  end

  defp spaced?(%Token{source: source}, locale) do
    match?({:ok, count} when count > 1, Lexicon.interval(String.downcase(source), locale))
  end

  defp every(event, locale) do
    word =
      :phases_every
      |> Language.fetch!(Locales.language(locale))
      |> Map.fetch!(Phases.body(event))

    Token.new(:word, word, word)
  end

  @doc false
  # The place whose day it is on, `every full moon in Berlin`. Beside a time it has been read.
  @spec zone([Token.t()]) :: [zone: String.t()]
  def zone(tokens) do
    case Enum.find(tokens, &(&1.kind == :zone)) do
      %Token{value: %{name: zone}} -> [zone: zone]
      _no_place -> []
    end
  end

  defp sources(tokens) do
    Enum.map(tokens, &String.downcase(&1.source))
  end

  @doc false
  # How many of them it is from one to the next, by what the line says. The moon has a month
  # and the sun a year, and `every 2 years` counts no moons and no solstices of which there
  # are two in each.
  @spec apart(atom(), {atom(), pos_integer()} | nil, [Token.t()], Locales.tag()) ::
          {:ok, pos_integer()} | {:error, :not_a_day}
  def apart(_event, nil, _tokens, _locale) do
    {:ok, 1}
  end

  def apart(event, {unit, count}, tokens, locale) do
    said? = Enum.any?(tokens, &(period?(&1, locale) or &1.said in [:every_month, :every_year]))

    cond do
      not said? -> {:ok, count}
      unit == Phases.body_unit(event) and (count == 1 or Phases.once?(event)) -> {:ok, count}
      true -> {:error, :not_a_day}
    end
  end

  # The `second` of `every second full moon` is no unit.
  defp period?(%Token{kind: kind} = token, locale) do
    kind == :unit and not spaced?(token, locale)
  end

  @doc false
  @spec days({:holiday, day(), pos_integer(), limit()}, Date.t()) ::
          {:ok, [Date.t()]} | {:error, term()}
  def days({:holiday, {event, {:sky, zone}}, interval, limit}, from) do
    wanted =
      case limit do
        {:count, count} -> count * interval
        {:until, _last} -> @most
      end

    with {:ok, found} <- found(event, zone, from, limit, wanted, []) do
      {:ok, Enum.take_every(found, interval)}
    end
  end

  defp found(_event, _zone, _from, {:until, _last}, 0, _found) do
    {:error, :too_many_days}
  end

  defp found(_event, _zone, _from, _limit, 0, found) do
    {:ok, Enum.reverse(found)}
  end

  defp found(event, zone, from, limit, wanted, found) do
    with {:ok, start} <- Window.at(from, ~T[00:00:00], zone),
         {:ok, at} <- Phases.next(event, start),
         {:ok, there} <- DateTime.shift_zone(at, zone) do
      day = DateTime.to_date(there)

      if over?(day, limit) do
        {:ok, Enum.reverse(found)}
      else
        found(event, zone, Date.add(day, 1), limit, wanted - 1, [day | found])
      end
    end
  end

  defp over?(day, {:until, last}) do
    Date.after?(day, last)
  end

  defp over?(_day, _count) do
    false
  end
end
