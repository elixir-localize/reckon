defmodule Reckon.Sky.Phases do
  @moduledoc false

  # When the moon is next full, new or at a quarter, or last was: `next full
  # moon`, `when was the last new moon`, `Vollmond im Juni`.
  #
  # `Full Moon party $50` is a remark, so a line is asked for only where every word
  # of it is part of the question.

  alias Reckon.{Locales, Temporal, Token}
  alias Reckon.Sky.Day
  alias Reckon.Temporal.{Moment, Window}

  @phases %{new_moon: 0, first_quarter: 90, full_moon: 180, last_quarter: 270}

  @events (for side <- [:next, :last], phase <- Map.keys(@phases), into: %{} do
             {:"#{side}_#{phase}", {side, phase}}
           end)

  @names %{
    en: %{
      new_moon: ["new moon"],
      first_quarter: ["first quarter moon", "first quarter of the moon"],
      full_moon: ["full moon"],
      last_quarter: ["last quarter moon", "third quarter moon", "last quarter of the moon"]
    },
    de: %{
      new_moon: ["neumond"],
      first_quarter: ["zunehmender halbmond", "zunehmende halbmond"],
      full_moon: ["vollmond"],
      last_quarter: ["abnehmender halbmond", "abnehmende halbmond"]
    },
    fr: %{
      new_moon: ["nouvelle lune"],
      first_quarter: ["premier quartier de lune", "premier quartier"],
      full_moon: ["pleine lune"],
      last_quarter: ["dernier quartier de lune", "dernier quartier"]
    },
    es: %{
      new_moon: ["luna nueva"],
      first_quarter: ["cuarto creciente"],
      full_moon: ["luna llena"],
      last_quarter: ["cuarto menguante"]
    },
    ja: %{
      new_moon: ["新月"],
      first_quarter: ["上弦の月"],
      full_moon: ["満月"],
      last_quarter: ["下弦の月"]
    }
  }

  @last %{
    en: ~w(last previous),
    de: ~w(letzter letzte letzten),
    fr: ~w(dernière précédente),
    es: ~w(última último anterior),
    ja: ~w(前 前回 先)
  }

  @around %{
    en: ~w(next the when is was in on after since of ? a coming),
    de: ~w(nächster nächste nächsten der den wann ist war im in am nach ab ?),
    fr: ~w(prochaine prochain la le quand est était en au après de à ?),
    es: ~w(próxima próximo siguiente la el cuándo cuando es fue en de del después ?),
    ja: ~w(次 次回 の は いつ が です か ですか いつですか ？ ? 後)
  }

  @doc false
  @spec events() :: [atom()]
  def events do
    Map.keys(@events)
  end

  @doc false
  @spec match([Token.t()], Locales.tag()) :: {:ok, Reckon.Sky.node_type()} | :error
  def match(tokens, locale) do
    language = Locales.language(locale)
    {counted, tokens} = counted(tokens, locale)
    {dates, words} = Enum.split_with(tokens, &(&1.kind == :temporal))

    with {:ok, event} <- asked(Enum.map(words, &String.downcase(&1.source)), language),
         {:ok, date} <- one(counted ++ Enum.map(dates, & &1.value)) do
      {:ok, {:sky, event, %{date: date, zone: nil, locale: locale}}}
    end
  end

  @doc false
  # Whether a phase is in the words.
  @spec named?([String.t()], Locales.tag()) :: boolean()
  def named?(words, locale) do
    named(words, Locales.language(locale)) != :error
  end

  @doc false
  # The last time of a phase that is asked of with no side: `days since full moon`.
  @spec past(atom()) :: atom()
  def past(event) do
    {_side, phase} = Map.fetch!(@events, event)

    last(phase)
  end

  defp asked(words, language) do
    with {:ok, phase, rest} <- named(words, language) do
      cond do
        not Enum.all?(rest, &known?(&1, language)) -> :error
        Enum.any?(rest, &(&1 in Map.fetch!(@last, language))) -> {:ok, last(phase)}
        true -> {:ok, next(phase)}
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
      if language == :ja do
        ""
      else
        " "
      end

    line = Enum.join(words, joiner)

    Enum.find_value(Map.fetch!(@names, language), :error, fn {phase, names} ->
      name = Enum.find(names, &String.contains?(line, &1))

      if name do
        {:ok, phase, split(String.replace(line, name, " ", global: false), language)}
      end
    end)
  end

  defp split(line, :ja) do
    line
    |> String.split()
    |> Enum.flat_map(&String.split(&1, ~r/(?=の|は|が)|(?<=の|は|が)/u, trim: true))
  end

  defp split(line, _language) do
    String.split(line)
  end

  defp known?(word, language) do
    word in Map.fetch!(@around, language) or word in Map.fetch!(@last, language)
  end

  defp next(:new_moon) do
    :next_new_moon
  end

  defp next(:first_quarter) do
    :next_first_quarter
  end

  defp next(:full_moon) do
    :next_full_moon
  end

  defp next(:last_quarter) do
    :next_last_quarter
  end

  defp last(:new_moon) do
    :last_new_moon
  end

  defp last(:first_quarter) do
    :last_first_quarter
  end

  defp last(:full_moon) do
    :last_full_moon
  end

  defp last(:last_quarter) do
    :last_last_quarter
  end

  # From the moment it is asked, or the first moment of the day the line has.
  @doc false
  @spec evaluate(atom(), map(), keyword()) :: {:ok, Moment.t()} | {:error, term()}
  def evaluate(event, %{date: date}, options) do
    {side, phase} = Map.fetch!(@events, event)

    with {:ok, start} <- start(date, options),
         {:ok, at} <- at(side, start, @phases[phase]),
         {:ok, at} <- DateTime.shift_zone(at, start.time_zone) do
      {:ok, %Moment{at: DateTime.truncate(at, :second)}}
    end
  end

  defp at(:next, start, phase) do
    Astro.date_time_lunar_phase_at_or_after(start, phase)
  end

  defp at(:last, start, phase) do
    Astro.date_time_lunar_phase_at_or_before(start, phase)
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
