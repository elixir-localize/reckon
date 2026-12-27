defmodule Reckon.Sky.Span do
  @moduledoc false

  # Two times of the sun in one line, and one on another clock: `from sunrise to sunset
  # in Berlin`, `time between sunrise and sunset`, `sunset in Berlin - sunrise in
  # Berlin`, `du lever au coucher du soleil`, `sunset in Berlin in Tokyo time`.
  #
  # The day and the place are said once for the two, as a rule after the second.

  alias Reckon.{Locales, Token}
  alias Reckon.Sky.{Beside, Side}

  # What opens a span, what is between its two ends, and what may close it.
  @words %{
    en: %{open: ~w(from between), join: ~w(to until till and), close: ~w(are there)},
    de: %{open: ~w(von vom zwischen), join: ~w(bis und zum), close: ~w(liegen)},
    fr: %{
      open: ~w(de du entre depuis),
      join: ["à", "au", "et", "jusqu'au", "jusqu’au"],
      close: []
    },
    es: %{open: ~w(de del desde entre), join: ~w(a al y hasta), close: []},
    ja: %{open: [], join: ~w(から と), close: ~w(まで の 間 時間 長さ)}
  }

  # What a span may be of, before it is opened.
  @asked %{
    en: ~w(time the),
    de: ~w(zeit die),
    fr: ~w(temps le durée la),
    es: ~w(tiempo el),
    ja: []
  }

  @rises_and_sets [:sunrise, :sunset, :moonrise, :moonset]

  # `sunrise and sunset` alone asks for both.
  @both ~w(and und et y と)

  @articles ~w(le la l' l’ el la dem der den the)
  @units %{"hour" => "hour", "minute" => "minute", "second" => "second"}
  @many [
    "how many",
    "wie viele",
    "wieviele",
    "combien d'",
    "combien d’",
    "combien de",
    "cuántas",
    "cuántos"
  ]
  @long ["how long", "how long is it", "wie lange", "combien de temps", "cuánto", "cuánto tiempo"]

  @lengths ~w(hour minute second)

  # The words of another clock: `in Tokyo time`, `en heure de Tokyo`, `東京時間で`.
  @time ~w(time zeit)
  @clock_name ~r/^\p{Lu}{3,4}$/u

  @doc false
  # The line with the clock or the unit its answer is wanted on taken off its end.
  @spec wanted([Token.t()]) :: {[Token.t()], tuple()} | nil
  def wanted(tokens) do
    reversed = Enum.reverse(tokens)

    in_unit(reversed) || on_clock(reversed)
  end

  # `東京の昼の長さを分で`, and `day length in Berlin in minutes`
  defp in_unit([%Token{source: "で"}, %Token{kind: :unit} = unit | rest]) do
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
         %Token{source: "で"},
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
    {Enum.reverse(rest), {:zone, zone}}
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

  defp at_home({:countdown, kind, %{from: from, to: to} = slots}, home) do
    {:countdown, kind, %{slots | from: at_home(from, home), to: at_home(to, home)}}
  end

  defp at_home({:binary, way, one, two}, home) do
    {:binary, way, at_home(one, home), at_home(two, home)}
  end

  defp at_home({:together, one, two}, home) do
    {:together, at_home(one, home), at_home(two, home)}
  end

  defp at_home({:sky, event, asked}, home) do
    {:sky, event, %{asked | zone: asked.zone || home}}
  end

  # `sunrise and sunset in Berlin`, which has two answers.
  defp together(tokens, locale, read) do
    words = Map.fetch!(@words, Locales.language(locale))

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
    alone? = Locales.language(locale) == :ja or Side.begins?(without_articles(before), locale)

    case alone? && each_place(before, rest) do
      {first, second} -> of_one_event(read.(first), read.(second), locale)
      _no_places -> nil
    end
  end

  defp of_one_event(
         {:ok, {:sky, event, one}} = here,
         {:ok, {:sky, event, other}} = there,
         locale
       ) do
    if place?(one.zone) and (place?(other.zone) or name?(other.zone, locale)) and
         one.zone != other.zone do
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
    Locales.language(locale) not in [:de, :ja] and name =~ ~r/^\p{Lu}/u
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

  defp two({:ok, {:sky, one, _asked} = first}, {:ok, {:sky, two, _said} = second})
       when one in @rises_and_sets and two in @rises_and_sets do
    {first, second} = shared(first, second)

    {:ok, {:together, first, second}}
  end

  defp two({:error, _reason} = refused, _second) do
    refused
  end

  defp two({:ok, {:sky, _event, _asked}}, {:error, _reason} = refused) do
    refused
  end

  defp two(_first, _second) do
    nil
  end

  # `du lever au coucher du soleil` names the sun once.
  defp whole_names(tokens) do
    case Enum.find_index(tokens, &(String.downcase(&1.source) == "lever")) do
      nil ->
        tokens

      at ->
        {before, [rise | rest]} = Enum.split(tokens, at)

        if match?([%Token{source: "du"}, %Token{source: "soleil"} | _rest], rest) do
          tokens
        else
          before ++
            [rise, Token.new(:word, "du", "du"), Token.new(:word, "soleil", "soleil") | rest]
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

  defp less({:ok, {:sky, :daylight, _one} = one}, {:ok, {:sky, :daylight, _two} = two}) do
    {one, two} = shared(one, two)

    {:ok, {:binary, :sub, one, two}}
  end

  # The sun sets in one place before the other, whichever is said first.
  defp less({:ok, {:sky, event, _one} = one}, {:ok, {:sky, event, _two} = two}) do
    with {:ok, {:countdown, :between, slots}} <- between(one, two, :length) do
      {:ok, {:countdown, :between, %{slots | either?: true}}}
    end
  end

  defp less({:ok, {:sky, _event, _later} = later}, {:ok, {:sky, _name, _earlier} = earlier}) do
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
    words = Map.fetch!(@words, Locales.language(locale))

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

  defp ends({:ok, {:sky, _one, _asked} = from}, {:ok, {:sky, _two, _said} = to}, unit) do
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
  defp between({:sky, first, _asked} = from, {:sky, second, _said} = to, unit)
       when first in [:sunrise, :sunset] and second in [:sunrise, :sunset] do
    {{:sky, first, asked}, {:sky, second, said}} = shared(from, to)

    case {first, second, said.date} do
      {:sunset, :sunrise, {:deictic, :today}} ->
        span({:sky, first, asked}, {:sky, second, %{said | date: {:deictic, :tomorrow}}}, unit)

      {:sunset, :sunrise, _a_day} ->
        :error

      _in_order ->
        span({:sky, first, asked}, {:sky, second, said}, unit)
    end
  end

  defp between(_from, _to, _unit) do
    :error
  end

  defp span(from, to, unit) do
    {:ok, {:countdown, :between, %{unit: unit, from: from, to: to, either?: false}}}
  end

  defp shared({:sky, one, asked}, {:sky, two, said}) do
    date = asked.date || said.date || {:deictic, :today}

    {
      {:sky, one, %{asked | date: asked.date || date, zone: asked.zone || said.zone}},
      {:sky, two, %{said | date: said.date || date, zone: said.zone || asked.zone}}
    }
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
    if Locales.language(locale) == :ja do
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
    open = Map.fetch!(@words, language).open
    {opener, asked} = List.pop_at(without_last_articles(opening), -1)

    if opener && source(opener) in open do
      asked_unit(Enum.reject(asked, &(source(&1) in Map.fetch!(@asked, language))))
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
