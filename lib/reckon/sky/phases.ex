defmodule Reckon.Sky.Phases do
  @moduledoc false

  # When the moon is next full, new or at a quarter, or last was: `next full
  # moon`, `when was the last new moon`, `Vollmond im Juni`. The solstices and the
  # equinoxes are asked for alike: `winter solstice 2027`, `March equinox`.
  #
  # `Full Moon party $50` is a remark, so a line is asked for only where every word
  # of it is part of the question.

  import Reckon.Language, only: [trait?: 2]

  alias Reckon.{Language, Locales, Temporal, Token}
  alias Reckon.Sky.{Day, Seasons}
  alias Reckon.Temporal.{Moment, Window}
  alias Reckon.Tree.Build

  # The angle of the moon from the sun. A crescent or a gibbous moon lasts for days, and
  # the time given for it is the middle of them.
  @phases %{
    new_moon: 0,
    waxing_crescent: 45,
    first_quarter: 90,
    waxing_gibbous: 135,
    full_moon: 180,
    waning_gibbous: 225,
    last_quarter: 270,
    waning_crescent: 315
  }

  @events (for side <- [:next, :last],
               phase <- Map.keys(@phases) ++ Seasons.events(),
               into: %{} do
             {:"#{side}_#{phase}", {side, phase}}
           end)

  @by_side Map.new(@events, fn {event, side_and_phase} -> {side_and_phase, event} end)

  # A number that is a year where it is beside one of these.
  @years 1000..9999

  @doc false
  @spec events() :: [atom()]
  def events do
    Map.keys(@events)
  end

  @doc false
  # The zone is that of a place the line asks about, which has a winter of its own.
  @spec match([Token.t()], String.t() | nil, Keyword.t()) :: {:ok, Reckon.Tree.t()} | :error
  def match(tokens, zone, options) do
    locale = Keyword.fetch!(options, :locale)
    {counted, tokens} = counted(tokens, locale)

    {dates, words} =
      tokens
      |> with_year()
      |> Enum.split_with(&(&1.kind == :temporal))

    with {:ok, side, phase} <- asked(spoken(words), Locales.language(locale)),
         {:ok, date} <- one(counted ++ Enum.map(dates, &Build.moment(&1.value))) do
      {:ok, {:sky, @by_side[{side, Seasons.of_month(phase, zone, options)}], date, nil}}
    end
  end

  @doc false
  # The `last quarter` of `last quarter moon` is no part of a year, and the `quarto` of
  # `ultimo quarto` no measure.
  @spec as_words([Token.t()], Locales.tag()) :: [Token.t()]
  def as_words(tokens, locale) do
    case name(spoken(tokens), locale) do
      nil -> tokens
      name -> Enum.map(tokens, &as_word(&1, name))
    end
  end

  defp as_word(%Token{kind: kind, source: source} = token, name)
       when kind in [:temporal, :unit, :ordinal] do
    words = String.split(String.downcase(source))

    if match?([_ | _], words) and Enum.all?(words, &(&1 in String.split(name))) do
      %{token | kind: :word, value: source, alternatives: []}
    else
      token
    end
  end

  defp as_word(token, _name) do
    token
  end

  # `winter solstice 2027`, and `March equinox 2027`, whose month is apart from its year.
  defp with_year(tokens) do
    case Enum.split_with(tokens, &year?/1) do
      {[%Token{value: year} = token], others} -> of_year(others, token, year)
      _no_one_year -> tokens
    end
  end

  defp of_year(tokens, token, year) do
    case Enum.find_index(tokens, &(&1.kind == :temporal)) do
      nil ->
        [%{token | kind: :temporal, value: %{year: year}} | tokens]

      index ->
        List.update_at(tokens, index, &in_year(&1, year))
    end
  end

  defp in_year(%Token{value: %{month: _month} = fields} = token, year) do
    %{token | value: Map.put_new(fields, :year, year)}
  end

  defp in_year(token, _year) do
    token
  end

  defp year?(%Token{kind: kind, value: value}) do
    kind == :number and is_integer(value) and value in @years
  end

  defp spoken(tokens) do
    Enum.map(tokens, &(&1.source |> String.downcase() |> String.replace("’", "'")))
  end

  @doc false
  # Whether a phase is in the words.
  @spec named?([String.t()], Locales.tag()) :: boolean()
  def named?(words, locale) do
    named(words, Locales.language(locale)) != :error
  end

  @doc false
  # The name of the phase that is in the words.
  @spec name([String.t()], Locales.tag()) :: String.t() | nil
  def name(words, locale) do
    case named(words, Locales.language(locale)) do
      {:ok, _phase, name, _rest} -> name
      :error -> nil
    end
  end

  @doc false
  # The last time of a phase that is asked of with no side: `days since full moon`.
  @spec past(atom()) :: atom()
  def past(event) do
    {_side, phase} = Map.fetch!(@events, event)

    @by_side[{:last, phase}]
  end

  defp asked(words, language) do
    with {:ok, phase, _name, rest} <- named(words, language) do
      cond do
        not Enum.all?(rest, &known?(&1, language)) -> :error
        Enum.any?(rest, &(&1 in Language.fetch!(:phases_last, language))) -> {:ok, :last, phase}
        true -> {:ok, :next, phase}
      end
    end
  end

  # `full moon in 2 months`
  defp counted(tokens, locale) do
    case Day.take(tokens, locale) do
      {:ok, day, rest} -> {[day], rest}
      :error -> {[], tokens}
    end
  end

  defp one([]) do
    {:ok, nil}
  end

  defp one([date]) do
    {:ok, date}
  end

  defp one(_several) do
    :error
  end

  # The phase, and the words of the line that are not its name.
  defp named(words, language) do
    joiner =
      if trait?(language, :unspaced) do
        ""
      else
        " "
      end

    line = Enum.join(words, joiner)

    # `winter solstice` is before `solstice`, which is a part of it.
    :phases_names
    |> Language.fetch!(language)
    |> Enum.flat_map(fn {phase, names} -> Enum.map(names, &{&1, phase}) end)
    |> Enum.sort_by(fn {name, _phase} -> -String.length(name) end)
    |> Enum.find_value(:error, fn {name, phase} ->
      if String.contains?(line, name) do
        {:ok, phase, name, split(String.replace(line, name, " ", global: false), language)}
      end
    end)
  end

  defp split(line, language) when trait?(language, :particles) do
    parted = Language.fetch!(:phases_parted, language)

    line
    |> String.split()
    |> Enum.flat_map(&String.split(&1, parted, trim: true))
  end

  defp split(line, _language) do
    String.split(line)
  end

  defp known?(word, language) do
    word in Language.fetch!(:phases_around, language) or
      word in Language.fetch!(:phases_last, language)
  end

  # From the moment it is asked, or the first moment of the day the line has.
  @doc false
  @spec evaluate(atom(), map(), keyword()) :: {:ok, Moment.t()} | {:error, term()}
  def evaluate(event, %{date: date}, options) do
    {side, phase} = Map.fetch!(@events, event)

    with {:ok, start} <- start(date, options),
         {:ok, at} <- at(side, start, phase),
         {:ok, at} <- DateTime.shift_zone(at, start.time_zone) do
      {:ok, %Moment{at: DateTime.truncate(at, :second)}}
    end
  end

  defp at(:next, start, phase) when is_map_key(@phases, phase) do
    Astro.date_time_lunar_phase_at_or_after(start, @phases[phase])
  end

  defp at(:last, start, phase) when is_map_key(@phases, phase) do
    Astro.date_time_lunar_phase_at_or_before(start, @phases[phase])
  end

  defp at(side, start, event) do
    Seasons.at(side, start, event)
  end

  defp start(nil, options) do
    {:ok, now(options)}
  end

  defp start(date, options) do
    with {:ok, day} <- start_day(date, options) do
      Window.at(day, ~T[00:00:00], now(options).time_zone)
    end
  end

  defp start_day({:counted, _side, from, _count, _unit} = counted, options) do
    with {:ok, day} <- start_day(from, options) do
      {:ok, Day.shift(day, counted)}
    end
  end

  defp start_day(date, options) do
    with {:ok, resolved} <- Temporal.resolve(first_day(date), options) do
      day(Tempo.to_date(resolved))
    end
  end

  # `full moon in June` is from the first of it.
  defp first_day(%{} = fields) do
    if is_map_key(fields, :day) or is_map_key(fields, :day_of_week) do
      fields
    else
      {:period_day, fields, 1}
    end
  end

  defp first_day({:deictic, {_period, _offset} = period}) do
    {:period_day, period, 1}
  end

  defp first_day(moment) do
    moment
  end

  defp day({:ok, %Date{} = date}) do
    {:ok, date}
  end

  defp day(_coarser) do
    {:error, :not_a_day}
  end

  defp now(options) do
    Keyword.get_lazy(options, :reference_datetime, &DateTime.utc_now/0)
  end
end
