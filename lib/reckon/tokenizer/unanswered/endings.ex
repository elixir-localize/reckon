defmodule Reckon.Tokenizer.Unanswered.Endings do
  @moduledoc false

  # What a line ends with and its answer has nothing of. `sunset in Rome except June 7` is no
  # sunset of June 7, `next Friday 3 times` is no three, and `next full moon from 9am to 5pm`
  # is no eight hours.

  alias Reckon.{Language, Lexicon, Locales, Sky, Token, Tree}
  alias Reckon.Sky.Phases
  alias Reckon.Temporal.Recurrence.{Bounds, DayParts, Lasting, LeftOut}
  alias Reckon.Tokenizer.Unanswered.Particles
  alias Reckon.Tree.Fields

  @amounts ~w(money percent)a
  @with_a_phase ~w(sky repeat phases_between)a
  @parts_kept ~w(day_part at time sky repeat span)a

  # What the name of a phase may have after a shorter one.
  @longer 2

  # When the sun does what it is asked about.
  @parts_of_the_sun %{
    sunrise: [:small_hours, :morning, :forenoon],
    morning_golden_hour: [:small_hours, :morning, :forenoon],
    solar_noon: [:midday],
    sunset: [:evening, :afternoon, :night],
    evening_golden_hour: [:evening, :afternoon, :night]
  }

  # The hour that the night is over.
  @night_ends 6

  # How far a day may be from the word that leaves it out, `except on the 5th`.
  @near 3

  @doc false
  @spec lost([Token.t()], Tree.t(), Locales.tag()) :: String.t() | nil
  def lost(tokens, tree, locale) do
    heads = tree |> Tree.nodes() |> Enum.map(&head/1)

    if Enum.any?(@amounts, &(&1 in heads)) do
      nil
    else
      exception(tokens, tree, locale) || count(tokens, tree, heads, locale) ||
        side(tokens, tree, locale) ||
        phase(tokens, tree, heads, locale) || part(tokens, tree, heads, locale) ||
        hours(tokens, tree, locale)
    end
  end

  defp head(node) when is_tuple(node) and tuple_size(node) > 0 do
    elem(node, 0)
  end

  defp head(_node) do
    nil
  end

  # `18:00 menos 19:00` takes one from the other.
  defp exception(_tokens, {:sub, _from, _less}, _locale) do
    nil
  end

  defp exception(tokens, tree, locale) do
    if not excepting?(tree) do
      exception_from(tokens, on_weekdays?(tree), locale)
    end
  end

  # `every day except Sunday` is on the other six.
  defp on_weekdays?({:repeat, _every, which, _bounds}) do
    Keyword.has_key?(which, :weekdays)
  end

  defp on_weekdays?(_tree) do
    false
  end

  defp excepting?(tree) do
    tree
    |> Tree.nodes()
    |> Enum.any?(fn
      {:repeat, _every, _which, bounds} -> Keyword.has_key?(bounds, :except)
      _another -> false
    end)
  end

  defp exception_from([token | rest] = tokens, weekdays?, locale) do
    day = Enum.find(Enum.take(rest, @near), &day?/1)

    if LeftOut.opens?(tokens, locale) and not is_nil(day) and
         not (weekdays? and weekday?(day)) do
      token.source
    else
      exception_from(rest, weekdays?, locale)
    end
  end

  defp exception_from([], _weekdays?, _locale) do
    nil
  end

  defp weekday?(%Token{value: %{day_of_week: _weekday}}) do
    true
  end

  # `every day except the weekend`, whose days are Saturday and Sunday.
  defp weekday?(%Token{value: value}) do
    match?({:weekend, 0, _days}, value) or match?({:stretch, :late, _week}, value)
  end

  defp day?(%Token{kind: kind}) do
    kind in [:temporal, :ordinal]
  end

  # `Easter 2027 3 times`, and `tomorrow after 5pm 3 times` with its count at the end.
  defp count(tokens, tree, heads, locale) do
    counted? =
      case tree do
        {:number, number} -> counting?(tokens, number, locale)
        _moment -> :repeat not in heads and Fields.moment?(tree) and ends_counted?(tokens, locale)
      end

    if counted? do
      Enum.find_value(tokens, &(dated?(&1) && &1.source)) || phase_said(tokens, locale)
    end
  end

  defp counting?(tokens, number, locale) do
    tokens
    |> Enum.chunk_every(2, 1, :discard)
    |> Enum.any?(&(hd(&1).value == number and counted?(&1, locale)))
  end

  defp ends_counted?(tokens, locale) do
    tokens
    |> Enum.take(-2)
    |> counted?(locale)
  end

  defp phase_said([token | rest] = tokens, locale) do
    if phase_length(tokens, locale) > 0 do
      token.source
    else
      phase_said(rest, locale)
    end
  end

  defp phase_said([], _locale) do
    nil
  end

  # A phase is not in the name of anything where the line ends or a year, a day or a bound
  # comes after it, as in `full moon party on Friday`.
  defp phase(tokens, tree, heads, locale) do
    if not Enum.any?(@with_a_phase, &(&1 in heads)) do
      phase_unused(tokens, locale) || phase_last(tokens, tree, locale)
    end
  end

  # `until December 24, next full moon`
  defp phase_last(tokens, tree, locale) do
    if Fields.moment?(tree) or match?({:span, _from, _to}, tree) do
      Enum.find_value(1..length(tokens), fn count ->
        last = Enum.take(tokens, -count)

        phase_length(last, locale) == count && hd(last).source
      end)
    end
  end

  defp phase_unused([token | rest] = tokens, locale) do
    length = phase_length(tokens, locale)

    if length > 0 and tokens |> Enum.drop(length) |> ended?(locale) do
      token.source
    else
      phase_unused(rest, locale)
    end
  end

  defp phase_unused([], _locale) do
    nil
  end

  defp phase_length(tokens, locale) do
    length = Sky.event_length(tokens, locale)
    named = tokens |> Enum.take(length) |> Enum.map(&spoken/1)

    if length > 0 and Phases.named?(named, locale) do
      longest(tokens, length, locale)
    else
      0
    end
  end

  # `solstice d'hiver` begins with `solstice`, and `waxing crescent moon` with a shorter name.
  defp longest(tokens, length, locale) do
    name = name_of(tokens, length, locale)

    Enum.find((length + @longer)..(length + 1)//-1, length, fn count ->
      count <= length(tokens) and
        String.length(name_of(tokens, count, locale)) > String.length(name) and
        name_of(tokens, count, locale) != name_of(tokens, count - 1, locale)
    end)
  end

  defp name_of(tokens, count, locale) do
    tokens
    |> Enum.take(count)
    |> Enum.map(&spoken/1)
    |> Phases.name(locale)
    |> to_string()
  end

  defp ended?([], _locale) do
    false
  end

  defp ended?([%Token{} = next | rest] = tokens, locale) do
    next.kind == :temporal or year?(next) or counted?(tokens, locale) or
      (of?(next, locale) and of_a_period?(rest, locale)) or
      (Particles.beside_days?(next, locale) and Enum.any?(Enum.take(rest, 1), &dated?/1)) or
      LeftOut.opens?(tokens, locale) or Bounds.opening(tokens, locale) != :error
  end

  defp of?(token, locale) do
    token.value == :of or Language.word?(:phases_around, spoken(token), locale)
  end

  # `last full moon of the year until December 24`
  defp of_a_period?([%Token{kind: kind} | _rest], _locale) when kind in [:unit, :temporal] do
    true
  end

  defp of_a_period?([article, %Token{kind: :unit} | _rest], locale) do
    spoken(article) in Lexicon.date_articles(locale)
  end

  defp of_a_period?(tokens, _locale) do
    tokens
    |> Enum.take(1)
    |> Enum.any?(&year?/1)
  end

  defp dated?(token) do
    token.kind == :temporal or year?(token)
  end

  defp counted?([%Token{kind: :number}, %Token{kind: :word, source: times} | _rest], locale) do
    Lasting.counting?(times, locale)
  end

  defp counted?(_tokens, _locale) do
    false
  end

  # A year is a word where the line has something else for its number.
  defp year?(%Token{kind: :number, value: year}) when is_integer(year) do
    year in 1900..2200
  end

  defp year?(%Token{kind: kind, source: source}) do
    kind == :word and source =~ ~r/^(?:19|20|21)\d\d$/
  end

  # `sunset in Rome until December 24` is not that of the day, and neither is `9 to 5 from
  # June 5`. `from June 5 at 9am to 5pm` has its hours after the day.
  defp side(tokens, tree, locale) do
    if of_one_day?(tree) do
      side_of_a_day(tokens, of_the_sky?(tree), locale)
    end
  end

  defp of_one_day?({:sky, event, day, _place}) do
    not is_nil(day) and event not in Phases.events()
  end

  defp of_one_day?({:together, {:at, day, _time}, {:at, day, _another}}) do
    true
  end

  defp of_one_day?({:span, {:at, _day, _time}, {:time, _hour, _minute, _second}}) do
    true
  end

  defp of_one_day?({:until, _unit, {:sky, _event, day, _place}}) do
    not is_nil(day)
  end

  defp of_one_day?(_tree) do
    false
  end

  defp of_the_sky?({kind, _event, _day, _place}) do
    kind == :sky
  end

  defp of_the_sky?({kind, _one, _another}) do
    kind == :until
  end

  # `sunset in Rome a week from tomorrow`
  defp side_of_a_day([%Token{kind: :unit}, _from | rest], after_it?, locale) do
    side_of_a_day(rest, after_it?, locale)
  end

  defp side_of_a_day([token | rest] = tokens, after_it?, locale) do
    if after_it? and tokens |> Enum.drop(bound(tokens, locale)) |> day_next?(tokens, locale) do
      token.source
    else
      side_of_a_day(rest, after_it? or hour?(token) or token.kind == :number, locale)
    end
  end

  defp side_of_a_day([], _after_it?, _locale) do
    nil
  end

  # How many tokens say `until` or `from`.
  defp bound(tokens, locale) do
    said = Enum.map(tokens, &spoken/1)

    Enum.find_value(Lexicon.bounds(locale).words, 0, fn {words, kind} ->
      kind in [:from, :until, :through] and List.starts_with?(said, words) and length(words)
    end)
  end

  defp day_next?(tokens, tokens, _locale) do
    false
  end

  defp day_next?(tokens, _with_the_bound, locale) do
    tokens
    |> Enum.drop_while(&(spoken(&1) in Lexicon.date_articles(locale)))
    |> Enum.take(1)
    |> Enum.any?(&(&1.kind == :temporal and not hour?(&1)))
  end

  defp hour?(%Token{kind: kind, value: value}) do
    kind == :temporal and is_map(value) and is_map_key(value, :hour)
  end

  # `bis 24. Dezember morgen Abend`, whose `morgen` is no morning.
  defp part(
         [_, _ | _] = tokens,
         {:day_part, {part, _from, _to}, _day},
         _heads,
         locale
       ) do
    last = List.last(tokens)

    if last.kind == :word and DayParts.named_by(last, locale) not in [nil, part] do
      last.source
    end
  end

  # `solar noon in Munich in the evening`, and `golden hour tomorrow morning in the evening`.
  defp part([_, _ | _] = tokens, {:sky, event, _day, _place}, _heads, locale)
       when is_map_key(@parts_of_the_sun, event) do
    last = List.last(tokens)

    if last.kind in [:word, :unit] and
         DayParts.named_by(last, locale) not in [nil | Map.fetch!(@parts_of_the_sun, event)] do
      last.source
    end
  end

  # `next weekend in the evening`, and not `sunset in the evening` or `6pm in the evening`.
  defp part([_, _ | _] = tokens, tree, heads, locale) when is_tuple(tree) do
    last = List.last(tokens)

    if head(tree) in [:relative, :nth, :quarter, :half, :year] and
         not Enum.any?(@parts_kept, &(&1 in heads)) and
         (not is_nil(DayParts.named_by(last, locale)) or not is_nil(DayParts.part(last))) do
      last.source
    end
  end

  defp part(_tokens, _tree, _heads, _locale) do
    nil
  end

  # `from 9am to 5pm tomorrow evening`, whose hours are in no evening.
  defp hours(tokens, tree, locale) do
    Enum.find_value(tokens, fn token ->
      part = part_in(token, locale)

      if not is_nil(part) and not in_the_part?(tree, part) and
           not tomorrow?(token, tree, locale) do
        token.source
      end
    end)
  end

  # The `morgen` of `18 Uhr morgen` is the day.
  defp tomorrow?(%Token{kind: :temporal, source: source}, tree, locale) do
    last = source |> String.split() |> List.last("") |> String.downcase()

    Lexicon.deictic(last, locale) == {:ok, :tomorrow} and
      Enum.any?(Tree.nodes(tree), &match?({:relative, :day, offset} when offset > 0, &1))
  end

  defp tomorrow?(_token, _tree, _locale) do
    false
  end

  defp part_in(%Token{value: {:day_part, _day, part}}, _locale) do
    part
  end

  # The part goes to the hour that it stands beside, `5pm tomorrow evening`.
  defp part_in(%Token{kind: :temporal, source: source} = token, locale) do
    last = source |> String.split() |> List.last()

    DayParts.named_by(%{token | kind: :word, value: last, source: last}, locale)
  end

  defp part_in(_token, _locale) do
    nil
  end

  defp in_the_part?({:at, _day, {:time, hour, _minute, _second}}, part) do
    fits?(part, hour)
  end

  # `de 22h à 2h vendredi soir` ends in the night.
  defp in_the_part?({:span, {:at, _day, _time} = from, {:time, hour, _minute, _second}}, part) do
    in_the_part?(from, part) and
      (fits?(part, hour) or (hour < @night_ends and part in [:evening, :night]))
  end

  defp in_the_part?(_tree, _part) do
    true
  end

  # An hour after midnight is of the night before.
  defp fits?(part, hour) do
    DayParts.fits?(part, hour) or DayParts.fits?(part, hour + 24)
  end

  defp spoken(%Token{source: source}) do
    String.downcase(source)
  end
end
