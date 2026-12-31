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

  @names Map.keys(@phases) ++ Seasons.events()

  # Those there are two of in a year.
  @twice [:solstice, :equinox]

  @by_side Map.new(@events, fn {event, side_and_phase} -> {side_and_phase, event} end)

  # A number that is a year where it is beside one of these.
  @years 1000..9999

  @doc false
  @spec events() :: [atom()]
  def events do
    Map.keys(@events)
  end

  @doc false
  # The phases and the turning points of the sun, with no side.
  @spec names() :: [atom(), ...]
  def names do
    @names
  end

  @doc false
  # What a phase is of, and how long that takes to come round.
  @spec body(atom()) :: :moon | :sun
  def body(event) do
    if is_map_key(@phases, event) do
      :moon
    else
      :sun
    end
  end

  @doc false
  @spec body_unit(atom()) :: :month | :year
  def body_unit(event) do
    if body(event) == :moon do
      :month
    else
      :year
    end
  end

  @doc false
  @spec once?(atom()) :: boolean()
  def once?(event) do
    event not in @twice
  end

  @doc false
  # The first one at or after a moment.
  @spec next(atom(), DateTime.t()) :: {:ok, DateTime.t()} | {:error, term()}
  def next(event, start) do
    at(:next, start, event)
  end

  @doc false
  # The first phase that is named, by one or by more, with what is before it and after it.
  @spec name_in([Token.t()], Keyword.t()) :: {[Token.t()], atom(), boolean(), [Token.t()]} | nil
  def name_in(tokens, options) do
    locale = Keyword.fetch!(options, :locale)
    language = Locales.language(locale)

    tokens
    |> runs_of(language)
    |> Enum.find_value(fn {start, size} ->
      {before, rest} = Enum.split(tokens, start)
      {run, rest} = Enum.split(rest, size)

      with {phase, plural?} <- whole_name(spoken(run), language) do
        {before, Seasons.of_month(phase, nil, options), plural?, rest}
      end
    end)
  end

  # Every run of a line that has a name in it, the longest first, and none of another.
  defp runs_of(tokens, language) do
    said =
      tokens
      |> spoken()
      |> Enum.join(joiner(language))

    names = Enum.flat_map([:phases_names, :phases_plurals], &Language.fetch!(&1, language))
    count = length(tokens)

    if Enum.any?(names, fn {_phase, names} -> String.contains?(said, names) end) do
      for size <- count..1//-1, start <- 0..(count - size), do: {start, size}
    else
      []
    end
  end

  defp whole_name(words, language) when is_list(words) do
    said = Enum.join(words, joiner(language))

    whole_name(said, :phases_names, false, language) ||
      whole_name(said, :phases_plurals, true, language)
  end

  defp whole_name(said, table, plural?, language) do
    table
    |> Language.fetch!(language)
    |> Enum.find_value(fn {phase, names} -> said in names && {phase, plural?} end)
  end

  @doc false
  # The zone is that of a place the line asks about, which has a winter of its own.
  @spec match([Token.t()], String.t() | nil, Keyword.t()) ::
          {:ok, Reckon.Tree.t()} | {:error, {:unexpected, String.t()}} | :error
  def match(tokens, zone, options) do
    locale = Keyword.fetch!(options, :locale)
    {counted, tokens} = counted(of_the_year(tokens, locale), locale)

    {dates, words} =
      tokens
      |> with_year()
      |> Enum.split_with(&(&1.kind == :temporal))

    with {:ok, side, phase} <- asked(spoken(words), Locales.language(locale)),
         {:ok, date} <- one(counted ++ Enum.map(dates, &Build.moment(&1.value))),
         :ok <- looked_from(side, beside_date(tokens, locale), dates, locale) do
      {:ok, {:sky, @by_side[{side, Seasons.of_month(phase, zone, options)}], date, nil}}
    end
  end

  # `full moon after June 5` is looked for from that day, and `last full moon before June 5`
  # back from it. `full moon on Friday` asks whether there is one, and `full moon after June`
  # is of no part of June.
  defp looked_from(side, words, [%Token{value: date, source: source}], locale) do
    from? = said?(words, :phases_from, locale)
    before? = said?(words, :phases_before, locale)

    looked_from? =
      if one_day?(date) do
        (side == :next and from? and not before?) or (side == :last and before? and not from?)
      else
        not from? and not before?
      end

    if looked_from? do
      :ok
    else
      {:error, {:unexpected, source}}
    end
  end

  defp looked_from(_side, _words, _dates, _locale) do
    :ok
  end

  # What is said of the day is before it, or after it where a language has particles: `Friday
  # after the full moon` is no full moon.
  defp beside_date(tokens, locale) do
    {before, rest} = Enum.split_while(tokens, &(&1.kind != :temporal))

    if trait?(Locales.language(locale), :particles) do
      rest
    else
      before
    end
  end

  defp said?(words, table, locale) do
    Enum.any?(spoken(words), &Language.word?(table, &1, locale))
  end

  defp one_day?({:deictic, {_period, _offset}}) do
    false
  end

  defp one_day?(%{} = fields) do
    is_map_key(fields, :day) or is_map_key(fields, :day_of_week)
  end

  defp one_day?(_named_day) do
    true
  end

  # `last full moon of the year`, `letzter Vollmond des Monats`
  defp of_the_year(tokens, locale) do
    case Enum.split(tokens, -2) do
      {before, [%Token{} = of, %Token{kind: :unit, value: "year"} = year]} ->
        before ++ [of, this(year, of, :year, locale)]

      {before, [%Token{} = of, %Token{kind: :unit, value: "month"} = month]} ->
        before ++ [of, this(month, of, :month, locale)]

      _no_period ->
        tokens
    end
  end

  defp this(token, %Token{source: source}, period, locale) do
    if Language.word?(:phases_around, String.downcase(source), locale) do
      %{token | kind: :temporal, value: {:deictic, {period, 0}}}
    else
      token
    end
  end

  @doc false
  # The runs of a line that are each a phase and nothing else, the longest first, with what
  # is before it and after it: the `on the summer solstice 2027` of `sunset on the summer
  # solstice 2027 in Berlin`.
  @spec runs([Token.t()], Keyword.t()) :: [{[Token.t()], [Token.t()], [Token.t()]}]
  def runs(tokens, options) do
    locale = Keyword.fetch!(options, :locale)
    count = length(tokens)

    for size <- count..1//-1,
        start <- 0..(count - size),
        {before, rest} = Enum.split(tokens, start),
        {run, rest} = Enum.split(rest, size),
        a_run?(run, locale),
        match?({:ok, _phase}, match(run, nil, options)) do
      {before, run, rest}
    end
  end

  # The `in` of `the summer solstice in Berlin` is of the place, and `the day after the
  # summer solstice` is another day.
  defp a_run?([first | _more] = run, locale) do
    named?(spoken(run), locale) and first.value != :of_reversed and
      not Enum.any?(run, &(&1.value in [:before, :after])) and
      (trait?(Locales.language(locale), :particles) or not trailing?(run, locale))
  end

  defp trailing?(run, locale) do
    {last, others} = List.pop_at(run, -1)

    last.kind != :temporal and named?(spoken(others), locale) and
      String.downcase(last.source) in Language.fetch!(:phases_around, Locales.language(locale))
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
  # Whether a phase is the first thing in the words, after `the` or `next`.
  @spec begins?([String.t()], Locales.tag()) :: boolean()
  def begins?(words, locale) do
    language = Locales.language(locale)

    case named(words, language) do
      {:ok, _phase, name, _rest} ->
        words
        |> Enum.join(joiner(language))
        |> String.split(name, parts: 2)
        |> hd()
        |> split(language)
        |> Enum.all?(&known?(&1, language))

      :error ->
        false
    end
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
    line = Enum.join(words, joiner(language))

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

  defp joiner(language) do
    if trait?(language, :unspaced) do
      ""
    else
      " "
    end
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
    Enum.any?(
      [:phases_around, :phases_from, :phases_before],
      &(word in Language.fetch!(&1, language))
    ) or
      word in Language.fetch!(:phases_last, language)
  end

  # From the moment it is asked, or the first moment of the day the line has.
  @doc false
  @spec evaluate(atom(), map(), keyword()) :: {:ok, Moment.t()} | {:error, term()}
  def evaluate(event, %{date: date}, options) do
    {side, phase} = Map.fetch!(@events, event)

    with {:ok, {from, before}} <- within(side, date, options),
         {:ok, at} <- at(side, from, phase),
         {:ok, at} <- DateTime.shift_zone(at, from.time_zone) do
      if outside?(side, at, before) do
        {:error, :no_dates}
      else
        {:ok, %Moment{at: DateTime.truncate(at, :second)}}
      end
    end
  end

  # Where to look from, and the other end of a month or a year that the line has. The last of
  # those is looked for from its end.
  defp within(side, date, options) do
    with {:ok, start} <- start(date, options),
         {:ok, finish} <- finish(date, options) do
      if side == :last and not is_nil(finish) do
        {:ok, {finish, start}}
      else
        {:ok, {start, finish}}
      end
    end
  end

  # The day after a month or a year is over, and `nil` for a day.
  defp finish(date, options) do
    case last_day(date) do
      nil ->
        {:ok, nil}

      last ->
        with {:ok, resolved} <- Temporal.resolve(last, options),
             {:ok, day} <- day(Tempo.to_date(resolved)) do
          Window.at(Date.add(day, 1), ~T[00:00:00], now(options).time_zone)
        end
    end
  end

  defp last_day(date) do
    case first_day(date) do
      {:period_day, period, 1} when date != {:period_day, period, 1} -> {:period_day, period, -1}
      _one_day -> nil
    end
  end

  defp outside?(_side, _at, nil) do
    false
  end

  defp outside?(:last, at, start) do
    DateTime.before?(at, start)
  end

  defp outside?(:next, at, finish) do
    not DateTime.before?(at, finish)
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
