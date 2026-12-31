defmodule Reckon.Sky.Span do
  @moduledoc false

  # Two times of the sun in one line, and one on another clock: `from sunrise to sunset
  # in Berlin`, `time between sunrise and sunset`, `sunset in Berlin - sunrise in
  # Berlin`, `du lever au coucher du soleil`, `sunset in Berlin in Tokyo time`.
  #
  # The day and the place are said once for the two, as a rule after the second.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Locales, Token}
  alias Reckon.Sky.{Beside, GoldenHour, Phases, Place, Side}
  alias Reckon.Tree.Build

  @rises_and_sets [:sunrise, :sunset, :moonrise, :moonset, :solar_noon | GoldenHour.events()]

  @phases Phases.events()

  # `sunrise and sunset` alone asks for both.
  @both Language.words(:span_both)

  @articles Language.words(:span_articles)
  @units %{"hour" => "hour", "minute" => "minute", "second" => "second"}
  @many Language.words(:span_many)
  @long Language.words(:span_long)

  # The word for a rise, and the words for the sun that stand after it.
  @shared_rises Map.new(Language.table(:span_shared_rise), fn {_language, pair} -> pair end)

  @lengths ~w(hour minute second)

  @today {:relative, :day, 0}
  @tomorrow {:relative, :day, 1}

  # The words of another clock: `in Tokyo time`, `en heure de Tokyo`, `東京時間で`.
  @time Language.words(:span_time)
  @clock_name ~r/^\p{Lu}{3,4}$/u

  @doc false
  # The line with the clock or the unit its answer is wanted on taken off its end.
  @spec wanted([Token.t()], Locales.tag()) :: {[Token.t()], tuple()} | nil
  def wanted(tokens, locale) do
    reversed = Enum.reverse(tokens)

    if at_its_code?(reversed, locale) do
      in_unit(reversed)
    else
      in_unit(reversed) || on_clock(reversed)
    end
  end

  # `sunset in JFK` is at the airport, and `sunset in Berlin in JFK` on its clock.
  defp at_its_code?([%Token{kind: :zone, source: name} | rest], locale) do
    name =~ @clock_name and not Enum.any?(rest, &(&1.kind == :zone)) and
      not match?({:unknown, _name}, Place.named(name, locale, nil))
  end

  defp at_its_code?(_tokens, _locale) do
    false
  end

  # `東京の昼の長さを分で`, and `day length in Berlin in minutes`
  defp in_unit([%Token{said: :by}, %Token{kind: :unit} = unit | rest]) do
    in_unit([unit | rest])
  end

  defp in_unit([%Token{kind: :unit, value: unit}, %Token{value: :to} | [_ | _] = rest])
       when unit in @lengths do
    {Enum.reverse(rest), {:unit, unit}}
  end

  defp in_unit(_no_unit) do
    nil
  end

  defp on_clock([
         %Token{said: :by},
         %Token{value: "hour"},
         %Token{kind: :zone} = zone,
         to | rest
       ]) do
    clock(zone, to, rest)
  end

  defp on_clock([
         %Token{kind: :zone} = zone,
         %Token{value: :of},
         %Token{value: "hour"},
         to | rest
       ]) do
    clock(zone, to, rest)
  end

  defp on_clock([%Token{kind: :word, source: word}, %Token{kind: :zone} = zone, to | rest]) do
    if String.downcase(word) in @time do
      clock(zone, to, rest)
    end
  end

  defp on_clock([%Token{kind: :zone, source: name} = zone, to | rest]) do
    if name =~ @clock_name do
      clock(zone, to, rest)
    end
  end

  defp on_clock(_no_clock) do
    nil
  end

  defp clock(%Token{value: zone}, %Token{value: :to}, [_ | _] = rest) do
    {Enum.reverse(rest), Build.zone(zone)}
  end

  defp clock(_zone, _to, _rest) do
    nil
  end

  @doc false
  # `read` is what reads a line with one of the two in it, and `home` where the reader is,
  # for a line that names no place.
  @spec match([Token.t()], Locales.tag(), Beside.read(), String.t() | nil) ::
          {:ok, tuple()} | {:error, term()} | :error
  def match(tokens, locale, read, home) do
    tokens = whole_names(tokens)

    with {:ok, node} <- read_both(tokens, locale, read) do
      {:ok, at_home(node, home)}
    end
  end

  defp read_both(tokens, locale, read) do
    with :error <- difference(tokens, read),
         :error <- from_one_to_another(tokens, locale, read) do
      together(tokens, locale, read)
    end
  end

  defp at_home({:convert, length, unit}, home) do
    {:convert, at_home(length, home), unit}
  end

  defp at_home({kind, one, two}, home) do
    {kind, at_home(one, home), at_home(two, home)}
  end

  defp at_home({:sky, event, _day, _zone} = phase, _home) when event in @phases do
    phase
  end

  defp at_home({:sky, event, day, zone}, home) do
    {:sky, event, day, zone || home}
  end

  # `sunrise and sunset in Berlin`, which has two answers.
  defp together(tokens, locale, read) do
    words = Language.fetch!(:span_words, Locales.language(locale))

    1..(length(tokens) - 2)//1
    |> Enum.filter(&(source(Enum.at(tokens, &1)) in @both))
    |> Enum.find_value(:error, fn at ->
      {before, [join | rest]} = Enum.split(tokens, at)
      to = without_articles(rest)

      cond do
        not Side.begins?(to, locale) -> in_two_places(before, rest, locale, read)
        both?(join, before, to, {words, locale}) -> two(read.(before), read.(to))
        true -> nil
      end
    end)
  end

  # `sunset in Berlin and Paris`, `東京とパリの日の入り`
  # `difference between sunset in Berlin and Paris` asks for no two times.
  defp in_two_places(before, rest, locale, read) do
    alone? =
      trait?(Locales.language(locale), :particles) or
        Side.begins?(without_articles(before), locale)

    case alone? && each_place(before, rest) do
      {first, second} -> of_one_event(read.(first), read.(second), locale)
      _no_places -> nil
    end
  end

  defp of_one_event(
         {:ok, {:sky, event, _day, one}} = here,
         {:ok, {:sky, event, _another_day, other}} = there,
         locale
       ) do
    if place?(one) and (place?(other) or name?(other, locale)) and one != other do
      two(here, there)
    end
  end

  defp of_one_event(_here, _there, _locale) do
    nil
  end

  # The line with each of its places in turn.
  defp each_place(before, rest) do
    to = Enum.find_index(before, &(&1.value == :to))
    of = Enum.find_index(rest, &(&1.value == :of_reversed))

    cond do
      is_integer(to) -> {before, Enum.take(before, to + 1) ++ rest}
      is_integer(of) -> {before ++ Enum.drop(rest, of), rest}
      true -> nil
    end
  end

  # `Berlin and Atlantis` names a place that is not known, and `Berlin and dinner` has a
  # remark. A German noun is written as a name is.
  defp name?({:unknown, name}, locale) do
    not trait?(Locales.language(locale), :capital_nouns) and
      not trait?(Locales.language(locale), :unspaced) and name =~ ~r/^\p{Lu}/u
  end

  defp name?(_place, _locale) do
    false
  end

  defp place?({:several, _name, _example}) do
    true
  end

  defp place?({:point, _coordinates, _zone}) do
    true
  end

  defp place?(zone) do
    is_binary(zone)
  end

  defp two({:ok, {:sky, one, _, _} = first}, {:ok, {:sky, two, _, _} = second})
       when one in @rises_and_sets and two in @rises_and_sets do
    {first, second} = shared(first, second)

    {:ok, {:together, first, second}}
  end

  defp two({:error, _reason} = refused, _second) do
    refused
  end

  defp two({:ok, {:sky, _event, _day, _zone}}, {:error, _reason} = refused) do
    refused
  end

  defp two(_first, _second) do
    nil
  end

  # `du lever au coucher du soleil` names the sun once.
  defp whole_names(tokens) do
    at = Enum.find_index(tokens, &is_map_key(@shared_rises, String.downcase(&1.source)))

    if is_nil(at) do
      tokens
    else
      {before, [rise | rest]} = Enum.split(tokens, at)
      sun = Map.fetch!(@shared_rises, String.downcase(rise.source))

      if rest |> Enum.take(length(sun)) |> Enum.map(& &1.source) == sun do
        tokens
      else
        before ++ [rise | Enum.map(sun, &Token.new(:word, &1, &1))] ++ rest
      end
    end
  end

  # `sunset in Berlin - sunrise in Berlin`
  defp difference(tokens, read) do
    case Enum.split_while(tokens, &(&1.value != :minus)) do
      {[_ | _] = later, [_minus | [_ | _] = earlier]} -> less(read.(later), read.(earlier))
      _no_difference -> :error
    end
  end

  defp less({:ok, {:sky, :daylight, _, _} = one}, {:ok, {:sky, :daylight, _, _} = two}) do
    {one, two} = shared(one, two)

    {:ok, {:sub, one, two}}
  end

  # The sun sets in one place before the other, whichever is said first.
  defp less({:ok, {:sky, event, _, _} = one}, {:ok, {:sky, event, _, _} = two}) do
    with {:ok, {:span, one, two}} <- between(one, two, :length) do
      {:ok, {:sub, one, two}}
    end
  end

  defp less({:ok, {:sky, _, _, _} = later}, {:ok, {:sky, _, _, _} = earlier}) do
    between(earlier, later, :length)
  end

  defp less({:ok, _another}, {:ok, _value}) do
    :error
  end

  defp less({:ok, _later}, refused) do
    refused
  end

  defp less(refused, _earlier) do
    refused
  end

  defp from_one_to_another(tokens, locale, read) do
    words = Language.fetch!(:span_words, Locales.language(locale))

    1..(length(tokens) - 2)//1
    |> Enum.filter(&(source(Enum.at(tokens, &1)) in words.join))
    |> Enum.find_value(:error, fn at ->
      {before, [join | rest]} = Enum.split(tokens, at)
      to = without_articles(rest)

      if Side.begins?(to, locale) and not both?(join, before, to, {words, locale}) do
        joined(opened(before, locale), closed(to, words), read)
      end
    end)
  end

  # `sunrise and sunset` asks for two times, and `time between` them for one length.
  defp both?(join, before, to, {words, locale}) do
    source(join) in @both and closed(to, words) == to and
      (Enum.empty?(words.open) or Side.begins?(without_articles(before), locale))
  end

  defp joined({unit, from}, to, read) do
    ends(read.(from), read.(to), unit)
  end

  defp joined(nil, _to, _read) do
    nil
  end

  defp ends({:ok, {:sky, _, _, _} = from}, {:ok, {:sky, _, _, _} = to}, unit) do
    between(from, to, unit)
  end

  defp ends({:error, _reason} = refused, _to, _unit) do
    refused
  end

  defp ends(_from, {:error, _reason} = refused, _unit) do
    refused
  end

  defp ends(_from, _to, _unit) do
    nil
  end

  # A sunrise after a sunset is the next day's.
  defp between({:sky, first, _, _} = from, {:sky, second, _, _} = to, unit)
       when first in [:sunrise, :sunset] and second in [:sunrise, :sunset] do
    {from, {:sky, second, day, zone} = to} = shared(from, to)

    case {first, second, day} do
      {:sunset, :sunrise, @today} ->
        {:ok, Build.counted(unit, from, {:sky, second, @tomorrow, zone}, false)}

      {:sunset, :sunrise, _a_day} ->
        :error

      _in_order ->
        {:ok, Build.counted(unit, from, to, false)}
    end
  end

  # `time between the spring equinox and the summer solstice`
  defp between({:sky, first, _, _} = from, {:sky, second, _, _} = to, unit)
       when first in @phases and second in @phases do
    {:ok, Build.counted(unit, from, to, false)}
  end

  defp between(_from, _to, _unit) do
    :error
  end

  defp shared({:sky, one, day, zone}, {:sky, another, other_day, other_zone}) do
    date = day || other_day || @today

    {{:sky, one, date, zone || other_zone},
     {:sky, another, other_day || date, other_zone || zone}}
  end

  # What comes before the first of the two has to be what opens a span.
  defp opened(before, locale) do
    Enum.find_value(0..(length(before) - 1)//1, placed(before, locale), fn at ->
      {opening, event} = Enum.split(before, at)

      if Side.begins?(event, locale) do
        with_unit(unit(opening, locale), event)
      end
    end)
  end

  defp with_unit(nil, _event) do
    nil
  end

  defp with_unit(unit, event) do
    {unit, event}
  end

  # `東京の日の出から日の入りまで`
  defp placed([_ | _] = before, locale) do
    if trait?(Locales.language(locale), :particles) do
      {:length, before}
    end
  end

  defp placed([], _locale) do
    nil
  end

  defp unit([], _locale) do
    :length
  end

  defp unit(opening, locale) do
    language = Locales.language(locale)
    open = Language.fetch!(:span_words, language).open
    {opener, asked} = List.pop_at(without_last_articles(opening), -1)

    if opener && source(opener) in open do
      asked_unit(Enum.reject(asked, &(source(&1) in Language.fetch!(:span_asked, language))))
    end
  end

  defp asked_unit([]) do
    :length
  end

  defp asked_unit(asked) do
    {last, question} = List.pop_at(asked, -1)
    said = Enum.map_join(question, " ", &source/1)

    cond do
      Enum.map_join(asked, " ", &source/1) in @long -> :length
      last.kind == :unit and said in @many -> Map.get(@units, last.value)
      true -> nil
    end
  end

  defp without_last_articles(tokens) do
    tokens
    |> Enum.reverse()
    |> Enum.drop_while(&(source(&1) in @articles))
    |> Enum.reverse()
  end

  defp without_articles(tokens) do
    Enum.drop_while(tokens, &(source(&1) in @articles))
  end

  defp closed(tokens, %{close: close}) do
    tokens
    |> Enum.reverse()
    |> Enum.drop_while(&(source(&1) in close))
    |> Enum.reverse()
  end

  defp source(%Token{source: source}) do
    String.downcase(source)
  end
end
